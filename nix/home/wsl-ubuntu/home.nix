{ ... }:
{
  home.stateVersion = "26.05";
  targets.genericLinux.enable = true;

  imports = [
    ../profiles/full.nix
    # host-specific programs
    ../../programs/spotify-player
  ];
}
