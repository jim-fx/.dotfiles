local colors = require("colors")
local wezterm = require("wezterm")

local M = {}

M.merge = function(first_table, second_table)
  for k, v in pairs(second_table) do first_table[k] = v end
  return first_table
end


M.get_process_name = function(tab)
  local process_name = tab.active_pane.user_vars.PROG

  if process_name == nil then
    process_name = string.gsub(tab.active_pane.foreground_process_name, "(.*[/\\])(.*)", "%2")
  end

  if process_name == "wslhost.exe" then
    local pane = tab.active_pane
    process_name = pane.title
  end

  if process_name == "" then
    process_name = "zsh"
  end

  return process_name
end

M.get_process = function(tab)
  local process_icons = {
    ["docker"] = {
      { Foreground = { Color = colors.blue } },
      { Text = wezterm.nerdfonts.linux_docker },
    },
    ["docker-compose"] = {
      { Foreground = { Color = colors.blue } },
      { Text = wezterm.nerdfonts.linux_docker },
    },
    ["nvim"] = {
      { Foreground = { Color = colors.green } },
      { Text = wezterm.nerdfonts.custom_vim },
    },
    ["v"] = {
      { Foreground = { Color = colors.green } },
      { Text = wezterm.nerdfonts.custom_vim },
    },
    ["vim"] = {
      { Foreground = { Color = colors.green } },
      { Text = wezterm.nerdfonts.dev_vim },
    },
    ["node"] = {
      { Foreground = { Color = colors.green } },
      { Text = wezterm.nerdfonts.md_hexagon },
    },
    ["zsh"] = {
      { Foreground = { Color = colors.peach } },
      { Text = wezterm.nerdfonts.dev_terminal },
    },
    ["bash"] = {
      { Foreground = { Color = colors.subtext0 } },
      { Text = wezterm.nerdfonts.cod_terminal_bash },
    },
    ["htop"] = {
      { Foreground = { Color = colors.yellow } },
      { Text = wezterm.nerdfonts.mdi_chart_donut_variant },
    },
    ["cargo"] = {
      { Foreground = { Color = colors.peach } },
      { Text = wezterm.nerdfonts.dev_rust },
    },
    ["go"] = {
      { Foreground = { Color = colors.sapphire } },
      { Text = wezterm.nerdfonts.mdi_language_go },
    },
    ["lazydocker"] = {
      { Foreground = { Color = colors.blue } },
      { Text = wezterm.nerdfonts.linux_docker },
    },
    ["git"] = {
      { Foreground = { Color = colors.peach } },
      { Text = wezterm.nerdfonts.dev_git },
    },
    ["lazygit"] = {
      { Foreground = { Color = colors.peach } },
      { Text = wezterm.nerdfonts.dev_git },
    },
    ["lua"] = {
      { Foreground = { Color = colors.blue } },
      { Text = wezterm.nerdfonts.seti_lua },
    },
    ["wget"] = {
      { Foreground = { Color = colors.yellow } },
      { Text = wezterm.nerdfonts.mdi_arrow_down_box },
    },
    ["curl"] = {
      { Foreground = { Color = colors.yellow } },
      { Text = wezterm.nerdfonts.mdi_flattr },
    },
    ["gh"] = {
      { Foreground = { Color = colors.mauve } },
      { Text = wezterm.nerdfonts.dev_github_badge },
    },
    ["ssh"] = {
      { Foreground = { Color = colors.yellow } },
      { Text = wezterm.nerdfonts.oct_lock },
    },
  }

  local process_name = M.get_process_name(tab)

  return wezterm.format(
    process_icons[process_name]
    or { { Foreground = { Color = colors.sky } }, { Text = string.format("%s", process_name) } }
  )
end

-- Single-letter ssh options that consume a following argument (e.g. `-p 2222`).
-- Used to skip over option values while hunting for the destination host.
local SSH_OPTS_WITH_ARG = "BbcDEeFIiJLlmOoPpQRSWw"

-- Returns the remote host for an ssh tab, or nil when the tab is not an ssh
-- session. Prefers the WEZTERM_HOST user var (set it from the remote shell for
-- the most reliable result), and otherwise parses the local `ssh` command line.
M.get_ssh_host = function(tab)
  local pane = tab.active_pane

  -- Only ever report a host when ssh is the active foreground process, so
  -- non-ssh tabs keep their normal (working-dir) title.
  if M.get_process_name(tab) ~= "ssh" then
    return nil
  end

  local user_vars = pane.user_vars
  if user_vars and user_vars.WEZTERM_HOST and user_vars.WEZTERM_HOST ~= "" then
    return user_vars.WEZTERM_HOST
  end

  local mux_pane = wezterm.mux.get_pane(pane.pane_id)
  if not mux_pane then
    return nil
  end

  local ok, info = pcall(function() return mux_pane:get_foreground_process_info() end)
  if not ok or not info or not info.argv then
    return nil
  end

  local argv = info.argv
  local i = 2 -- argv[1] is the ssh executable itself
  while i <= #argv do
    local arg = argv[i]
    if arg:sub(1, 1) == "-" then
      -- `-p 2222` style: the value is the next argv entry, so skip it too.
      if #arg == 2 and SSH_OPTS_WITH_ARG:find(arg:sub(2), 1, true) then
        i = i + 1
      end
    else
      -- First non-option argument is the destination ([user@]host[:port]).
      local host = arg:gsub("^ssh://", ""):gsub("^[^@]+@", ""):gsub(":%d+$", "")
      return host
    end
    i = i + 1
  end

  return nil
end


return M;
