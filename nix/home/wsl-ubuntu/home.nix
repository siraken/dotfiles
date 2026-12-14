{ ... }:
{
  home.stateVersion = "26.05";
  targets.genericLinux.enable = true;

  imports = [
    ../profiles/full.nix
    # inputs.dotfiles-private.homeManagerModules.default
    # host-specific programs
    ../../programs/spotify-player
  ];
}
