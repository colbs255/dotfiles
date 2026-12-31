local SPIN_DEGREES_PER_MS = 0.36

local state = noctalia.state.get("upgrade") or { phase = "idle" }
local log = noctalia.state.get("log") or ""
local showLog = nil -- nil: only shown after a failure
local angle = 0

local function request(action)
    noctalia.state.set("request", { action = action, at = noctalia.nowMs() })
end

local function duration(seconds)
    seconds = math.max(0, math.floor(seconds))
    if seconds < 60 then
        return `{seconds}s`
    end
    return `{seconds // 60}m {seconds % 60}s`
end

local function ago(time)
    local minutes = math.max(0, os.time() - time) // 60
    if minutes < 1 then
        return "just now"
    elseif minutes < 60 then
        return `{minutes}m ago`
    elseif minutes < 60 * 24 then
        return `{minutes // 60}h ago`
    end
    return `{minutes // (60 * 24)}d ago`
end

-- What to show, given that a finished run is old news once main has moved on.
local function view()
    local phase = state.phase
    local took = state.startedAt and state.finishedAt and duration(state.finishedAt - state.startedAt)
    if phase == "authorizing" then
        return { title = "Waiting for your password", glyph = "lock", color = "primary" }
    elseif phase == "running" then
        local elapsed = state.startedAt and duration(os.time() - state.startedAt)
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
    elseif phase == "succeeded" and (state.latest == nil or state.latest == state.target) then
        return { title = "Upgrade succeeded", detail = took, glyph = "circle-check", color = "primary", ran = true }
    elseif state.latest == nil then
        if state.offline then
            return { title = "Couldn't reach GitHub", glyph = "cloud-off", color = "error" }
        end
        return { title = "Checking GitHub", glyph = "loader-2", color = "primary", busy = true }
    elseif state.latest == state.current then
        return { title = "Up to date", glyph = "circle-check", color = "primary" }
    end
    return { title = "Update available", glyph = "cloud-download", color = "primary", button = "Upgrade" }
end

local function commitCard(sha, commit)
    local meta = sha:sub(1, 7)
    if commit and commit.time then
        meta = `{meta}  ·  {noctalia.formatTime("{:%b %d, %H:%M}", commit.time)}  ·  {ago(commit.time)}`
    end
    return ui.column({ key = "commit", gap = 4, padding = 12, radius = 12, fill = "surface_container" }, {
        ui.label({ text = commit and commit.subject or "Loading commit", fontWeight = "semibold", maxLines = 2 }),
        ui.label({ text = meta, fontSize = 12, color = "on_surface_variant" }),
    })
end

local function render()
    local v = view()
    local logVisible = showLog
    if logVisible == nil then
        logVisible = state.phase == "failed"
    end

    local children = {
        ui.row({ key = "status", gap = 10, align = "center" }, {
            ui.glyph({ name = v.glyph, size = 22, color = v.color, rotation = v.busy and angle or 0 }),
            ui.label({ text = v.title, fontSize = 16, fontWeight = "bold", flexGrow = 1 }),
            ui.label({ text = v.detail or "", fontSize = 13, color = "on_surface_variant" }),
        }),
    }

    local sha = v.ran and state.target or state.latest
    if sha then
        local commit = v.ran and state.target and state.targetCommit or state.latestCommit
        table.insert(children, commitCard(sha, commit))
    end
    if state.message then
        table.insert(children, ui.label({ key = "message", text = state.message, color = "error", maxLines = 3 }))
    end

    local buttons = {}
    if v.button then
        table.insert(
            buttons,
            ui.button({
                key = "start",
                text = v.button,
                variant = "primary",
                flexGrow = 1,
                onClick = function()
                    showLog = nil
                    request("start")
                end,
            })
        )
    end
    if v.ran then
        table.insert(
            buttons,
            ui.button({
                key = "log",
                text = logVisible and "Hide logs" or "Show logs",
                variant = "ghost",
                flexGrow = 1,
                onClick = function()
                    showLog = not logVisible
                    render()
                end,
            })
        )
    end
    if #buttons > 0 then
        table.insert(children, ui.row({ key = "buttons", gap = 8 }, buttons))
    end

    if v.ran and logVisible then
        table.insert(
            children,
            ui.scroll({
                key = "logs",
                height = 260,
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
        )
    end

    panel.setNeedsFrameTick(v.busy == true)
    panel.render(ui.column({ gap = 14, padding = 8 }, children))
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
