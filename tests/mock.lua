unpack=unpack or table.unpack
strmatch=string.match
function wipe(t) for k in pairs(t) do t[k]=nil end return t end
table.wipe=wipe
function securecallfunction(fn,...) return fn(...) end
function geterrorhandler() return error end
TestAddon={}
Mock={now=100000,level=10,xp=200,xpMax=10000,rested=2500,resting=true,first="Testmage",family="Kal",rank=3,secret={},frames={},after={}}
function issecretvalue(v) return rawequal(v,Mock.secret) end
function GetServerTime() return Mock.now end
function UnitName() return Mock.first,Mock.family end
UnitNameUnmodified=UnitName
function GetRealmName() return Mock.realm or "Forever PvE" end
function UnitGUID() return Mock.guid or "Player-91-0001" end
function UnitClass() return "Mage","MAGE" end
function UnitFactionGroup() return "Alliance" end
function UnitLevel() return Mock.level end
function UnitXP() return Mock.xp end
function UnitXPMax() return Mock.xpMax end
function GetXPExhaustion() return Mock.rested end
function IsResting() return Mock.resting end
function GetRealZoneText() return "Zephras Isle" end
function GetSubZoneText() return "Shen'dar Village" end
function GetMaxPlayerLevel() return 60 end
function IsShiftKeyDown() return Mock.shift end
function date(_,timestamp) return tostring(timestamp) end
C_Timer={After=function(_,fn) Mock.after[#Mock.after+1]=fn end,NewTicker=function(_,fn) Mock.ticker=fn;return {} end}
SlashCmdList={};UISpecialFrames={};DEFAULT_CHAT_FRAME={AddMessage=function(_,s) Mock.message=s end}
RAID_CLASS_COLORS={MAGE={colorStr="ff69ccf0"}}
function CreateFrame(_,name)
 local f={scripts={},events={},visible=false}
 function f:SetSize() end
 function f:SetPoint() end
 function f:GetHeight() return 1000 end
 function f:RegisterEvent(e) self.events[e]=true end
 function f:SetScript(e,fn) self.scripts[e]=fn end
 function f:Show() self.visible=true end
 function f:Hide() local was=self.visible;self.visible=false;if was and self.scripts.OnHide then self.scripts.OnHide(self) end end
 function f:IsShown() return self.visible end
 Mock.frames[#Mock.frames+1]=f
 if name then _G[name]=f end
 return f
end
UIParent=CreateFrame()
GameTooltip={lines={}}
function GameTooltip:SetOwner(owner) self.owner=owner;self.lines={} end
function GameTooltip:AddLine(text) self.lines[#self.lines+1]=text end
function GameTooltip:AddDoubleLine(a,b) self.lines[#self.lines+1]=a..": "..b end
function GameTooltip:Show() self.visible=true end
function GameTooltip:Hide() self.visible=false end
Enum={TraitConfigType={Generic=3}}
C_Traits={
 GetConfigsByType=function(t) assert(t==3);return {42} end,
 GetConfigInfo=function() return {treeIDs={7}} end,
 GetTreeNodes=function() return {88} end,
 GetNodeInfo=function() return {entryIDs={99},ranksPurchased=Mock.rank,currentRank=5} end,
 GetEntryInfo=function() return {definitionID=123} end,
 GetDefinitionInfo=function() return {overrideName="Well Rested"} end,
}
Broker_Everything_CharacterDB={
 ["Testmage Kal-CAMWOW internal realm"]={name="Testmage Kal",level=10,class="MAGE"},
 ["Barsaion-Forever PvE"]={name="Barsaion",level=12},
 ["Barsaion Kal-Forever PvE"]={name="Barsaion Kal",level=28,class="WARLOCK"},
 ["Barzee Kal-Forever PvE"]={name="Barzee Kal",level=7,class="ROGUE"},
}
