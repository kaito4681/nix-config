{
  config,
  lib,
  pkgs,
  ...
}:

# デスクトップアプリを介さずに Orca のランタイム (orca serve) を常駐させ，
# Mac の Orca (Remote Orca Servers) やスマホアプリから Tailscale 経由で直接つなぐ．
# 公開範囲はホストのファイアウォールで Tailscale に絞る前提で全インターフェースで待ち受ける．
let
  cfg = config.services.orca-server;
  orca = lib.getExe cfg.package;

  # Orca の端末内では ORCA_* が接続元の Orca を指すため，それらを消してから
  # このサービスのプロファイルに向けてペアリング用のリンクを出す．
  # 引数がなければこのマシンの Tailscale の IPv4 アドレスを接続先として案内する．
  mkPair =
    name: flags:
    pkgs.writeShellApplication {
      inherit name;
      text = ''
        while IFS= read -r var; do
          unset "$var"
        done < <(env | sed -n 's/^\(ORCA_[A-Za-z0-9_]*\)=.*/\1/p')
        export ORCA_USER_DATA_PATH=${lib.escapeShellArg cfg.dataDir}

        address=''${1:-$(tailscale ip -4 | head -n 1)}
        exec ${orca} pair ${flags} --address "$address" "''${@:2}"
      '';
    };

  # Mac の Orca が SSH 接続時に起動した orcad を止め，このサービスにプロファイルを明け渡す．
  # サービスの再試行は最大 60 秒おきで，Mac が SSH で再接続すると先を越されるため，
  # orcad の終了を待ってからすぐにサービスを起動し直して先にプロファイルを取る．
  takeover = pkgs.writeShellApplication {
    name = "orca-server-takeover";
    runtimeInputs = [ pkgs.procps ];
    text = ''
      pattern='/\.orca-remote/orcad-[^/]*/orcad\.js'
      if pkill -TERM -u "$(id -u)" -f "$pattern"; then
        for _ in $(seq 90); do
          pgrep -u "$(id -u)" -f "$pattern" >/dev/null || break
          sleep 1
        done
        if pgrep -u "$(id -u)" -f "$pattern" >/dev/null; then
          echo "The SSH-launched Orca did not stop within 90s." >&2
          exit 1
        fi
        echo "Stopped the SSH-launched Orca."
      else
        echo "No SSH-launched Orca is running."
      fi
      systemctl --user restart orca-serve.service
      echo "Restarted orca-serve; follow it with: journalctl --user -fu orca-serve"
    '';
  };

  # 閉じたチャットをすべてタブとして開き直す．
  reopenChats = pkgs.writeShellApplication {
    name = "orca-reopen-chats";
    text = ''
      export ORCA_USER_DATA_PATH=${lib.escapeShellArg cfg.dataDir}
      exec ${lib.getExe pkgs.python3} -I ${./orca-reopen-chats.py} "$@"
    '';
  };
in
{
  options.services.orca-server = {
    enable = lib.mkEnableOption "headless Orca runtime server reachable over Tailscale";
    package = lib.mkOption {
      type = lib.types.package;
      default = pkgs.callPackage ../packages/orca-server.nix { };
      description = "orca-server package to run.";
    };
    port = lib.mkOption {
      type = lib.types.port;
      default = 6768;
      description = "Port orca serve listens on.";
    };
    dataDir = lib.mkOption {
      type = lib.types.str;
      # Mac の Orca が SSH 接続で使っていたプロファイルを引き継ぎ，過去の会話も見えるようにする．
      # 同じプロファイルを使う Orca は1つしか動けないため，Mac からは SSH ではなく
      # Remote Orca Servers としてこのサーバにつなぐ．
      default = "${config.home.homeDirectory}/.orca";
      description = "Orca profile directory (ORCA_USER_DATA_PATH) the server uses.";
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = [
      cfg.package
      (mkPair "orca-pair-mobile" "--mobile")
      (mkPair "orca-pair-desktop" "")
      takeover
      reopenChats
    ];

    # `orca-ide serve service install` が生成するユニットに合わせる．
    systemd.user.services.orca-serve = {
      Unit = {
        Description = "Orca server (orca serve --supervise)";
        StartLimitIntervalSec = 900;
        StartLimitBurst = 5;
      };
      Service = {
        Type = "simple";
        ExecStart = lib.escapeShellArgs [
          orca
          "serve"
          "--supervise"
          "--no-pairing"
          "--port"
          (toString cfg.port)
          "--bind"
          "0.0.0.0"
          "--refuse-public"
        ];
        Environment = [
          "ORCA_USER_DATA_PATH=${cfg.dataDir}"
          # エージェントや端末が使うコマンドをログインシェルと同じ順で探す．
          "PATH=%h/.nix-profile/bin:/run/wrappers/bin:%h/.local/state/nix/profile/bin:/etc/profiles/per-user/%u/bin:/nix/var/nix/profiles/default/bin:/run/current-system/sw/bin:%h/.local/bin"
        ];
        Restart = "on-failure";
        RestartSec = 10;
        TimeoutStopSec = 90;
        # 端末デーモンを巻き込まずにサーバだけを再起動させる．
        KillMode = "process";
        TasksMax = "infinity";
      };
      Install.WantedBy = [ "default.target" ];
    };
  };
}
