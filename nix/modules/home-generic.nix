# Home Manager module for NON-NixOS distros (Arch, Void, Fedora, Debian, Alpine, ...).
#
# Unlike home.nix (which bakes everything into the immutable store for NixOS), this one
# mirrors instalar.sh: every entry of links.txt becomes an out-of-store symlink into the
# live ~/rice checkout, so you keep editing the rice in place and nothing needs a rebuild.
# Home Manager only owns the links (and optionally fonts / CLI tools); GUI and session
# packages (awesome, picom, rofi, kitty, ...) come from the distro's own package manager,
# because they need the host's GL, PAM and display-manager integration.
{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.rice.generic;
  src = ../..;

  parseLinks =
    file:
    lib.pipe (builtins.readFile file) [
      (lib.splitString "\n")
      (map lib.trim)
      (lib.filter (l: l != "" && !(lib.hasPrefix "#" l)))
      (map (l: builtins.match "([^ ]+)[ ]+([^ ]+)" l))
      (lib.filter (m: m != null))
      (map (m: {
        from = builtins.elemAt m 0;
        to = builtins.elemAt m 1;
      }))
    ];

  # XFCE rewrites its own files; these are the live-linked pieces (see instalar.sh --xfce)
  xfceLinks = [
    {
      from = "xfce/xfconf";
      to = ".config/xfce4/xfconf/xfce-perchannel-xml";
    }
    {
      from = "xfce/panel";
      to = ".config/xfce4/panel";
    }
    {
      from = "xfce/helpers.rc";
      to = ".config/xfce4/helpers.rc";
    }
    {
      from = "xfce/uca.xml";
      to = ".config/Thunar/uca.xml";
    }
    {
      from = "xfce/mimeapps.list";
      to = ".config/mimeapps.list";
    }
  ];

  allLinks =
    parseLinks ../../links.txt
    ++ lib.optionals cfg.xfce xfceLinks
    ++ cfg.extraLinks;
  # skip entries whose source is not in the repo (instalar.sh only warns about them)
  usable = lib.filter (l: builtins.pathExists (src + "/${l.from}")) allLinks;
  ignored = lib.filter (l: !(lib.elem l usable)) allLinks;
  hasNixCli = cfg.cliFromNix || cfg.nixPackages != [ ];
in
{
  options.rice.generic = {
    enable = lib.mkEnableOption "the rice on a non-NixOS distro (live symlinks into the repo)";

    repoPath = lib.mkOption {
      type = lib.types.str;
      default = "${config.home.homeDirectory}/rice";
      defaultText = lib.literalExpression ''"''${config.home.homeDirectory}/rice"'';
      description = ''
        Absolute path of the working checkout the symlinks point to. It must be the
        checkout you edit, not the flake's store copy, so edits apply instantly.
      '';
    };

    xfce = lib.mkEnableOption "the live XFCE links (panel, xfconf, Thunar, mimeapps)";

    installFonts = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Install JetBrainsMono Nerd Font through Nix and enable fontconfig for it.";
    };

    cliFromNix = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Install the terminal stack (fish, starship, zoxide, fzf, eza, fd, btop, fastfetch,
        neovim, yazi, cava) from Nix. Handy on distros where these are old or missing
        (Debian, Alpine); leave off where the distro already packages them.
      '';
    };

    nixPackages = lib.mkOption {
      type = lib.types.listOf lib.types.package;
      default = [ ];
      example = lib.literalExpression "[ pkgs.iris-colors pkgs.skippy-xd ]";
      description = "Extra packages to install from Nix (the flake overlay provides iris-colors and skippy-xd).";
    };

    extraLinks = lib.mkOption {
      type = lib.types.listOf (
        lib.types.submodule {
          options = {
            from = lib.mkOption {
              type = lib.types.str;
              description = "Source path relative to repoPath.";
            };
            to = lib.mkOption {
              type = lib.types.str;
              description = "Destination path relative to $HOME.";
            };
          };
        }
      );
      default = [ ];
      description = "Additional live out-of-store symlinks beyond links.txt.";
    };
  };

  config = lib.mkIf cfg.enable {
    targets.genericLinux.enable = true;
    programs.home-manager.enable = true;

    home.sessionPath = lib.mkIf hasNixCli [ "$HOME/.nix-profile/bin" ];

    xdg.configFile."fish/conf.d/00-nix-profile.fish" = lib.mkIf hasNixCli {
      text = ''
        # Managed by Home Manager (rice.generic.cliFromNix / nixPackages)
        if test -d "$HOME/.nix-profile/bin"
          fish_add_path --prepend "$HOME/.nix-profile/bin"
        end
      '';
    };

    home.file = lib.listToAttrs (
      map (l: {
        name = l.to;
        value.source = config.lib.file.mkOutOfStoreSymlink "${cfg.repoPath}/${l.from}";
      }) usable
    );

    fonts.fontconfig.enable = lib.mkIf cfg.installFonts true;

    home.packages =
      lib.optionals cfg.installFonts [ pkgs.nerd-fonts.jetbrains-mono ]
      ++ lib.optionals cfg.cliFromNix (
        with pkgs;
        [
          fish
          starship
          zoxide
          fzf
          eza
          fd
          btop
          fastfetch
          neovim
          yazi
          cava
        ]
      )
      ++ cfg.nixPackages;

    warnings = lib.optional (ignored != [ ]) (
      "rice.generic: not in the repo, skipped: " + lib.concatMapStringsSep ", " (l: l.from) ignored
    );
  };
}
