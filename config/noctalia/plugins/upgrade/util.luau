local util = {}

function util.formatDuration(seconds)
    seconds = math.max(0, math.floor(seconds))
    if seconds < 60 then
        return `{seconds}s`
    end
    return `{seconds // 60}m {seconds % 60}s`
end

function util.formatTimeAgo(time)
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

function util.isoToUnix(iso)
    local y, mo, d, h, mi, s = iso:match("(%d+)-(%d+)-(%d+)T(%d+):(%d+):(%d+)Z")
    return y and os.time({ year = y, month = mo, day = d, hour = h, min = mi, sec = s })
end

return util
