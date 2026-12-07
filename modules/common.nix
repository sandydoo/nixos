{
  config,
  inputs,
  pkgs,
  lib,
  unstable,
  stable,
  isLinux,
  user,
  ...
}:

{
  imports = [ ./rex.nix ];

  boot.loader.timeout = 2;
  boot.loader.efi.canTouchEfiVariables = true;

  # Use the systemd-boot EFI boot loader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.systemd-boot.configurationLimit = 10;

  # The default mode "1" is not suppored by VMWare
  boot.loader.systemd-boot.consoleMode = "keep";

  boot.kernelPackages = pkgs.linuxPackages_latest;
  boot.kernelParams = [ "mitigations=off" ];

  boot.kernel.sysctl = {
    "net.ipv4.conf.all.forwarding" = true;
    "net.ipv6.conf.all.forwarding" = true;
  };

  hardware.graphics.enable = true;

  # Use networkd
  systemd.network.enable = lib.mkDefault true;
  networking.useNetworkd = lib.mkDefault true;
  networking.firewall.enable = lib.mkDefault true;
  networking.nameservers = [
    "1.1.1.1#one.one.one.one"
    "1.0.0.1#one.one.one.one"
    "8.8.8.8#eight.eight.eight.eight"
  ];
  networking.hosts = {
    "127.0.0.1" = [
      "nixos"
      "cachix"
      "cachix.internal"
    ];
  };

  services.resolved.enable = true;

  # Select internationalisation properties.
  i18n.defaultLocale = "en_US.UTF-8";

  nix.package = pkgs.nixVersions.latest;

  # Disable channels entirely.
  # Requires removing all the channel files and symlinks manually.
  # nix.channel.enable = false;

  nix.registry = {
    # Stable: pinned stable channel
    stable.flake = inputs.nixpkgs;
    # Latest: pinned unstable channel
    latest.flake = inputs.nixpkgs-unstable;
    # Nightly: unpinned unstable
    nightly.to = {
      owner = "NixOS";
      ref = "nixpkgs-unstable";
      repo = "nixpkgs";
      type = "github";
    };
  };
  nix.nixPath = [
    "stable=flake:stable"
    "latest=flake:latest"
  ];

  # Allow proprietary packages.
  nixpkgs.config.allowUnfree = true;
  nixpkgs.config.allowBroken = true;
  nixpkgs.config.allowUnsupported = true;
  nixpkgs.overlays = [
    (final: prev: { latest = unstable; })
    (import "${inputs.self}/overlays")
  ];

  nix.settings.trusted-users = [ "sandydoo" ];
  nix.settings.substituters = [
    "https://nix-community.cachix.org?priority=41"
  ];
  nix.settings.trusted-public-keys = [
    "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
  ];

  nix.settings.max-jobs = lib.mkDefault "auto";

  nix.extraOptions = ''
    always-allow-substitutes = true
    connect-timeout = 5
    extra-experimental-features = nix-command flakes auto-allocate-uids
    keep-derivations = false
    keep-outputs = false
    log-lines = 30
    min-free = ${toString (1024 * 1024 * 1024)}
    show-trace = true
    warn-dirty = false
  '';

  # Periodically run the store optimizer.
  # auto-optimise-store is known to corrupt the store.
  nix.optimise.automatic = true;

  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 30d";
  };

  users.mutableUsers = false;

  # Don’t require password for sudo.
  security.sudo.wheelNeedsPassword = false;

  services.openssh = {
    enable = true;
    allowSFTP = true;
    settings.KbdInteractiveAuthentication = false;
    settings.PasswordAuthentication = false;
    settings.PermitRootLogin = "no";
    settings.StreamLocalBindUnlink = "yes";
    settings.AcceptEnv = [ "COLORTERM" ];
    settings.ClientAliveInterval = 60;
    settings.ClientAliveCountMax = 3;
    settings.PerSourcePenalties = "no";
  };

  # Keep sshd responsive when nix-daemon saturates CPU/IO during builds.
  systemd.services.sshd.serviceConfig = {
    CPUWeight = 1000;
    IOWeight = 1000;
    Nice = -10;
  };

  programs.ssh.extraConfig = ''
    SendEnv LANG LC_*
    SendEnv COLORTERM
  '';

  # See: https://github.com/NixOS/nixpkgs/issues/180175
  systemd.services.NetworkManager-wait-online.enable = false;
  systemd.network.wait-online.enable = false;

  # Enable systemd-oomd for proactive OOM handling based on memory pressure.
  systemd.oomd.enable = true;
  systemd.oomd.enableRootSlice = true;
  systemd.oomd.enableSystemSlice = true;
  systemd.oomd.enableUserSlices = true;

  # Use restart instead of stop/start for network services.
  systemd.services.systemd-networkd.stopIfChanged = false;
  systemd.services.systemd-resolved.stopIfChanged = false;

  services.eternal-terminal.enable = true;
  services.eternal-terminal.port = 2022;
  # The nixos module doesn't expose the port by default.
  networking.firewall.allowedTCPPorts = [ config.services.eternal-terminal.port ];

  programs.mosh.enable = true;
  programs.fish.enable = true;
  programs._1password.enable = true;

  # A live forwarded agent has priority. Without one, shells use the local agent.
  programs.ssh.startAgent = true;
  services.gnome.gcr-ssh-agent.enable = false;
  # Keep the user's systemd manager, and with it the agent, running for
  # shells that system services such as rex start without a login session.
  users.users.${user}.linger = true;
  # startAgent sets SSH_AUTH_SOCK only when it is empty and XDG_RUNTIME_DIR is
  # set. Shells that rex starts have no XDG_RUNTIME_DIR. Shells can also keep
  # a forwarded socket that went away with its SSH session.
  environment.extraInit = ''
    if [ ! -S "''${SSH_AUTH_SOCK:-}" ] && [ -S "/run/user/$(id -u)/ssh-agent" ]; then
      export SSH_AUTH_SOCK="/run/user/$(id -u)/ssh-agent"
    fi
  '';
  programs.fish.shellInit = ''
    if not test -S "$SSH_AUTH_SOCK"; and test -S /run/user/(id -u)/ssh-agent
      set -gx SSH_AUTH_SOCK /run/user/(id -u)/ssh-agent
    end
  '';

  virtualisation.docker.enable = true;

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs; [
    home-manager
  ];

  # Let 'nixos-version --json' know about the Git revision
  # of this flake.
  system.configurationRevision = lib.mkIf (inputs.self ? rev) inputs.self.rev;

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "22.11"; # Did you read the comment?
}
