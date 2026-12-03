final: prev: {
  bclm = final.callPackage ../pkgs/bclm { };
  herdr = final.callPackage ../pkgs/herdr { };
  herdr-core = final.callPackage ../pkgs/herdr { component = "core"; };
  hunk = final.callPackage ../pkgs/hunk { };
  oh-my-pi = final.callPackage ../pkgs/oh-my-pi { };

  secretspec = prev.secretspec.overrideAttrs {
    NO_GRAPHICS = "1";
  };

  streamlink = prev.streamlink.overridePythonAttrs (old: {
    disabledTests =
      (old.disabledTests or [ ])
      ++ final.lib.optionals final.stdenv.hostPlatform.isDarwin [
        # requires Linux-only socket.SO_BINDTODEVICE
        "test_set_interface[unix-iface]"
        "test_set_interface[unix-iface-prefix]"
        "test_set_interface[unix-ifhost-prefix]"
        "test_set_interface[unix-ifhost-prefix-invalid]"
      ];
  });
}
