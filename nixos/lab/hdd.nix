# ext4 でフォーマット済みのデータ用 HDD．
{ lib, ... }:

let
  hdds = {
    "/mnt/hdd" = "d590a582-95ac-4060-b6bc-51f8486a6fbc";
    # WD20EZAZ の "Storage" パーティション．
    "/mnt/hdd2" = "6ab2ef9b-684a-4f9c-abf4-c34505f9cfbb";
  };
in
{
  fileSystems = lib.mapAttrs (_: uuid: {
    device = "/dev/disk/by-uuid/${uuid}";
    fsType = "ext4";
    options = [
      # HDD が無くても起動を止めない．
      "nofail"
      # 起動時・switch 時の権限設定より先にマウントする．
      "x-systemd.before=systemd-tmpfiles-setup.service"
      "x-systemd.before=systemd-tmpfiles-resetup.service"
    ];
  }) hdds;

  # 全ユーザーが書き込めるが，他人のファイルは削除できない共有ディレクトリにする．
  # HDD のルートだけに適用し，既存ファイルは変更しない．
  systemd.tmpfiles.rules = map (path: "z ${path} 1777 root root -") (lib.attrNames hdds);
}
