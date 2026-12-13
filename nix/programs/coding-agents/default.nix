{
  config,
  lib,
  pkgs,
  userProfile,
  ...
}:
let
  # A host whose agents are installed elsewhere (e.g. through mise) takes only
  # the configuration below.
  installPackages = config.dotfiles.codingAgents.installPackages;
  agents = config.dotfiles.codingAgents.agents;
  # The package of agent `name`, or null where it is not installed.
  agentPackage =
    name: pkg: if installPackages && (agents == null || lib.elem name agents) then pkg else null;

  instructions = ''
    - Unless otherwise specified, always respond in 日本語.
    - My name is ${userProfile.nameJa} (${userProfile.nameKana}), or ${userProfile.name} in English.
    - `${userProfile.username}` is my username and `${userProfile.org}` is my primary organization name.
    - My default shell is zsh. Assume zsh syntax for shell commands, scripts, and one-liners.
    - When using current date/time, always reference accurate date/time using `date` command or similar methods.
    - If you don't know something or if something is unclear, don't force yourself to proceed with the task and communicate that to me clearly.
    - When working with projects, determine which package manager to use by checking lock files (package-lock.json, yarn.lock, pnpm-lock.yaml, etc.) and project configuration files first.
    - When suggesting commit messages, check recent commit history and user configuration for prefixes that might be automatically added by Git hooks, conventional commit tools, or user-defined templates. Only add prefixes if no automatic configuration is detected to avoid duplication.
    - When writing PR / Issue titles, descriptions, or comments, wrap any token starting with `@` (e.g. Sass `@use`, decorators, npm scopes) in backticks like `@hoge`, so it is not turned into a user mention.
    - When tests fail, implement proper solutions rather than quick fixes that merely make tests pass. If implementation approaches are unclear or multiple valid options exist, ask for guidance on the preferred approach.
    - Always explain your reasoning when making technical decisions or recommendations.
    - When providing code solutions, include relevant context and explain any trade-offs or considerations.
    - Don't rush to provide superficial solutions
    - Thoroughly confirm the existence of problems before addressing them
    - Don't dismiss user questions or concerns
  '';

  # The shared permission baseline, rendered per agent below.
  policy = import ./policy.nix;
  argv = lib.concatStringsSep " ";

  # MCP servers Claude Code already gets from its plugins (enabledPlugins in
  # home/.claude/settings.json). They are left out of its copy of the shared
  # list so the same tools do not show up twice.
  claudePluginMcpServers = [
    "discord"
    "figma"
    "linear"
    "playwright"
    "sentry"
    "slack"
    "supabase"
  ];

  # Codex rules (https://learn.chatgpt.com/docs/agent-configuration/rules),
  # checked at build time so a syntax error fails the build instead of
  # silently disabling every rule.
  codexRules = lib.concatStrings (
    map (
      c: ''prefix_rule(pattern = ${builtins.toJSON c}, decision = "prompt")'' + "\n"
    ) policy.askCommands
    ++ map (
      c: ''prefix_rule(pattern = ${builtins.toJSON c}, decision = "forbidden")'' + "\n"
    ) policy.denyCommands
  );
  codexRulesFile =
    pkgs.runCommand "dotfiles.rules"
      {
        nativeBuildInputs = [ pkgs.llm-agents.codex ];
        passAsFile = [ "rules" ];
        rules = codexRules;
      }
      ''
        export HOME="$TMPDIR" CODEX_HOME="$TMPDIR/codex"
        mkdir -p "$CODEX_HOME"
        cp "$rulesPath" "$out"
        codex execpolicy check --rules "$out" -- ${lib.escapeShellArgs (lib.head policy.denyCommands)} \
          | grep -q '"decision":"forbidden"'
      '';
in
{
  # ~/.claude/settings.json is merged from home/.claude/settings.json on every
  # switch rather than linked, so Claude Code's runtime writes stay out of the
  # repo. Kept out of `programs.claude-code.settings` on purpose - Claude Code
  # writes back to this file at runtime, which a nix-store copy could not accept.
  imports = [ ./claude-settings.nix ];

  options.dotfiles.codingAgents = {
    installPackages = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Install the coding agents themselves, not only their configuration.";
    };
    agents = lib.mkOption {
      type = lib.types.nullOr (lib.types.listOf lib.types.str);
      default = null;
      example = [ "claude-code" ];
      description = ''
        The agents to install, by package name (claude-code, codex,
        antigravity-cli, opencode, pi, apm, copilot-cli, cursor-agent, grok,
        muse-code); null installs all of them. Their configuration is written
        either way.
      '';
    };
  };

  config = {
    # cursor-agent, grok, muse-code and pi have no Home Manager MCP integration
    # and no managed permission settings (pi has none at all), so the shared
    # MCP list and policy do not reach them.
    # apm: Agent Package Manager (Microsoft) - dependency manager for AI agents
    home.packages = lib.filter (p: p != null) [
      (agentPackage "apm" pkgs.llm-agents.apm)
      (agentPackage "cursor-agent" pkgs.llm-agents.cursor-agent)
      (agentPackage "grok" pkgs.llm-agents.grok)
      (agentPackage "muse-code" pkgs.llm-agents.muse-code)
    ];

    # The MCP servers every agent shares: Codex, OpenCode, Antigravity and
    # Copilot through their `enableMcpIntegration`, Claude Code through
    # `programs.claude-code.mcpServers` below. No secrets here (public repo):
    # remote servers log in with OAuth per agent; a local server's token goes
    # in `env.<NAME>.file`.
    programs.mcp = {
      enable = true;
      servers = { };
    };

    programs.claude-code = {
      enable = true;
      package = agentPackage "claude-code" pkgs.llm-agents.claude-code;
      # The shared list minus the servers Claude Code's plugins already bring
      # (claudePluginMcpServers), transformed the way the module's own
      # integration does. Disabled servers are dropped rather than passed on:
      # the module would record them in settings.json, which claude-settings.nix
      # owns.
      enableMcpIntegration = false;
      mcpServers =
        lib.mapAttrs
          (
            name: server:
            lib.hm.mcp.transformMcpServer {
              inherit server;
              exclude = [ "enabled" ];
              extraTransforms = [
                lib.hm.mcp.addType
                (lib.hm.mcp.wrapEnvFilesCommand { inherit pkgs name; })
              ];
            }
          )
          (
            lib.filterAttrs (_: server: lib.hm.mcp.resolveEnabled server != false) (
              removeAttrs config.programs.mcp.servers claudePluginMcpServers
            )
          );
      context = instructions;
      agents = {
        # SOME_AGENT = '''';
      };
      # settings = {
      #   hooks = {
      #     PostToolUse = [ ];
      #     PreToolUse = [ ];
      #   };
      #   includeCoAuthoredBy = true;
      # };
    };

    programs.codex = {
      enable = true;
      package = agentPackage "codex" pkgs.llm-agents.codex;
      context = instructions;
      enableMcpIntegration = true;
      # Codex writes config.toml at runtime (trusted projects, features), so
      # the declared settings are merged into a writable file instead of
      # replacing it with a store link.
      mutableSettings = true;
    };

    # WORKAROUND: Codex reads ~/.codex/rules/*.rules but skips any entry that
    # is not a regular file (collect_policy_files() in
    # codex-rs/core/src/exec_policy.rs checks DirEntry::file_type().is_file(),
    # which does not follow links), so `programs.codex.rules`, which links the
    # file from the store, is silently ignored. Copy it instead. Drop this once
    # either side changes. The file gets its own name so default.rules, where
    # Codex appends commands approved permanently, stays writable.
    # Codex rules cover commands only; reading secretFiles is not restricted.
    home.activation.codexRules = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
      run install -D -m 0644 ${codexRulesFile} "${config.home.homeDirectory}/.codex/rules/dotfiles.rules"
    '';

    programs.github-copilot-cli = {
      enable = true;
      package = agentPackage "copilot-cli" pkgs.llm-agents.copilot-cli;
      context = instructions;
      enableMcpIntegration = true;
      # Not given the shared policy: of the settings the module documents, only
      # the URL lists (allowedUrls / deniedUrls) relate to permissions.
    };

    programs.antigravity-cli = {
      enable = true;
      package = agentPackage "antigravity-cli" pkgs.llm-agents.antigravity-cli;
      # Written to ~/.gemini/AGENTS.md, picked up through context.fileName below.
      context.AGENTS = instructions;
      enableMcpIntegration = true;
      # https://antigravity.google/docs/cli/permissions: deny > ask > allow.
      # read_file takes a path relative to a workspace root (no globs), so the
      # secret files are covered at the workspace root only; denying a read
      # also denies writing it.
      permissions = {
        allow = [ ];
        ask = map (c: "command(${argv c})") policy.askCommands;
        deny =
          map (f: "read_file(${f})") policy.secretFiles ++ map (c: "command(${argv c})") policy.denyCommands;
      };
      commands = { };
      settings = {
        context = {
          fileName = "AGENTS.md";
        };
        general = {
          preferredEditor = "nvim";
        };
        ide = {
          enabled = true;
        };
        privacy = {
          usageStatisticsEnabled = false;
        };
        security = {
          auth = {
            selectedType = "oauth-personal";
          };
        };
        ui = {
          theme = "GitHub";
        };
      };
    };

    programs.pi-coding-agent = {
      enable = true;
      package = agentPackage "pi" pkgs.llm-agents.pi;
      # Written to ~/.pi/agent/AGENTS.md.
      context = instructions;
    };

    programs.opencode = {
      enable = true;
      package = agentPackage "opencode" pkgs.llm-agents.opencode;
      context = instructions;
      enableMcpIntegration = true;
      # OpenCode 2 and herdr write cli.json at runtime (TUI changes, plugin
      # registration), so it stays theirs: what is declared here goes in a
      # separate layer, loaded through OPENCODE_CONFIG and
      # OPENCODE_CLI_CONFIG_CONTENT.
      mutableSettings = true;
      # OpenCode 2 reads cli.json; tui.json was OpenCode 1's.
      cli = {
        theme = {
          name = "tokyonight";
        };
      };
      settings = {
        "$schema" = "https://opencode.ai/config.json";
        formatter = {
          prettier = {
            disabled = true;
          };
        };
        # OpenCode 2 rules (https://opencode.ai/v2/docs/permissions), appended
        # after its built-in base policy; the last matching rule wins. `*`
        # also matches `/`, so `*.env` covers `.env` in any directory, and a
        # trailing ` *` also matches the bare command.
        permissions =
          lib.concatMap (f: [
            {
              action = "read";
              resource = "*${f}";
              effect = "deny";
            }
            {
              action = "edit";
              resource = "*${f}";
              effect = "deny";
            }
          ]) policy.secretFiles
          ++ map (c: {
            action = "shell";
            resource = "${argv c} *";
            effect = "ask";
          }) policy.askCommands
          ++ map (c: {
            action = "shell";
            resource = "${argv c} *";
            effect = "deny";
          }) policy.denyCommands;
      };
    };
  };
}
