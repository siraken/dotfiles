{ mkRepoLink, ... }:
{
  xdg.configFile."nano/nanorc".source = mkRepoLink "config/nano/nanorc";
}
