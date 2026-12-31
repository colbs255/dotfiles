-- Tracks desktop-upgrade.service (config/configuration.nix) for the panel.
-- The run lives in systemd and /run, so a Noctalia restart picks it back up.
local util = require("./util.luau")

local UNIT = "desktop-upgrade.service"
local RUN_DIR = "/run/desktop-upgrade/"
local COMMITS_URL = "https://api.github.com/repos/colbs255/dotfiles/commits/"
local PANEL = "colby/upgrade:panel"
local ACTIVE_MS, IDLE_MS = 1000, 60000
local FETCH_MS, RETRY_MS = 30 * 60 * 1000, 60000

local phase = nil -- idle | authorizing | running | succeeded | failed
local message = nil
local commits = {} -- by sha
local latest, fetching, offline = nil, false, false
local nextFetchAt = 0
local current = nil
local checking = false

local function readTrimmed(name)
    local text = noctalia.readFile(RUN_DIR .. name)
    local trimmed = text and text:match("^%s*(.-)%s*$")
    return trimmed ~= "" and trimmed or nil
end

local function mtime(name)
    local info = noctalia.fileInfo(RUN_DIR .. name)
    return info and info.mtime
end

local function publish()
    local target = readTrimmed("rev")
    noctalia.state.set("upgrade", {
        phase = phase or "idle",
        message = message,
        current = current,
        latest = latest,
        latestCommit = latest and commits[latest],
        target = target,
        targetCommit = target and commits[target],
        offline = offline,
        startedAt = mtime("invocation"),
        finishedAt = mtime("result"),
    })
end

local function fetchCommit(ref, onDone)
    if fetching then
        return
    end
    fetching = true
    noctalia.http({ url = COMMITS_URL .. ref }, function(res)
        fetching = false
        local ok, body = pcall(noctalia.json.decode, res.body or "")
        if ok and type(body) == "table" and body.sha then
            commits[body.sha] = {
                subject = body.commit.message:match("^[^\r\n]*"),
                time = util.isoToUnix(body.commit.committer.date),
            }
            onDone(body.sha)
        else
            onDone(nil)
        end
        publish()
    end)
end

local function fetchLatest()
    fetchCommit("main", function(sha)
        latest = sha or latest
        offline = sha == nil
        nextFetchAt = noctalia.nowMs() + (sha and FETCH_MS or RETRY_MS)
    end)
end

local function refreshCurrent()
    noctalia.runAsync({ "nixos-version", "--configuration-revision" }, function(res)
        current = res.exitCode == 0 and res.stdout:match("%S+") or nil
        publish()
    end)
end

local function refreshLog()
    local id = readTrimmed("invocation")
    if id == nil then
        noctalia.state.set("log", "")
        return
    end
    noctalia.runAsync(
        { "journalctl", "--no-pager", "-o", "cat", "-n", "300", "_SYSTEMD_INVOCATION_ID=" .. id },
        function(res)
            noctalia.state.set("log", (res.stdout:gsub("\27%[[%d;]*%a", ""):gsub("%s+$", "")))
        end
    )
end

local function onFinished()
    local ok = phase == "succeeded"
    if ok then
        current = readTrimmed("rev") -- until refreshCurrent answers
    end
    refreshCurrent()
    if ok then
        -- Noctalia doesn't notice home-manager swapping its config symlink.
        noctalia.runAsync({ "noctalia", "msg", "config-reload" })
    end
    if noctalia.state.get("panelOpen") then
        return
    end
    local options = { actions = { { id = "default", label = "Open" } }, onAction = "openPanel" }
    if ok then
        noctalia.notify("Upgrade finished", "Now running the latest commit.", options)
    else
        noctalia.notifyError("Upgrade failed", "Click to see the logs.", options)
    end
end

function openPanel()
    if not noctalia.state.get("panelOpen") then
        noctalia.togglePanel(PANEL)
    end
end

local function check()
    if checking or phase == "authorizing" then
        return
    end
    checking = true
    noctalia.runAsync({ "systemctl", "show", "-p", "ActiveState", "-p", "Job", UNIT }, function(res)
        checking = false
        if phase == "authorizing" or res.exitCode ~= 0 then
            return
        end
        local before = phase
        local queued = tonumber(res.stdout:match("Job=(%d+)") or "0") > 0
        local result = readTrimmed("result")
        if queued or res.stdout:find("ActiveState=activating", 1, true) then
            phase = "running"
        elseif result then
            phase = result == "success" and "succeeded" or "failed"
        else
            phase = "idle"
        end

        noctalia.setUpdateInterval(phase == "running" and ACTIVE_MS or IDLE_MS)
        local target = readTrimmed("rev")
        if target and commits[target] == nil and phase ~= "idle" then
            fetchCommit(target, function() end)
        end
        if phase == "running" or before ~= phase then
            refreshLog()
        end
        if before == "running" and phase ~= "running" then
            onFinished()
        end
        publish()
    end)
end

local function start()
    if phase == "running" or phase == "authorizing" then
        return
    end
    phase, message = "authorizing", nil
    publish()
    -- Not runAsync: its 60 s limit would cancel a slow password prompt.
    local output = {}
    noctalia.runStream("systemctl start --no-block " .. UNIT .. " 2>&1; echo exit=$?", function(line)
        local code = line:match("^exit=(%d+)$")
        if code == nil then
            table.insert(output, line)
            return
        end
        phase = code == "0" and "running" or nil
        message = code ~= "0" and (output[1] or "Couldn't start the upgrade.") or nil
        publish()
        check()
        -- The password prompt takes the panel's place.
        openPanel()
    end)
end

function update()
    check()
    if noctalia.nowMs() >= nextFetchAt then
        fetchLatest()
    end
end

noctalia.state.watch("request", function(request)
    if request.action == "start" then
        start()
    elseif request.action == "refresh" then
        message = nil
        fetchLatest()
        refreshCurrent()
        check()
    end
end)

refreshCurrent()
noctalia.setUpdateInterval(ACTIVE_MS)
