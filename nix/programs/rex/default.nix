# Rex (https://rex.superlogical.com) は nixpkgs にも Homebrew cask にもないので、
# アプリ本体は手で入れる (nixpkgs の `rex` は同名の別物)。ここでは設定ファイルを
# リポジトリから link するだけ。Rex は XDG_CONFIG_HOME を見るので macOS でも
# ~/.config/rex/init.lua になる。init.lua は隣の actions/ を require で読むので、
# ディレクトリごと隣に置く。
{ mkRepoLink, ... }:
{
  home.file.".config/rex/init.lua".source = mkRepoLink "config/rex/init.lua";
  home.file.".config/rex/actions".source = mkRepoLink "config/rex/actions";
}
