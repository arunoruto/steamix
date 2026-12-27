{
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    steamix = {
      url = "github:arunoruto/steamix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    { nixpkgs, steamix, ... }:
    {
      nixosConfigurations.console = nixpkgs.lib.nixosSystem {
        modules = [
          ./configuration.nix # the machine's own, with alice in it
          steamix.nixosModules.default
          {
            nixpkgs.overlays = [ steamix.overlays.default ];
            nixpkgs.config.allowUnfree = true; # Steam is

            steamix = {
              enable = true;
              user = "alice";
              desktopSession = "plasma"; # any installed Wayland session
            };

            # The desktop itself comes from your own configuration.
            services.desktopManager.plasma6.enable = true;
          }
        ];
      };
    };
}
