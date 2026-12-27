set shell := ["bash", "-euo", "pipefail", "-c"]

# Show available recipes
default:
    @just --list

# Format all Nix files
fmt:
    nix fmt

# Evaluate every output (what CI does)
check:
    nix flake check --no-build --all-systems

# Run a check, e.g. `just test updater`; most are VM tests, which need KVM
test name:
    nix build -L .#checks.x86_64-linux.{{ name }}

# Update a package to its newest version, e.g. `just bump packages/deckyPlugins/steamgriddb`
bump pkg *flags:
    #!/usr/bin/env bash
    set -euo pipefail
    # decky-lsfg-vk is unfree.
    export NIXPKGS_ALLOW_UNFREE=1
    dir={{ quote(pkg) }}
    dir=${dir%/package.nix}
    dir=${dir%/}
    attr=${dir#packages/}
    attr=${attr//\//.}

    # A package that brings its own script, writing next to itself.
    if [ -x "$dir/update.py" ]; then
      exec "$dir/update.py"
    fi

    # nix-update-script is a command line for nix-update, any other script is
    # a program to run.
    script=$(nix eval --impure --json ".#$attr.updateScript")
    if jq -e 'type == "array"' <<< "$script" > /dev/null; then
      mapfile -t args < <(jq -r '.[1:][]' <<< "$script")
      nix run nixpkgs#nix-update -- --flake "$attr" "${args[@]}" \
        --override-filename "$dir/package.nix" {{ flags }}
    else
      nix run --impure ".#$attr.updateScript" -- "$dir/package.nix"
    fi

# Preview the website on every interface, port 1313
docs *flags:
    nix run .#docs.serve -- {{ flags }}
