{
  config,
  pkgs,
  lib,
  inputs,
  isLinux,
  isDarwin,
  ...
}:

{
  imports = [
    inputs.nix-index-database.homeModules.nix-index
    inputs.pi.homeModules.default
  ]
  ++ lib.optional isLinux ./systems/linux.nix
  ++ lib.optional (isDarwin) ./systems/darwin.nix;

  programs.home-manager.enable = true;

  home.packages = with pkgs; [
    # Editors
    neovim
    kakoune
    kakoune-lsp
    helix

    # Neovim
    # lazy.nvim builds rocks against Lua 5.1, the version that Neovim embeds.
    lua5_1
    lua51Packages.luarocks
    latest.lua-language-server

    # To auto-install tree-sitter parsers
    latest.tree-sitter
    gnumake # To build telescope-fzf

    # Terminal
    vivid # Set terminal colors with LS_COLORS

    # AI
    latest.amp-cli
    latest.claude-code
    latest.codex
    oh-my-pi

    herdr

    # Node
    nodejs
    # hiPrio to win the buildEnv collision with typescript bundled inside
    # pi-coding-agent's lib/node_modules.
    (lib.hiPrio typescript)
    typescript-language-server
    volta

    # Nix
    nil # Nix language server
    nixfmt # Nix formatter
    nix-prefetch
    nix-output-monitor # Monitor Nix build outputs
    dix # Generation diff

    # Git
    git-lfs
    git-absorb # git commit --fixup, but automatic
    act
    difftastic
    hunk
    jjui
    lazygit

    # Docker
    lazydocker

    # Cloud
    awscli2
    ssm-session-manager-plugin
    cachix
    _1password-cli

    # Tools
    direnv # Auto-load .envrc files
    fastfetch # Display system information
    delta # Pager
    gnugrep
    ripgrep # Search tool
    ast-grep # Search tool for code
    btop
    procs
    bandwhich
    iperf3
    nmap
    netcat
    mkcert
    rsync
    rclone
    croc
    entr

    bat
    broot
    eza
    duf
    dust
    fd # Find files
    fzf # Search files
    jq # Handle JSON
    yq # Handle YAML
    tldr

    # SSH
    mosh
    eternal-terminal

    # Encryption
    gnupg # Commit signing (no longer used, switched to SSH keys)

    # Compression
    xz
    lzip
    p7zip
    par2cmdline

    # Chats
    irssi
    tiny

    # Misc
    cmatrix # Terminal matrix
    pastel # Color manipulation tool

    # Python
    python3

    # Haskell
    cabal-install
    ghc
    haskell-language-server
    cabal2nix

    # Rust
    cargo-outdated
    cargo-sweep
    rust-analyzer

    # JSON
    # https://github.com/NixOS/nixpkgs/issues/335533
    latest.vscode-langservers-extracted

    # Image manipulation
    imagemagick

    # Docs
    pandoc

    # Videos
    yt-dlp
    # streamlink
  ];

  home.sessionVariables = {
    EDITOR = "nvim";
  };

  # Neovim config (LazyVim). Linked out-of-store so it stays writable and
  # lazy.nvim can update lazy-lock.json in place. Edit files in
  # users/sandydoo/nvim directly; no rebuild needed for config changes.
  # `force` lets activation replace a pre-existing hand-made symlink.
  xdg.configFile."nvim" = {
    source = config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/code/nixos/users/sandydoo/nvim";
    force = true;
  };

  xdg.configFile."herdr-core/config.toml" = {
    source = (pkgs.formats.toml { }).generate "herdr-core-config.toml" {
      shell = [
        "${config.home.profileDirectory}/bin/fish"
        "--login"
        "--interactive"
      ];
    };
    force = true;
  };

  xdg.configFile."herdr-app/settings.json" = {
    text = builtins.toJSON {
      # Herdr skips core updates when the executable is managed by Nix.
      core = "${pkgs.herdr-core}/bin/herdr-core";
      zoom = 1;
      sounds.enabled = true;
      font = "Lilex";
      minimum_contrast = 1;
      font_size = 12;
    };
    force = true;
  };

  programs.jujutsu = {
    enable = true;
    settings = {
      user = {
        name = "Sander";
        email = "hey@sandydoo.me";
      };
      signing = {
        behavior = "own";
        backend = "ssh";
        key = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIO18rhoNZWQZeudtRFBZvJXLkHEshSaEFFt2llG5OeHk hey@sandydoo.me";
      };
      git.write-change-id-header = true; # Experimental feature to write the change-id to the commit header
      aliases = {
        # Move bookmark up to the current commit
        tug = [
          "bookmark"
          "move"
          "--from"
          "heads(::@- & bookmarks())"
          "--to"
          "@-"
        ];
      };
      ui = {
        default-command = "status";
        pager = "delta";
      };
      # ui.diff-formatter = [
      #   "difft"
      #   "--color=always"
      #   "$left"
      #   "$right"
      # ];
    };
  };

  programs.zellij = {
    enable = false;
    enableBashIntegration = true;
    enableFishIntegration = true;
    settings = {
      theme = "catppuccin-macchiato";
      # Remove arrows
      simplified_ui = true;
      default_layout = "compact";
      ui = {
        pane_frames.rounded_corners = true;
        pane_frames.hide_session_name = true;
      };
      copy_command = if isLinux then "wl-copy" else "pb-copy";
    };
  };

  # Disable this helper script on flake-based machines.
  # programs.command-not-found.enable = false;

  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;
    includes = [
      "./private/private.config"
      "./private/cachix.config"
    ]
    ++ lib.optionals isDarwin [
      "~/.orbstack/ssh/config"
    ];
    settings = lib.mkMerge [
      (lib.mkIf isDarwin {
        "nixos-utm" = {
          HostName = "nixos-utm.local";
          User = "sandydoo";
          ForwardAgent = true;
        };
        "nixos-x86" = {
          HostName = "nixos-x86";
          User = "sandydoo";
          ForwardAgent = true;
        };
      })
      {
        "github github.com" = {
          HostName = "github.com";
          User = "git";
          # ssh does not try this key by default, because the file name is
          # not a standard one such as id_ed25519.
          IdentityFile = "~/.ssh/id_hey@sandydoo.me";
        };

        "*" = {
          AddKeysToAgent = "yes";
          ForwardAgent = false;
          Compression = false;
          ServerAliveInterval = 60;
          ServerAliveCountMax = 3;
          SendEnv = [
            "LANG"
            "LC_*"
            "COLORTERM"
          ];
          SetEnv = {
            # Fall back to known supported terminfo entry
            TERM = "xterm-256color";
          };
          # macOS only
          IgnoreUnknown = "UseKeychain";
          UseKeychain = "yes";

          ExitOnForwardFailure = "no";
        };
      }
    ];
  };

  # Unified CLI for nixos-rebuild, darwin-rebuild and nix flake update.
  # `nh os switch` / `nh darwin switch`, add `-u` to update inputs first.
  programs.nh = {
    enable = true;
    flake = "${config.home.homeDirectory}/code/nixos";
  };

  # Indexed search of files in nixpkgs
  programs.nix-index.enable = true;
  # Integrate nix-index-database with comma.
  # Allows directly running binaries by name without installing or setting up a shell.
  programs.nix-index-database.comma.enable = true;

  programs.direnv.enable = true;
  programs.direnv.nix-direnv.enable = true;
  programs.direnv.config = {
    global = {
      strict_env = true;
      warn_timeout = "1h";
      hide_env_diff = true;
    };
  };

  programs.starship.enable = true;
  programs.starship.settings = {
    add_newline = true;
    command_timeout = 2000; # in milliseconds

    character.success_symbol = "[➜](bold green)";

    aws.disabled = true;
    package.disabled = true;
    rust.disabled = true;

    # Show only the virtualenv name. Hide Python version/symbol.
    python = {
      symbol = "";
      format = "[(\\($virtualenv\\) )]($style)";
      style = "yellow bold";
    };

    # Shorter nix-shell indicator. Drop $name and $state (pure/impure).
    nix_shell = {
      format = "via [$symbol]($style) ";
      symbol = "❄️ ";
      heuristic = false;
    };

    git_branch.disabled = true;
    git_commit.disabled = true;
    git_state.disabled = true;
    git_status.disabled = true;
    git_metrics.disabled = true;

    custom.jj = {
      description = "Jujutsu change id and bookmarks";
      when = "jj root --quiet";
      symbol = "jj ";
      style = "bold purple";
      format = "on [$symbol$output]($style) ";
      command = ''
        jj log -r @ -n 1 --no-graph --ignore-working-copy --color never \
          -T 'change_id.shortest(8) ++ if(bookmarks, " " ++ bookmarks.join(","))' 2>/dev/null
      '';
    };
  };

  programs.bash.enable = true;
  programs.bash.initExtra = ''
    eval "$(devenv hook bash)"
  '';

  programs.fish = {
    enable = true;
    shellAbbrs = {
      "l" = "exa -lh --git --all";
      "ls" = "exa";
      "la" = "exa -a";
      "ll" = "exa -lh";
      "lt" = "exa --tree";
      "git:undo" = "git reset HEAD~";
      "rm" = "rm -i";
      "lla" = "exa -la";
      "find" = "fd";
      "git:staged" = "git diff --staged";
      "t" = "todo.sh";
      "e" = "nvim";
    };
    shellAliases = lib.mkIf isDarwin {
      "zed-app" = "/Applications/Zed.app/Contents/MacOS/zed";
      "zed" = "/Applications/Zed.app/Contents/MacOS/cli";
      "tailscale" = "/Applications/Tailscale.app/Contents/MacOS/Tailscale";
    };
    interactiveShellInit = ''
      set fish_greeting
    ''
    + lib.optionalString isDarwin ''

      # Integrate with iTerm2
      test -e {$HOME}/.iterm2_shell_integration.fish; and source {$HOME}/.iterm2_shell_integration.fish

      # Added by OrbStack: command-line tools and integration
      # This won't be added again if you remove it.
      source ~/.orbstack/shell/init.fish 2>/dev/null || :

      # Add Obsidian CLI
      fish_add_path /Applications/Obsidian.app/Contents/MacOS
    '';
    # + ''
    #   devenv hook fish | source
    # '';
    plugins = [
      {
        name = "fish-abbreviation-tips";
        src = pkgs.fetchFromGitHub {
          owner = "gazorby";
          repo = "fish-abbreviation-tips";
          rev = "v0.7.0";
          sha256 = "sha256-F1t81VliD+v6WEWqj1c1ehFBXzqLyumx5vV46s/FZRU=";
        };
      }
    ];
  };

  programs.nushell.enable = true;
  programs.nushell.loadSessionVariables = false;
  programs.nushell.extraConfig = ''
    mkdir ~/.cache/devenv
    devenv hook nu | save --force ~/.cache/devenv/hook.nu
    source ~/.cache/devenv/hook.nu
  '';

  programs.git = {
    enable = true;
    signing = {
      format = "ssh"; # Use SSH key for signing
      signByDefault = true;
      key = "key::ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIO18rhoNZWQZeudtRFBZvJXLkHEshSaEFFt2llG5OeHk hey@sandydoo.me";
    };
    settings = {
      alias = {
        dft = "difftool";
        last = "log -1 HEAD";
        graph = "log --graph --format='%C(auto) %h %s'";
        p = "switch -";
        st = "status";
        staged = "diff --staged";
        undo = "reset HEAD~";
        unstage = "reset HEAD --";
      };
      branch = {
        autoSetupMerge = "simple";
        autoSetupRebase = "always";
      };
      core = {
        editor = "nvim";
        quotepath = "off";
      };
      credential.helper = lib.optionalString (!isLinux) "osxkeychain";
      diff.tool = "difftastic";
      difftool = {
        prompt = false;
        difftastic.cmd = ''difft "$LOCAL" "$REMOTE"'';
      };
      gpg.ssh.allowedSignersFile = builtins.toString (
        pkgs.writeText "ssh-allowed-signers" ''
          hey@sandydoo.me ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIO18rhoNZWQZeudtRFBZvJXLkHEshSaEFFt2llG5OeHk hey@sandydoo.me
        ''
      );
      init.defaultBranch = "main";
      merge.ff = "no";
      pager.difftool = true;
      pull.ff = "only";
      push = {
        autoSetupRemote = true;
        default = "current";
      };
      user = {
        name = "Sander";
        email = "hey@sandydoo.me";
      };
      # Repro for cachix/devenv#2842 — rewrite GitHub HTTPS → SSH so libgit2
      # in Nix's resolveRemoteRef trips when there's no SSH credential
      # callback registered. Remove once #2842 is debugged.
      url."ssh://git@github.com/".insteadOf = "https://github.com/";
    };
    ignores = [ (builtins.readFile ./git/gitignore) ];
  };

  programs.gh = {
    enable = true;
    gitCredentialHelper.enable = true;
    settings = {
      # What protocol to use when performing git operations. Supported values: ssh, https
      git_protocol = "https";
      # When to interactively prompt. This is a global config that cannot be overridden by hostname. Supported values: enabled, disabled
      prompt = "enabled";
      # Aliases allow you to create nicknames for gh commands
      aliases = {
        co = "pr checkout";
      };
    };
  };

  programs.bat.enable = true;
  programs.bat.config = {
    theme = "ansi";
  };

  programs.eza.enable = true;

  programs.zoxide = {
    enable = true;
    enableFishIntegration = true;
    enableNushellIntegration = true;
    options = [ "--cmd cd" ];
  };

  programs.tmux.enable = true;
  programs.tmux.aggressiveResize = false;
  programs.tmux.plugins = with pkgs.tmuxPlugins; [
    sensible
    pain-control
    resurrect
    continuum
    sidebar
    prefix-highlight
    tmux-thumbs
  ];
  programs.tmux.extraConfig = builtins.readFile ./tmux/tmux.conf;

  # Tmux themes
  xdg.configFile."tmux/flexoki-light.tmuxtheme".source = ./tmux/flexoki-light.tmuxtheme;
  xdg.configFile."tmux/flexoki-dark.tmuxtheme".source = ./tmux/flexoki-dark.tmuxtheme;

  # Pi — terminal coding agent
  programs.pi.coding-agent = {
    enable = true;
    # `canvas` (a dev-only dependency of packages/ai) fails to compile in the
    # Darwin sandbox: node-gyp's python crashes with a libffi trampoline
    # assertion. Nothing at runtime needs the install scripts, so skip them.
    package = inputs.pi.packages.${pkgs.stdenv.hostPlatform.system}.coding-agent.overrideAttrs {
      npmRebuildFlags = [ "--ignore-scripts" ];
    };
  };

  # Opencode config
  xdg.configFile."opencode/opencode.json".text = builtins.toJSON {
    "$schema" = "https://opencode.ai/config.json";
    tui = {
      scroll_acceleration.enabled = true;
    };
  };

  # Sync files between machines
  services.syncthing.enable = false;
}
