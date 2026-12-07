local addonName, ns = ...
local M = ns.Model
local frame = CreateFrame("Frame")
local db, current, currentKey, ready
ns.frame = frame

local function Call(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b = pcall(fn, ...)
    if ok then return a, b end
end

local function Name()
    local first, family = Call(UnitNameUnmodified or UnitName, "player")
    first, family = M.Text(first), M.Text(family)
    if not first or first == "" then return nil end
    local separator = Constants and Constants.CharacterNameSeparatorConsts
        and Constants.CharacterNameSeparatorConsts.CHARACTERNAME_SURNAME_SEPARATOR or " "
    if family and family ~= "" and not first:find(separator, 1, true) then return first .. separator .. family end
    return first
end

-- Read-only scan of Generic trait configurations. Never open, select, or commit a tree.
-- If the Legacy tree is unavailable, show WR ? and allow a per-character override.
local function DetectRank()
    local T = C_Traits
    if not T or not T.GetConfigsByType or not T.GetConfigInfo or not T.GetTreeNodes
        or not T.GetNodeInfo or not T.GetEntryInfo or not T.GetDefinitionInfo then return nil end
    local generic = Enum and Enum.TraitConfigType and Enum.TraitConfigType.Generic or 3
    local configs = Call(T.GetConfigsByType, generic)
    if type(configs) ~= "table" then return nil end
    for _, configID in ipairs(configs) do
        local config = Call(T.GetConfigInfo, configID)
        local staged = Call(T.ConfigHasStagedChanges, configID)
        if type(config) == "table" and staged ~= true then
            for _, treeID in ipairs(config.treeIDs or {}) do
                local nodes = Call(T.GetTreeNodes, treeID)
                if type(nodes) == "table" then
                    for _, nodeID in ipairs(nodes) do
                        local node = Call(T.GetNodeInfo, configID, nodeID)
                        if type(node) == "table" then
                            for _, entryID in ipairs(node.entryIDs or {}) do
                                local entry = Call(T.GetEntryInfo, configID, entryID)
                                local def = type(entry) == "table" and Call(T.GetDefinitionInfo, entry.definitionID)
                                if type(def) == "table" then
                                    local name = M.Text(def.overrideName)
                                    if not name or name == "" then
                                        name = M.Text(Call(C_Spell and C_Spell.GetSpellName or GetSpellInfo, def.spellID))
                                    end
                                    if name == "Well Rested" then
                                        -- ranksPurchased reflects committed purchases; currentRank can include previews.
                                        local rank = M.Number(node.ranksPurchased)
                                        if rank and rank >= 0 and rank <= 5 then return math.floor(rank) end
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end
end
ns.DetectRank = DetectRank

function ns.Capture(logout)
    if not ready then return end
    local name, realm = Name(), M.Text(Call(GetRealmName))
    if not name or not realm then return end
    local guid = M.Text(Call(UnitGUID, "player"))
    -- Forever can return an empty realm, while Broker Everything keeps an
    -- internal realm label. A character GUID is stable across both labels.
    local key = guid and "guid:" .. guid or realm .. "\031" .. name
    -- Preserve history and manual rank after a character rename.
    if not db.characters[key] and guid then
        for oldKey, c in pairs(db.characters) do
            if c.guid == guid then db.characters[key] = c; db.characters[oldKey] = nil; break end
        end
    end
    current = db.characters[key] or {}
    db.characters[key] = current
    currentKey, ns.currentKey = key, key
    current.name, current.realm, current.guid = name, realm, guid
    current.imported = nil
    -- Upgrade old versions' name-only placeholders without discarding any
    -- character that has its own GUID or an actual XP observation.
    for oldKey, c in pairs(db.characters) do
        if oldKey ~= key and c.name == name and not c.guid and not c.observedAt then
            db.characters[oldKey] = nil
        end
    end
    local _, class = Call(UnitClass, "player")
    current.class = M.Text(class) or current.class
    current.faction = M.Text(Call(UnitFactionGroup, "player")) or current.faction
    current.level = M.Number(Call(UnitLevel, "player")) or current.level
    local maximum = M.Number(Call(UnitXPMax, "player"))
    local xp = M.Number(Call(UnitXP, "player"))
    local readOK, rested
    if type(GetXPExhaustion) == "function" then readOK, rested = pcall(GetXPExhaustion) end
    -- A nil exhaustion pool is the API's normal zero-rested result.
    if not readOK or (issecretvalue and issecretvalue(rested)) then rested = nil
    elseif rested == nil then rested = 0 else rested = M.Number(rested) end
    local maxLevel = M.Number(Call(GetMaxPlayerLevel)) or M.Number(MAX_PLAYER_LEVEL) or 60
    current.atCap = current.level and current.level >= maxLevel or false
    if maximum and maximum > 0 and xp and xp >= 0 and rested and rested >= 0 then
        current.xpMax, current.xp, current.rested = maximum, xp, rested
        current.observedAt = GetServerTime()
        current.observedLevel = current.level
        current.lastReadUnavailable = nil
    elseif not current.atCap then
        -- Login/logout/loading and combat restrictions can temporarily hide XP.
        -- Keep the last good sample; a failed read is not a zero balance.
        -- Model.Project rejects a sample from a different observed level.
        current.lastReadUnavailable = true
    end
    local restOK, resting
    if type(IsResting) == "function" then restOK, resting = pcall(IsResting) end
    if not restOK or (issecretvalue and issecretvalue(resting)) then current.resting = nil
    else
        if resting == nil or resting == false then current.resting = false
        elseif resting == true or resting == 1 then current.resting = true end
    end
    current.zone = M.Text(Call(GetRealZoneText)) or current.zone
    current.subzone = M.Text(Call(GetSubZoneText)) or ""
    current.seenAt = GetServerTime()
    current.logoutAt = logout and current.seenAt or nil
    ns.current = current
    if ns.OnChanged then ns.OnChanged() end
end

-- Import identities only. Broker Everything may have no XP module data, so
-- imported characters remain explicitly unmeasured until their first login.
local function ImportBrokerNames()
    local source = _G.Broker_Everything_CharacterDB
    if type(source) ~= "table" then return end
    local fullNames, recordedNames = {}, {}
    for _, c in pairs(db.characters) do
        if c.guid or c.observedAt then recordedNames[c.name] = true end
    end
    for _, c in pairs(source) do
        if type(c) == "table" and type(c.name) == "string" and c.name:find(" ",1,true) then
            fullNames[c.name:match("^(%S+)")] = true
        end
    end
    for oldKey, c in pairs(source) do
        if type(c) == "table" and type(c.name) == "string" and type(oldKey) == "string"
            and not recordedNames[c.name]
            and not (not c.name:find(" ",1,true) and fullNames[c.name]) then
            local prefix = c.name .. "-"
            local realm = oldKey:sub(1,#prefix) == prefix and oldKey:sub(#prefix+1)
            if realm and realm ~= "" then
                local key = realm .. "\031" .. c.name
                if not db.characters[key] then
                    db.characters[key] = {name=c.name,realm=realm,level=M.Number(c.level),class=c.class,faction=c.faction,imported=true}
                end
            end
        end
    end
end
ns.ImportBrokerNames = ImportBrokerNames

local function UpdateRank()
    if current and current.rankOverride == nil then
        -- A failed scan invalidates the old rank instead of preserving a possibly reset perk.
        current.rank = DetectRank()
    end
end

local function Start()
    if ready then return end
    ForeverRestedDB = type(ForeverRestedDB) == "table" and ForeverRestedDB or {}
    db = ForeverRestedDB
    db.version = 1
    db.characters = type(db.characters) == "table" and db.characters or {}
    db.sort = db.sort == "name" and "name" or "full"
    db.mode = db.mode == "account" and "account" or "current"
    ns.db = db
    ImportBrokerNames()
    ready = true
    ns.Capture()
    UpdateRank()
    if ns.OnChanged then ns.OnChanged() end
    ns.ticker = C_Timer.NewTicker(30, function() ns.Capture() end)
    -- Generic trait data can arrive after PLAYER_LOGIN.
    C_Timer.After(3, function() UpdateRank(); ns.Capture() end)
end

frame:SetScript("OnEvent", function(_, event, unit)
    if event == "PLAYER_LOGIN" then Start()
    elseif event == "PLAYER_LOGOUT" then UpdateRank(); ns.Capture(true)
    elseif ready and not (event == "PLAYER_XP_UPDATE" and unit and unit ~= "player") then
        if event == "TRAIT_CONFIG_UPDATED" or event == "TRAIT_CONFIG_LIST_UPDATED" then UpdateRank() end
        ns.Capture()
        if event == "PLAYER_LEVEL_UP" or event == "PLAYER_REGEN_ENABLED" then
            C_Timer.After(.2, function() ns.Capture() end)
        end
    end
end)
for _, event in ipairs({"PLAYER_LOGIN","PLAYER_LOGOUT","PLAYER_ENTERING_WORLD","PLAYER_XP_UPDATE",
    "UPDATE_EXHAUSTION","PLAYER_UPDATE_RESTING","PLAYER_LEVEL_UP","ZONE_CHANGED",
    "ZONE_CHANGED_INDOORS","ZONE_CHANGED_NEW_AREA","PLAYER_LEAVING_WORLD","PLAYER_REGEN_ENABLED",
    "TRAIT_CONFIG_UPDATED","TRAIT_CONFIG_LIST_UPDATED"}) do
    pcall(frame.RegisterEvent,frame,event)
end
ns.Start = Start

-- Read-only public snapshots for our account manager. Keep estimation in the
-- same model as Rested Ledger; callers never receive the mutable saved record.
ForeverRestedLedgerAPI = { major=1 }
function ForeverRestedLedgerAPI.Rows()
    local out={}
    if not ready then return out end
    for key,c in pairs(db.characters) do
        if type(c)=="table" and type(c.guid)=="string" then
            local r=M.Project(c,GetServerTime(),key==currentKey)
            out[#out+1]={guid=c.guid,name=c.name,balance=M.Balance(r),known=r.known,
                estimated=r.estimated,fullness=r.fullness,fillsIn=r.fillsIn,
                rank=r.rank,rankKnown=r.rankKnown,at=c.observedAt,resting=c.resting}
        end
    end
    return out
end
