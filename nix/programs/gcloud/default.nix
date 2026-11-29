# Google Cloud CLI. Home Manager has no module for it, so this one only
# installs the package; `gcloud auth login` and `gcloud config` keep writing
# to ~/.config/gcloud, which stays outside the repo.
#
# The SDK lives in the read-only Nix store, so `gcloud components install`
# cannot add anything at runtime: list extra components here instead
# (`nix eval nixpkgs#google-cloud-sdk.components --apply builtins.attrNames`).
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.dotfiles.gcloud;
in
{
  options.dotfiles.gcloud.enable = lib.mkEnableOption "the Google Cloud CLI" // {
    default = true;
  };

  config = lib.mkIf cfg.enable {
    home.packages = [
      (pkgs.google-cloud-sdk.withExtraComponents (
        with pkgs.google-cloud-sdk.components;
        [
          # Cloud Run: `gcloud run deploy` / `jobs` / `--source` builds are in
          # the core SDK. These add the rest.
          # `gcloud beta run ...`, where newer Cloud Run features land first.
          beta
          # `gcloud run services proxy`: reach a private service on localhost.
          cloud-run-proxy
        ]
      ))
    ];
  };
}
