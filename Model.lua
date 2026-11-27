local _, ns = ...
local M = {}
ns.Model = M

function M.Number(v)
    if issecretvalue and issecretvalue(v) then return nil end
    if type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge then return v end
end

function M.Text(v)
    if issecretvalue and issecretvalue(v) then return nil end
    if type(v) == "string" then return v end
end

function M.Duration(seconds)
    if not M.Number(seconds) then return "--" end
    if seconds <= 0 then return "Now" end
    local minutes = math.ceil(seconds / 60)
    if minutes < 60 then return minutes .. "m" end
    local hours = math.floor(minutes / 60)
    if hours < 24 then return ("%dh %dm"):format(hours, minutes % 60) end
    return ("%dd %dh"):format(math.floor(hours / 24), hours % 24)
end

function M.Rank(c)
    local rank = M.Number(c.rankOverride) or M.Number(c.rank)
    if rank and rank >= 0 and rank <= 5 then return math.floor(rank), true end
    return 0, false
end

function M.Project(c, now, live)
    local r = { record = c, live = live, known = false, resting = c.resting }
    if c.atCap then r.atCap = true; return r end
    if c.observedLevel and c.level and c.observedLevel ~= c.level then
        r.waiting = true
        return r
    end
    local maximum, amount = M.Number(c.xpMax), M.Number(c.rested)
    if not maximum or maximum <= 0 or not amount or amount < 0 then return r end
    local rank, rankKnown = M.Rank(c)
    local factor = 1 + rank * .04
    local cap = maximum * 1.5 * factor
    -- An observed balance is never lowered to fit the estimating model.
    cap = math.max(cap, amount)
    local rate = maximum * .05 * factor / (8 * 3600)
    local loggedOut = not live and M.Number(c.logoutAt) and c.logoutAt > 0
    local estimated = loggedOut and type(c.resting) == "boolean"
    if c.resting == false then rate = rate / 4 end
    if estimated then amount = math.min(cap, amount + math.max(0, now - c.logoutAt) * rate) end
    r.known, r.amount, r.cap, r.rate = true, amount, cap, rate
    r.percent, r.capPercent = amount / maximum * 100, cap / maximum * 100
    r.fullness = math.min(1, amount / cap)
    r.full = amount >= cap - .001
    r.estimated = estimated or false
    r.cached = live and c.lastReadUnavailable == true
    r.rank, r.rankKnown = rank, rankKnown
    -- No logout record means no claim that an offline character is accruing rest.
    r.fillsIn = (live and c.resting or estimated) and math.max(0, (cap - amount) / rate) or nil
    return r
end

function M.Rows(db, currentKey, now)
    local rows = {}
    for key, c in pairs(db.characters) do
        if not (db.hideMax and c.atCap) then
            local r = M.Project(c, now, key == currentKey)
            r.key = key
            rows[#rows + 1] = r
        end
    end
    table.sort(rows, function(a,b)
        if a.live ~= b.live then return a.live end
        if a.atCap ~= b.atCap then return not a.atCap end
        if db.sort ~= "name" then
            if a.known ~= b.known then return a.known end
            if a.fullness ~= b.fullness then return (a.fullness or -1) > (b.fullness or -1) end
        end
        local an, bn = a.record.name or a.key, b.record.name or b.key
        if an == bn then return a.key < b.key end
        return an < bn
    end)
    return rows
end

function M.Status(r)
    if r.live then
        if r.resting == nil then return "Resting state unknown" end
        return r.resting and "Resting now" or "Out adventuring"
    end
    if not r.known then return r.record.observedAt and "XP reading unavailable" or "Log in to record" end
    if r.estimated then return r.resting and "Logged out: inn/city" or "Logged out: world" end
    return "Last seen; no logout"
end

function M.Balance(r)
    if r.atCap then return "Max level" end
    if not r.known then return "--" end
    return ((r.estimated or r.cached) and "~" or "") .. ("%.1f%% lvl"):format(r.percent)
end
