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

      fontDirs = lib.filterAttrs (
        name: type: type == "directory" && !(lib.hasPrefix "." name) && !(lib.hasPrefix "_" name)
      ) (builtins.readDir self);

      tomlsIn =
        dir:
        lib.mapAttrsToList (f: _: "${self}/${dir}/${f}") (
          lib.filterAttrs (
            f: t: t == "regular" && lib.hasSuffix ".toml" f
          ) (builtins.readDir (self + "/${dir}"))
        );

      parsePlans =
        toml:
        map (m: builtins.head m) (
          builtins.filter builtins.isList (
            builtins.split "\\[buildPlans\\.([A-Za-z0-9_-]+)]" (builtins.readFile toml)
          )
        );

      planEntries = lib.concatLists (
        lib.mapAttrsToList (
          dir: _:
          lib.concatMap (toml: map (plan: { inherit dir plan; }) (parsePlans toml)) (tomlsIn dir)
        ) fontDirs
      );

      toKebab =
        s:
        let
          chars = lib.stringToCharacters s;
          convert =
            i: c:
            let
              lower = lib.toLower c;
            in
            if i > 0 && c != lower then "-${lower}" else lower;
          join = lib.concatStrings (lib.imap0 convert chars);
          collapse =
            x:
            let
              next = builtins.replaceStrings [ "--" ] [ "-" ] x;
            in
            if next == x then x else collapse next;
        in
        collapse join;

      mkFonts =
        pkgs:
        let
          buildPlanFiles = lib.mapAttrs (
            dir: _:
            let
              tomls = tomlsIn dir;
            in
            pkgs.runCommand "private-build-plans-${toKebab dir}.toml" { } ''
              cat ${lib.escapeShellArgs tomls} > "$out"
            ''
          ) fontDirs;

          mkFont =
            { dir, plan }:
            (pkgs.iosevka.override {
              set = plan;
              privateBuildPlan = "${buildPlanFiles.${dir}}";
            }).overrideAttrs
              (old: {
                pname = plan;
                meta = old.meta // {
                  description = "Custom Iosevka font build: ${plan}";
                };
              });
        in
        lib.listToAttrs (
          map (entry: {
            name = toKebab entry.plan;
            value = mkFont entry;
          }) planEntries
        );

      forAllSystems = f: lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
    in
    {
      packages = forAllSystems (pkgs: mkFonts pkgs);
      overlays.default = final: _prev: mkFonts final;
      formatter = forAllSystems (pkgs: pkgs.nixfmt);
    };
}
