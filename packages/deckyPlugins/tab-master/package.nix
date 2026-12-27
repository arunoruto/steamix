{
  lib,
  buildDeckyPlugin,
}:

buildDeckyPlugin {
  pname = "tab-master";
  version = "3.1.1";
  owner = "Tormak9970";
  repo = "TabMaster";
  # Attaches no usable archive to its GitHub releases.
  storeHash = "cbbea485a2cf74f96980146fdb5d1266de9fe773316bdb0328be043120748dfd";

  # Also set by buildDeckyPlugin; repeated here because the repo requires
  # every package.nix to opt in visibly (scripts/check-new-packages.sh).
  __structuredAttrs = true;
  strictDeps = true;

  meta = {
    description = "Decky plugin to add, hide and filter the library's tabs";
    license = lib.licenses.gpl3Only;
  };
}
