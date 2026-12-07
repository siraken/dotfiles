-- Git のブランチを切り替える / 作る: フォーカス中のターミナルのリポジトリ
-- のブランチを新しい順に並べ、選んだものに git switch する。一覧に無い
-- 名前を打ち込むと git switch -c でその名前のブランチを作る。リモートに
-- しか無いブランチを選ぶと、git switch が追跡ブランチを作る。
--
-- 前面がシェルならコマンドをプロンプトに打ち込む (プロンプトと履歴に
-- 残る)。エディタやエージェントが前面のときは打ち込むと入力を壊すので、
-- 裏で git を実行する。
--
-- branch= を渡すと選ばずに切り替え、create=true で作成する。list=true で
-- 一覧を返すだけにする。

local util = require("actions._util")

local unpack = table.unpack or unpack

local shells = { zsh = true, bash = true, fish = true, sh = true, nu = true }

local function git(dir, ...)
  return util.read({ "git", "-C", dir, ... }):gsub("%s+$", "")
end

local function branch_items(dir)
  -- 末尾の空白は git() が削るので、空になりうる %(HEAD) は先頭に置く。
  local out = git(
    dir,
    "for-each-ref",
    "--sort=-committerdate",
    "--format=%(HEAD)%09%(refname)%09%(refname:short)%09%(committerdate:relative)",
    "refs/heads",
    "refs/remotes"
  )
  local refs = {}
  for _, line in ipairs(util.lines(out)) do
    local head, ref, short, date = line:match("^([^\t]*)\t([^\t]*)\t([^\t]*)\t(.*)$")
    if ref and not ref:match("/HEAD$") then
      refs[#refs + 1] = { head = head, ref = ref, short = short, date = date }
    end
  end

  -- ローカルのブランチを先に (新しい順)、リモートにしか無いものを後に
  -- 並べる。ローカルにあるブランチのリモート側は重ねて出さない。
  local items, seen = {}, {}
  for _, prefix in ipairs({ "refs/heads/", "refs/remotes/" }) do
    for _, r in ipairs(refs) do
      if r.ref:sub(1, #prefix) == prefix then
        local name, remote = r.short, nil
        if prefix == "refs/remotes/" then
          remote, name = r.short:match("^([^/]+)/(.+)$")
        end
        if name and not seen[name] then
          seen[name] = true
          items[#items + 1] = {
            id = name,
            title = r.head == "*" and (name .. " (current)") or name,
            subtitle = remote and ("on " .. remote .. " only") or nil,
            detail = r.date,
            icon = "branch",
          }
        end
      end
    end
  end
  return items
end

local function shell_in_front(ctx)
  local p = rex.block.call(util.terminal, "process", { block_id = ctx.block_id })
  local fg = p and p.foreground
  local name = fg and (fg.name or ""):match("([^/]+)$")
  return name ~= nil and shells[name] == true
end

local function quote(s)
  return "'" .. s:gsub("'", "'\\''") .. "'"
end

rex.action({
  name = "git_branch",
  title = "Git: Switch Branch…",
  category = "Git",
  description = "ブランチを選んで切り替える。一覧に無い名前を入れると作る",
  keywords = "git branch switch checkout create new",
  args = { branch = "string?", create = "boolean?", list = "boolean?" },
  run = function(ctx, args)
    local dir = util.cwd(ctx)
    if dir == nil then
      error("could not tell the focused terminal's directory", 0)
    end
    local top = util.exec({ "git", "-C", dir, "rev-parse", "--show-toplevel" })
    if not top.ok then
      error(util.tildify(dir) .. " is not in a Git repository", 0)
    end
    local repo = top.stdout:gsub("%s+$", "")

    if args.list then
      return { items = branch_items(repo) }
    end

    local branch, create = args.branch, args.create == true
    if branch == nil then
      local picked = rex.ui.pick({
        title = "Switch branch (" .. repo:match("([^/]+)$") .. ")",
        placeholder = "Filter branches, or type a new name",
        items = branch_items(repo),
        allow_other = true,
      })
      if picked == nil then
        return
      end
      if type(picked) == "table" then
        branch, create = picked.text, true
      else
        branch = picked
      end
    end

    if create then
      local ok = util.exec({ "git", "-C", repo, "check-ref-format", "--branch", branch })
      if not ok.ok then
        error(string.format("%q is not a valid branch name", branch), 0)
      end
    end
    local argv = create and { "switch", "-c", branch } or { "switch", branch }

    if shell_in_front(ctx) then
      -- ^U で打ちかけの行を消してから打ち込む。
      local line = "git " .. argv[1] .. (create and " -c " or " ") .. quote(branch)
      util.must(rex.block.call(util.terminal, "write", {
        block_id = ctx.block_id,
        data = "\21" .. line .. "\r",
      }))
      return { branch = branch, created = create, via = "terminal" }
    end

    git(repo, unpack(argv))
    return { branch = branch, created = create, via = "exec" }
  end,
})

rex.bind("shift+cmd+b", "git_branch")
