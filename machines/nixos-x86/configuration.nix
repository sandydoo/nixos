{ pkgs, inputs, ... }:

{
  imports = [
    ./hardware.nix
    "${inputs.self}/modules/dev-vm.nix"
  ];

  machine.platform = "hyperv";

  networking.hostName = "nixos-x86";

  # Trust the LAN by source, not by interface: eth0 also has a global IPv6 address.
  networking.firewall.extraCommands = ''
    iptables -A nixos-fw -s 10.2.0.0/24 -j nixos-fw-accept
  '';

  # Boot straight into a console session.
  systemd.defaultUnit = "multi-user.target";
  services.getty.autologinUser = "sandydoo";

  networking.nameservers = [
    "1.1.1.1"
    "1.0.0.1"
  ];

  networking.hosts = {
    "127.0.0.2" = [
      "nixos-x86"
      "test.nixos-x86"
      "api.nixos-x86"
      "app.nixos-x86"
    ];
  };

  # Allow ssh-ing via tailscale
  services.tailscale.extraSetFlags = [ "--ssh" ];

  virtualisation.libvirtd.enable = true;
  programs.dconf.enable = true;

  nix.settings = {
    auto-allocate-uids = true;
    use-cgroups = true;
    cores = 2;
    max-jobs = 2;
    system-features = [
      "big-parallel"
      "kvm"
      "nixos-test"
      "uid-range" # for nspawn containers
    ];
  };
  nix.extraOptions = ''
    extra-experimental-features = cgroups
  '';

  # Serve the store as a binary cache
  services.nix-serve = {
    enable = false;
    secretKeyFile = "/var/cache-priv-key.pem";
  };

  environment.systemPackages = with pkgs; [
    # VM
    virt-manager
  ];
}
