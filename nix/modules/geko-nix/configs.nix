# Configs managed by Home Manager for the geko-nix test profile.
# Base rice links come automatically from links.txt via rice.generic.
{ ... }:
{
  rice.generic = {
    xfce = true;
    extraLinks = [
      { from = "config/git/gitconfig"; to = ".gitconfig"; }
      { from = "config/bash/bashrc"; to = ".bashrc"; }
      { from = "config/bash/bash_profile"; to = ".bash_profile"; }
      { from = "config/alacritty/colors.toml"; to = ".config/alacritty/colors.toml"; }
      { from = "config/ghostty/config"; to = ".config/ghostty/config"; }
      { from = "config/ghostty/ryoku-colors"; to = ".config/ghostty/ryoku-colors"; }
      { from = "config/zathura/zathurarc"; to = ".config/zathura/zathurarc"; }
      { from = "config/chrome-flags.conf"; to = ".config/chrome-flags.conf"; }
      { from = "config/chromium-flags.conf"; to = ".config/chromium-flags.conf"; }
    ];
  };
}
