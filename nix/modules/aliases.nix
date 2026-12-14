# Shell aliases, split by home-manager profile like `packages.nix`.
#
# An alias lives in the same tier as the tool it calls, so a smaller profile
# never gets an alias that points at a command it does not install (e.g.
# `mr = mise run` without mise).
{ pkgs }:
let
  inherit (pkgs.lib) optionalAttrs;
  isDarwin = pkgs.stdenv.hostPlatform.isDarwin;
in
{
  base = {
    # Git
    g = "git";
    gs = "git status";

    # File operations
    cat = "bat";
    ll = "eza -l -g --icons --sort=type";
    lla = "ll -a";
    fzf = "fzf --preview 'bat --color=always --style=numbers {}'";
    cls = "clear";
    md = "mkdir";

    # Date/Time
    datetime = "date '+%Y-%m-%d %H:%M:%S'";

    # Misc
    mrm = "touch README.md";
  }
  // optionalAttrs isDarwin {
    ii = "open";
  };

  standard = {
    # Mise
    mr = "mise run";

    # AI tools (`programs/coding-agents` lives in the `standard` profile)
    cc = "claude";
    ccd = "claude --dangerously-skip-permissions";
    oc = "opencode";
    cx = "codex";
  };

  full = {
    # Editors
    ee = "emacsclient -nw";
    emacsd = "emacs --daemon";

    # PHP/Laravel
    sail = "[ -f sail ] && sh sail || sh vendor/bin/sail";
    dep = "[ -f dep ] && sh dep || sh vendor/bin/dep";

    # Language shortcuts
    rb = "ruby";
    py = "python";
    n = "node";
    gpp = "g++";

    # Go
    gopj = "cd $GOPATH/src/github.com/";

    # Rust
    rustrepl = "evcxr";

    # DevOps
    tf = "terraform";
    act = "act --container-architecture linux/amd64";
  };

  # WSL hosts only (applied by the `full` profile when `isWSL`). The Windows
  # binaries reach the 1Password desktop app: its SSH agent and CLI
  # integration, which the Linux side cannot use directly.
  wsl = {
    ssh = "ssh.exe";
    op = "op.exe";
  };
}
