{
  lib,
  buildDeckyPlugin,
}:

buildDeckyPlugin {
  pname = "playtime";
  version = "3.3.2";
  owner = "ma3a";
  repo = "SDH-PlayTime";
  # Attaches no usable archive to its GitHub releases.
  storeHash = "724def939c103b37bf66955fe77926e8c2d4810bdeeb6f983d8c8b56296cc749";

  # Also set by buildDeckyPlugin; repeated here because the repo requires
  # every package.nix to opt in visibly (scripts/check-new-packages.sh).
  __structuredAttrs = true;
  strictDeps = true;

  meta = {
    description = "Decky plugin that tracks time played, non-Steam games included";
    license = lib.licenses.bsd3;
  };
}
