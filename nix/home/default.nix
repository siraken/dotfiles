# Every standalone home-manager configuration in this flake.
#
# - `siraken@<host>`: a known host. The name matches `$USER@$(hostname)`, so
#   on that host `home-manager switch --flake .` picks it without a name.
# - `siraken@<profile>-<system>`: a generic `base` / `standard` / `full`
#   profile for a host that has no entry of its own, e.g. a production server:
#     nix run home-manager/master -- switch \
#       --flake github:siraken/dotfiles#siraken@base-x86_64-linux
#
# The user is always `siraken`; only the host varies.
{
  inputs,
  userProfile,
}:
let
  inherit (inputs.nixpkgs) lib;

  systems = [
    "aarch64-darwin"
    "aarch64-linux"
    "x86_64-linux"
  ];

  mkHome = import ../lib/mk-home.nix { inherit inputs userProfile systems; };

  hosts = {
    siraken-mbp = {
      system = "aarch64-darwin";
      homeModule = ../hosts/siraken-mbp/home.nix;
    };
    siraken-macmini = {
      system = "aarch64-darwin";
      homeModule = ../hosts/siraken-macmini/home.nix;
    };
    wsl-nixos = {
      system = "x86_64-linux";
      homeModule = ../hosts/wsl-nixos/home.nix;
      isWSL = true;
    };
    siraken-mba = {
      system = "x86_64-linux";
      homeModule = ../hosts/siraken-mba/home.nix;
    };
    wsl-ubuntu = {
      system = "x86_64-linux";
      homeModule = ./wsl-ubuntu/home.nix;
      isWSL = true;
    };
  };

  profiles = [
    "base"
    "standard"
    "full"
  ];

  # A generic profile knows nothing about the host, so on Linux it assumes a
  # non-NixOS distribution (`targets.genericLinux`). Binary caches are not
  # set here: a user-level nix.conf is ignored with a warning per substituter
  # unless the user is trusted, so they go in the system nix.conf instead
  # (`nix run .#nix-cache-conf`, see README).
  genericModule = profile: system: {
    imports = [
      (./profiles + "/${profile}.nix")
    ]
    ++ lib.optionals (lib.hasSuffix "-linux" system) [
      { targets.genericLinux.enable = true; }
    ];
    # Generic profiles apply straight from GitHub without a local checkout, so
    # keep links pointing into the Nix store (overriding full.nix's mkDefault).
    dotfiles.linkMode = "store";
    home.stateVersion = "26.05";
  };
in
lib.mapAttrs' (
  host: cfg:
  lib.nameValuePair "${userProfile.username}@${host}" (mkHome {
    inherit (cfg) system;
    # Known hosts also load dotfiles-private (an empty stand-in unless the
    # switch apps override it). Generic profiles never do: they are applied
    # straight from GitHub by hosts that have no access to it.
    homeModule = {
      imports = [
        cfg.homeModule
        inputs.private.homeManagerModules.default
        ../modules/private-guard.nix
      ];
    };
    extraSpecialArgs.isWSL = cfg.isWSL or false;
  })
) hosts
// lib.listToAttrs (
  lib.concatMap (
    profile:
    map (
      system:
      lib.nameValuePair "${userProfile.username}@${profile}-${system}" (mkHome {
        inherit system;
        homeModule = genericModule profile system;
      })
    ) systems
  ) profiles
)
