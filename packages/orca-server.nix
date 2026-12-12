{
  lib,
  stdenvNoCC,
  fetchurl,
}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "orca-server";
  version = "1.4.308";

  src = fetchurl {
    url = "https://github.com/stablyai/orca/releases/download/v${finalAttrs.version}/orca-server-linux-x64.tar.gz";
    hash = "sha256-wmpOmhaLHVexjPbekeOf4wtiJbymjCZsWeTo5uSOVa0=";
  };

  # 同梱の Node はディレクトリ名に自身の SHA-256 を持ち，Orca が照合する．
  # バイナリを書き換えないよう ELF のパッチを避け，NixOS では nix-ld で動かす．
  dontConfigure = true;
  dontBuild = true;
  dontFixup = true;

  installPhase = ''
    runHook preInstall
    mkdir -p $out/share/orca-server $out/bin
    cp -a . $out/share/orca-server
    # 起動スクリプトは readlink -f で自身の場所を解決するのでシンボリックリンクでよい．
    ln -s $out/share/orca-server/bin/orca-ide $out/bin/orca-ide
    runHook postInstall
  '';

  meta = {
    description = "Headless Orca runtime server (orca serve) without the desktop app";
    homepage = "https://github.com/stablyai/orca";
    license = lib.licenses.mit;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "orca-ide";
  };
})
