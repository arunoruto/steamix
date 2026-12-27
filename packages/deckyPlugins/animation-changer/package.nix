{
  lib,
  buildDeckyPlugin,
}:

buildDeckyPlugin {
  pname = "animation-changer";
  version = "1.3.2";
  owner = "TheLogicMaster";
  repo = "SDH-AnimationChanger";
  # Attaches no usable archive to its GitHub releases.
  storeHash = "f2c62b90ca60d8a80b6d0f75d8027552b1509c7a05842c6f4a24a9072846d133";

  # Also set by buildDeckyPlugin; repeated here because the repo requires
  # every package.nix to opt in visibly (scripts/check-new-packages.sh).
  __structuredAttrs = true;
  strictDeps = true;

  meta = {
    description = "Decky plugin to manage boot and suspend animations";
    license = lib.licenses.bsd3;
  };
}
