-- Hyprland config, paired with the Caelestia shell. Start it from a TTY with
-- `start-hyprland`. Binds and input settings mirror config/umbriel.
-- Example with all the basics: /run/current-system/sw/share/hypr/hyprland.lua

hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })

hl.on("hyprland.start", function()
    hl.exec_cmd("caelestia shell -d")
end)

hl.config({
    input = {
        kb_options = "ctrl:nocaps",
        repeat_delay = 240,
        repeat_rate = 80,
        follow_mouse = 1,
        sensitivity = 0.3,
    },
    general = {
        layout = "scrolling",
        gaps_in = 5,
        gaps_out = 10,
        border_size = 2,
        col = { active_border = "rgba(33ccffee)", inactive_border = "rgba(595959aa)" },
    },
    scrolling = {
        column_width = 0.5,
        explicit_column_widths = "0.333, 0.5, 0.667, 1.0",
        fullscreen_on_one_column = false,
    },
    decoration = {
        rounding = 10,
        shadow = { enabled = false },
        blur = { enabled = true, size = 3, passes = 2 },
    },
    misc = {
        disable_hyprland_logo = true,
        force_default_wallpaper = 0,
    },
})

local mod = "SUPER + "
local run = hl.dsp.exec_cmd
local caelestia = function(name)
    return hl.dsp.global("caelestia:" .. name)
end

-- Apps
hl.bind(mod .. "Return", run("foot fish"))
hl.bind(mod .. "SHIFT + Return", run("firefox"))
hl.bind(mod .. "E", run("luciole"))

-- Caelestia
hl.bind(mod .. "Space", caelestia("launcher"))
hl.bind(mod .. "D", caelestia("dashboard"))
hl.bind(mod .. "N", caelestia("sidebar"))
hl.bind(mod .. "SHIFT + Escape", caelestia("session"))
hl.bind(mod .. "P", caelestia("screenshotFreeze"))
hl.bind(mod .. "SHIFT + P", caelestia("lock"))

-- Always works, even if the shell isn't running
hl.bind(mod .. "SHIFT + E", hl.dsp.exit())

-- Windows
hl.bind(mod .. "Q", hl.dsp.window.close())
hl.bind(mod .. "F", hl.dsp.window.fullscreen({ mode = "maximized" }))
hl.bind(mod .. "SHIFT + F", hl.dsp.window.fullscreen())
hl.bind(mod .. "SHIFT + D", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mod .. "mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mod .. "mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Columns
hl.bind(mod .. "C", hl.dsp.layout("center"))
hl.bind(mod .. "R", hl.dsp.layout("colresize +conf"))
hl.bind(mod .. "SHIFT + R", hl.dsp.layout("colresize -conf"))
hl.bind(mod .. "minus", hl.dsp.layout("colresize -0.02"), { repeating = true })
hl.bind(mod .. "equal", hl.dsp.layout("colresize +0.02"), { repeating = true })
hl.bind(mod .. "comma", hl.dsp.layout("consume_or_expel prev"))
hl.bind(mod .. "period", hl.dsp.layout("consume_or_expel next"))

-- Focus and move
for key, dir in pairs({ H = "left", J = "down", K = "up", L = "right" }) do
    hl.bind(mod .. key, hl.dsp.focus({ direction = dir }))
end
hl.bind(mod .. "SHIFT + H", hl.dsp.layout("swapcol l"))
hl.bind(mod .. "SHIFT + L", hl.dsp.layout("swapcol r"))
hl.bind(mod .. "SHIFT + J", hl.dsp.window.move({ direction = "down" }))
hl.bind(mod .. "SHIFT + K", hl.dsp.window.move({ direction = "up" }))

-- Workspaces
for i = 1, 10 do
    local key = i % 10 -- 10 is on the 0 key
    hl.bind(mod .. key, hl.dsp.focus({ workspace = i }))
    hl.bind(mod .. "SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end
hl.bind(mod .. "mouse_down", hl.dsp.focus({ workspace = "+1" }))
hl.bind(mod .. "mouse_up", hl.dsp.focus({ workspace = "-1" }))
hl.bind(mod .. "S", hl.dsp.workspace.toggle_special("main"))
hl.bind(mod .. "SHIFT + S", hl.dsp.window.move({ workspace = "special:main" }))

-- Media keys; Caelestia shows its own OSD for these
local held = { locked = true, repeating = true }
hl.bind("XF86AudioRaiseVolume", run("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), held)
hl.bind("XF86AudioLowerVolume", run("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), held)
hl.bind("XF86AudioMute", run("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true })
hl.bind("XF86AudioMicMute", run("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), { locked = true })
hl.bind("XF86AudioPlay", caelestia("mediaToggle"), { locked = true })
hl.bind("XF86AudioPause", caelestia("mediaToggle"), { locked = true })
hl.bind("XF86AudioNext", caelestia("mediaNext"), { locked = true })
hl.bind("XF86AudioPrev", caelestia("mediaPrev"), { locked = true })
hl.bind("XF86MonBrightnessUp", caelestia("brightnessUp"), held)
hl.bind("XF86MonBrightnessDown", caelestia("brightnessDown"), held)
