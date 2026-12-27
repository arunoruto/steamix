# Which GPU Gaming Mode runs on, for machines with more than one.
#
# Nothing in gamescope or MangoHud prefers the discrete card. They take what
# they find first, and that order can change from one boot to the next
# (docs/hardware-and-tuning.md, "Machines with two GPUs"). A NixOS Facter
# report lists every card in the machine, which is enough to choose for them.
{
  config,
  lib,
  ...
}:
let
  hardware = config.hardware.facter.report.hardware or { };

  # "0000:03:00.0" -> "0000:03:00", the slot a card shares with its functions.
  slotOf = device: lib.head (lib.splitString "." (toString (device.sysfs_bus_id or "")));

  # AMD's and NVIDIA's cards, and Intel's. Leaves out the display chips of
  # server boards and virtual machines, which cannot run a game.
  gpuVendors = [
    "1002"
    "10de"
    "8086"
  ];
  cards = lib.filter (card: lib.elem (card.vendor.hex or "") gpuVendors) (
    hardware.graphics_card or [ ]
  );

  # AMD's processors with graphics put their security processor (PCI class
  # 0x10, encryption controller) in the same slot. A graphics card has none.
  securityProcessorSlots = map slotOf (
    lib.filter (device: (device.base_class.hex or "") == "0010") (hardware.pci or [ ])
  );

  # Intel's integrated graphics are always at 00:02.0.
  isIntegrated = card: slotOf card == "0000:00:02" || lib.elem (slotOf card) securityProcessorSlots;

  discrete = lib.filter (card: !isIntegrated card) cards;

  # Only where there is a choice to make, and only when it has one answer.
  chosen = if lib.length cards > 1 && lib.length discrete == 1 then lib.head discrete else null;
in
{
  options.steamix.gpu = {
    id = lib.mkOption {
      type = lib.types.nullOr (lib.types.strMatching "[0-9a-f]{4}:[0-9a-f]{4}");
      default = if chosen == null then null else "${chosen.vendor.hex}:${chosen.device.hex}";
      defaultText = lib.literalMD "the discrete card, if the Facter report shows exactly one next to integrated graphics";
      example = "1002:7590";
      description = ''
        PCI vendor and device ID of the GPU gamescope should use, passed as
        `--prefer-vk-device`. `null` leaves the choice to gamescope.

        The default needs a NixOS Facter report
        ({option}`hardware.facter.reportPath`). A `--prefer-vk-device` in
        {option}`steamix.gamescope.args` takes precedence.
      '';
    };

    address = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = if chosen == null then null else chosen.sysfs_bus_id;
      defaultText = lib.literalMD "the same card's address";
      example = "0000:03:00.0";
      description = ''
        PCI address of the same GPU, which {option}`steamix.mangoapp.pciDev`
        defaults to.
      '';
    };
  };

  config.steamix.mangoapp.pciDev = lib.mkDefault config.steamix.gpu.address;
}
