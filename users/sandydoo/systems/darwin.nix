{
  config,
  pkgs,
  unstable,
  lib,
  ...
}:

let
  ffmpeg = (
    pkgs.ffmpeg-full.override {
      withUnfree = true;
    }
  );

  pinentry-custom = pkgs.writeShellScriptBin "pinentry-custom" ''
    pinentry=${lib.getExe pkgs.pinentry-tty}
    case "$PINENTRY_USER_DATA" in
    *USE_TTY*) pinentry=${lib.getExe pkgs.pinentry-tty} ;;
    *USE_CURSES*) pinentry=${lib.getExe pkgs.pinentry-curses} ;;
    ${lib.optionalString pkgs.stdenv.hostPlatform.isLinux ''
      *USE_GNOME3*) pinentry=${lib.getExe pkgs.pinentry-gnome} ;;
    ''}
    ${lib.optionalString pkgs.stdenv.hostPlatform.isDarwin ''
      *USE_MAC*) pinentry=${lib.getBin pkgs.pinentry_mac}/Applications/pinentry-mac.app/Contents/MacOS/pinentry-mac ;;
    ''}
    esac
    exec $pinentry "$@"
  '';
in
{
  imports = [ ../../../modules/darwin/secretspec.nix ];

  secretspec = {
    enable = true;
    file = ../../../secretspec.toml;
    profile = "default";

    secrets.privateSshConfig = {
      name = "SSH_PRIVATE_CONFIG";
      path = "${config.home.homeDirectory}/.ssh/private/private.config";
      lifetime = "persistent";
      mode = "0600";
    };

    secrets.cachixSshConfig = {
      name = "SSH_CACHIX_CONFIG";
      path = "${config.home.homeDirectory}/.ssh/private/cachix.config";
      lifetime = "persistent";
      mode = "0600";
    };
  };

  home.packages = [
    pinentry-custom
    ffmpeg
    pkgs.chromaprint # fpcalc audio fingerprinting CLI
    pkgs.macmon # Monitor macOS system stats
    pkgs.xdr-boost # Boost XDR display brightness to 1600 nits
    pkgs.openssh # Apple's OpenSSH does not read ssh-mldsa44-ed25519 keys

    # Apple containers
    unstable.container
  ];

  home.file.".hammerspoon/init.lua" = {
    source = ../hammerspoon/init.lua;
    # Reload Hammerspoon when the config changes.
    # Defer the reload so that the IPC call returns before Lua restarts.
    onChange = ''
      hs=/Applications/Hammerspoon.app/Contents/Frameworks/hs/hs
      if [ -x "$hs" ] && /usr/bin/pgrep -xq Hammerspoon; then
        run "$hs" -q -t 2 -c 'hs.timer.doAfter(0.1, hs.reload)' || true
      fi
    '';
  };

  home.sessionVariables = {
    VOLTA_HOME = "$HOME/.volta";
  };

  home.sessionPath = [
    "$VOLTA_HOME/bin"
  ];

  home.stateVersion = "24.11";
}
