local SPIN_MS, SPIN_DEGREES = 50, 18
local IDLE_MS = 60000

local state = noctalia.state.get("upgrade") or { phase = "idle" }
local angle = 0

local function render()
    local busy = state.phase == "running"
    local glyph, color
    if busy then
        glyph, color = "loader-2", "primary"
    elseif state.phase == "failed" then
        glyph, color = "alert-triangle", "error"
    elseif state.latest and state.latest ~= state.current then
        glyph, color = "circle-arrow-down", "primary"
    end

    noctalia.setUpdateInterval(busy and SPIN_MS or IDLE_MS)
    barWidget.setVisible(glyph ~= nil)
    if glyph then
        barWidget.render(ui.glyph({ name = glyph, color = color, rotation = busy and angle or 0 }))
    end
end

function update()
    angle = (angle + SPIN_DEGREES) % 360
    render()
end

function onClick()
    noctalia.togglePanel("colby/upgrade:panel")
end

noctalia.state.watch("upgrade", function(value)
    state = value
    render()
end)
