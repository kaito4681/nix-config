{ pkgs, ... }:

{
  # Home Manager で入れたフォントを fontconfig (LibreOffice など) に認識させる。
  fonts.fontconfig.enable = true;

  home.packages = with pkgs; [
    # 日本語・多言語
    noto-fonts
    noto-fonts-cjk-sans
    noto-fonts-cjk-serif
    noto-fonts-color-emoji
    ipaexfont
    biz-ud-gothic

    # MS Office とメトリック互換のフォント (レイアウト崩れ対策)
    liberation_ttf # Arial / Times New Roman / Courier New 互換
    carlito # Calibri 互換
    caladea # Cambria 互換
    dejavu_fonts

    # MS Office の標準フォント (unfree)
    corefonts # Arial, Times New Roman, Verdana など
    vista-fonts # Calibri, Cambria, Consolas など
  ];
}
