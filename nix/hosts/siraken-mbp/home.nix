{ pkgs, ... }:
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

  # Tailscale itself is the Mac App Store app, installed by hand, which puts no
  # CLI on PATH. Call the one bundled in the app rather than installing
  # pkgs.tailscale: that one expects its own tailscaled, which cannot use exit
  # nodes on macOS, and its version would drift from the app's.
  home.packages = [
    (pkgs.writeShellApplication {
      name = "tailscale";
      text = ''
        export TAILSCALE_BE_CLI=1
        exec /Applications/Tailscale.app/Contents/MacOS/Tailscale "$@"
      '';
    })
  ];

  programs.yt-dlp.settings.cookies-from-browser = "chrome_canary";
}
