# Trust the macOS host and the other VMs on the UTM shared network.
{
  networking.firewall.extraCommands = ''
    iptables -A nixos-fw -s 192.168.64.0/24 -j nixos-fw-accept
  '';
}
