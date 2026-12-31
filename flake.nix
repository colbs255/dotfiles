{
  description = "My nix config";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    home-manager = {
      url = "github:nix-community/home-manager/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    firefox-addons = {
      url = "gitlab:rycee/nur-expressions?dir=pkgs/firefox-addons";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    { self, nixpkgs, ... }@inputs:
    let
      linuxSystem = "x86_64-linux";
      darwinSystem = "aarch64-darwin";
      systems = [
        linuxSystem
        darwinSystem
      ];

      pkgsFor =
        system:
        nixpkgs.legacyPackages.${system}
        // {
          config = {
            allowUnfree = true;
          };
        };

      # Computed once per system and shared by every output that needs it.
      pkgsBySystem = nixpkgs.lib.genAttrs systems pkgsFor;

      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f pkgsBySystem.${system});
    in
    {

      nixosConfigurations.nixos = nixpkgs.lib.nixosSystem {
        system = linuxSystem;
        modules = [
          ./config/configuration.nix
          inputs.home-manager.nixosModules.home-manager
          {
            # Add firefox extensions to our packages
            nixpkgs.overlays = [
              (final: prev: {
                firefox-extensions = inputs.firefox-addons.packages.${linuxSystem};
              })
            ];
            # Use the system's nixpkgs (config and overlays) for home packages too
            home-manager.useGlobalPkgs = true;
            home-manager.users.colby = ./config/home-linux.nix;
            # The commit of this repo being built, so the upgrade panel can tell what is running
            system.configurationRevision = self.rev or self.dirtyRev or null;
          }
        ];
      };

      # macOS has no NixOS system to plug into, so home-manager runs standalone there.
      homeConfigurations."colby@macbook" = inputs.home-manager.lib.homeManagerConfiguration {
        pkgs = pkgsBySystem.${darwinSystem};
        modules = [ ./config/home-darwin.nix ];
      };

      devShells = forAllSystems (pkgs: {
        default = pkgs.mkShell {
          packages = [
            pkgs.just
            pkgs.stylua
            pkgs.shellcheck
            pkgs.fd
            pkgs.home-manager
          ]
          # Desktop config validators (Linux-only packages)
          ++ pkgs.lib.optionals pkgs.stdenv.hostPlatform.isLinux [
            pkgs.umbriel
            pkgs.noctalia
          ];
        };
      });

      formatter = forAllSystems (pkgs: pkgs.nixfmt-tree);
    };
}
