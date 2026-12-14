{ mkRepoLink, ... }:
{
  xdg.configFile."husky/init.sh".source = mkRepoLink "config/husky/init.sh";
}
