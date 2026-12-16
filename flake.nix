{
  description = "A very basic flake";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixvim = {
      url = "github:nix-community/nixvim";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixos-hardware = {
      url = "github:NixOS/nixos-hardware";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-darwin = {
      url = "github:nix-darwin/nix-darwin";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    git-hooks = {
      url = "github:cachix/git-hooks.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    firefox-addons = {
      url = "gitlab:rycee/nur-expressions?dir=pkgs/firefox-addons";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-claude-code = {
      url = "github:ryoppippi/nix-claude-code";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixpkgs-brave.url = "github:NixOS/nixpkgs/1d060086d60cb76a40cf37109f979d88a5bd6396";

    livebook-nvim = {
      url = "github:kartacze/livebook.nvim";
      flake = false;
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      ...
    }@inputs:
    let
      mkSystem = import ./lib/mksystem.nix { inherit nixpkgs inputs; };

      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
      ];
      forAllSystems = nixpkgs.lib.genAttrs systems;
    in

    {
      nixosConfigurations.g5555-intel = mkSystem "g5555-intel" rec {
        system = "x86_64-linux";
        user = "ted";
      };

      nixosConfigurations.latitude-7390 = mkSystem "latitude-7390" rec {
        system = "x86_64-linux";
        user = "ted";
      };

      nixosConfigurations.x1-intel = mkSystem "x1-intel" rec {
        system = "x86_64-linux";
        user = "ted";
      };

      darwinConfigurations.macbook-pro-m1 = mkSystem "macbook-pro-m1" {
        system = "aarch64-darwin";
        user = "teodor.pytka";
        darwin = true;
      };

      # Local-only CI: `nix flake check` runs the pre-commit env build,
      # `make lint` runs the hooks. No remote CI by design.
      checks = forAllSystems (
        system:
        let
          hooks = import ./nix/pre-commit.nix;
        in
        {
          pre-commit-check = inputs.git-hooks.lib.${system}.run {
            src = ./.;
            inherit hooks;
          };
        }
      );

      devShells = forAllSystems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          check = self.checks.${system}.pre-commit-check;
          # Root the hook binaries in the store so `nix-collect-garbage`
          # cannot delete the paths baked into .git/hooks.
          hookTools = pkgs.symlinkJoin {
            name = "pre-commit-hook-tools";
            paths = pkgs.lib.unique (check.enabledPackages ++ [ pkgs.prek ]);
          };
        in
        {
          default = pkgs.mkShell {
            buildInputs = check.enabledPackages ++ [ hookTools ];
            shellHook = check.shellHook + ''
              if [ -n "''${GIT_WC:-}" ]; then
                ${pkgs.nix}/bin/nix-store --add-root "$GIT_WC/.pre-commit-tools" --indirect --realise ${hookTools} >/dev/null
              fi
            '';
          };
        }
      );
    };
}
