# OS updates from Gaming Mode, and the other helper programs the Steam client
# calls on SteamOS.
#
# Steam's update page runs `steamos-update` (./steamos-update.sh). That script
# has no rights of its own: it starts one of two root services, which build the
# system the configured flake describes (./update.sh). The flake is fixed by
# the configuration, so all Gaming Mode can do is ask for the update; it has no
# say in what gets installed.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.steamix.updater;

  # "github:alice/config#couch" -> the flake, and the system in it.
  parts = lib.splitString "#" cfg.flake;
  host = if lib.length parts > 1 then lib.elemAt parts 1 else config.networking.hostName;

  steamos-update = pkgs.writeShellApplication {
    name = "steamos-update";
    runtimeInputs = [
      pkgs.coreutils
      config.systemd.package
    ];
    runtimeEnv.UPDATER_ENABLED = if cfg.enable then "1" else "0";
    text = lib.readFile ./steamos-update.sh;
  };

  steamix-update = pkgs.writeShellApplication {
    name = "steamix-update";
    runtimeInputs = [
      config.nix.package
      pkgs.coreutils
      pkgs.gitMinimal
      pkgs.jq
    ];
    runtimeEnv = {
      FLAKE = lib.head parts;
      HOST = host;
      OPERATION = cfg.operation;
    };
    text = lib.readFile ./update.sh;
  };

  # There is one branch: whatever the flake follows.
  steamos-select-branch = pkgs.writeShellScript "steamos-select-branch" ''
    case "''${1:-}" in
      -c | -l) echo main ;;
    esac
  '';

  # Firmware on a PC is fwupd's business, not Steam's.
  noUpdate = code: pkgs.writeShellScript "steamix-no-update" "exit ${toString code}";

  # Steam looks for some of these on its PATH and for others under
  # /usr/bin/steamos-polkit-helpers. Both exist only inside its sandbox, which
  # is assembled from the packages in programs.steam.extraPackages.
  helpers = pkgs.runCommand "steamix-steamos-helpers" { } ''
    mkdir -p "$out/bin/steamos-polkit-helpers"
    for dir in "$out/bin" "$out/bin/steamos-polkit-helpers"; do
      ln -s ${lib.getExe steamos-update} "$dir/steamos-update"
      ln -s ${steamos-select-branch} "$dir/steamos-select-branch"
      ln -s ${noUpdate 0} "$dir/jupiter-biosupdate"
      ln -s ${noUpdate 7} "$dir/jupiter-dock-updater"
    done
  '';

  service = {
    # As for nixos-upgrade: an update that switches must not stop itself.
    restartIfChanged = false;
    unitConfig.X-StopOnRemoval = false;

    after = [ "network-online.target" ];
    wants = [ "network-online.target" ];

    environment =
      config.nix.envVars
      // {
        HOME = "/root";
      }
      // config.networking.proxy.envVars;

    serviceConfig = {
      Type = "oneshot";
      RuntimeDirectory = "steamix-updater";
      RuntimeDirectoryPreserve = true;
      StateDirectory = "steamix-updater";
      # Behind the game, if one is running.
      Nice = 19;
      CPUWeight = "idle";
      IOSchedulingClass = "idle";
    };
  };
in
{
  options.steamix.updater = {
    enable = lib.mkEnableOption "OS updates from Gaming Mode's update page";

    flake = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = config.system.autoUpgrade.flake;
      defaultText = lib.literalExpression "config.system.autoUpgrade.flake";
      example = "github:alice/nixos-config#couch";
      description = ''
        The flake this machine is updated from. The part after `#` names the
        system in it and defaults to {option}`networking.hostName`.

        The update is whatever this flake describes at the time, so it should
        be a place you publish to, such as a branch on GitHub.
      '';
    };

    operation = lib.mkOption {
      type = lib.types.enum [
        "boot"
        "switch"
      ];
      default = "boot";
      description = ''
        What to do with a finished update. `boot`, as on SteamOS, makes it the
        next system to start and leaves the running one alone, so a game in
        progress is not disturbed. `switch` activates it immediately.
      '';
    };
  };

  config = lib.mkIf config.steamix.enable (
    lib.mkMerge [
      { programs.steam.extraPackages = [ helpers ]; }

      (lib.mkIf cfg.enable {
        assertions = [
          {
            assertion = cfg.flake != null;
            message = "steamix.updater.enable needs steamix.updater.flake: where updates come from.";
          }
        ];

        systemd.services = {
          steamix-update-check = service // {
            description = "Look for an OS update for Gaming Mode";
            serviceConfig = service.serviceConfig // {
              ExecStart = "${lib.getExe steamix-update} check";
            };
          };
          steamix-update = service // {
            description = "Install the OS update requested in Gaming Mode";
            serviceConfig = service.serviceConfig // {
              ExecStart = "${lib.getExe steamix-update} install";
            };
          };
        };

        security.polkit.enable = true;
        security.polkit.extraConfig = lib.mkIf (config.steamix.user != null) ''
          // steamix: let ${config.steamix.user} start an OS update from Gaming Mode
          polkit.addRule(function(action, subject) {
            var unit = action.lookup("unit");
            if (
              action.id == "org.freedesktop.systemd1.manage-units" &&
              action.lookup("verb") == "start" &&
              (unit == "steamix-update.service" || unit == "steamix-update-check.service") &&
              subject.user == ${builtins.toJSON config.steamix.user} &&
              subject.local &&
              subject.active
            ) {
              return polkit.Result.YES;
            }
          });
        '';
      })
    ]
  );
}
