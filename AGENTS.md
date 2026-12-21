# siraken/dotfiles

## Commands

### Environment Setup

```bash
# Install Nix
curl -sSfL https://artifacts.nixos.org/nix-installer | sh -s -- install --enable-flakes

# The OS layer (nix-darwin / NixOS) and the user environment (standalone
# home-manager) are applied separately, OS first.

# Install nix-darwin (macOS only)
cd dotfiles
sudo nix run nix-darwin#darwin-rebuild -- switch --flake .#siraken-mbp

# Any known host: detect hostname and apply OS layer (when managed) then home-manager
nix run .#switch

# macOS: both layers at once (`nix run .#macmini` for the Mac mini)
nix run .#mbp

# macOS: one layer at a time. By hand, pass the dotfiles-private checkout
# yourself (the switch apps above do it for you; see "Private configuration")
sudo darwin-rebuild switch --flake .#siraken-mbp --override-input private git+file://$HOME/dotfiles-private
home-manager switch -b hm-backup --flake .#siraken@siraken-mbp --override-input private git+file://$HOME/dotfiles-private

# NixOS: both layers at once (`nix run .#mba`, `nix run .#wsl-nixos`) or one at a time
sudo nixos-rebuild switch --flake .#wsl-nixos --override-input private git+file://$HOME/dotfiles-private
home-manager switch -b hm-backup --flake .#siraken@wsl-nixos --override-input private git+file://$HOME/dotfiles-private

# Try the siraken-mba desktop in QEMU (see nix/hosts/siraken-mba/vm.nix)
nixos-rebuild build-vm --flake .#siraken-mba && ./result/bin/run-siraken-mba-vm

# First run on a host without the home-manager CLI yet
nix run home-manager/master -- switch -b hm-backup --flake .#siraken@wsl-nixos

# For WSL/Ubuntu (home-manager only, no system-level changes)
home-manager switch -b hm-backup --flake .#siraken@wsl-ubuntu

# Any other host, without cloning (generic profile: base / standard / full)
nix run home-manager/master -- switch --flake github:siraken/dotfiles#siraken@base-x86_64-linux

# Garbage collection
nix store gc
```

### Development

```bash
# Format all files (Nix, Lua, Shell, JSON, YAML, Markdown)
nix fmt

# Enter development shell (also installs pre-commit hooks via git-hooks.nix)
nix develop
```

## Architecture

Personal dotfiles management system combining Nix and declarative configuration management.

### Flake Structure

- `flake.nix` - Main flake configuration using flake-parts with multiple system profiles:
  - `siraken-mbp` - Full macOS configuration (MacBook Pro, primary)
  - `siraken-macmini` - Minimal macOS configuration (Mac mini)
  - `siraken@<host>` / `siraken@<profile>-<system>` - standalone home-manager configurations (see `nix/home/default.nix`)
  - `wsl-nixos` - WSL/NixOS system configuration
  - `siraken-mba` - MacBook Air (Early 2014) system configuration (replaced its Omarchy install)

### Key Components

**System Management (macOS)**:

- `nix/hosts/<hostname>/default.nix` - System-level settings per host (e.g., `siraken-mbp`, `siraken-macmini`)
- `nix/hosts/<hostname>/home.nix` - User environment configuration per host

**Modular Configuration**:

- `nix/programs/` - Per-program Nix modules (one `default.nix` each)
- `nix/programs/hyprland/` - User side of the `siraken-mba` Hyprland desktop (bar, launcher, notifications and the tools its bindings call); its config is `config/hypr/`. The OS side is `nix/hosts/siraken-mba/desktop.nix`.
- `nix/services/` - Service modules. Everything under `nix/services/darwin/` (AeroSpace, JankyBorders, Sketchybar) is a nix-darwin module imported by `nix/modules/darwin/workstation.nix`; home-manager never manages the window manager.
- `nix/home/profiles/` - Layered home-manager profiles: `base` (production / SSH-only hosts) ⊂ `standard` ⊂ `full` (daily drivers), plus `darwin` (macOS-only additions). Hosts import one of them instead of listing programs.
- `nix/home/default.nix` - Registry of every standalone home-manager configuration: `siraken@<host>` for known hosts and `siraken@<profile>-<system>` for generic ones, all built with `nix/lib/mk-home.nix`. nix-darwin / NixOS hosts do not embed home-manager; their user environment is always this standalone entry.
- `nix/home/<name>/` - Home module of a host that has no system configuration here (e.g. `wsl-ubuntu`)
- `nix/lib/` - Configuration builders: `mk-darwin-host.nix`, `mk-nixos-host.nix`, `mk-home.nix` (standalone home-manager)
- `nix/modules/` - Shared modules: `nixos/zsh.nix` (zsh as the login shell on every NixOS host, imported by `mk-nixos-host.nix`; macOS keeps Apple's `/bin/zsh` and home-manager-only hosts switch with `chsh` by hand), `nixos/nix-ld.nix` (nix-ld on every NixOS host, so the prebuilt binaries mise installs can run), `packages.nix` and `aliases.nix` (split into `base` / `standard` / `full` tiers, each consumed by the matching profile), shells, paths, variables, binary caches (`nix-cache-list.nix`, applied by the OS-level `nix-caches.nix`; home-manager never writes Nix's configuration — on a non-NixOS Linux host the caches go in the system nix.conf via `nix run .#nix-cache-conf`), `darwin/base.nix` (every Mac: nix, SSH, no sleep) and `darwin/workstation.nix` (a Mac you sit in front of: macOS defaults, keyboard, fonts, window manager), `home/nixos-host.nix` (what home-manager used to inherit from NixOS), mk-repo-link. nix-index + comma belong to the `standard` home-manager profile, not the OS layer.
- `config/` - Native config files mirroring `~/.config` (e.g. `config/ghostty/config`, `config/nano/nanorc`)
- `home/` - Native config files mirroring `~` for non-XDG paths (e.g. `home/.claude/settings.json`)

**Code Quality**:

- treefmt-nix with flake-parts module for multi-language formatting (nixfmt, stylua, shfmt, oxfmt, yamlfmt, mdformat)
- git-hooks.nix for pre-commit hook that runs treefmt on staged files

**Symlink Management**:

- Native config files in `config/` and `home/` are linked into place via the shared `mkRepoLink` helper (`nix/modules/home/mk-repo-link.nix`). Where they point is set by `dotfiles.linkMode`:
  - `outOfStore` (set by the `full` profile): symlinks into the checkout at `~/dotfiles`, editable in place without a rebuild.
  - `store` (the default, used by `base` / `standard`): the copy of the flake source in the Nix store, so a host can apply the flake straight from GitHub without cloning it.
- Tools whose generated file is owned by home-manager pull the repo file in instead of being replaced wholesale: ghostty `config-file`, kitty `include`, git `includes`, shells `source`, vim `source`. They take the path from the `repoPath` helper, never a hard-coded `~/dotfiles/...`, so they follow `dotfiles.linkMode` too.
- Host-varying / generated bits stay in Nix (identity & signing, gpg, font-size, lib-generated ignores, shell integration).
- nixvim and shell-integration tools (atuin, direnv, starship, etc.) remain fully Nix-managed.
- Exception: `home/.claude/settings.json` is **not** linked. It is the declarative base (plus the deny / ask lists generated from `policy.nix`) that `nix/programs/coding-agents/claude-settings.nix` merges into a regular `~/.claude/settings.json` on every switch (three-way, `merge-settings.jq`), so what Claude Code and other tools write at runtime (auto mode notes, hooks, `/config` changes, backups) stays in `~/.claude` and never reaches this public repo. Edit the repo file and switch to change a declared setting.

**Private configuration (`private` input)**:

- Anything that must not appear in this public repository (SSH hosts, client tooling installed through Homebrew, git personas) lives in the private `siraken/dotfiles-private` flake. Its `darwinModules.default` / `nixosModules.default` / `homeManagerModules.default` are imported by `mk-darwin-host.nix`, `mk-nixos-host.nix` and the known hosts in `nix/home/default.nix`; generic profiles never load it.
- The locked `private` input is `nix/private-stub`, an empty flake with the same outputs. CI, the flake updater and `nix run github:...` only ever see it, so nothing here needs access to the private repository. Keep its outputs in step with dotfiles-private.
- The switch apps replace it with the local checkout (`--override-input private git+file://$DOTFILES_PRIVATE`, `~/dotfiles-private` by default). It is read from disk, so no SSH agent or GitHub token is involved, even under `sudo`. Do not lock the GitHub URL instead: CI and the updater cannot fetch it.
- A host that depends on it sets `dotfiles.private.required = true` (`nix/modules/private-guard.nix`); activating it against the stand-in then fails instead of silently dropping private settings — with Homebrew cleanup on, that would uninstall what only dotfiles-private declares. The check runs at activation, so evaluation against the stand-in still passes. NixOS hosts have no such check (a failing NixOS activation script does not stop the switch).

**Per-persona git config (`secrets.toml`)**:

- The mechanism itself lives in [git-personas.nix](https://github.com/siraken/git-personas.nix), a flake input exposing a home-manager module. `nix/programs/git/default.nix` only imports it and sets `programs.gitPersonas.personasFile`; do not add generator scripts back here.
- The personas file is provided by dotfiles-private, which sets `personasFile`; `secrets.toml` in this checkout (git-ignored) is only the fallback for a host that does not load it. Either file (schema in `secrets.example.toml`) lists `gitPersonas` entries of `{ dir, configFile }` plus the optional `credentialHosts` and `env`. The file is TOML; JSON is not accepted.
- It is **never read during evaluation**. Activation scripts regenerate `~/.config/git.custom/personas.gitconfig` and the per-persona `.envrc` files on every switch; the generated include is appended with `mkAfter` so persona overrides win over the shared config — git ignores a missing include path.
- `credentialHosts` empties the credential helper list for those hosts globally, and the per-persona body puts it back, so a stored token is reachable only from `~/repos/<dir>/`. Cloning *into* that directory still works (git re-reads its config once the repository exists); cloning from anywhere else prompts.
- `env` is written to `~/repos/<dir>/.envrc` for tools that key off a host, such as `GITLAB_HOST` for glab. An `.envrc` the module did not write is never overwritten.
- Evaluation therefore stays pure: **no `--impure` flag is needed anywhere**. Do not reintroduce `builtins.readFile` / `builtins.pathExists` on paths outside the flake; under pure evaluation they fail silently and produce a different system than the one CI checked.
- The per-persona bodies (`~/.config/git.custom/<configFile>`) come from dotfiles-private as well; on a host without it they are maintained by hand.

### Configuration Coverage

Manages 40+ tool configurations across multiple categories:

- **Editors**: Neovim (via [Nixvim](https://github.com/nix-community/nixvim)), Vim, Helix, Zed
- **Shells**: Bash, Zsh
- **Terminals**: Kitty, WezTerm, Ghostty
- **Window Managers**: AeroSpace, Sketchybar, JankyBorders (macOS); Hyprland, Waybar, swaync, swayosd, wlogout, rofi (`siraken-mba`)
- **Dev Tools**: Git, GitUI, Zellij, Yazi, Direnv, Starship, Mise, Difftastic, Fzf, gh-dash, Lazydocker, Bat, Bottom, Fastfetch, Zoxide, AWS CLI, Google Cloud CLI, Azure CLI
- **Security**: 1Password Shell Plugins
- **Media**: Spotify-player, yt-dlp
- **AI Agents**: Claude Code, Antigravity CLI, Codex, OpenCode, APM
- **Networking**: Tailscale (`siraken-mba`)

### Target Architectures

- `aarch64-darwin` - Apple Silicon Macs (primary)
- `x86_64-linux` - WSL/Ubuntu, NixOS and the MacBook Air
- `aarch64-linux` - Generic home-manager profiles

## Important Files

- `nix/programs/` - Per-program Nix modules (one `default.nix` each)
- `config/` - Native config files mirroring `~/.config` (out-of-store linked)
- `home/` - Native config files mirroring `~` for non-XDG paths (e.g. `home/.claude/settings.json`)
- `nix/programs/coding-agents/` - Coding agent configurations (Claude Code, Antigravity CLI, Codex, OpenCode, APM)
  - Shared across agents: the instructions (`instructions` in `default.nix`), the MCP servers (`programs.mcp.servers`; Claude Code gets the list minus the servers its plugins already provide) and the permission baseline (`policy.nix`, rendered into each agent's format). Add to these rather than to one agent's config; Claude Code's allow list is the one Claude-only extra.

## Git Commit Guidelines

- Write all commit messages in English
- Follow Conventional Commits format: `type(scope): description`
- Common types: feat, fix, docs, style, refactor, test, chore
- Use imperative mood (e.g., "Add feature" not "Added feature")
- Keep subject line under 50 characters
- Separate subject from body with blank line if needed
- A `commit-msg` hook (`nix/git-hooks/commit-msg.sh`, installed by `nix develop`) enforces the format, rejects subjects over 72 characters and warns over 50. Merge, revert, `fixup!` / `squash!` / `amend!` and `flake.lock: Update` messages pass unchanged.

## Agent Rules

### Verifying Changes

- Use the `verify-dotfiles` skill (distributed from [siraken/skills](https://github.com/siraken/skills); install with `apm install -g siraken/skills`) to check that a change reaches the generation and the running machine. Run its `scripts/hmcheck` from inside this checkout; it evaluates only, never builds unless asked and never switches.

### Command Execution

- **Never pipe nix-darwin or home-manager commands**: Commands like `darwin-rebuild`, `home-manager switch`, and `home-manager/...` must NOT be piped to other commands. Piping causes these commands to terminate prematurely without completing properly.

```bash
# Bad - Do NOT do this
darwin-rebuild switch --flake .#siraken-mbp | tee output.log
home-manager switch --flake .#siraken@wsl-ubuntu | cat

# Good - Run commands directly
darwin-rebuild switch --flake .#siraken-mbp
home-manager switch --flake .#siraken@wsl-ubuntu
```

### Public Repository

- This repository is **public**. Never commit information about private projects, clients or other machines' runtime state, not even as file names or locations. When a file is written by tools at runtime, read its diff before committing it (see the `home/.claude/settings.json` exception above).

### Workarounds

- A workaround for an upstream bug (an overlay, `doCheck = false`, a pinned input, a patch) starts its comment with `WORKAROUND:`, says what breaks without it, links the upstream issue or PR when there is one, and says when it can be removed ("Drop this once ..."). `grep -rn WORKAROUND nix` then lists everything that should be revisited after a `flake.lock` update.

### Known Pitfalls

- **Nerd Font glyphs in the Private Use Area (U+E000–U+F8FF) can be silently dropped** when an agent writes a file. Planes 15/16 (U+F0000 and up) survive, so the loss is easy to miss; the build still passes and the icon is just blank at runtime. Write glyphs as escapes instead of literal characters — Lua (LuaJIT 2.1): `"\u{f057}"`, Nix: `builtins.fromJSON ''"\uf0da"''` (see `nix/programs/vim/`). After editing a file that embeds literal glyphs, check that they are still there:

  ```bash
  python3 -c 'import sys, pathlib; t = pathlib.Path(sys.argv[1]).read_text(); print(sorted({hex(ord(c)) for c in t if 0xe000 <= ord(c) <= 0xf8ff or ord(c) >= 0xf0000}))' path/to/file
  ```

- **Sketchybar measures a label by its ink**, so characters without ink at either end of a label are dropped: plain spaces, and also NBSP (U+00A0), FIGURE SPACE (U+2007) and the Braille blank (U+2800). Swapping in another blank character does not help. To indent, strip the leading spaces and convert them to `label.padding_left` (Hack is monospaced with a 0.6 em advance: 7.2 px per character at 12 pt).
