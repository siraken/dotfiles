-- アクション間で共有するヘルパー。名前が _ で始まるので init.lua の
-- ローダーはこのファイルをアクションとして読まない。各アクションが
-- require("actions._util") で取り込む。

local M = {}

M.terminal = "com.superlogical.terminal"
M.shell = "com.superlogical.terminal.shell"

local home = os.getenv("HOME") or ""
local user = os.getenv("USER") or os.getenv("LOGNAME") or home:match("([^/]+)$") or ""

-- Rex Server はアプリから起動されるので PATH が /usr/bin:/bin:/usr/sbin:/sbin
-- しかなく、rex.exec から Nix や Homebrew のコマンド (ghq, nix など) が
-- 見つからない。ログインシェルを挟むと遅く rc の副作用も受けるので、
-- よく使う場所を前に足す。ターミナル block はログインシェルで起動する
-- ので、この PATH は rex.exec にだけ要る。
M.path = table.concat({
  home .. "/.nix-profile/bin",
  "/etc/profiles/per-user/" .. user .. "/bin",
  "/run/current-system/sw/bin",
  "/nix/var/nix/profiles/default/bin",
  "/opt/homebrew/bin",
  os.getenv("PATH") or "/usr/bin:/bin:/usr/sbin:/sbin",
}, ":")

-- rex.exec に M.path を渡して実行する。コマンドが起動できなければ error。
-- 終了コードが非 0 でも結果を返すので、呼び出し側で r.ok を見る。
function M.exec(argv, opts)
  opts = opts or {}
  local env = opts.env or {}
  if env.PATH == nil then
    env.PATH = M.path
  end
  opts.env = env
  local r, err = rex.exec(argv, opts)
  if r == nil then
    error(err, 0)
  end
  return r
end

-- 成功したときの標準出力を返す。失敗したら標準エラーを添えて error。
function M.read(argv, opts)
  local r = M.exec(argv, opts)
  if not r.ok then
    local msg = r.stderr ~= "" and r.stderr or ("exit " .. tostring(r.code))
    error(argv[1] .. ": " .. msg:gsub("%s+$", ""), 0)
  end
  return r.stdout
end

function M.lines(s)
  local out = {}
  for line in (s or ""):gmatch("[^\n]+") do
    out[#out + 1] = line
  end
  return out
end

-- rex.session.* / rex.block.call は失敗すると nil, err を返すので、
-- 結果が要るところはこれで包む。
function M.must(v, err)
  if v == nil then
    error(err, 0)
  end
  return v
end

-- $HOME で始まるパスを ~ に縮める (表示用)。
function M.tildify(path)
  if home ~= "" and path:sub(1, #home) == home then
    return "~" .. path:sub(#home + 1)
  end
  return path
end

-- フォーカス中のターミナルのカレントディレクトリ。シェルが OSC 7 で
-- 報告した pwd (file://HOST/PATH) を優先し、無ければ前面プロセスの cwd。
function M.cwd(ctx)
  local r = rex.block.call(M.terminal, "pwd", { block_id = ctx.block_id })
  if r and r.pwd then
    local path = r.pwd:gsub("^file://[^/]*", ""):gsub("%%(%x%x)", function(h)
      return string.char(tonumber(h, 16))
    end)
    if path ~= "" then
      return path
    end
  end
  local p = rex.block.call(M.terminal, "process", { block_id = ctx.block_id })
  return p and p.foreground and p.foreground.cwd or nil
end

-- ターミナル block のレイアウト。options は rex.layout.block の terminal
-- options (command, cwd, exit など)。
function M.term(options)
  return rex.layout.block({ flavor = M.shell, options = options })
end

return M
