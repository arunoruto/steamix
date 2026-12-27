{
  lib,
  buildDeckyPlugin,
}:

buildDeckyPlugin {
  pname = "free-loader";
  version = "1.6.0";
  owner = "jwhitlow45";
  # Attaches no usable archive to its GitHub releases.
  storeHash = "05208aee6f6ba824391d8ddc81b1168b2599a9711e7528cdaa789f6cc710b42a";

  # Also set by buildDeckyPlugin; repeated here because the repo requires
  # every package.nix to opt in visibly (scripts/check-new-packages.sh).
  __structuredAttrs = true;
  strictDeps = true;

  meta = {
    description = "Decky plugin that announces games being given away";
    license = lib.licenses.bsd3;
  };
}
