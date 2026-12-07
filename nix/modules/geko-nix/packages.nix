# Packages managed by Nix for the geko-nix test profile.
# Flip `enablePackages = true;` to install the CLI stack from Nix instead of using system packages.
{ lib, pkgs, ... }:
let
  enablePackages = false;
in
{
  rice.generic = {
    installFonts = true; # matches existing geko profile (JetBrainsMono Nerd Font)
    cliFromNix = false;
    nixPackages = lib.optionals enablePackages (
      with pkgs;
      [
        # Shell & prompt
        fish
        starship
        zoxide
        fzf

        # Terminal & file tools
        eza
        fd
        ripgrep
        bat
        jq
        btop
        fastfetch
        yazi
        cava

        # Editor & dev
        neovim
        git
        gh
      ]
    );
  };
}
