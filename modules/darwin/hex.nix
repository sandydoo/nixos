{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.programs.hex;
  json = pkgs.formats.json { };
  user = config.system.primaryUser;

  settings =
    lib.filterAttrs (_: value: value != null) {
      dictation_hotkey = cfg.shortcut;
      "transcription.model" = cfg.model;
      "transcription.language" = cfg.language;
    }
    // cfg.settings;

  # nix-darwin copies applications here. Privacy grants and the login item
  # follow this copy, not the store path.
  appExecutable = "/Applications/Nix Apps/Hex.app/Contents/MacOS/hex";
in
{
  options.programs.hex = {
    enable = lib.mkEnableOption "Hex local voice dictation";

    package = lib.mkPackageOption pkgs "anomaly-hex" { };

    autostart = lib.mkEnableOption "Hex in the menu bar at login";

    disableUpdates = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = ''
        Turn off Hex's own updater. Nix manages the bundle, and Hex cannot
        replace the root-owned copy in /Applications/Nix Apps.
      '';
    };

    settings = lib.mkOption {
      inherit (json) type;
      default = { };
      example = lib.literalExpression ''
        {
          sound_effect_volume = 0.4;
          shortcut_mode = "toggle";
          "meetings.enabled" = true;
        }
      '';
      description = ''
        Settings that each activation applies for `system.primaryUser`,
        keyed as `hex settings list` names them. Declared keys overwrite
        Hex's values. Settings that are not declared keep their values.
      '';
    };

    shortcut = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "control+option+space";
      description = "Dictation shortcut, the `dictation_hotkey` setting.";
    };

    model = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "parakeet_v3";
      description = ''
        Transcription model id from `hex model list`. This selects the model
        but does not download it.
      '';
    };

    language = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "de";
      description = "Dictation language, a code that the selected model supports.";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = pkgs.stdenv.hostPlatform.system == "aarch64-darwin";
        message = "Hex supports Apple silicon Macs only.";
      }
    ];

    system.requiresPrimaryUser = lib.optional (settings != { }) "programs.hex.settings";

    environment.systemPackages = [ cfg.package ];

    # Hex reads `DisableUpdates` from the anomaly.hex defaults domain.
    system.defaults.CustomSystemPreferences = lib.mkIf cfg.disableUpdates {
      "anomaly.hex".DisableUpdates = true;
    };

    launchd.user.agents.hex = lib.mkIf cfg.autostart {
      serviceConfig = {
        ProgramArguments = [
          appExecutable
          "app"
          "--hidden"
        ];
        RunAtLoad = true;
        KeepAlive.SuccessfulExit = false;
        ProcessType = "Interactive";
      };
    };

    system.activationScripts.postActivation.text = lib.mkIf (settings != { }) ''
      echo "applying Hex settings for ${user}..." >&2
      if ! launchctl asuser "$(id -u ${lib.escapeShellArg user})" \
        sudo --user=${lib.escapeShellArg user} --set-home -- \
        ${lib.getExe cfg.package} settings apply ${json.generate "hex-settings.json" settings}; then
        echo "warning: Hex did not apply programs.hex.settings" >&2
      fi
    '';
  };
}
