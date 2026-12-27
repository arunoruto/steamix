# Builder for Decky Loader plugins.
#
# A plugin is plain content: a directory holding `plugin.json`, a built `dist/`
# and, if it has a backend, `main.py`. Decky keeps settings and data in sibling
# `settings/` and `data/` directories rather than inside the plugin itself, so
# nothing writes into these outputs at runtime and they are safe to keep in the
# store and symlink into place.
#
# Plugins publish a prebuilt archive per release, so there is nothing to
# compile here. It comes from the plugin's GitHub release (`hash`) or, for the
# many that attach nothing there, from Decky's own store (`storeHash`).
#
# Everything else is passed on to mkDerivation, as a set or as a function of
# `finalAttrs`.
{
  lib,
  stdenvNoCC,
  fetchurl,
  fetchzip,
  unzip,
  writeShellApplication,
  curl,
  gnused,
  jq,
}:

lib.extendMkDerivation {
  constructDrv = stdenvNoCC.mkDerivation;

  excludeDrvArgNames = [
    "owner"
    "repo"
    "asset"
    "hash"
    "storeHash"
  ];

  extendDrvArgs =
    finalAttrs:
    {
      pname,
      owner,
      # Release assets are named after the repository, which is also the
      # directory name Decky loads the plugin under and keys its settings by.
      repo ? pname,
      # The release asset to fetch, for plugins that do not name it after the
      # repository. fetchzip handles both tarballs and zips.
      asset ? "${repo}.tar.gz",
      hash ? null,
      # The `hash` of this version at https://plugins.deckbrew.xyz/plugins, in
      # place of `hash`. The store files each upload under its SHA-256, so this
      # is both the address and the check.
      storeHash ? null,
      nativeBuildInputs ? [ ],
      env ? { },
      passthru ? { },
      meta ? { },
      ...
    }:

    assert lib.assertMsg (
      (hash == null) != (storeHash == null)
    ) "buildDeckyPlugin: ${pname} needs either hash or storeHash";

    {
      src =
        if storeHash != null then
          fetchurl {
            name = "${finalAttrs.pname}-${finalAttrs.version}.zip";
            url = "https://cdn.tzatzikiweeb.moe/file/steam-deck-homebrew/versions/${storeHash}.zip";
            sha256 = storeHash;
          }
        else
          fetchzip {
            url = "https://github.com/${owner}/${repo}/releases/download/v${finalAttrs.version}/${asset}";
            inherit hash;
          };

      __structuredAttrs = true;
      strictDeps = true;

      nativeBuildInputs = nativeBuildInputs ++ lib.optional (storeHash != null) unzip;

      # Some store archives list a file twice, which unzip stops to ask about.
      env = {
        UNZIP = "-o";
      }
      // env;

      dontConfigure = true;
      dontBuild = true;

      installPhase = ''
        runHook preInstall

        mkdir -p "$out"
        cp -r . "$out/${finalAttrs.passthru.deckyPluginName}"

        # Note there is deliberately no `main.py` stub for frontend-only
        # plugins. Decky decides whether a plugin has a backend with
        # `passive = not path.isfile(main.py)`, so an empty file makes it try
        # `module.Plugin()` and fail with "module '_' has no attribute
        # 'Plugin'". A plugin without a backend must simply not have the file.

        runHook postInstall
      '';

      passthru = {
        # The directory Decky must see, for the module to symlink into place.
        deckyPluginName = repo;
      }
      // lib.optionalAttrs (storeHash != null) {
        # nix-update cannot ask Decky's store. In a checkout:
        #   nix run .#deckyPlugins.<name>.updateScript
        updateScript = writeShellApplication {
          name = "update-${pname}";
          runtimeInputs = [
            curl
            gnused
            jq
          ];
          text = ''
            file=''${1:-packages/deckyPlugins/${pname}/package.nix}
            old=$(sed -n 's/^ *storeHash = "\(.*\)";$/\1/p' "$file")

            # The store's name for a plugin is not in the package, but the hash
            # of the packaged version finds it. The newest version is first.
            read -r version new < <(
              curl --fail --silent --show-error https://plugins.deckbrew.xyz/plugins \
                | jq -r --arg old "$old" '
                    .[] | select(any(.versions[]; .hash == $old))
                    | .versions[0] | "\(.name) \(.hash)"'
            ) || { echo "${pname}: $old is not in Decky's store" >&2; exit 1; }

            sed -i \
              -e "s/^\( *version = \)\".*\";$/\1\"$version\";/" \
              -e "s/^\( *storeHash = \)\".*\";$/\1\"$new\";/" "$file"
            echo "${pname}: $version"
          '';
        };
      }
      // passthru;

      meta = {
        homepage = "https://github.com/${owner}/${repo}";
        platforms = lib.platforms.linux;
      }
      // meta;
    };
}
