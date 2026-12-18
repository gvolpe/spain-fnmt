{
  description = "Spain's Configurador FNMT-RCM";

  inputs.nixpkgs.url = "https://channels.nixos.org/nixos-unstable/nixexprs.tar.zst";

  outputs = { nixpkgs, ... }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfreePredicate = pkg:
          builtins.elem (nixpkgs.lib.getName pkg) [
            "configuradorfnmt"
            "configuradorfnmt-unwrapped"
          ];
      };
      configuradorfnmt = pkgs.callPackage ./package.nix { };
    in
    {
      packages.${system} = {
        inherit configuradorfnmt;
        default = configuradorfnmt;
      };

      apps.${system}.default = {
        type = "app";
        program = "${configuradorfnmt}/bin/configuradorfnmt";
      };

      formatter.${system} = pkgs.nixfmt;
    };
}
