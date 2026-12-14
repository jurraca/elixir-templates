{
  description = "(a description of your package goes here)";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

  outputs = { self, nixpkgs }: let
    overlay = final: prev: {
      beamPackages = prev.beamMinimal29Packages.overrideScope (self: super: {
        elixir = super.elixir_1_20;
      });
      inherit (final.beamPackages) elixir erlang hex;
      mix2nix = prev.mix2nix.overrideAttrs {
        nativeBuildInputs = [ final.elixir ];
        buildInputs = [ final.erlang ];
      };
    };

    forAllSystems = nixpkgs.lib.genAttrs [
      "x86_64-linux"
      "aarch64-linux"
      "x86_64-darwin"
      "aarch64-darwin"
    ];

    nixpkgsFor = system:
      import nixpkgs {
        inherit system;
        overlays = [overlay];
      };
    in {
    packages = forAllSystems(system: let
      pkgs = nixpkgsFor system;
      # FIXME: import the Mix deps into Nix by running `mix2nix > deps.nix` from a dev shell
      #mixNixDeps = import ./deps.nix {
      #  lib = pkgs.lib;
      #  beamPackages = pkgs.beamPackages;
      #};
      in rec {
        default = pkgs.beamPackages.mixRelease {
            pname = "my-elixir-lib";
            # Elixir lib source path
            src = ./.;
            version = "0.1.0";

	    # FIXME: once you've addressed the fixme comment above,
	    # uncomment the following line to include mixNixDeps
            # inherit mixNixDeps;

	    # Add inputs to the build if you need to
            buildInputs = [ pkgs.elixir ];
          };
      });

    devShells = forAllSystems (system: let
      pkgs = nixpkgsFor system;
    in {
      default = pkgs.callPackage ./shell.nix {};
    });
  };
}

