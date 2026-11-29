{ ... }:

{
  xdg.enable = true;

  home.sessionVariables = {
    # 追跡・OpenTelemetryの外部出力を無効化
    DO_NOT_TRACK = "1";
    OTEL_SDK_DISABLED = "true";

    # 言語
    LANG = "en_US.UTF-8";

    # エディタ
    GIT_EDITOR = "nvim";
    GIT_SEQUENCE_EDITOR = "nvim";
    SYSTEMD_EDITOR = "nvim";
    SUDO_EDITOR = "nvim";
    KUBE_EDITOR = "nvim";
    HGEDITOR = "nvim";
    SVN_EDITOR = "nvim";
    BUNDLER_EDITOR = "nvim";
    PSQL_EDITOR = "nvim";
    MYSQL_EDITOR = "nvim";
    SQLITE_EDITOR = "nvim";
  };
}
