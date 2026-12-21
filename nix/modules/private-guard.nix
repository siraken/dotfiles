# Refuses to activate a configuration that needs dotfiles-private when it was
# built against the empty stand-in (nix/private-stub).
#
# Built with the stand-in, such a host silently loses its private settings:
# SSH hosts, /etc/hosts entries, and, because Homebrew cleanup is on, every
# formula and cask that only dotfiles-private declares would be uninstalled.
# The check runs at activation, not evaluation, so CI still evaluates every
# configuration against the stand-in.
#
# Imported by nix-darwin hosts and known home-manager hosts; a host opts in
# with `dotfiles.private.required = true`.
{
  config,
  lib,
  options,
  inputs,
  ...
}:
let
  missing = config.dotfiles.private.required && (inputs.private.isStub or false);
  message = ''
    error: this configuration needs dotfiles-private, but it was built without it.
    Apply it with the switch app (nix run .#switch), which loads ~/dotfiles-private,
    or pass: --override-input private git+file://$HOME/dotfiles-private
  '';
  check = ''
    printf >&2 '\e[1;31m%s\e[0m' ${lib.escapeShellArg message}
    exit 1
  '';
in
{
  options.dotfiles.private.required = lib.mkOption {
    type = lib.types.bool;
    default = false;
    description = "Whether activating this configuration without dotfiles-private is an error.";
  };

  config =
    if options ? home.activation then
      {
        home.activation.checkDotfilesPrivate = lib.mkIf missing (
          lib.hm.dag.entryBefore [ "checkLinkTargets" ] check
        );
      }
    else
      {
        system.checks.text = lib.mkIf missing (lib.mkBefore check);
      };
}
