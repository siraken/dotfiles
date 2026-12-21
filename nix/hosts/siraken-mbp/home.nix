{ ... }:
{
  imports = [
    ../../home/profiles/full.nix
    ../../home/profiles/darwin.nix
    # host-specific programs
    ../../programs/fastfetch
    ../../programs/herdr
    ../../programs/spotify-player
  ];

  home.stateVersion = "26.05";

  # SSH hosts and git personas come from dotfiles-private.
  dotfiles.private.required = true;

  programs.yt-dlp.settings.cookies-from-browser = "chrome_canary";
}
