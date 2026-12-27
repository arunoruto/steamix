<a id="readme-top"></a>

<div align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/assets/logo-dark.svg">
    <img src="docs/assets/logo.svg" alt="Steamix logo" width="160" height="160">
  </picture>

  <h1>Steamix</h1>

  <p>
    <strong>Your PC, as a Steam console you still own.</strong><br>
    Boot NixOS straight into Steam's Gaming Mode, switch to a desktop and back,
    and keep every change you make, with rollbacks when one goes wrong.
  </p>

  <p>
    <a href="https://github.com/arunoruto/steamix/actions/workflows/ci.yaml"><img src="https://github.com/arunoruto/steamix/actions/workflows/ci.yaml/badge.svg?branch=main" alt="CI"></a>
    <a href="https://steamix.cachix.org"><img src="https://img.shields.io/badge/cachix-steamix-5277c3?logo=nixos&logoColor=white" alt="Cachix: steamix"></a>
    <img src="https://img.shields.io/badge/NixOS-26.05%20%7C%20unstable-7ebae4?logo=nixos&logoColor=white" alt="NixOS 26.05 and unstable">
    <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-7c5cff" alt="MIT license"></a>
  </p>

  <p>
    <a href="https://arunoruto.github.io/steamix/docs/"><strong>Explore the docs »</strong></a>
    <br><br>
    <a href="https://arunoruto.github.io/steamix/docs/how-it-works/">How it works</a>
    ·
    <a href="https://arunoruto.github.io/steamix/docs/options/">Options</a>
    ·
    <a href="https://arunoruto.github.io/steamix/docs/roadmap/">Roadmap</a>
    ·
    <a href="https://github.com/arunoruto/steamix/issues">Report a bug</a>
  </p>
</div>

<details>
  <summary>Table of contents</summary>
  <ol>
    <li><a href="#about">About</a>
      <ul>
        <li><a href="#features">Features</a></li>
        <li><a href="#built-with">Built with</a></li>
      </ul>
    </li>
    <li><a href="#getting-started">Getting started</a>
      <ul>
        <li><a href="#prerequisites">Prerequisites</a></li>
        <li><a href="#installation">Installation</a></li>
      </ul>
    </li>
    <li><a href="#usage">Usage</a></li>
    <li><a href="#roadmap">Roadmap</a></li>
    <li><a href="#contributing">Contributing</a></li>
    <li><a href="#license">License</a></li>
    <li><a href="#acknowledgments">Acknowledgments</a></li>
  </ol>
</details>

## About

SteamOS makes a great console, but the console is Valve's, not yours: install
Tailscale and it is gone after the next update, and outside a handful of
devices it is not really an option. Steamix gives a NixOS machine the same
experience, with the machine still yours. It boots into Steam's **Gaming
Mode** (the gamescope-driven Deck UI), "Switch to Desktop" in Steam's power
menu drops into a regular desktop session, and an icon there brings you back.

Everything is configuration, so a change survives every update, and an update
that breaks something is one boot-menu entry away from being undone.

### Features

- **Gaming Mode modelled on Valve's session**: two Xwayland servers, the
  gamescope WSI layer, and the capability flags that make HDR, VRR, tearing
  and the performance overlay appear in Steam's menus.
- **Switch to Desktop and back**, through either a self-contained greetd loop
  or SDDM with SteamOS Manager, the way SteamOS itself does it. Rebooting or a
  crash always lands in Gaming Mode.
- **Living-room defaults**: HDR and VRR on, a performance overlay sized for
  the connected display, SteamOS' memory and network tuning.
- **Decky Loader with one option**, plugins declared in Nix or installed from
  the in-game store, side by side.
- **Heroic Games Launcher with one option**, for Epic, GOG and Amazon games.
- **Games from other launchers in Steam's library**: BoilR adds what Heroic,
  Lutris, itch.io and others installed, with artwork, on every login.
- **Lossless Scaling frame generation** for Steam's games through lsfg-vk,
  with per-game profiles declared in Nix, or managed from the Quick Access
  menu through the Decky LSFG-VK plugin.
- **AMD FSR 4** in games that ship FSR 3.1, through a "GE-Proton (FSR 4)"
  compatibility tool.
- **SteamOS Manager** for the controls Steam reaches through it, including
  TDP, GPU and performance profiles on the handhelds it recognises.
- **A binary cache** for everything nixpkgs does not build, so installs
  download instead of compiling.
- **VM-tested** end to end on NixOS 26.05 and unstable, on every change.

<p align="right">(<a href="#readme-top">back to top</a>)</p>

### Built with

- [NixOS](https://nixos.org)
- [Steam](https://store.steampowered.com) and
  [gamescope](https://github.com/ValveSoftware/gamescope)
- [SteamOS Manager](https://gitlab.steamos.cloud/holo/steamos-manager)
- [Decky Loader](https://github.com/SteamDeckHomebrew/decky-loader)

<p align="right">(<a href="#readme-top">back to top</a>)</p>

## Getting started

### Prerequisites

- A NixOS system with flakes enabled.
- A GPU with working Vulkan; gamescope needs it. AMD is the best-tested
  family, as it is what SteamOS runs on.
- A **Wayland** desktop session to switch to, such as GNOME or Plasma.
- Steam is unfree, so `nixpkgs.config.allowUnfree` (or an equivalent
  predicate) must allow it.

> [!IMPORTANT]
> With `steamix.autoStart`, the default, the machine logs `steamix.user` in
> **without a password**, console-style. Treat it like a game console, not a
> shared workstation.

### Installation

1. Add Steamix to your flake's inputs:

   ```nix
   inputs.steamix = {
     url = "github:arunoruto/steamix";
     inputs.nixpkgs.follows = "nixpkgs";
   };
   ```

2. Import the module and its overlay, which provides SteamOS Manager and
   Decky Loader:

   ```nix
   imports = [ inputs.steamix.nixosModules.default ];
   nixpkgs.overlays = [ inputs.steamix.overlays.default ];
   ```

3. Turn it on:

   ```nix
   steamix = {
     enable = true;
     user = "alice";
     desktopSession = "plasma"; # any installed Wayland session
   };

   # The desktop itself comes from your own configuration.
   services.desktopManager.plasma6.enable = true;
   ```

4. Switch to the new configuration and reboot into Gaming Mode.

<p align="right">(<a href="#readme-top">back to top</a>)</p>

## Usage

Decky Loader with declarative plugins:

```nix
steamix.decky-loader = {
  enable = true;
  plugins = with pkgs.deckyPlugins; [
    hltb-for-deck
    protondb-decky
  ];
};
```

Heroic Games Launcher, with its games in Steam's library so Gaming Mode can
start them:

```nix
steamix.heroic.enable = true;
steamix.library.boilr.enable = true;
```

Lossless Scaling frame generation, with a profile per game:

```nix
steamix.losslessScaling = {
  enable = true;
  profiles.elden-ring = {
    activeIn = [ "1245620" ];
    multiplier = 2;
  };
};
```

GE-Proton, plus a variant that upgrades FSR 3.1 games to FSR 4 on AMD cards:

```nix
steamix.proton = {
  ge.enable = true;
  fsr4.enable = true;
};
```

The SteamOS-shaped login path, where Steam switches sessions through SteamOS
Manager:

```nix
steamix.loginManager = "sddm";
```

Anything gamescope takes, one list element per argument:

```nix
steamix.gamescope.args = [ "--prefer-vk-device" "1002:7590" ];
```

HDR, VRR and the performance overlay need no configuration. For everything
else, see the [options tour](https://arunoruto.github.io/steamix/docs/options/),
the generated [option reference](https://arunoruto.github.io/steamix/docs/reference/options/),
and [hardware setup & tuning](https://arunoruto.github.io/steamix/docs/hardware-and-tuning/).

<p align="right">(<a href="#readme-top">back to top</a>)</p>

## Roadmap

- [x] Gaming Mode with Switch to Desktop, on greetd and on SDDM
- [x] Decky Loader with declarative plugins
- [x] VM tests in CI, on NixOS 26.05 and unstable
- [x] Binary cache
- [x] OS updates from Gaming Mode's update button
- [ ] Automatic rollback when an update does not boot
- [x] GPU selection from the nixos-facter hardware report
- [ ] Mods as Steam compatibility tools, starting with ModEngine3
- [x] Heroic Games Launcher as an option
- [x] Games from other launchers in the Steam library, with BoilR
- [x] Lossless Scaling frame generation, with lsfg-vk
- [x] GE-Proton, and FSR 4 through it
- [ ] Emulators and ROMs in the Steam library
- [ ] Handheld support with Handheld Daemon
- [ ] A settings GUI for people who would rather not edit Nix
- [ ] ARM devices

The [full roadmap](https://arunoruto.github.io/steamix/docs/roadmap/)
explains each item and the order they come in.

<p align="right">(<a href="#readme-top">back to top</a>)</p>

## Contributing

Issues and pull requests are welcome. Before sending a change, run the VM
tests:

```sh
nix build -L .#checks.x86_64-linux.greetd
```

With [just](https://just.systems) installed, `just` lists shortcuts for these,
and `just bump packages/deckyPlugins/steamgriddb` updates a package to its
newest version.

The VM tests are `greetd`, `sddm`, `steamos-manager`, `decky-loader`, `updater` and
`library`; `options` checks simple options by evaluation alone and
`decky-lsfg-vk` drives a plugin's backend directly; the
[testing guide](https://arunoruto.github.io/steamix/docs/testing/) covers what
each checks, how to run them against the NixOS release, and how to poke at a
test machine interactively. Format with `nix fmt`.

To preview the website with live reload, run `nix run .#docs.serve` in a
checkout. A new page in `docs/` shows up by itself; its title, place in the
sidebar and description go in `website/hugo.toml`. `nix build .#docs` also
checks every internal link.

| Path | What |
|------|------|
| `modules/nixos/` | The NixOS module, exported as `nixosModules.default` |
| `packages/` | SteamOS Manager, Decky Loader and the `deckyPlugins` scope, exported as `overlays.default` |
| `tests/` | NixOS VM tests, exported as `checks.x86_64-linux.*` |
| `docs/` | The documentation, readable here and on the website |
| `website/` | The website around it: Hugo with the Hextra theme, built as `packages.*.docs` and published to GitHub Pages |

<p align="right">(<a href="#readme-top">back to top</a>)</p>

## License

Distributed under the MIT License. See [LICENSE](LICENSE).

The logo's snowflake is derived from the
[NixOS logo](https://github.com/NixOS/nixos-artwork/tree/master/logo) by
Simon Frankau and Tim Cuthbertson, licensed
[CC-BY 4.0](https://creativecommons.org/licenses/by/4.0/).

<p align="right">(<a href="#readme-top">back to top</a>)</p>

## Acknowledgments

- [Jovian-NixOS](https://github.com/Jovian-Experiments/Jovian-NixOS), the
  original Steam Deck experience on NixOS, and the prior art for much of this
- [Valve](https://www.valvesoftware.com), for Steam, gamescope, SteamOS
  Manager and the Steam Deck that started it all
- [Decky Loader](https://github.com/SteamDeckHomebrew/decky-loader) and its
  plugin authors
- [Armada OS](https://github.com/armada-os/armada), for showing the way to
  Gaming Mode on ARM
- [nixos-facter](https://github.com/nix-community/nixos-facter) and
  [nixos-hardware](https://github.com/NixOS/nixos-hardware)
- [Hextra](https://github.com/imfing/hextra), the website's theme
- [Best-README-Template](https://github.com/othneildrew/Best-README-Template),
  for this README's shape

<p align="right">(<a href="#readme-top">back to top</a>)</p>
