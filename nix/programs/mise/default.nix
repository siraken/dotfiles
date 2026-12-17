{ ... }:
{
  programs.mise = {
    enable = true;
    globalConfig = {
      tools = {
        usage = "latest";
      };

      settings = {
        # On NixOS mise defaults to all_compile = true (build node, python,
        # ruby, … from source) and does not detect nix-ld. Every NixOS host
        # here enables nix-ld (nix/modules/nixos/nix-ld.nix), so use the
        # prebuilt binaries. This is already the default everywhere else.
        all_compile = false;
        idiomatic_version_file_enable_tools = [ ];
        status = {
          missing_tools = "if_other_versions_installed";
          show_env = false;
          show_tools = false;
        };
      };
    };
  };
}
