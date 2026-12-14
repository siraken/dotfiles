{
  description = "siraken's dotfiles configuration";

  nixConfig = { };

  inputs = {
    nixpkgs = {
      url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    };

    flake-parts = {
      url = "github:hercules-ci/flake-parts";
    };

    nix-darwin = {
      url = "github:nix-darwin/nix-darwin";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # No `inputs.nixpkgs.follows`: nixvim's CI builds the plugins against its
    # own pinned nixpkgs and pushes them to nix-community.cachix.org. nixpkgs
    # keeps most generated vimPlugins off Hydra (`meta.hydraPlatforms = [ ]`),
    # so following ours left them in no cache and rebuilt them locally.
    nixvim.url = "github:nix-community/nixvim";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # No `inputs.nixpkgs.follows`: upstream builds and caches against its own
    # pinned nixpkgs-unstable, so following ours changes every store path and
    # misses cache.numtide.com (codex then rebuilds from Rust source).
    llm-agents.url = "github:numtide/llm-agents.nix";

    git-hooks = {
      url = "github:cachix/git-hooks.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    git-personas = {
      url = "github:siraken/git-personas.nix";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };

    nixos-wsl = {
      url = "github:nix-community/NixOS-WSL";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixos-hardware = {
      url = "github:NixOS/nixos-hardware";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    op-shell-plugins = {
      url = "github:1Password/shell-plugins";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # dotfiles-private = {
    #   url = "git+ssh://git@github.com/siraken/dotfiles-private";
    # };
  };

  outputs =
    inputs@{
      self,
      flake-parts,
      nixpkgs,
      nix-darwin,
      nix-index-database,
      nixvim,
      home-manager,
      treefmt-nix,
      git-hooks,
      llm-agents,
      nixos-wsl,
      op-shell-plugins,
      # dotfiles-private,
      ...
    }:
    let
      userProfile = {
        username = "siraken";
        name = "Kento Shirasawa";
        nameJa = "白澤 賢斗";
        nameKana = "しらさわ けんと";
        email = "shirasawa@novalumo.com";
        org = "novalumo";
        signingKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAILlD3C6lBO9hb+JO/odNgS6D/jOqU4Bse4pvMd3VdZGL";
      };
      backupFileExtension = "hm-backup";

      # Function for creating app entries
      mkApp = pkgs: name: script: {
        type = "app";
        program = toString (pkgs.writeShellScript name script);
      };
    in
    flake-parts.lib.mkFlake { inherit inputs; } {
      imports = [
        inputs.treefmt-nix.flakeModule
        inputs.git-hooks.flakeModule
      ];

      systems = [
        "aarch64-darwin"
        "aarch64-linux"
        "x86_64-linux"
      ];

      perSystem =
        {
          pkgs,
          system,
          config,
          ...
        }:
        {
          treefmt = {
            projectRootFile = "flake.nix";
            programs.nixfmt.enable = true;
            programs.stylua = {
              enable = true;
              excludes = [
                # Lua fragments for nixvim __raw (not valid standalone Lua)
                "nix/programs/vim/git/gitsigns-on-attach.lua"
                "nix/programs/vim/lang/rustaceanvim-on-attach.lua"
                "nix/programs/vim/lua/keymap-file-info.lua"
              ];
            };
            programs.shfmt.enable = true;
            programs.oxfmt = {
              enable = true;
              # Only what Biome used to cover. oxfmt's own list also takes
              # Markdown and YAML, which mdformat / yamlfmt already own.
              includes = [
                "*.js"
                "*.ts"
                "*.mjs"
                "*.mts"
                "*.cjs"
                "*.cts"
                "*.jsx"
                "*.tsx"
                "*.json"
                "*.jsonc"
                "*.css"
              ];
              excludes = [
                # Claude Code owns this file's format (tab-indented); let it manage it.
                "**/.claude/settings.json"
              ];
            };
            programs.yamlfmt.enable = true;
            programs.mdformat = {
              enable = true;
              # Without it the YAML front matter of a skill (SKILL.md) is read
              # as a thematic break and a heading, and the metadata is lost.
              plugins = ps: [ ps.mdformat-frontmatter ];
            };
            programs.taplo.enable = true;
          };

          pre-commit.settings.hooks = {
            treefmt.enable = true;
            # Enforces the Git Commit Guidelines in AGENTS.md. A commit-msg
            # hook, so `nix flake check` (which runs the pre-commit stage) does
            # not run it.
            commit-msg = {
              enable = true;
              name = "conventional commit message";
              entry = toString (
                pkgs.writeShellScript "commit-msg" (builtins.readFile ./nix/git-hooks/commit-msg.sh)
              );
              stages = [ "commit-msg" ];
              # Show the over-50-characters warning, which does not fail.
              verbose = true;
            };
          };

          devShells.default = config.pre-commit.devShell;

          checks = {
            # Forces a full, pure evaluation of every configuration in this
            # flake. Producing the derivation paths is what does the work; the
            # string context is discarded so building this check never builds a
            # profile. It costs seconds and runs on every system, so a broken
            # module or a typo in any host fails CI even though the runner
            # cannot build the profiles themselves.
            eval-all = pkgs.writeText "eval-all-configurations" (
              nixpkgs.lib.concatMapStringsSep "\n" builtins.unsafeDiscardStringContext (
                [
                  self.darwinConfigurations.siraken-mbp.system.drvPath
                  self.darwinConfigurations.siraken-macmini.system.drvPath
                  self.nixosConfigurations.siraken-mba.config.system.build.toplevel.drvPath
                  self.nixosConfigurations.wsl-nixos.config.system.build.toplevel.drvPath
                ]
                ++ nixpkgs.lib.mapAttrsToList (_: home: home.activationPackage.drvPath) self.homeConfigurations
              )
            );

            # Real builds of the two small generic profiles for this system.
            # Unlike the full host closures below they fit on a GitHub-hosted
            # runner, so CI proves that `base` / `standard` actually build and
            # not only evaluate.
            home-base = self.homeConfigurations."${userProfile.username}@base-${system}".activationPackage;
            home-standard =
              self.homeConfigurations."${userProfile.username}@standard-${system}".activationPackage;
          }
          // nixpkgs.lib.optionalAttrs (system == "aarch64-darwin") {
            # Real system builds. A GitHub-hosted runner has 14 GB of disk and
            # one system closure is 12.4 GiB, so these only ever run locally
            # (`nix flake check` on the Mac); CI builds only the generic `base` /
            # `standard` home profiles above.
            siraken-mbp = self.darwinConfigurations.siraken-mbp.system;
            siraken-macmini = self.darwinConfigurations.siraken-macmini.system;
          };
        }
        // {
          apps =
            let
              homeManager = "${home-manager.packages.${system}.home-manager}/bin/home-manager";
              # nix-darwin / NixOS owns the OS layer and home-manager the user
              # environment; apply both, OS first.
              switchDarwinHost = host: ''
                set -e
                sudo darwin-rebuild switch --flake ${self}#${host}
                ${homeManager} switch -b ${backupFileExtension} --flake ${self}#${userProfile.username}@${host}
              '';
              switchNixosHost = host: ''
                set -e
                sudo nixos-rebuild switch --flake ${self}#${host}
                ${homeManager} switch -b ${backupFileExtension} --flake ${self}#${userProfile.username}@${host}
              '';
              switchHomeOnly = host: ''
                set -e
                ${homeManager} switch -b ${backupFileExtension} --flake ${self}#${userProfile.username}@${host}
              '';
            in
            {
              # Prints the binary cache settings for a system nix.conf. Used on a
              # non-NixOS Linux host, where home-manager does not touch Nix's
              # configuration (see README).
              nix-cache-conf =
                let
                  caches = import ./nix/modules/nix-cache-list.nix;
                in
                mkApp pkgs "nix-cache-conf" ''
                  echo "extra-substituters = ${nixpkgs.lib.concatStringsSep " " caches.substituters}"
                  echo "extra-trusted-public-keys = ${nixpkgs.lib.concatStringsSep " " caches.trusted-public-keys}"
                '';

              gc = mkApp pkgs "gc" ''
                nix store gc
              '';

              # Detect the current host and apply its OS layer (when managed here)
              # followed by its standalone home-manager configuration.
              switch = mkApp pkgs "switch" ''
                set -e
                host="$(uname -n)"
                host="''${host%%.*}"
                case "$host" in
                  siraken-mbp | siraken-macmini)
                    sudo darwin-rebuild switch --flake ${self}#"$host"
                    ${homeManager} switch -b ${backupFileExtension} --flake ${self}#${userProfile.username}@"$host"
                    ;;
                  siraken-mba | wsl-nixos)
                    sudo nixos-rebuild switch --flake ${self}#"$host"
                    ${homeManager} switch -b ${backupFileExtension} --flake ${self}#${userProfile.username}@"$host"
                    ;;
                  wsl-ubuntu)
                    ${homeManager} switch -b ${backupFileExtension} --flake ${self}#${userProfile.username}@"$host"
                    ;;
                  *)
                    echo "switch: unknown host '$host'; pass an explicit target or apply a generic profile" >&2
                    exit 1
                    ;;
                esac
              '';
            }
            // nixpkgs.lib.optionalAttrs (system == "aarch64-darwin") {
              mbp = mkApp pkgs "mbp" (switchDarwinHost "siraken-mbp");
              macmini = mkApp pkgs "macmini" (switchDarwinHost "siraken-macmini");
            }
            // nixpkgs.lib.optionalAttrs (system == "x86_64-linux") {
              mba = mkApp pkgs "mba" (switchNixosHost "siraken-mba");
              wsl-nixos = mkApp pkgs "wsl-nixos" (switchNixosHost "wsl-nixos");
              wsl-ubuntu = mkApp pkgs "wsl-ubuntu" (switchHomeOnly "wsl-ubuntu");
            };
        };

      flake = {
        darwinConfigurations = {
          "siraken-mbp" = import ./nix/hosts/siraken-mbp {
            inherit inputs userProfile;
          };
          "siraken-macmini" = import ./nix/hosts/siraken-macmini {
            inherit inputs userProfile;
          };
        };

        nixosConfigurations = {
          "wsl-nixos" = import ./nix/hosts/wsl-nixos {
            inherit inputs userProfile;
          };
          "siraken-mba" = import ./nix/hosts/siraken-mba {
            inherit inputs userProfile;
          };
        };

        # Standalone home-manager: known hosts (`siraken@<host>`) and generic
        # profiles (`siraken@<profile>-<system>`). See nix/home/default.nix.
        homeConfigurations = import ./nix/home { inherit inputs userProfile; };
      };
    };
}
