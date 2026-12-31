{
  description = "Custom Iosevka font builds";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      inherit (nixpkgs) lib;

      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "x86_64-darwin"
        "aarch64-darwin"
      ];

      mkFonts =
        pkgs:
        let
          mkFont =
            plan: toml:
            (pkgs.iosevka.override {
              set = plan;
              privateBuildPlan = builtins.readFile toml;
            }).overrideAttrs
              (old: {
                pname = plan;
                meta = old.meta // {
                  description = "Custom Iosevka font build: ${plan}";
                };
              });
        in
        {
          iosevka-star-mono = mkFont "IosevkaStarMono" ./IosevkaStarMono/IosevkaStarMono.toml;
        };

      forAllSystems = f: lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
    in
    {
      packages = forAllSystems mkFonts;
      overlays.default = final: _prev: mkFonts final;
      formatter = forAllSystems (pkgs: pkgs.nixfmt);
    };
}
