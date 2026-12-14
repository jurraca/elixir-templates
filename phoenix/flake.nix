{
  description = "A flake template for Phoenix projects.";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

  outputs = {
    self,
    nixpkgs,
  }: let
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
    packages = forAllSystems (system: let
      pkgs = nixpkgsFor system;
      # FIXME: import the Mix deps into Nix by running `mix2nix > deps.nix` from a dev shell
      # mixNixDeps = import ./deps.nix {
      #  lib = pkgs.lib;
      #  beamPackages = pkgs.beamPackages;
      #};
    in {
      default = pkgs.beamPackages.mixRelease {
        pname = "my-phx-app";
        # Elixir app source path
        src = ./.;
        version = "0.1.0";
        # FIXME: mixNixDeps was specified in the FIXME above. Uncomment the next line.
        # inherit mixNixDeps;

        # add esbuild and tailwindcss
        buildInputs = [pkgs.elixir pkgs.esbuild pkgs.tailwindcss];

        # Explicitly declare tailwind and esbuild binary paths (don't let Mix fetch them)
        preConfigure = ''
          substituteInPlace config/config.exs \
            --replace "config :tailwind," "config :tailwind, path: \"${pkgs.tailwindcss}/bin/tailwindcss\","\
            --replace "config :esbuild," "config :esbuild, path: \"${pkgs.esbuild}/bin/esbuild\", "
        '';

        # Deploy assets before creating release
        preInstall = ''
          # https://github.com/phoenixframework/phoenix/issues/2690
           mix do deps.loadpaths --no-deps-check, assets.deploy
        '';
      };
    });
    devShells = forAllSystems (system: let
      pkgs = nixpkgsFor system;
    in {
      default = self.devShells.${system}.dev;
      dev = pkgs.callPackage ./shell.nix {
        dbName = "db_dev";
        mixEnv = "dev";
      };
      test = pkgs.callPackage ./shell.nix {
        dbName = "db_test";
        mixEnv = "test";
      };
      prod = pkgs.callPackage ./shell.nix {
        dbName = "db_prod";
        mixEnv = "prod";
      };
    });
  };
}
