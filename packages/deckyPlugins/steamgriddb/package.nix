{
  lib,
  buildDeckyPlugin,
}:

buildDeckyPlugin {
  pname = "steamgriddb";
  version = "1.9.0";
  owner = "SteamGridDB";
  repo = "decky-steamgriddb";
  # Attaches no usable archive to its GitHub releases.
  storeHash = "47f97308170fd28a0709875823b5c6ceade1ee6bbc4afb7b5d8cd2e9ed0c3dc1";

  # Also set by buildDeckyPlugin; repeated here because the repo requires
  # every package.nix to opt in visibly (scripts/check-new-packages.sh).
  __structuredAttrs = true;
  strictDeps = true;

  meta = {
    description = "Decky plugin to change a game's artwork from SteamGridDB or local files";
    license = lib.licenses.gpl3Only;
  };
}
