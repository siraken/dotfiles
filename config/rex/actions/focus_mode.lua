-- フォーカスモード: フォーカス中のペインをズームしてサイドバーを隠す。
-- もう一度押すと元に戻す。
--
-- pane.zoom と client.sidebar.toggle を続けて queue するだけだと、別々に
-- 切り替えたあとで入る/出るが逆転する。ズームは状態を読めるので、窓が
-- ズームしていなければ入り、していれば出る、と明示する。サイドバーは
-- 状態を読む手段が無くトグルしかないので、ズームが実際に変わったとき
-- だけトグルする (サイドバーを先に手で隠していると逆になる)。
--
-- sidebar=false でサイドバーには触らない。

local util = require("actions._util")

local function window_of(view, block_id)
  for _, w in ipairs(view.windows or {}) do
    if block_id == nil and w.window_id == view.active_window_id then
      return w
    end
    for _, layer in ipairs(w.layers or {}) do
      for _, b in ipairs(layer.blocks or {}) do
        if b.block_id == block_id then
          return w
        end
      end
    end
  end
end

rex.action({
  name = "focus_mode",
  title = "Toggle Focus Mode",
  category = "Layout",
  description = "フォーカス中のペインをズームしてサイドバーを隠す / 元に戻す",
  keywords = "focus zoom maximize sidebar distraction zen",
  args = { sidebar = "boolean?" },
  run = function(ctx, args)
    local view = util.must(rex.session.view({}))
    local w = window_of(view, ctx.block_id)
    if w == nil then
      error("could not find the focused pane's window", 0)
    end
    local entering = w.zoomed_block_id == nil
    local block_id = ctx.block_id or w.focused_block_id

    -- queue を先にする。アプリが受け付けなければここで error になり、
    -- ズームも変えずに終わる。queue した操作は run が失敗すると捨てられ
    -- るので、ズームに失敗してもサイドバーだけ動くことはない。
    if args.sidebar ~= false then
      rex.client.queue("client.sidebar.toggle")
    end
    util.must(rex.session.zoom_block({ block_id = block_id, zoom = entering }))
    return { focus = entering, block_id = block_id }
  end,
})

rex.bind("shift+cmd+f", "focus_mode")
