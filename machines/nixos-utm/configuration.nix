{ pkgs, user, ... }:

{
  imports = [
    ../../modules/dev-vm.nix
    ../../modules/datadog-agent.nix
    ../../modules/utm-shared-network.nix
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

  environment.systemPackages = [
    # niri's default config binds Mod+T to alacritty and Mod+D to fuzzel.
    pkgs.alacritty
    pkgs.fuzzel
  ];

  # The UTM virtio-gpu offers only Venus. Stock Mesa then falls back to llvmpipe
  # for OpenGL, and this patch makes the loader pick Zink on Venus.
  hardware.graphics.package = pkgs.mesa.overrideAttrs (old: {
    patches = old.patches ++ [ ./mesa-virtio-gpu-zink.patch ];
  });

  services.getty.autologinUser = user;
  services.spice-vdagentd.enable = true;

  nixpkgs.config.allowUnsupportedSystem = true;
}
