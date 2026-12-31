-- Runs upgrades as transient systemd units and tracks the newest one for the panel.
-- They outlive Noctalia, so a restart picks a run back up.
local util = require("./util.luau")

local UNIT_PREFIX = "desktop-upgrade-"
local COMMITS_URL = "https://api.github.com/repos/colbs255/dotfiles/commits/"
local PANEL = "colby/upgrade:panel"
local SYSTEM_BIN = "/run/current-system/sw/bin"
local PHASES = { active = "succeeded", failed = "failed", inactive = "idle" } -- by ActiveState
local ACTIVE_MS, IDLE_MS = 1000, 60000
local FETCH_MS, RETRY_MS = 30 * 60 * 1000, 60000

local run = {} -- newest unit: id, invocation, target, startedAt, finishedAt
local phase = nil -- idle | authorizing | running | succeeded | failed
local message = nil
local commits = {} -- by sha
local latest, fetching, offline = nil, false, false
local nextFetchAt = 0
local current = nil
local checking = false

local function publish()
    noctalia.state.set("upgrade", {
        phase = phase or "idle",
        message = message,
        current = current,
        latest = latest,
        updateAvailable = latest ~= nil and latest ~= current,
        latestCommit = latest and commits[latest],
        target = run.target,
        targetCommit = run.target and commits[run.target],
        offline = offline,
        startedAt = run.startedAt,
        finishedAt = run.finishedAt,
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
        if ok and type(body) == "table" and body.sha and body.sha:match("^%x+$") then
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
    if run.invocation == nil then
        noctalia.state.set("log", "")
        return
    end
    noctalia.runAsync(
        { "journalctl", "--no-pager", "-o", "cat", "-n", "300", "_SYSTEMD_INVOCATION_ID=" .. run.invocation },
        function(res)
            noctalia.state.set("log", (res.stdout:gsub("\27%[[%d;]*%a", ""):gsub("%s+$", "")))
        end
    )
end

local function onFinished()
    local ok = phase == "succeeded"
    if ok then
        current = run.target -- until refreshCurrent answers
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

-- The newest unit in `systemctl show` output, or an empty table.
local function newestRun(output)
    local newest = {}
    for block in (output .. "\n\n"):gmatch("(.-)\n\n") do
        local props = {}
        for key, value in block:gmatch("(%w+)=([^\n]*)") do
            props[key] = value
        end
        if props.Id and (newest.id == nil or props.Id > newest.id) then
            newest = {
                id = props.Id,
                invocation = props.InvocationID ~= "" and props.InvocationID or nil,
                target = props.Description:match("%x+$"),
                startedAt = tonumber(props.ExecMainStartTimestamp:match("%d+")),
                finishedAt = tonumber(props.ExecMainExitTimestamp:match("%d+")),
                phase = tonumber(props.Job) and "running" or PHASES[props.ActiveState] or "running",
            }
        end
    end
    return newest
end

local function check()
    if checking or phase == "authorizing" then
        return
    end
    checking = true
    noctalia.runAsync({
        "systemctl",
        "show",
        "--timestamp=unix",
        "--property=Id,Job,ActiveState,InvocationID,Description,ExecMainStartTimestamp,ExecMainExitTimestamp",
        UNIT_PREFIX .. "*",
    }, function(res)
        checking = false
        if phase == "authorizing" or res.exitCode ~= 0 then
            return
        end
        local before = phase
        run = newestRun(res.stdout)
        phase = run.phase or "idle"

        noctalia.setUpdateInterval(phase == "running" and ACTIVE_MS or IDLE_MS)
        if run.target and commits[run.target] == nil then
            fetchCommit(run.target, function() end)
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
    if latest == nil then
        message = "Couldn't reach GitHub."
        publish()
        return
    end
    phase, message = "authorizing", nil
    publish()
    local command = table.concat({
        "systemd-run --quiet --no-block --service-type=oneshot",
        "--remain-after-exit", -- keeps a successful run around to show
        "--property=After=nixos-upgrade.service",
        "--setenv=HOME=/root --setenv=PATH=" .. SYSTEM_BIN,
        `--unit={UNIT_PREFIX}{os.time()} --description="Upgrade dotfiles to {latest}"`,
        `{SYSTEM_BIN}/nixos-rebuild switch --flake github:colbs255/dotfiles/{latest}`,
    }, " ")
    -- Not runAsync: its 60 s limit would cancel a slow password prompt.
    local output = {}
    noctalia.runStream(command .. " 2>&1; echo exit=$?", function(line)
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
