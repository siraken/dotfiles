-- 開発用レイアウト: 左にエディタ、右上にコーディングエージェント、右下に
-- シェルを並べたタブを開く。ディレクトリはフォーカス中のターミナルの
-- カレントディレクトリ (dir= で指定もできる)。
--
-- エディタとエージェントは command ではなく initial_input で打ち込む。
-- 終了してもペインが閉じずシェルに戻るので、そのまま開き直せる。

local util = require("actions._util")

rex.action({
  name = "dev_layout",
  title = "Open Dev Layout",
  category = "Projects",
  description = "エディタ・エージェント・シェルを並べたタブを今のディレクトリで開く",
  keywords = "layout editor nvim claude agent workspace",
  args = { dir = "string?", editor = "string?", agent = "string?", ratio = "number?" },
  run = function(ctx, args)
    local dir = args.dir or util.cwd(ctx)
    if dir == nil then
      error("could not tell the focused terminal's directory; pass dir=", 0)
    end
    local editor = args.editor or "nvim"
    local agent = args.agent or "claude"

    local w = util.must(rex.session.new_window({
      layout = rex.layout.horizontal(
        args.ratio or 0.6,
        util.term({ cwd = dir, initial_input = editor .. "\r" }),
        rex.layout.vertical(0.6, util.term({ cwd = dir, initial_input = agent .. "\r" }), util.term({ cwd = dir }))
      ),
    }))
    rex.session.set_window_label({ window_id = w.window_id, label = dir:match("([^/]+)/?$") })
    return { window_id = w.window_id, block_ids = w.block_ids }
  end,
})

rex.bind("shift+cmd+l", "dev_layout")
