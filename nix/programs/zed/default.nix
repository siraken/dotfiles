# Zed's settings live in `config/zed/settings.json`, linked into place with
# `mkRepoLink` rather than generated from `userSettings`. Zed rewrites that file
# itself (its settings UI, and the migrations behind "Your settings are out of
# date"); it resolves the symlink before writing, so with the out-of-store link
# those writes land in the checkout and show up in `git diff`.
{ mkRepoLink, ... }:
{
  programs.zed-editor.enable = true;

  xdg.configFile."zed/settings.json".source = mkRepoLink "config/zed/settings.json";
}
