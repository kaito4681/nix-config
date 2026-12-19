{ lib, ... }:

let
  # lab サーバ (nixos/lab/printing.nix) の CUPS で共有しているキュー。
  # サーバは Tailscale からの接続だけを受け付けるので、LAN IP ではなく MagicDNS 名で接続する。
  name = "haselab";
  queue = "lab:631/printers/docuprint-c3450d";
  uri = "ipp://${queue}";
in
{
  # nix-darwin にプリンタ用オプションがないため、有効化時に lpadmin で揃える。
  # Generic PostScript だとサーバの fxlinuxprint で白紙になるので、
  # PDF をそのまま送る IPP Everywhere (driverless) を使う。
  system.activationScripts.postActivation.text = lib.mkAfter ''
    if [[ "$(/usr/bin/lpstat -v ${name} 2>/dev/null)" != *${lib.escapeShellArg uri} ]] \
      || ! /usr/bin/grep -q 'IPP Everywhere' /etc/cups/ppd/${name}.ppd 2>/dev/null; then
      # -m everywhere はプリンタに問い合わせるため、lab に届かないときはタイムアウト待ちを避けて飛ばす。
      if /usr/bin/curl -fsS --max-time 3 -o /dev/null ${lib.escapeShellArg "http://${queue}"} 2>/dev/null; then
        echo "configuring printer ${name}..." >&2
        /usr/sbin/lpadmin -p ${name} -E -v ${lib.escapeShellArg uri} -m everywhere \
          -o printer-is-shared=false \
          || echo "warning: failed to configure printer ${name}" >&2
      else
        echo "warning: lab is unreachable; skipping printer ${name}" >&2
      fi
    fi
  '';
}
