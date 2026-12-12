{ ... }:

{
  imports = [
    ../../linux
    ../../../modules/orca-server.nix
  ];

  # スマホの Orca から Tailscale 経由で直接つなぐ．
  # ペアリングは lab で `orca-pair-mobile` を実行して QR コードを読み取る．
  services.orca-server.enable = true;
}
