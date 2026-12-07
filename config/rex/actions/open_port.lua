-- 待ち受け中のポートをブラウザで開く: セッション内のターミナルで動いて
-- いるプログラム (dev server など) が listen している TCP ポートを一覧に
-- し、選んだものを http://localhost:PORT で開く。フォーカス中のペインの
-- ポートを先頭に並べる。
--
-- port= を渡すと選ばずに開く。list=true で一覧を返すだけにする。

local util = require("actions._util")

-- 外から届くアドレスだけを対象にする (127.0.0.1, ::1, 0.0.0.0, ::)。
local function reachable(address)
  return address == nil
    or address == "127.0.0.1"
    or address == "::1"
    or address == "0.0.0.0"
    or address == "::"
    or address == "*"
end

local function process_name(ports, pid)
  for _, p in ipairs(ports.processes or {}) do
    if p.pid == pid then
      local name = p.argv0 or p.name or ""
      return name:match("([^/]+)$")
    end
  end
end

local function collect(ctx)
  local listed = util.must(rex.session.list_blocks({}))
  -- フォーカス中のペインを先に見る。
  table.sort(listed.blocks, function(a, b)
    return a.block_id == ctx.block_id and b.block_id ~= ctx.block_id
  end)

  -- ペインの label はたいてい "shell" なので、所属するタブの名前を出す。
  local tabs = {}
  local view = rex.session.view({})
  for _, w in ipairs(view and view.windows or {}) do
    tabs[w.window_id] = w.label
  end

  local items, seen = {}, {}
  for _, block in ipairs(listed.blocks) do
    if block.creator_name == util.terminal then
      local ports = rex.block.call(util.terminal, "ports", { block_id = block.block_id })
      for _, p in ipairs(ports and ports.ports or {}) do
        if p.protocol == "tcp" and reachable(p.address) and not seen[p.port] then
          seen[p.port] = true
          local name = process_name(ports, p.pid) or "?"
          items[#items + 1] = {
            id = tostring(p.port),
            title = "localhost:" .. p.port,
            subtitle = name .. " — " .. (tabs[block.window_id] or block.label or "?"),
            detail = block.block_id == ctx.block_id and "focused" or nil,
            icon = "globe",
          }
        end
      end
    end
  end
  return items
end

rex.action({
  name = "open_port",
  title = "Open Port in Browser…",
  category = "Projects",
  description = "ターミナルで動いているプログラムが待ち受けるポートをブラウザで開く",
  keywords = "port localhost browser server url http dev",
  args = { port = "integer?", list = "boolean?" },
  run = function(ctx, args)
    -- 設定ファイルのアクションは Mac 側で動くので、リモートのセッションの
    -- ポートは localhost では届かない。
    if ctx.server ~= nil then
      error("open_port only works for sessions on this Mac; forward the port with `rex forward`", 0)
    end

    local port = args.port
    if port == nil then
      local items = collect(ctx)
      if args.list then
        return { items = items }
      end
      if #items == 0 then
        error("no terminal in this session is listening on a TCP port", 0)
      end
      port = rex.ui.pick({
        title = "Open port",
        placeholder = "Filter ports",
        items = items,
        confirm = "Open in browser",
      })
      if port == nil then
        return
      end
    end

    port = tonumber(port)
    if port == nil or port < 1 or port > 65535 or port % 1 ~= 0 then
      error("port must be an integer from 1 to 65535", 0)
    end
    local url = "http://localhost:" .. port
    util.read({ "/usr/bin/open", url })
    return { url = url }
  end,
})

rex.bind("alt+cmd+o", "open_port")
