{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.programs.gwscli;
in
{
  options.programs.gwscli = {
    enable = lib.mkEnableOption "Google Workspace CLI";
    package = lib.mkOption {
      type = lib.types.package;
      default = pkgs.callPackage ../packages/gwscli.nix { };
      description = "gwscli package to install.";
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = [ cfg.package ];
  };
}
