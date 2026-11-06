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

    # Frozen nixpkgs that still has Brave (removed upstream). Only used to
    # get the old passwords out of Brave; drop this input together with
    # pkgs.brave in users/ted/home-manager.nix once that is done.
    nixpkgs-brave.url = "github:NixOS/nixpkgs/1d060086d60cb76a40cf37109f979d88a5bd6396";

    # Local checkout, so it only exists on x1 (veritas.configs.nixvim.livebook).
    # After changing the plugin: nix flake update livebook-nvim
    livebook-nvim = {
      url = "path:/home/ted/workspace/slop/livebook.nvim";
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

      devShells = forAllSystems (system: {
        default = nixpkgs.legacyPackages.${system}.mkShell {
          inherit (self.checks.${system}.pre-commit-check) shellHook;
          buildInputs = self.checks.${system}.pre-commit-check.enabledPackages;
        };
      });
    };
}
