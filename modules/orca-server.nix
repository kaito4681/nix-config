{
  config,
  lib,
  pkgs,
  ...
}:

# デスクトップアプリを介さずに Orca のランタイム (orca serve) を常駐させ，
# スマホアプリなどから Tailscale 経由で直接つなぐ．
# 公開範囲はホストのファイアウォールで Tailscale に絞る前提で全インターフェースで待ち受ける．
let
  cfg = config.services.orca-server;
  orca = lib.getExe cfg.package;

  # Orca の端末内では ORCA_* が SSH 接続側の Orca を指すため，それらを消してから
  # このサービスのプロファイルに向けてスマホ用のペアリングコードを出す．
  pairMobile = pkgs.writeShellApplication {
    name = "orca-pair-mobile";
    text = ''
      while IFS= read -r name; do
        unset "$name"
      done < <(env | sed -n 's/^\(ORCA_[A-Za-z0-9_]*\)=.*/\1/p')
      export ORCA_USER_DATA_PATH=${lib.escapeShellArg cfg.dataDir}

      # 引数がなければこのマシンの Tailscale の IPv4 アドレスを案内する．
      address=''${1:-$(tailscale ip -4 | head -n 1)}
      exec ${orca} pair --mobile --address "$address" "''${@:2}"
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
      # orca-ide がアプリ外で使う既定のプロファイル．SSH 接続用の ~/.orca とは分ける．
      default = "${config.xdg.configHome}/orca";
      description = "Orca profile directory (ORCA_USER_DATA_PATH) the server uses.";
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = [
      cfg.package
      pairMobile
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
