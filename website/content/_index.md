---
title: Steamix
headline: Your PC, as a Steam console you still own.
lead: >-
  Steamix is a NixOS module that boots a PC straight into Steam's Gaming Mode,
  switches to your desktop and back, and keeps every change in a configuration
  you can roll back.

features:
  title: What you get
  intro: >-
    Each switch is the option's default, read from the module itself. The
    [options tour](/docs/options.md) explains when to change them.
  groups:
    - title: From the start
      items:
        - title: Gaming Mode at boot
          text: >-
            The gamescope session is modelled on Valve's: two Xwayland servers,
            the WSI layer, and the flags that make Steam show its display
            settings.
          option: steamix.autoStart
        - title: HDR
          text: Harmless on SDR screens. Turn it on per game in Steam's display settings.
          option: steamix.hdr.enable
        - title: Variable refresh rate
          text: Ignored by displays without FreeSync.
          option: steamix.vrr.enable
        - title: Performance overlay
          text: >-
            Steam's own overlay levels, scaled to the connected display so they
            can be read from the sofa.
          option: steamix.mangoapp.enable
        - title: SteamOS' system tuning
          text: Compressed swap in memory, an early out-of-memory killer and two network settings.
          option: steamix.tweaks.enable
        - title: Binary cache
          text: >-
            Downloads what nixpkgs does not build, when your nixpkgs is a
            revision the [cache](/docs/binary-cache.md) covers.
          option: steamix.binaryCache.enable
    - title: One option away
      items:
        - title: Decky Loader
          text: Plugins declared in Nix or installed from the in-game store, side by side.
          option: steamix.decky-loader.enable
        - title: System updates from Gaming Mode
          text: >-
            Steam's update page builds the system your flake describes and
            makes it the next one to boot.
          option: steamix.updater.enable
        - title: Heroic Games Launcher
          text: For Epic, GOG and Amazon libraries.
          option: steamix.heroic.enable
        - title: Other launchers in Steam's library
          text: >-
            BoilR adds the games Heroic, Lutris, itch.io and others installed,
            on every login.
          option: steamix.library.boilr.enable
        - title: Lossless Scaling
          text: >-
            Frame generation through lsfg-vk, using your own copy of Lossless
            Scaling, with a profile per game.
          option: steamix.losslessScaling.enable
        - title: FSR 4
          text: >-
            A GE-Proton variant that upgrades games shipping FSR 3.1, on AMD
            RDNA 3 and 4.
          option: steamix.proton.fsr4.enable
        - title: RetroArch
          text: With a set of cores, in Desktop Mode or as a kiosk of its own.
          option: steamix.emulation.enable
        - title: SteamOS' login path
          text: >-
            SDDM starts Gaming Mode and Steam switches sessions through SteamOS
            Manager, as on SteamOS. `"greetd"` does it without either.
          option: steamix.loginManager
          value: '"sddm"'

compare:
  title: Which one to use
  items:
    - name: SteamOS
      when: For the few devices Valve makes it for.
      text: >-
        It is Valve's system rather than yours: install Tailscale, and it is
        gone after the next update.
    - name: Jovian-NixOS
      when: For an actual Steam Deck running NixOS.
      text: >-
        [Jovian](https://github.com/Jovian-Experiments/Jovian-NixOS) ships
        Valve's full stack, including its own gamescope session, power button
        daemon and Deck hardware support.
    - name: nixpkgs' own session
      when: For Steam in gamescope as one more entry in your login screen.
      text: >-
        `programs.steam.gamescopeSession` starts `gamescope --steam` and little
        else. The second Xwayland server, the WSI layer and the flags behind
        Steam's HDR, VRR and overlay menus are left to you.
    - name: Steamix
      self: true
      when: For an ordinary PC in the living room.
      text: >-
        Upstream gamescope and Steam from nixpkgs, with the parts a PC needs
        around them: the full session, a session switcher, and a login loop on
        SDDM or greetd.

limits:
  title: Know before you install
  items:
    - >-
      **It logs in without a password.** With `steamix.autoStart`, the default,
      the machine behaves like a console, so do not use it on a shared
      workstation.
    - >-
      **Gamescope needs a GPU with working Vulkan.** AMD is the best-tested
      family.
    - "**The desktop must be a Wayland session.** GNOME and Plasma both are."
    - >-
      **A bad update is not undone for you.** Every update keeps the previous
      system in the boot menu, but you have to pick it there; doing that
      automatically is on the [roadmap](/docs/roadmap.md).
    - >-
      **Nothing slows down a session that keeps crashing.** If a broken driver
      leaves a black screen, switch to another virtual terminal and
      [roll back](/docs/hardware-and-tuning.md#good-to-know).
    - >-
      **Handheld support is untested on hardware.** The Retroid Pocket 6 image
      builds and boots in an emulator; see [Handhelds](/docs/handhelds.md).
---

{{< quickstart >}}
