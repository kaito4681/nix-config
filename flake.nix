{
  description = "Home Manager configuration";

  nixConfig = {
    extra-substituters = [ "https://kaito4681-nix-config.cachix.org" ];
    extra-trusted-public-keys = [
      "kaito4681-nix-config.cachix.org-1:WKOffPQiuP7cI/z3JgHO+fQlXrOVbd2g1YY6ykhRYUk="
    ];
  };

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    nixpkgs-darwin.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

    nix-darwin = {
      url = "github:nix-darwin/nix-darwin";
      inputs.nixpkgs.follows = "nixpkgs-darwin";
    };

    nix-homebrew.url = "github:zhaofengli/nix-homebrew";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    git-hooks = {
      url = "github:cachix/git-hooks.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # gpueue の CRIU 4.2 パッケージは nixos-unstable の criu を上書きできないため，
    # nixpkgs は gpueue 側で固定されたもの (安定版) を使う．
    gpueue.url = "github:kaito4681/gpueue/stable";
  };

  outputs =
    {
      self,
      nixpkgs,
      nixpkgs-darwin,
      nix-darwin,
      nix-homebrew,
      home-manager,
      gpueue,
      git-hooks,
      ...
    }:
    let
      settings = import ./settings.nix;
      specialArgs = settings;
      forEachSystem = nixpkgs.lib.genAttrs [
        "x86_64-linux"
        "aarch64-darwin"
      ];
    in
    {
      nixosConfigurations = import ./nixos {
        inherit nixpkgs gpueue specialArgs;
      };

      darwinConfigurations.darwin =
        let
          hostName = "darwin";
          privateModule = ./private/darwin/${hostName}/default.nix;
        in
        nix-darwin.lib.darwinSystem {
          specialArgs = specialArgs // {
            inherit hostName;
          };
          modules = [
            nix-homebrew.darwinModules.nix-homebrew
            ./darwin
          ]
          ++ nixpkgs.lib.optional (builtins.pathExists privateModule) privateModule;
        };

      homeConfigurations = import ./home {
        inherit nixpkgs home-manager specialArgs;
        nixpkgsDarwin = nixpkgs-darwin;
      };

      # 初回適用に使う Home Manager コマンドと packages/<name>.nix の自前パッケージ
      packages = forEachSystem (
        system:
        let
          pkgs = import nixpkgs {
            inherit system;
            config.allowUnfree = true;
          };
          localPackages = nixpkgs.lib.mapAttrs' (
            file: _:
            nixpkgs.lib.nameValuePair (nixpkgs.lib.removeSuffix ".nix" file) (
              pkgs.callPackage ./packages/${file} { }
            )
          ) (builtins.readDir ./packages);
        in
        nixpkgs.lib.filterAttrs (
          _: package: nixpkgs.lib.meta.availableOn pkgs.stdenv.hostPlatform package
        ) localPackages
        // {
          home-manager = home-manager.packages.${system}.home-manager;
        }
        // nixpkgs.lib.optionalAttrs (system == "aarch64-darwin") {
          darwin-rebuild = nix-darwin.packages.${system}.darwin-rebuild;
        }
      );

      formatter = forEachSystem (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          inherit (self.checks.${system}.pre-commit-check.config) package configFile;
        in
        pkgs.writeShellScriptBin "format" ''
          exec ${pkgs.lib.getExe package} run --all-files --config ${configFile} "$@"
        ''
      );

      checks = forEachSystem (system: {
        pre-commit-check = git-hooks.lib.${system}.run {
          src = ./.;
          hooks.nixfmt.enable = true;
        };
      });

      devShells = forEachSystem (system: {
        default = nixpkgs.legacyPackages.${system}.mkShell {
          inherit (self.checks.${system}.pre-commit-check) shellHook;
          packages = self.checks.${system}.pre-commit-check.enabledPackages;
        };
      });
    };
}
