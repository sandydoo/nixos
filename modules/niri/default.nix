{
  config,
  pkgs,
  lib,
  inputs,
  user,
  ...
}:

{
  imports = [ inputs.niri.nixosModules.niri ];

  niri-flake.cache.enable = false;

  programs.niri.enable = true;
  # niri-flake's packages need libdisplay-info 0.2, which nixpkgs no longer has.
  programs.niri.package = pkgs.niri;

  services.greetd = {
    enable = true;
    settings = {
      default_session.command = "${lib.getExe pkgs.tuigreet} --time --cmd niri-session";
      initial_session = {
        command = "niri-session";
        user = user;
      };
    };
  };
}
