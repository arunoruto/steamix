# The website: the landing page and layouts in website/, the pages in docs/,
# and the option reference generated from the module, rendered with Hugo and
# the Hextra theme. Everything a browser loads is in the output; nothing comes
# from a CDN, at build time or later.
#
# `nix run .#docs.serve` in a checkout previews it with live reload.
{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
  fetchzip,
  runCommand,
  linkFarm,
  writeShellApplication,
  hugo,
  lychee,
  cacert,
  python3,
  atkinson-hyperlegible-next,
  jetbrains-mono,
  docs-reference,
}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "steamix-docs";
  version = "0.1.0";

  src = lib.fileset.toSource {
    root = ./..;
    fileset = lib.fileset.unions [
      ../docs
      ../website
    ];
  };

  __structuredAttrs = true;
  strictDeps = true;

  nativeBuildInputs = [ hugo ];

  env.HUGO_THEMESDIR = finalAttrs.passthru.themes;

  buildPhase = ''
    runHook preBuild
    hugo --source website --destination "$out" --panicOnWarning --minify \
      --cacheDir "$TMPDIR/hugo"
    runHook postBuild
  '';

  dontInstall = true;

  # Every link and #section inside the site resolves, with the site where
  # GitHub Pages puts it: under /steamix/.
  doCheck = true;
  nativeCheckInputs = [
    lychee
    cacert # lychee does not start without certificates, not even offline
  ];
  checkPhase = ''
    runHook preCheck
    mkdir root
    cp -r "$out" root/steamix
    lychee --offline --include-fragments --index-files index.html \
      --root-dir "$PWD/root" --no-progress root/steamix
    runHook postCheck
  '';

  passthru = {
    hextra = fetchFromGitHub {
      owner = "imfing";
      repo = "hextra";
      tag = "v0.13.0";
      hash = "sha256-7wS2xUnpSkWfc0aJ9YBc7VasXZDS0m/xX3F0+cbZzeA=";
    };

    # The version Hextra would otherwise fetch from a CDN while building
    # (layouts/_partials/scripts/search.html); bump the two together.
    flexsearch = fetchzip {
      url = "https://registry.npmjs.org/flexsearch/-/flexsearch-0.8.143.tgz";
      hash = "sha256-zpJ6Glzcga9AfYQ5fZg2Vn9vPb+NiznlV0QtI06hbKo=";
    };

    # A Hugo theme component with what is not written by hand: the option data,
    # the search library, the fonts, and the licences of what the site carries.
    generated =
      runCommand "steamix-docs-generated"
        {
          __structuredAttrs = true;
          strictDeps = true;
          nativeBuildInputs = [
            (python3.withPackages (ps: [
              ps.fonttools
              ps.brotli
            ]))
          ];
        }
        ''
          mkdir -p $out/{data,static/fonts,assets/js/vendor,assets/licenses}

          cp ${docs-reference}/options.json $out/data/
          cp ${finalAttrs.passthru.flexsearch}/dist/flexsearch.bundle.min.js $out/assets/js/vendor/

          # Latin, plus the arrows and box drawing the diagrams in docs/ use.
          subset() {
            pyftsubset "$1" --output-file="$out/static/fonts/$2" --flavor=woff2 \
              --layout-features='*' \
              --unicodes=U+0020-007E,U+00A0-017F,U+2010-2026,U+2190-2193,U+2500-257F,U+25B2,U+25BC
          }
          subset "${atkinson-hyperlegible-next}/share/fonts/truetype/AtkinsonHyperlegibleNext[wght].ttf" atkinson.woff2
          subset "${atkinson-hyperlegible-next}/share/fonts/truetype/AtkinsonHyperlegibleNext-Italic[wght].ttf" atkinson-italic.woff2
          subset "${jetbrains-mono}/share/fonts/truetype/JetBrainsMono[wght].ttf" jetbrains-mono.woff2

          cp ${finalAttrs.passthru.hextra}/LICENSE $out/assets/licenses/hextra.txt
          cp ${finalAttrs.passthru.flexsearch}/LICENSE $out/assets/licenses/flexsearch.txt
          cp ${atkinson-hyperlegible-next.src}/OFL.txt $out/assets/licenses/atkinson-hyperlegible-next.txt
          cp ${jetbrains-mono.src}/OFL.txt $out/assets/licenses/jetbrains-mono.txt
        '';

    themes = linkFarm "steamix-docs-themes" { inherit (finalAttrs.passthru) hextra generated; };

    # The preview server.
    serve = writeShellApplication {
      name = "steamix-docs-serve";
      runtimeInputs = [ hugo ];
      text = ''
        if [ ! -f website/hugo.toml ]; then
          echo "Run this from the root of a Steamix checkout." >&2
          exit 1
        fi
        export HUGO_THEMESDIR=${finalAttrs.passthru.themes}
        # On every interface, for looking at it from a phone or another machine.
        exec hugo server --source website --renderToMemory --bind 0.0.0.0 "$@"
      '';
    };
  };

  meta = {
    description = "Steamix website and documentation";
    homepage = "https://arunoruto.github.io/steamix/";
    license = lib.licenses.mit;
    platforms = lib.platforms.all;
  };
})
