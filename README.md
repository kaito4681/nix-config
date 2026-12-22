# NixOS and Home Manager configuration

[日本語](README.ja.md)

## Setup

On Linux (other than NixOS) or macOS, install [Nix](https://github.com/NixOS/nix-installer)
first.

```bash
curl -sSfL https://artifacts.nixos.org/nix-installer | sh -s -- install --enable-flakes
```

Clone this repository.

```bash
nix shell nixpkgs#git --command git clone https://github.com/kaito4681/nix-config.git ~/ghq/github.com/kaito4681/nix-config
cd ~/ghq/github.com/kaito4681/nix-config
```

Open a new terminal after installation.

Before applying, edit `username`, `githubName`, and `githubEmail` in
`settings.nix` for your own account, then run the following command to fetch `sshKeys`:

```bash
nix shell --inputs-from . nixpkgs#python3 nixpkgs#openssh --command python3 ci/ssh-keys/update.py
```

```bash
# NixOS
sudo nixos-rebuild switch --flake .#<host>
just home apply <host>

# Linux (other than NixOS)
nix run .#home-manager -- switch --flake .#linux

# macOS (Apple Silicon)
nix run .#home-manager -- switch --flake .#darwin
```

Log in to GitHub.

```bash
gh auth login
```

On NixOS, also log in to Tailscale:

```bash
sudo tailscale login
sudo systemctl restart tailscaled-set.service
```

Approve the advertised routes and exit node in the
[Tailscale admin console](https://console.tailscale.com/admin/machines).

On lab, an Orca server (`orca-serve.service`) runs in the background and is reachable directly over Tailscale.
Connect the Orca desktop app on the Mac to it instead of over SSH: run `orca-pair-desktop` on lab and add the link under
Settings → Remote Orca Servers → Add Server.
To pair the Orca mobile app, run `orca-pair-mobile` on lab and scan the QR code.
Both devices must be on the same tailnet.

If the Mac's Orca has started its own Orca on lab over SSH, stop it with `orca-server-takeover`;
the background server then starts in its place.
`orca-reopen-chats` reopens every closed chat as a tab (`--dry-run` only lists them).

On NixOS, reload environment variables for Docker:

```bash
source /etc/set-environment
```

## Commands

Run `nix develop` to install the Git hook that runs nixfmt on commit.
With direnv, run `direnv allow` once to load the same development environment automatically whenever you enter the directory.
Use `nix fmt` to format all Nix files and `nix flake check` to check formatting.

```bash
just                       # List commands
just update                # Update dependencies
just apply <host>          # Apply NixOS and Home Manager
just home apply <host>     # Apply Home Manager
just home build <host>     # Build Home Manager without applying
just nixos apply <host>    # Apply NixOS
just nixos build <host>    # Build NixOS without applying
just check                 # Check the flake
just fmt                   # Format Nix files
just show                  # Show configurations
```

NixOS hosts: `lab`. Home Manager hosts: `lab`, `linux`, `darwin` (Apple Silicon).
