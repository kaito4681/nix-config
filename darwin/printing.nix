{ lib, ... }:

let
  # lab サーバ (nixos/lab/printing.nix) の CUPS で共有しているキュー。
  name = "haselab";
  uri = "ipp://10.0.87.59/printers/docuprint-c3450d";
in
{
  # nix-darwin にプリンタ用オプションがないため、有効化時に lpadmin で揃える。
  # Generic PostScript だとサーバの fxlinuxprint で白紙になるので、
  # PDF をそのまま送る IPP Everywhere (driverless) を使う。
  system.activationScripts.postActivation.text = lib.mkAfter ''
    # CUPS はプリンタ名の大文字小文字を区別しないため、旧名 HaseLab は削除してから作り直す。
    if /usr/bin/lpstat -v 2>/dev/null | /usr/bin/grep -q '^HaseLab'; then
      /usr/sbin/lpadmin -x HaseLab || echo "warning: failed to remove printer HaseLab" >&2
    fi
    if [[ "$(/usr/bin/lpstat -v ${name} 2>/dev/null)" != *${lib.escapeShellArg uri} ]] \
      || ! /usr/bin/grep -q 'IPP Everywhere' /etc/cups/ppd/${name}.ppd 2>/dev/null; then
      echo "configuring printer ${name}..." >&2
      /usr/sbin/lpadmin -p ${name} -E -v ${lib.escapeShellArg uri} -m everywhere \
        -o printer-is-shared=false \
        || echo "warning: failed to configure printer ${name}" >&2
    fi
  '';
}
