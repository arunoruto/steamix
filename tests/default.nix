# Steamix VM tests, run with the NixOS test driver:
#
#   nix build -L .#checks.x86_64-linux.greetd
#
# Against the NixOS release instead of the locked nixos-unstable (what CI's
# stable channel does):
#
#   nix build -L --no-write-lock-file \
#     --override-input nixpkgs github:nixos/nixpkgs/nixos-26.05 \
#     .#checks.x86_64-linux.greetd
#
# Add `.driverInteractive` and run `result/bin/nixos-test-driver` to poke at
# a test VM by hand.
#
# Takes a plain nixpkgs; Steam is replaced by a stub (./lib.nix), so nothing
# here needs allowUnfree.
{ pkgs }:
let
  testLib = import ./lib.nix { inherit pkgs lib; };
  inherit (pkgs) lib;

  runTest = file: pkgs.testers.runNixOSTest (import file { inherit testLib; });
in
{
  greetd = runTest ./greetd.nix;
  sddm = runTest ./sddm.nix;
  steamos-manager = runTest ./steamos-manager.nix;
  decky-loader = runTest ./decky-loader.nix;
  library = runTest ./library.nix;
  updater = runTest ./updater.nix;
  emulation = runTest ./emulation.nix;

  # Evaluation only: options too simple to need a VM.
  options = import ./options.nix { inherit pkgs testLib; };

  # Handheld support (hardware/), on x86_64 too: the ROCKNIX ABL boot image
  # writer, and the handheld kernel's config, cross-compiled (generating
  # the config applies Armada's whole patch series, so this also catches a
  # patch that stops applying).
  rocknix-abl = import ./rocknix-abl.nix { inherit pkgs; };
  linux-armada-config =
    (import ../packages { pkgs = pkgs.pkgsCross.aarch64-multiplatform; })
    .linux_armada.tests.armada-config;

  # The Decky LSFG-VK plugin's backend on NixOS. The plugin carries lsfg-vk's
  # non-free build, so it is built from a nixpkgs that allows that one.
  decky-lsfg-vk = import ./decky-lsfg-vk.nix {
    inherit pkgs;
    plugin =
      (import ../packages {
        pkgs = import pkgs.path {
          inherit (pkgs.stdenv.hostPlatform) system;
          config.allowUnfreePredicate = p: lib.getName p == "decky-lsfg-vk";
        };
      }).deckyPlugins.decky-lsfg-vk;
  };
}
