# OS updates from Gaming Mode: the steamos-update command Steam runs, the polkit
# rule that lets the person at the controller start it, and the root services
# behind it. The update is a stand-in system from a local flake, which records
# how it was activated.
{ testLib }:
let
  # In real use only Steam's sandbox contains it.
  helpersOf =
    config:
    builtins.head (
      builtins.filter (p: p.name == "steamix-steamos-helpers") config.programs.steam.extraPackages
    );
in
{
  name = "steamix-updater";

  nodes.machine =
    { config, lib, ... }:
    {
      imports = [ testLib.baseNode ];

      steamix = {
        enable = true;
        user = "alice";
        autoStart = false;
        updater = {
          enable = true;
          flake = "path:/etc/couch#couch";
        };
      };

      # alice logs in at the console, as Gaming Mode would do for her: the
      # polkit rule asks for a local, active session. Her shell then runs what
      # the test puts in a file, standing in for Steam.
      services.getty.autologinUser = "alice";
      programs.bash.loginShellInit = ''
        if [ "$USER" = alice ]; then
          while :; do
            if [ -e /tmp/request ]; then
              args=$(cat /tmp/request)
              rm /tmp/request
              rc=0
              ${helpersOf config}/bin/steamos-update $args > /tmp/output 2>&1 || rc=$?
              echo "$rc" > /tmp/exit-code
            fi
            sleep 0.2
          done
        fi
      '';

      # Someone with an account, but not the one Gaming Mode belongs to.
      users.users.bob.isNormalUser = true;

      # The stand-in system is built on the machine, offline and without a
      # nixpkgs, so its build script uses the host's tools.
      nix.settings = {
        sandbox = false;
        substituters = lib.mkForce [ ];
      };
    };

  testScript =
    { nodes, ... }:
    let
      update = "${helpersOf nodes.machine}/bin/steamos-update";
    in
    ''
      def publish(name, extra=""):
          """Put a system called `name` into the flake the machine follows."""
          flake = f"""
          {{
            outputs = _: {{
              nixosConfigurations.couch.config.system.build.toplevel = derivation {{
                name = "nixos-system-{name}";
                system = "x86_64-linux";
                builder = "/bin/sh";
                PATH = "/run/current-system/sw/bin";
                args = [ "-c" '''
                  {extra}
                  mkdir -p $out/bin
                  echo {name} > $out/kernel
                  echo '#!/bin/sh' > $out/bin/switch-to-configuration
                  echo 'echo "{name} $1" >> /var/lib/activations' >> $out/bin/switch-to-configuration
                  chmod +x $out/bin/switch-to-configuration
                ''' ];
              }};
            }};
          }}
          """
          machine.succeed(f"mkdir -p /etc/couch; cat > /etc/couch/flake.nix <<'EOF'\n{flake}\nEOF")

      def steam_runs(args=""):
          """Run steamos-update the way Steam does; return its exit code."""
          machine.succeed("rm -f /tmp/exit-code")
          machine.succeed(f"echo '{args}' > /tmp/request.new && chmod 666 /tmp/request.new")
          machine.succeed("chown alice /tmp/request.new && mv /tmp/request.new /tmp/request")
          machine.wait_until_succeeds("test -s /tmp/exit-code", timeout=300)
          return int(machine.succeed("cat /tmp/exit-code"))

      def expect(code, args=""):
          got = steam_runs(args)
          if got != code:
              print(machine.execute("cat /tmp/output; journalctl -u 'steamix-update*' --no-pager")[1])
          assert got == code, f"steamos-update {args}: exit code {got}, expected {code}"

      machine.wait_for_unit("multi-user.target")
      machine.wait_until_succeeds("loginctl list-sessions --no-legend | grep -q alice", timeout=120)

      with subtest("probing for features says no"):
          expect(1, "--supports-duplicate-detection")

      # A test VM boots its system directly, without a system profile.
      machine.succeed("nix-env -p /nix/var/nix/profiles/system --set $(readlink -f /run/current-system)")

      with subtest("a new system in the flake is an update"):
          publish("first")
          expect(0, "check")

      with subtest("another user cannot start it"):
          machine.fail("su bob -c '${update}'")
          machine.fail("test -e /var/lib/activations")

      with subtest("a failing build changes nothing"):
          publish("broken", "exit 1")
          expect(1)
          machine.fail("test -e /var/lib/activations")

      with subtest("installing makes it the next system to boot"):
          publish("first")
          expect(0)
          assert "100%" in machine.succeed("cat /tmp/output")
          assert machine.succeed("cat /var/lib/activations").strip() == "first boot"
          machine.succeed("readlink -f /nix/var/nix/profiles/system | grep -q nixos-system-first")

      with subtest("until the restart, that is what Steam is told"):
          expect(8, "check")
    '';
}
