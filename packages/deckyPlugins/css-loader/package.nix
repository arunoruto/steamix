{
  lib,
  buildDeckyPlugin,
}:

buildDeckyPlugin {
  pname = "css-loader";
  version = "2.1.3";
  owner = "DeckThemes";
  repo = "SDH-CssLoader";
  # Attaches no usable archive to its GitHub releases.
  storeHash = "99beaf1374af82408e6d056e0b0147e5fca544e1035fa7ab88419231697bc231";

  # Also set by buildDeckyPlugin; repeated here because the repo requires
  # every package.nix to opt in visibly (scripts/check-new-packages.sh).
  __structuredAttrs = true;
  strictDeps = true;

  meta = {
    description = "Decky plugin that loads CSS themes into the Steam UI";
    license = lib.licenses.gpl3Only;
  };
}
