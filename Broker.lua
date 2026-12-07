local _, ns = ...
local M = ns.Model
local LDB = LibStub("LibDataBroker-1.1")
local QTip = LibStub("LibQTip-1.0")
local broker, tip, pinned, anchor, drawing, detailActive
local gold, gray, green, blue = "|cffffd36a", "|cffaaaaaa", "|cff66ee99", "|cff66ccff"
local reportAnchor = CreateFrame("Frame", "ForeverRestedReportAnchor", UIParent)
reportAnchor:SetSize(2,2)
reportAnchor:SetPoint("CENTER",UIParent,"CENTER",0,120)
reportAnchor:Hide()
UISpecialFrames[#UISpecialFrames+1] = "ForeverRestedReportAnchor"

local function Message(text)
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage(blue .. "Rested Ledger:|r " .. text) end
end

local function ClassName(c)
    local colors = CUSTOM_CLASS_COLORS or RAID_CLASS_COLORS
    local color = colors and colors[c.class or ""]
    local hex = color and color.colorStr
    return (hex and "|c" .. hex or "|cffffffff") .. (c.name or "Unknown") .. "|r"
end

local function Close()
    if tip then QTip:Release(tip); tip = nil end
    pinned = false
    detailActive = false
    GameTooltip:Hide()
    reportAnchor:Hide()
end
reportAnchor:SetScript("OnHide", function() if pinned then Close() end end)

local function Details(cell, r)
    detailActive = true
    local c = r.record
    GameTooltip:SetOwner(cell,"ANCHOR_RIGHT")
    GameTooltip:AddLine(ClassName(c))
    GameTooltip:AddDoubleLine("Realm / ruleset",c.realm or "Unknown",.7,.7,.7,1,1,1)
    GameTooltip:AddDoubleLine("Faction",c.faction or "Unknown",.7,.7,.7,1,1,1)
    GameTooltip:AddLine(M.Status(r),.4,.8,1)
    local place = c.zone or "Not recorded"
    if c.subzone and c.subzone ~= "" and c.subzone ~= c.zone then place = c.subzone .. ", " .. place end
    GameTooltip:AddDoubleLine("Last location",place,.7,.7,.7,1,1,1)
    if c.seenAt then
        GameTooltip:AddDoubleLine(c.logoutAt and "Logged out" or "Last seen",date("%b %d %H:%M",c.logoutAt or c.seenAt),.7,.7,.7,1,1,1)
        GameTooltip:AddDoubleLine("Time since seen",M.Duration(GetServerTime()-(c.logoutAt or c.seenAt)),.7,.7,.7,1,1,1)
    end
    if r.known then
        GameTooltip:AddDoubleLine("Rested XP",((r.estimated or r.cached) and "~" or "") .. tostring(math.floor(r.amount+.5)),.7,.7,.7,1,1,1)
        GameTooltip:AddDoubleLine("Last measured XP",tostring(math.floor(c.rested)),.7,.7,.7,1,1,1)
        GameTooltip:AddDoubleLine("Rested bubbles",("%.1f / %.1f"):format(r.percent/5,r.capPercent/5),.7,.7,.7,1,1,1)
        GameTooltip:AddDoubleLine("Well Rested",r.rankKnown and (r.rank .. "/5" .. (c.rankOverride and " (manual)" or "")) or "Unknown; estimate assumes 0/5",.7,.7,.7,1,1,1)
        GameTooltip:AddDoubleLine("Estimated cap",("%.0f%% of a level"):format(r.capPercent),.7,.7,.7,1,1,1)
        if r.fillsIn then
            GameTooltip:AddDoubleLine("Estimated full at",r.full and "Full now" or date("%b %d %H:%M",GetServerTime()+math.ceil(r.fillsIn)),.7,.7,.7,1,1,1)
        end
        if r.estimated then
            GameTooltip:AddLine("Offline estimate assumes this character stayed logged out.",.7,.7,.7,true)
        end
        if r.cached then
            GameTooltip:AddLine("Showing the last successful XP reading while the game temporarily withholds XP data.",1,.8,.3,true)
        end
    elseif not r.atCap then
        if c.observedAt then
            GameTooltip:AddLine("This character was recorded, but a readable XP balance is unavailable. Log in outside combat to refresh it.",1,.8,.3,true)
        else
            GameTooltip:AddLine("Log into this character once with Rested Ledger enabled to record its actual XP and resting state.",1,.8,.3,true)
        end
    end
    GameTooltip:Show()
end

local function ScrollWhenPlaced(candidate)
    if tip == candidate and M.Number(candidate:GetTop()) and M.Number(candidate:GetBottom()) then
        candidate:UpdateScrolling(UIParent:GetHeight()*.7)
        return true
    end
end

local function Draw()
    if not tip or not ns.db or drawing or detailActive then return end
    drawing = true
    tip:Clear()
    local title = tip:AddLine()
    tip:SetCell(title,1,gold .. "Rested Ledger|r","LEFT",6)
    tip:AddHeader("Character","Level","Rested XP","Pool*","Rest / logout location","Full in*")
    tip:AddSeparator()
    for _, r in ipairs(M.Rows(ns.db,ns.currentKey,GetServerTime())) do
        local c = r.record
        local pool = r.known and ("~%d%%"):format(math.floor(r.fullness*100+.5)) or "--"
        local full = r.atCap and "--" or r.full and green .. "Full|r"
            or r.fillsIn and "~" .. M.Duration(r.fillsIn) or "--"
        local status = M.Status(r)
        if r.live then status = (r.resting and green or gray) .. status .. "|r" end
        local name = ClassName(c) .. (r.live and gold .. " *|r" or "")
        local line = tip:AddLine(name,c.level or "?",M.Balance(r),pool,status,full)
        tip:SetLineScript(line,"OnEnter",Details,r)
        tip:SetLineScript(line,"OnLeave",function() detailActive = false; GameTooltip:Hide() end)
    end
    tip:AddSeparator()
    local line = tip:AddLine()
    tip:SetCell(line,1,gray .. "Rested XP = % of one level. ~ / * = estimate; hover a character for details.|r","LEFT",6)
    line = tip:AddLine()
    tip:SetCell(line,1,gray .. "Model: 150% cap; 5% / 8h in inns; world 4x slower; Well Rested +4% per rank.|r","LEFT",6)
    line = tip:AddLine()
    tip:SetCell(line,1,gray .. "Left-click: pin/close   Right-click: sort   Shift-click: show/hide max level|r","LEFT",6)
    line = tip:AddLine()
    tip:SetCell(line,1,gray .. "Sort: " .. (ns.db.sort == "name" and "Name" or "Most rested") .. "   /rledger help|r","LEFT",6)
    -- LibQTip's scrolling method reads screen coordinates. An acquired tooltip
    -- has none until it is anchored and shown; pooled tooltips need reanchoring.
    tip:SmartAnchorTo(anchor)
    tip:Show()
    if not ScrollWhenPlaced(tip) then
        local candidate = tip
        C_Timer.After(0,function() ScrollWhenPlaced(candidate) end)
    end
    drawing = false
end

local function Show(owner, pin)
    if not ns.db then return end
    Close()
    anchor, pinned = owner or reportAnchor, pin == true
    if pinned then reportAnchor:Show() end
    tip = QTip:Acquire("ForeverRestedLedgerTooltip",6,"LEFT","RIGHT","RIGHT","RIGHT","LEFT","RIGHT")
    Draw()
    if not pinned then
        tip:SetAutoHideDelay(.2,anchor,function() tip = nil; GameTooltip:Hide() end)
    else tip:SetAutoHideDelay(nil) end
end

local function Update()
    if not ns.db then return end
    local r = ns.current and M.Project(ns.current,GetServerTime(),true)
    if ns.db.mode == "account" then
        local full, tracked = 0,0
        for _, row in ipairs(M.Rows(ns.db,ns.currentKey,GetServerTime())) do
            if row.known and not row.atCap then tracked = tracked+1; if row.full then full = full+1 end end
        end
        broker.text = ("Rested: ~%d/%d full"):format(full,tracked)
    elseif r then
        local state = r.resting == nil and "Unknown" or r.resting and green .. "Resting|r" or gray .. "World|r"
        broker.text = "Rested " .. M.Balance(r) .. " | " .. state
    end
    if r and r.resting then broker.iconR,broker.iconG,broker.iconB = .4,1,.6
    else broker.iconR,broker.iconG,broker.iconB = 1,1,1 end
    if tip then Draw() end
end
ns.OnChanged = Update

broker = LDB:NewDataObject("Rested Ledger",{
    type="data source",label="Rested Ledger",text="Rested: log in",icon="Interface\\Icons\\Spell_Nature_Sleep",
    OnEnter=function(owner) if not pinned then ns.Capture(); Show(owner,false) end end,
    OnClick=function(owner,button)
        if not ns.db then return end
        if IsShiftKeyDown() then ns.db.hideMax = not ns.db.hideMax; Update()
        elseif button == "RightButton" then ns.db.sort = ns.db.sort == "name" and "full" or "name"; Update()
        elseif pinned then Close()
        else Show(owner,true) end
    end,
})
ns.broker = broker

SLASH_FOREVERRESTED1 = "/rledger"
SlashCmdList.FOREVERRESTED = function(input)
    if not ns.db then return end
    local command,arg = (input or ""):match("^%s*(%S*)%s*(.-)%s*$")
    command = command:lower()
    if command == "" then if pinned then Close() else ns.Capture(); Show(reportAnchor,true) end
    elseif command == "rank" and ns.current then
        local rank = tonumber(arg)
        if arg == "auto" then ns.current.rankOverride = nil; ns.current.rank = ns.DetectRank()
        elseif rank and rank == math.floor(rank) and rank >= 0 and rank <= 5 then ns.current.rankOverride = rank
        else Message("Use /rledger rank 0-5, or /rledger rank auto."); return end
        Update()
        local actual,known = M.Rank(ns.current)
        Message("Well Rested: " .. (known and actual .. "/5" or "unknown (assuming 0/5 for estimates)"))
    elseif command == "mode" and (arg == "current" or arg == "account") then ns.db.mode=arg; Update()
    elseif command == "sort" and (arg == "name" or arg == "full") then ns.db.sort=arg; Update()
    elseif command == "max" then ns.db.hideMax = not ns.db.hideMax; Update()
    elseif command == "refresh" then ns.Capture(); Message("Current character refreshed.")
    else
        Message("/rledger: pin/close the roster. Escape closes it.")
        Message("/rledger mode current|account; /rledger sort full|name; /rledger max")
        Message("/rledger rank 0-5|auto: this character's Well Rested perk. /rledger refresh")
    end
end

-- BEGIN STEWARD SHORT COMMANDS 20261203
do
    local specs = {{target="FOREVERRESTED",aliases={"/rr","/rrl"},label="Rested Ledger",fallback="/rledger"}}
    local function occupied(alias)
        local upper=alias:upper()
        for _,name in ipairs({"hash_SlashCmdList","hash_EmoteTokenList","hash_ChatTypeInfoList"}) do
            local cache=_G[name]
            if type(cache)=="table" and cache[upper]~=nil then return true end
        end
        -- Pending addon aliases and native secure/emote aliases may not yet
        -- have been imported into the client's dispatch caches.
        for name,value in pairs(_G) do
            if type(name)=="string" and (name:match("^SLASH_") or name:match("^EMOTE%d+_CMD%d+$"))
                and type(value)=="string" and not (issecretvalue and issecretvalue(value))
                and value:lower()==alias then return true end
        end
        return false
    end
    local done=false
    local function register()
        if done then return end
        done=true
        for _,spec in ipairs(specs) do
            local handler=SlashCmdList[spec.target]
            if type(handler)~="function" and type(hash_SlashCmdList)=="table" then
                handler=hash_SlashCmdList[spec.fallback:upper()]
            end
            -- An intentionally inactive companion must stay inactive.
            if type(handler)=="function" then
                local key="STEWARD_SHORT_"..spec.target
                local index,first=1,nil
                for _,alias in ipairs(spec.aliases) do
                    if not occupied(alias) then
                        _G["SLASH_"..key..index]=alias
                        first=first or alias;index=index+1
                    end
                end
                if first then
                    -- Globals precede the handler: native SlashCmdList may
                    -- import aliases immediately through its metatable.
                    SlashCmdList[key]=handler
                    if spec.chosen then spec.chosen(first) end
                elseif #spec.fallback>4 then
                    print(spec.label..": short commands are in use; use "..spec.fallback..".")
                end
            end
        end
    end
    local frame=CreateFrame("Frame")
    frame:RegisterEvent("PLAYER_LOGIN")
    frame:SetScript("OnEvent",function(self)
        self:UnregisterEvent("PLAYER_LOGIN")
        C_Timer.After(0,register)
    end)
    if IsLoggedIn and IsLoggedIn() then C_Timer.After(0,register) end
end
-- END STEWARD SHORT COMMANDS 20261203
