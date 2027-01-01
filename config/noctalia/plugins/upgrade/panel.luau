local util = require("./util.luau")

local SPIN_DEGREES_PER_MS = 0.36

local state = noctalia.state.get("upgrade") or { phase = "idle" }
local log = noctalia.state.get("log") or ""
local showLog = nil -- nil: only shown after a failure
local angle = 0
local render

local function request(action)
    noctalia.state.set("request", { action = action, at = noctalia.nowMs() })
end

-- What to show, given that a finished run is old news once main or this machine has moved on.
local function view()
    local phase = state.phase
    local took = state.startedAt and state.finishedAt and util.formatDuration(state.finishedAt - state.startedAt)
    if phase == "authorizing" then
        return { title = "Waiting for your password", glyph = "lock", color = "primary" }
    elseif phase == "running" then
        local elapsed = state.startedAt and util.formatDuration(os.time() - state.startedAt)
        return { title = "Upgrading", detail = elapsed, glyph = "loader-2", color = "primary", busy = true, ran = true }
    elseif phase == "failed" then
        return {
            title = "Upgrade failed",
            detail = took,
            glyph = "circle-x",
            color = "error",
            button = "Try again",
            ran = true,
        }
    elseif phase == "succeeded" and not state.updateAvailable then
        return { title = "Upgrade succeeded", detail = took, glyph = "circle-check", color = "primary", ran = true }
    elseif state.latest == nil then
        if state.offline then
            return { title = "Couldn't reach GitHub", glyph = "cloud-off", color = "error" }
        end
        return { title = "Checking GitHub", glyph = "loader-2", color = "primary", busy = true }
    elseif not state.updateAvailable then
        return { title = "Up to date", glyph = "circle-check", color = "primary" }
    end
    return { title = "Update available", glyph = "cloud-download", color = "primary", button = "Upgrade" }
end

local function commitCard(sha, commit)
    local meta = sha:sub(1, 7)
    if commit and commit.time then
        meta =
            `{meta}  ·  {noctalia.formatTime("{:%b %d, %H:%M}", commit.time)}  ·  {util.formatTimeAgo(commit.time)}`
    end
    return ui.column({ key = "commit", gap = 4, padding = 12, radius = 12, fill = "surface_container" }, {
        ui.label({ text = commit and commit.subject or "Loading commit", fontWeight = "semibold", maxLines = 2 }),
        ui.label({ text = meta, fontSize = 12, color = "on_surface_variant" }),
    })
end

local function statusRow(v)
    return ui.row({ key = "status", gap = 10, align = "center" }, {
        ui.glyph({ name = v.glyph, size = 22, color = v.color, rotation = v.busy and angle or 0 }),
        ui.label({ text = v.title, fontSize = 16, fontWeight = "bold", flexGrow = 1 }),
        ui.label({ text = v.detail or "", fontSize = 13, color = "on_surface_variant" }),
    })
end

-- The commit a run installed, otherwise the latest one.
local function shownCommit(v)
    if v.ran and state.target then
        return state.target, state.targetCommit
    end
    return state.latest, state.latestCommit
end

local function errorLabel(text)
    return ui.label({ key = "message", text = text, color = "error", maxLines = 3 })
end

local function logVisible()
    if showLog == nil then
        return state.phase == "failed"
    end
    return showLog
end

local function startUpgrade()
    showLog = nil
    request("start")
end

local function toggleLog()
    showLog = not logVisible()
    render()
end

local function startButton(text)
    return ui.button({
        key = "start",
        text = text,
        variant = "primary",
        flexGrow = 1,
        onClick = startUpgrade,
    })
end

local function logButton()
    return ui.button({
        key = "log",
        text = logVisible() and "Hide logs" or "Show logs",
        variant = "ghost",
        flexGrow = 1,
        onClick = toggleLog,
    })
end

local function buttonRow(v)
    local buttons = {}
    if v.button then
        table.insert(buttons, startButton(v.button))
    end
    if v.ran then
        table.insert(buttons, logButton())
    end
    return ui.row({ key = "buttons", gap = 8 }, buttons)
end

local function logView()
    return ui.scroll({
        key = "logs",
        flexGrow = 1,
        padding = 10,
        radius = 12,
        fill = "surface_container",
        stickToBottom = true,
    }, {
        ui.label({
            text = log ~= "" and log or "No output yet",
            fontFamily = "JetBrainsMono Nerd Font",
            fontSize = 11,
            color = "on_surface_variant",
        }),
    })
end

function render()
    local v = view()
    local children = { statusRow(v) }
    local sha, commit = shownCommit(v)
    if sha then
        table.insert(children, commitCard(sha, commit))
    end
    if state.message then
        table.insert(children, errorLabel(state.message))
    end
    if v.button or v.ran then
        table.insert(children, buttonRow(v))
    end
    if v.ran and logVisible() then
        table.insert(children, logView())
    end

    panel.setNeedsFrameTick(v.busy == true)
    panel.render(ui.column({ gap = 14, padding = 8, flexGrow = 1 }, children))
end

function onOpen()
    noctalia.state.set("panelOpen", true)
    showLog = nil
    request("refresh")
    render()
end

function onClose()
    noctalia.state.set("panelOpen", false)
end

-- Enter presses the main button, since a button can't be focused when the panel opens.
function onKey(_, pressed, repeated)
    if not pressed or repeated then
        return
    end
    local v = view()
    if v.button then
        startUpgrade()
    elseif v.ran then
        toggleLog()
    end
end

function onFrameTick(deltaMs)
    angle = (angle + deltaMs * SPIN_DEGREES_PER_MS) % 360
    render()
end

noctalia.state.watch("upgrade", function(value)
    state = value
    render()
end)

noctalia.state.watch("log", function(value)
    log = value
    render()
end)
