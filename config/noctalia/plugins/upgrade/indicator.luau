local SPIN_MS, SPIN_DEGREES = 50, 18
local IDLE_MS = 60000

local state = { phase = "idle" }
local angle = 0

local function pickIcon()
    if state.phase == "running" then
        return "loader-2", "primary"
    elseif state.phase == "failed" then
        return "alert-triangle", "error"
    elseif state.updateAvailable then
        return "circle-arrow-down", "primary"
    end
    return nil
end

local function render()
    local glyph, color = pickIcon()
    barWidget.setVisible(glyph ~= nil)
    if glyph then
        barWidget.render(ui.glyph({ name = glyph, color = color, rotation = angle }))
    end
end

local function setState(value)
    state = value
    local running = state.phase == "running"
    if not running then
        angle = 0
    end
    noctalia.setUpdateInterval(running and SPIN_MS or IDLE_MS)
    render()
end

function update()
    if state.phase == "running" then
        angle = (angle + SPIN_DEGREES) % 360
        render()
    end
end

function onClick()
    noctalia.togglePanel("colby/upgrade:panel")
end

noctalia.state.watch("upgrade", setState)
setState(noctalia.state.get("upgrade") or state)
