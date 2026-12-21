# Empty stand-in for siraken/dotfiles-private, the flake's `private` input.
#
# CI, the flake updater and anyone applying a generic profile straight from
# GitHub evaluate against this, so nothing here ever needs access to the
# private repository. The switch apps in flake.nix replace it on a real machine
# with the local checkout (`--override-input private git+file://...`).
#
# Keep the outputs in step with the ones dotfiles-private exports.
{
  description = "Empty stand-in for siraken/dotfiles-private";

  outputs = _: {
    # Read by nix/modules/private-guard.nix to tell the stand-in from the real one.
    isStub = true;

    darwinModules.default = { };
    nixosModules.default = { };
    homeManagerModules.default = { };
  };
}
