{ pkgs, inputs, ... }:

{
  # Include the results of the hardware scan.
  imports = [
    "${inputs.self}/machines/hardware/qemu-aarch64.nix"
    "${inputs.self}/modules/common.nix"
    "${inputs.self}/modules/utm-shared-network.nix"
  ];

  boot.kernelParams = [ "video=Virtual-1:3024x1964@60" ];
  boot.binfmt.emulatedSystems = [ "x86_64-linux" ];

  networking.hostName = "nixos";

  networking.interfaces.enp0s1 = {
    ipv4.addresses = [
      {
        # Configured by the macOS host. See README.md for details.
        address = "192.168.64.2";
        prefixLength = 24;
      }
    ];
    ipv4.routes = [
      {
        address = "0.0.0.0";
        prefixLength = 0;
        via = "192.168.64.1";
      }
    ];
  };
  networking.nameservers = [ "192.168.64.1" ];

  virtualisation.libvirtd.enable = true;
  virtualisation.libvirtd.allowedBridges = [
    "br0"
    "virbr0"
  ];

  services.qemuGuest.enable = true;
  services.spice-vdagentd.enable = true;
  # services.spice-webdavd.enable = true;

  # Don’t require password for sudo.
  security.sudo.wheelNeedsPassword = false;

  nix.settings.trusted-public-keys = [
    "nixos-cache:OIPy+qp/9UefWhl5itNN7JtU9K3nEkV6Xnligacbp3I="
  ];

  nix.settings.substituters = [
    "http://192.168.216.133:5000"
  ];

  environment.systemPackages = with pkgs; [
    # VM
    # Graphics driver for QEMU guests
    virglrenderer
  ];
}
