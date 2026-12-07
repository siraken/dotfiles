-- プロジェクトを開く: ghq のリポジトリを一覧から選び、そこを cwd にした
-- タブを開く。dir を渡すと選ばずに開く (`rex do open_project dir=...`)。
--
-- ghq list はリポジトリの中まで辿るので 0.5 秒ほどかかる。前回の一覧を
-- キャッシュしておいてすぐに出し、裏で ghq list を走らせて次回に備える。
-- そのため clone したばかりのリポジトリは 2 回目から一覧に出る。
-- refresh=true でキャッシュを使わず取り直す。list=true で一覧の件数と
-- 出どころを返すだけにする。

local util = require("actions._util")

-- rex.ui.pick に渡せる項目は 2,000 件まで。
local max_items = 2000

local home = os.getenv("HOME") or ""
local cache_dir = (os.getenv("XDG_CACHE_HOME") or (home .. "/.cache")) .. "/rex"
local cache_file = cache_dir .. "/ghq-list"

-- 書きかけのファイルを読まないよう、一時ファイルに書いてから mv する。
local refresh_script = 'mkdir -p "$1" && ghq list --full-path > "$2.$$" && mv "$2.$$" "$2"'
local refresh_argv = { "/bin/sh", "-c", refresh_script, "sh", cache_dir, cache_file }

local function read_cache()
  local f = io.open(cache_file, "r")
  if f == nil then
    return nil
  end
  local s = f:read("*a")
  f:close()
  return s
end

-- キャッシュがあればそれを返し、裏で更新する。無い (または refresh) なら
-- その場で取ってキャッシュに書く。
local function repository_list(refresh)
  local cached = not refresh and read_cache() or nil
  if cached ~= nil then
    -- action が返っても止まらないよう detach する。
    local _, err = rex.exec.start(refresh_argv, { env = { PATH = util.path }, detach = true })
    if err ~= nil then
      error("could not refresh the ghq list: " .. err, 0)
    end
    return cached, "cache"
  end
  util.read(refresh_argv)
  return util.must(read_cache(), "could not read " .. cache_file), "ghq"
end

local function pick_repository(refresh)
  local roots = util.lines(util.read({ "ghq", "root", "--all" }))
  local listing = repository_list(refresh)
  local items = {}
  for _, path in ipairs(util.lines(listing)) do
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
  args = { dir = "string?", refresh = "boolean?", list = "boolean?" },
  run = function(ctx, args)
    if args.list then
      local listing, source = repository_list(args.refresh == true)
      return { count = #util.lines(listing), source = source }
    end

    local dir = args.dir or pick_repository(args.refresh == true)
    if dir == nil then
      return
    end
    -- キャッシュは古いことがあるので、消えたリポジトリを開こうとしていないか見る。
    if not util.exec({ "/bin/test", "-d", dir }).ok then
      error(util.tildify(dir) .. " no longer exists", 0)
    end
    local w = util.must(rex.session.new_window({ layout = util.term({ cwd = dir }) }))
    rex.session.set_window_label({ window_id = w.window_id, label = dir:match("([^/]+)/?$") })
    return { window_id = w.window_id }
  end,
})

rex.bind("shift+cmd+o", "open_project")
