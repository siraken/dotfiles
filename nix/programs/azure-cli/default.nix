# Azure CLI. Home Manager has no module for it, so this one only installs the
# package; `az login` and `az config` keep writing to ~/.azure, which stays
# outside the repo.
#
# Extensions belong in `pkgs.azure-cli.withExtensions [ ... ]` rather than
# `az extension add`, so they are pinned with the rest of the flake.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.dotfiles.azureCli;
in
{
  options.dotfiles.azureCli.enable = lib.mkEnableOption "the Azure CLI" // {
    default = true;
  };

  config = lib.mkIf cfg.enable {
    home.packages = [ pkgs.azure-cli ];
  };
}
