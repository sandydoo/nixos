{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.programs.airband;

  # nix-darwin copies applications here. The microphone grant and the login
  # item follow this copy, not the store path.
  appExecutable = "/Applications/Nix Apps/Airband.app/Contents/MacOS/Airband";
in
{
  options.programs.airband = {
    enable = lib.mkEnableOption "Airband, which keeps AirPods in high-quality stereo while the microphone is in use";

    package = lib.mkPackageOption pkgs "airband" { };

    autostart = lib.mkEnableOption "Airband in the menu bar at login";
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = pkgs.stdenv.hostPlatform.system == "aarch64-darwin";
        message = "Airband supports Apple silicon Macs only.";
      }
    ];

    environment.systemPackages = [ cfg.package ];

    launchd.user.agents.airband = lib.mkIf cfg.autostart {
      serviceConfig = {
        ProgramArguments = [ appExecutable ];
        RunAtLoad = true;
        KeepAlive.SuccessfulExit = false;
        ProcessType = "Interactive";
      };
    };
  };
}
