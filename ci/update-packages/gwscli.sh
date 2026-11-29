#!/usr/bin/env bash
set -euo pipefail

# gwscli は配布元にバージョン付き URL がなく nix-update で追えないため，
# 最新のバイナリを取り直してハッシュとバージョンを書き換える．
file=packages/gwscli.nix
versions=()
for platform in macos_silicon linux; do
  fetched=$(nix store prefetch-file --refresh --json "https://dl.google.com/workspace-cli/$platform/gwscli")
  hash=$(jq -r .hash <<<"$fetched")
  # バイナリに埋め込まれたバージョン文字列を読む．
  versions+=("$(strings "$(jq -r .storePath <<<"$fetched")" | grep -xE '[0-9]+\.[0-9]+\.[0-9]+' | sort -u)")
  sed -i "/platform = \"$platform\";/{n;s|hash = \".*\";|hash = \"$hash\";|}" "$file"
done
version=${versions[0]}
if [[ -z $version || $version == *$'\n'* || ${versions[1]} != "$version" ]]; then
  echo "gwscli: cannot determine a single version: ${versions[*]}" >&2
  exit 1
fi
sed -i "s|version = \".*\";|version = \"$version\";|" "$file"
