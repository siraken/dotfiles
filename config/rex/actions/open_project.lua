-- プロジェクトを開く: ghq のリポジトリを一覧から選び、そこを cwd にした
-- タブを開く。dir を渡すと選ばずに開く (`rex do open_project dir=...`)。

local util = require("actions._util")

-- rex.ui.pick に渡せる項目は 2,000 件まで。
local max_items = 2000

local function pick_repository()
  local roots = util.lines(util.read({ "ghq", "root", "--all" }))
  local items = {}
  for _, path in ipairs(util.lines(util.read({ "ghq", "list", "--full-path" }))) do
    if #items >= max_items then
      break
    end
    -- ルートを除いた host/owner/repo のうち owner/repo を見出しにする。
    local rel = path
    for _, root in ipairs(roots) do
      if path:sub(1, #root + 1) == root .. "/" then
        rel = path:sub(#root + 2)
        break
      end
    end
    items[#items + 1] = {
      id = path,
      title = rel:match("([^/]+/[^/]+)$") or rel,
      subtitle = util.tildify(path),
      icon = "folder",
    }
  end
  return rex.ui.pick({
    title = "Open project",
    placeholder = "Filter repositories",
    items = items,
  })
end

rex.action({
  name = "open_project",
  title = "Open Project…",
  category = "Projects",
  description = "ghq のリポジトリを選んで、そこで新しいタブを開く",
  keywords = "ghq repository repo cd",
  args = { dir = "string?" },
  run = function(ctx, args)
    local dir = args.dir or pick_repository()
    if dir == nil then
      return
    end
    local w = util.must(rex.session.new_window({ layout = util.term({ cwd = dir }) }))
    rex.session.set_window_label({ window_id = w.window_id, label = dir:match("([^/]+)/?$") })
    return { window_id = w.window_id }
  end,
})

rex.bind("shift+cmd+o", "open_project")
