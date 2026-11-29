#!/usr/bin/env bash
set -euo pipefail

# Each packages/<name>.nix must have a packages.x86_64-linux.<name> flake output.
# nix-update で追えないパッケージは ci/update-packages/<name>.sh で更新する．
for file in packages/*.nix; do
  package=$(basename "$file" .nix)
  if [[ -f ci/update-packages/$package.sh ]]; then
    bash "ci/update-packages/$package.sh"
  else
    nix-update "$package" --flake
    # Refresh and check the hash even when the latest stable version is unchanged.
    nix-update "$package" --flake --version=skip
  fi
  nix build --no-link ".#$package"
done
