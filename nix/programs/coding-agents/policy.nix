# The permission baseline every coding agent shares. default.nix renders it
# into each agent's own format (and claude-settings.nix into Claude Code's
# settings.json); what an agent's mechanism cannot express is noted there.
#
# Agent-specific extras, such as Claude Code's allow list, stay in that agent's
# own configuration.
{
  # Files an agent must neither read nor edit, by file name.
  secretFiles = [
    ".env"
    ".env.local"
    ".env.production"
    ".dev.vars"
    "id_rsa"
    "id_ed25519"
  ];

  # Commands that need confirmation every time, as argv prefixes.
  askCommands = [
    [ "sudo" ]
    [ "rm" ]
    [ "curl" ]
    [ "wget" ]
    [ "bunx" ]
    [ "pnpx" ]
    [
      "pnpm"
      "dlx"
    ]
    [
      "yarn"
      "dlx"
    ]
    [ "pipx" ]
    [
      "deno"
      "run"
    ]
    [ "psql" ]
    [ "mysql" ]
    [ "mongod" ]
  ];

  # Commands that are refused outright, as argv prefixes.
  denyCommands = [
    [
      "pip"
      "install"
    ]
    [
      "pip3"
      "install"
    ]
    [
      "python"
      "-m"
      "pip"
      "install"
    ]
    [
      "python3"
      "-m"
      "pip"
      "install"
    ]
  ];
}
