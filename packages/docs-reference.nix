# The data behind the option reference: nixpkgs' option documentation JSON for
# `steamix.*`, taken from the declarations in modules/nixos, so the reference
# cannot drift from the module the way a hand-written page does. The website
# renders it (website/layouts/_shortcodes/option-reference.html).
#
# Steamix writes to far too much of NixOS (display managers, PAM, polkit,
# systemd, sysctl, ...) to evaluate against a shim declaring just those
# options, so the module system's unmatched-definition check is switched off
# instead. Only `options.steamix` is rendered, and the config side is never
# forced, so nothing outside the option declarations has to resolve.
{
  lib,
  pkgs,
  runCommand,
  nixosOptionsDoc,
}:
let
  repoRoot = toString ./.. + "/";
  repoUrl = "https://github.com/arunoruto/steamix/blob/main";

  evaluated = lib.evalModules {
    modules = [
      ../modules/nixos
      { _module.check = false; }
    ];
    specialArgs = { inherit pkgs; };
  };

  # Link each option back to the file that declares it.
  transformOptions =
    option:
    option
    // {
      declarations = map (
        declaration:
        let
          # Modules imported as a directory declare their options against the
          # directory; point at the file that actually holds them.
          path =
            if builtins.pathExists (declaration + "/default.nix") then
              "${toString declaration}/default.nix"
            else
              toString declaration;
          subPath = lib.removePrefix repoRoot path;
        in
        {
          name = subPath;
          url = "${repoUrl}/${subPath}";
        }
      ) option.declarations;
    };

  inherit
    (nixosOptionsDoc {
      options.steamix = evaluated.options.steamix;
      inherit transformOptions;
    })
    optionsJSON
    ;
in
runCommand "steamix-reference" { } ''
  install -Dm644 ${optionsJSON}/share/doc/nixos/options.json $out/options.json
''
