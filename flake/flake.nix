{
  description = "<description for the project>";

  inputs = {
    flake-parts.url = "github:hercules-ci/flake-parts";
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs =
    inputs@{ flake-parts, ... }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
        "x86_64-darwin"
      ];

      perSystem =
        { system, pkgs, ... }:
        let
          getPackages =
            pkgs: with pkgs; [
              deadnix
              gitleaks
              nvd
              pre-commit
              statix
              treefmt
            ];
        in
        {
          _module.args.pkgs = import inputs.nixpkgs { inherit system; };

          devShells.default = pkgs.mkShell {
            name = "devshell";
            buildInputs = getPackages pkgs;

            DEV_SHELL = "<devshell tag>";

            shellHook = "";
          };

          devShells.fhs =
            (pkgs.buildFHSEnv {
              name = "FHS";
              targetPkgs = pkgs: (getPackages pkgs);
            }).env;

          apps.setup = {
            type = "app";
            program = pkgs.writeShellScriptBin "setup" ''
              nix run github:arekisannda/templates#init-just -- nix
              nix run github:arekisannda/templates#init-pre-commit -- nix
            '';
          };
        };

      imports = [ ];
    };
}
