{ ... }:
{
  imports = [
    ../../home/profiles/full.nix
    ../../home/profiles/darwin.nix
    # host-specific programs
    ../../programs/spotify-player
  ];

  home.stateVersion = "26.05";
}
