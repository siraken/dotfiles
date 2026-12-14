# The full workstation profile: `standard` plus the interactive tooling that
# every daily-driver machine shares (siraken-mbp, siraken-macmini, wsl-ubuntu,
# wsl-nixos). `siraken-mba` deliberately stays on `standard`.
#
# macOS-only additions live in `darwin.nix`.
{
  config,
  pkgs,
  lib,
  inputs,
  isWSL,
  ...
}:
{
  imports = [
    ./standard.nix
    inputs.op-shell-plugins.hmModules.default
    # programs (cross-platform)
    ../../programs/1password-shell-plugins
    ../../programs/awscli
    ../../programs/azure-cli
    ../../programs/emacs
    ../../programs/gcloud
    ../../programs/husky
    ../../programs/nano
  ];

  # Daily drivers always have the repo checked out at ~/dotfiles, so link repo
  # files out of the store and keep them editable in place.
  dotfiles.linkMode = lib.mkDefault "outOfStore";

  home = {
    sessionPath = (import ../../modules/path.nix { inherit lib pkgs; }).full;
    sessionVariables = (import ../../modules/variable.nix { inherit config lib pkgs; }).full;

    shellAliases =
      let
        aliases = import ../../modules/aliases.nix { inherit pkgs; };
      in
      aliases.full // lib.optionalAttrs isWSL aliases.wsl;
    packages =
      (import ../../modules/packages.nix { inherit pkgs; }).full
      ++ lib.optionals pkgs.stdenv.hostPlatform.isLinux [
        pkgs.gcc
        pkgs.libgcc
        pkgs.xdg-utils
      ];
  };
}
