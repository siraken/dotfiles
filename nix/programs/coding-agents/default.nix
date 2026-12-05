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
    # apm: Agent Package Manager (Microsoft) - dependency manager for AI agents
    home.packages = lib.filter (p: p != null) [
      (agentPackage "apm" pkgs.llm-agents.apm)
      (agentPackage "copilot-cli" pkgs.llm-agents.copilot-cli)
      (agentPackage "cursor-agent" pkgs.llm-agents.cursor-agent)
      (agentPackage "grok" pkgs.llm-agents.grok)
      (agentPackage "muse-code" pkgs.llm-agents.muse-code)
    ];

    programs.mcp = {
      enable = true;
      # servers = { };
    };

    programs.claude-code = {
      enable = true;
      package = agentPackage "claude-code" pkgs.llm-agents.claude-code;
      enableMcpIntegration = true;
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
    };

    programs.antigravity-cli = {
      enable = true;
      package = agentPackage "antigravity-cli" pkgs.llm-agents.antigravity-cli;
      # Written to ~/.gemini/AGENTS.md, picked up through context.fileName below.
      context.AGENTS = instructions;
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
      };
    };
  };
}
