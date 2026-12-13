{ lib, pkgs, ... }:
{
  imports = [
    # standard rather than full to keep this 8 GB machine light.
    ../../home/profiles/standard.nix
    ../../modules/home/nixos-host.nix
    ./cli.nix
    ../../programs/hyprland
    ../../programs/wezterm
  ];

  # Not used on this machine (#286).
  programs.awscli.enable = lib.mkForce false;
  dotfiles.azureCli.enable = false;
  dotfiles.gcloud.enable = false;

  home.packages = with pkgs; [
    # The browser the Hyprland bindings launch, and a second one.
    google-chrome
    firefox
    discord
    slack
    obsidian
    spotify
    # Video and images; windows.lua floats them.
    mpv
    imv
  ];

  # The repo is checked out at ~/dotfiles, as on the daily drivers.
  dotfiles.linkMode = "outOfStore";

  home.stateVersion = "26.11";
}
