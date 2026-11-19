{ pkgs, user, ... }:

{
  imports = [
    ../../modules/dev-vm.nix
    ../../modules/datadog-agent.nix
  ];

  machine.platform = "apple-vz";
  machine.app = "utm";

  # Trap guest GIC register accesses to prevent nested KVM CPU lockups.
  # See README.md: "Nested KVM on nixos-utm".
  boot.kernelParams = [
    "kvm-arm.vgic_v3_group1_trap=1"
    "kvm-arm.vgic_v3_common_trap=1"
  ];

  networking.hostName = "nixos-utm";
  services.resolved.settings.Resolve.MulticastDNS = true;
  systemd.network.networks."99-ethernet-default-dhcp".networkConfig.MulticastDNS = true;

  services.rex = {
    extraListen = [ "0.0.0.0:7297" ];
    allowAnonymous = true;
  };

  environment.systemPackages = [ pkgs.dix ];

  systemd.defaultUnit = "multi-user.target";
  services.getty.autologinUser = user;

  /* Graphical UTM console
  services.spice-vdagentd.enable = true;
  services.cage = {
    enable = true;
    inherit user;
    program =
      let
        displayProfile = pkgs.writeText "utm-kanshi.conf" ''
          profile {
            output * scale 1
          }
        '';
      in
      pkgs.writeShellScript "utm-terminal" ''
        ${pkgs.kanshi}/bin/kanshi -c ${displayProfile} &
        spice-vdagent

        while true; do
          # For native Wayland, use ${pkgs.foot}/bin/foot in place of Ghostty.
          # Scale inside Ghostty so Cage displays the Xwayland surface pixel-for-pixel.
          GDK_BACKEND=x11 GDK_SCALE=2 ghostty --working-directory="$HOME" \
            --gtk-single-instance=false --quit-after-last-window-closed=true
          sleep 1
        done
      '';
  };
  systemd.services.cage-tty1 = {
    path = [ pkgs.spice-vdagent pkgs.ghostty ];
    serviceConfig.Restart = "always";
  };

  home-manager.users.${user}.programs.fish.interactiveShellInit = ''
    if test "$TERM_PROGRAM" = ghostty
      bind ctrl-d delete-char
    end
  '';
  */

  nixpkgs.config.allowUnsupportedSystem = true;
}
