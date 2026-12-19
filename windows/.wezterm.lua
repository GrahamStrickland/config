local wezterm = require "wezterm"
local config = wezterm.config_builder()
local act = wezterm.action

-- Converted from "Material Darker.itermcolors"
config.color_schemes = {
    ["Material Darker"] = {
        foreground = "#EEFFFF",
        background = "#101010",

        cursor_bg = "#FFFFFF",
        cursor_fg = "#101010",
        cursor_border = "#FFFFFF",

        selection_bg = "#B2CCD6",
        selection_fg = "#101010",

        ansi = {
            "#303030", -- black
            "#CC425A", -- red
            "#A1BF74", -- green
            "#CCA256", -- yellow
            "#6888CC", -- blue
            "#A377BF", -- magenta
            "#6EB1CC", -- cyan
            "#EEFFFF", -- white
        },
        brights = {
            "#545454", -- bright black
            "#FF5370", -- bright red
            "#C3E88D", -- bright green
            "#FFCB6B", -- bright yellow
            "#82AAFF", -- bright blue
            "#C792EA", -- bright magenta
            "#89DDFF", -- bright cyan
            "#FFFFFF", -- bright white
        },
    },
}
config.color_scheme = "Material Darker"
config.font = wezterm.font({ family = "MesloLGM Nerd Font" })
config.font_size = 9
config.freetype_load_flags = "NO_HINTING"
config.freetype_load_target = "Light"
config.freetype_render_target = "HorizontalLcd"
config.cell_width = 0.9
config.default_prog = { "C:\\Program Files\\PowerShell\\7\\pwsh.exe", "-NoLogo" }
config.default_cwd = wezterm.home_dir

config.window_decorations = "RESIZE|INTEGRATED_BUTTONS"

config.keys = {
    {
        key = "Home",
        action = wezterm.action.SendString "\x1b[H",
    },
    {
        key = "End",
        action = wezterm.action.SendString "\x1b[F",
    },
    {
        key = "a", mods = "CTRL", action = act.SendKey { key = "a", mods = "CTRL" }
    },
    {
        key = "e", mods = "CTRL", action = act.SendKey { key = "e", mods = "CTRL" }
    },
    {
        key = "c",
        mods = "CTRL",
        action = wezterm.action_callback(function(window, pane)
            local has_selection = window:get_selection_text_for_pane(pane) ~= ""

            if has_selection then
                window:perform_action(act.CopyTo "ClipboardAndPrimarySelection", pane)
                window:perform_action(act.ClearSelection, pane)
            else
                window:perform_action(act.SendKey { key = "c", mods = "CTRL" }, pane)
            end
        end),
    },
    {
        key = "v",
        mods = "CTRL",
        action = act.PasteFrom "Clipboard"
    }
}

for i = 1, 8 do
    table.insert(config.keys, {
        key = tostring(i),
        mods = "CTRL|ALT",
        action = wezterm.action.ActivateTab(i - 1),
    })
    table.insert(config.keys, {
        key = tostring(i),
        mods = "CTRL",
        action = wezterm.action.MoveTab(i - 1),
    })
end

local function segments_for_right_status(_, pane)
    local cells = {}
    local cwd_uri = pane:get_current_working_dir()

    if cwd_uri then
        local cwd = ""
        local hostname = ""

        if type(cwd_uri) == "userdata" then
            cwd = cwd_uri.file_path
            hostname = cwd_uri.host or wezterm.hostname()
        else
            cwd_uri = cwd_uri:sub(8)
            local slash = cwd_uri:find "/"
            if slash then
                hostname = cwd_uri:sub(1, slash - 1)
                cwd = cwd_uri:sub(slash):gsub("%%(%x%x)", function(hex)
                    return string.char(tonumber(hex, 16))
                end)
            end
        end

        local dot = hostname:find "[.]"
        if dot then
            hostname = hostname:sub(1, dot - 1)
        end
        if hostname == "" then
            hostname = wezterm.hostnam()
        end

        table.insert(cells, cwd:sub(2))
        table.insert(cells, hostname)
    end

    local date = wezterm.strftime "%a %-d %b %H:%M"
    table.insert(cells, date)

    for _, b in ipairs(wezterm.battery_info()) do
        table.insert(cells, string.format("%.0f%%", b.state_of_charge * 100))
    end

    return cells
end

wezterm.on("update-status", function(window, pane)
    local SOLID_LEFT_ARROW = utf8.char(0xe0b2)
    local segments = segments_for_right_status(window, pane)

    local color_scheme = window:effective_config().resolved_palette
    local bg = wezterm.color.parse(color_scheme.background)
    local fg = color_scheme.foreground

    local gradient_to = bg
    local gradient_from = gradient_to:lighten(0.2)

    local gradient = wezterm.color.gradient(
        {
            orientation = "Horizontal",
            colors = { gradient_from, gradient_to },
        },
        #segments
    )

    local elements = {}

    for i, seg in ipairs(segments) do
        local is_first = i == 1

        if is_first then
            table.insert(elements, { Background = { Color = "none" } })
        end
        table.insert(elements, { Foreground = { Color = gradient[i] } })
        table.insert(elements, { Text = SOLID_LEFT_ARROW })

        table.insert(elements, { Foreground = { Color = fg } })
        table.insert(elements, { Background = { Color = gradient[i] } })
        table.insert(elements, { Text = " " .. seg .. " " })
    end

    window:set_right_status(wezterm.format(elements))
end)

return config
