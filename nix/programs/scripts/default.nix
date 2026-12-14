{ pkgs, ... }:
{
  home.packages = [
    (pkgs.writeShellApplication {
      name = "gco";
      runtimeInputs = with pkgs; [
        fzf
        git
        gnugrep
      ];
      text = builtins.readFile ./gco.sh;
    })

    (pkgs.writeShellApplication {
      name = "gd-select";
      runtimeInputs = with pkgs; [
        fzf
        ghq
      ];
      text = builtins.readFile ./gd-select.sh;
    })

    (pkgs.writeShellApplication {
      name = "gau";
      runtimeInputs = with pkgs; [
        coreutils
        git
      ];
      text = builtins.readFile ./gau.sh;
    })

    (pkgs.writeShellApplication {
      name = "nix-cache-push";
      runtimeInputs = with pkgs; [
        cachix
        coreutils
        curl
        gawk
        gnugrep
        gnused
        nix
      ];
      text = builtins.readFile ./nix-cache-push.sh;
    })
  ];
}
