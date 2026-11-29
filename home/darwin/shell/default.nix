{ config, lib, ... }:

{
  home.sessionVariables = {
    BASH_SILENCE_DEPRECATION_WARNING = "1";
    HOMEBREW_NO_ANALYTICS = "1";
    T3CODE_TELEMETRY_ENABLED = "false"; # T3 Codeの利用統計・接続診断の送信を無効化する。
    T3CODE_OTEL_SDK_DISABLED = "true"; # OpenTelemetryの外部出力を無効化する。
  };
  home.sessionPath = lib.mkAfter [ "/Library/TeX/texbin" ];

  home.shellAliases = {
    "draw.io" = "/Applications/draw.io.app/Contents/MacOS/draw.io";
  };

  # Ghostty のタブ・ウィンドウ操作
  programs.zsh.initContent = lib.mkIf config.programs.zsh.enable (
    lib.mkOrder 1020 ''
      zsh-defer -m -p -r source ${lib.escapeShellArg "${./ghostty.zsh}"}
    ''
  );
}
