-- Rex (Superlogical) の設定ファイル。ドキュメント:
--   https://www.superlogical.com/rex/docs (各ページは末尾に .md で Markdown)
--
-- Rex がファイルから読むのはキーバインド (rex.bind / rex.unbind)、モード
-- (rex.mode)、独自アクション (rex.action)、設定 (rex.set) など。フォント・
-- テーマ・サイドバーなどアプリの設定は macOS の defaults
-- (com.superlogical.rex) に保存され、このファイルでは扱わない。rex.on は
-- 設定ファイルでは呼ばれないので、イベント処理は `rex do` で動かす。
--
-- 確認とリロード (rex CLI は Rex Server.app に入っていて PATH には無い。
-- ~/Library/Application Support/com.superlogical.rex/RexServer/Versions/
-- Current/Rex Server.app/Contents/MacOS/rex):
--   rex config check ~/dotfiles/config/rex/init.lua
--   rex config reload
--   rex keymap
--   rex do ~/dotfiles/config/rex/init.lua --action NAME   (リロード前に試す)
--
-- 書き方:
--   rex.bind(KEY, ACTION[, ARGS])    ACTION は `rex -C <app> actions` の名前
--   rex.mode(NAME[, { exclusive = BOOL }])
--   KEY は "cmd+shift+r"、シーケンスは "ctrl+b>c"、モード内は "resize/h"

-- 既定のキー (メニューバーで確認できるもの) はそのまま使う。
--   分割: cmd+d / cmd+shift+d    フォーカス: cmd+opt+矢印, cmd+[ / cmd+]
--   移動: cmd+opt+shift+矢印     ズーム: cmd+shift+enter
--   セッション切替: cmd+k        コマンドパレット: cmd+shift+p
-- ペインのリサイズ・バランス・コピーモードには既定のキーが無いので、ここで足す。
--
-- hjkl を修飾キー付きで直接割り当てないのは、AeroSpace が alt+shift / ctrl+cmd /
-- alt+ctrl + hjkl を、macOS が cmd+opt+h (Hide Others) を先に持っていくため。
-- 代わりにモードに入ってから素の hjkl を押す。

-- リサイズモード: cmd+shift+r で入り、hjkl / 矢印で境界線を動かす。
-- exclusive にして、モード中に押し間違えたキーが端末へ流れないようにする。
-- pane.resize は repeats なので押しっぱなしで動き続ける。
rex.mode("resize", { exclusive = true })
rex.bind("cmd+shift+r", "client.mode.enter", { name = "resize" })

local directions = {
  h = "left",
  j = "down",
  k = "up",
  l = "right",
}
for key, direction in pairs(directions) do
  rex.bind("resize/" .. key, "pane.resize", { direction = direction })
  rex.bind("resize/" .. direction, "pane.resize", { direction = direction })
  -- 大文字 (shift) で細かく動かす。既定の幅は 5%。
  rex.bind("resize/shift+" .. key, "pane.resize", { direction = direction, amount = 1 })
end
rex.bind("resize/=", "pane.balance")
rex.bind("resize/escape", "client.mode.exit")
rex.bind("resize/enter", "client.mode.exit")
rex.bind("resize/q", "client.mode.exit")

-- コピーモード: スクロールバックを vim 風に辿って選択する。
rex.bind("cmd+shift+c", "pane.copy_mode.enter")

-- 独自アクション: actions/ の *.lua を 1 ファイル 1 アクションで読み込む。
-- ファイルを足すだけで済むようにして、アクションごとの変更が init.lua で
-- ぶつからないようにしている。_ で始まるファイルは共有ヘルパー。
-- require は init.lua のあるディレクトリから探すので、actions/ も
-- init.lua の隣に link する (nix/programs/rex/default.nix)。
-- リロードで Lua の状態が引き継がれても読み直されるよう、require の
-- キャッシュを先に捨てる。
for mod in pairs(package.loaded) do
  if mod:match("^actions%.") then
    package.loaded[mod] = nil
  end
end
local config_dir = debug.getinfo(1, "S").source:gsub("^@", ""):match("^(.*)/[^/]*$")
local listing = rex.exec({ "/bin/ls", config_dir .. "/actions/" })
if listing and listing.ok then
  for file in listing.stdout:gmatch("[^\n]+") do
    local name = file:match("^(%a[%w_]*)%.lua$")
    if name then
      require("actions." .. name)
    end
  end
end
