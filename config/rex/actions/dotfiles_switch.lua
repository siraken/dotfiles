-- dotfiles を適用する: 何を switch するか選び、~/dotfiles を cwd にした
-- 新しいタブで実行する。switch は数分かかり sudo のパスワードも聞くので、
-- rex.exec (30 秒で止まる) ではなくタブの中で動かす。出力はパイプせず
-- そのまま流す (AGENTS.md: darwin-rebuild / home-manager はパイプ禁止)。
--
-- `rex do dotfiles_switch target=home` のように target を渡すと選ばずに
-- 実行する。dry_run=true でコマンドを返すだけにする。

local util = require("actions._util")

local home = os.getenv("HOME") or ""
local user = os.getenv("USER") or os.getenv("LOGNAME") or home:match("([^/]+)$")
local dotfiles = home .. "/dotfiles"

local function commands(host)
  local system = "sudo darwin-rebuild switch --flake .#" .. host
  local hm = "home-manager switch -b hm-backup --flake .#" .. user .. "@" .. host
  return {
    -- OS を先に当てる (nix run .#mbp と同じ順番)。
    both = system .. " && " .. hm,
    system = system,
    home = hm,
    cache = "nix-cache-push",
    gc = "nix store gc",
  }
end

local targets = {
  { id = "both", title = "Switch both", subtitle = "nix-darwin, then home-manager", icon = "package" },
  { id = "home", title = "Switch home-manager", subtitle = "home-manager switch", icon = "person" },
  { id = "system", title = "Switch nix-darwin", subtitle = "sudo darwin-rebuild switch", icon = "gear" },
  { id = "cache", title = "Push binary cache", subtitle = "nix-cache-push", icon = "package" },
  { id = "gc", title = "Collect garbage", subtitle = "nix store gc", icon = "database" },
}

rex.action({
  name = "dotfiles_switch",
  title = "Dotfiles: Switch…",
  category = "Dotfiles",
  description = "nix-darwin / home-manager の switch を新しいタブで実行する",
  keywords = "nix darwin-rebuild home-manager switch rebuild gc cachix cache push",
  args = { target = "string?", dry_run = "boolean?" },
  run = function(ctx, args)
    local host = util.read({ "/bin/hostname", "-s" }):gsub("%s+$", "")
    local cmds = commands(host)
    for _, t in ipairs(targets) do
      t.detail = host
    end

    local target = args.target
      or rex.ui.pick({
        title = "Dotfiles (" .. host .. ")",
        placeholder = "What to apply",
        items = targets,
        confirm = "Run",
      })
    if target == nil then
      return
    end
    local cmd = cmds[target]
    if cmd == nil then
      error("unknown target " .. tostring(target) .. "; expected both, home, system, cache or gc", 0)
    end
    if args.dry_run then
      return { cwd = dotfiles, command = cmd }
    end

    local w = util.must(rex.session.new_window({
      layout = util.term({
        cwd = dotfiles,
        command = { "/bin/zsh", "-c", cmd },
        -- 終わっても結果を読めるよう閉じない。
        exit = { on_completion = false },
      }),
    }))
    rex.session.set_window_label({ window_id = w.window_id, label = "switch: " .. target })
    return { window_id = w.window_id }
  end,
})

rex.bind("alt+cmd+s", "dotfiles_switch")
