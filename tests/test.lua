local A,M=TestAddon,TestAddon.Model
TestChecks=0
local function eq(a,b,label) TestChecks=TestChecks+1;assert(a==b,(label or "value")..": "..tostring(a).." ~= "..tostring(b)) end
local function near(a,b,label) TestChecks=TestChecks+1;assert(math.abs(a-b)<.001,(label or "number")..": "..tostring(a).." ~= "..b) end
local function has(a,b) TestChecks=TestChecks+1;assert(a:find(b,1,true),a.." lacks "..b) end
local function count(t) local n=0;for _ in pairs(t) do n=n+1 end;return n end

local c={xpMax=10000,rested=0,resting=true,logoutAt=100,rank=0}
local r=M.Project(c,100+8*3600,false)
near(r.amount,500,"8 hours in inn")
near(r.percent,5)
near(r.cap,15000)
eq(r.estimated,true)
near(c.rested,0,"projection does not accumulate into saved base")
near(M.Project(c,100+16*3600,false).amount,1000,"no double counting")
c.resting=false
near(M.Project(c,100+8*3600,false).amount,125,"world is slower")
c.rank=5;c.resting=true
near(M.Project(c,100+8*3600,false).amount,600,"WR rate")
near(M.Project(c,100+8*3600,false).cap,18000,"WR cap")
c.rankOverride=0
near(M.Project(c,100+8*3600,false).amount,500,"manual rank override")
c.rankOverride=nil;c.rank=nil
eq(M.Project(c,100,false).rankKnown,false,"unknown perk not silently detected as zero")
c.rank=0
near(M.Project(c,99,false).amount,0,"clock moved backward")
eq(M.Project(c,100+99999999,false).full,true,"offline cap saturation")
near(M.Project(c,100+99999999,false).amount,15000)
near(M.Project(c,100+8*3600,true).amount,0,"live data is not estimated")
c.logoutAt=nil
eq(M.Project(c,999999,false).estimated,false,"missing logout stays snapshot")
eq(M.Project(c,999999,false).fillsIn,nil)
c.rested=nil
eq(M.Project(c,100,false).known,false,"unmeasured is not zero XP")
eq(M.Project({atCap=true},100,false).atCap,true)
eq(M.Duration(86401),"1d 0h")

-- Reproduce Forever's empty realm plus Broker Everything's internal realm label.
Mock.realm=""
A.frame.scripts.OnEvent(A.frame,"PLAYER_LOGIN")
eq(count(A.db.characters),3,"current plus imported full names, no old alias")
eq(A.currentKey,"guid:Player-91-0001","identity is GUID based with empty realm")
eq(A.db.characters["CAMWOW internal realm\031Testmage Kal"],nil,"imported duplicate removed")
A.ImportBrokerNames()
eq(count(A.db.characters),3,"later imports do not recreate the placeholder")
local history=A.current
Mock.realm="A different realm label"
A.Capture()
eq(A.current,history,"realm label change preserves measured record")
eq(count(A.db.characters),3,"realm label change does not add character")
eq(A.current.name,"Testmage Kal","Forever surname")
eq(A.current.rank,3,"committed perk rank, ignores preview currentRank")
eq(A.current.rested,2500,"actual balance")
eq(A.current.logoutAt,nil,"online has no logout timestamp")
eq(A.db.characters["Forever PvE\031Barsaion Kal"].rested,nil,"import identities only")
has(A.broker.text,"25.0% lvl")
has(A.broker.text,"Resting")
local saved=A.current.rested
Mock.now=Mock.now+100
A.frame.scripts.OnEvent(A.frame,"PLAYER_XP_UPDATE","party1")
eq(A.current.seenAt,100000,"ignore other units")
Mock.rested=nil
A.frame.scripts.OnEvent(A.frame,"UPDATE_EXHAUSTION")
eq(A.current.rested,0,"nil exhaustion means no rested XP")
Mock.resting=false;Mock.rested=3000
A.frame.scripts.OnEvent(A.frame,"PLAYER_UPDATE_RESTING")
eq(A.current.resting,false)
has(A.broker.text,"World")
A.frame.scripts.OnEvent(A.frame,"PLAYER_LOGOUT")
eq(A.current.logoutAt,Mock.now,"logout time captured")
eq(A.current.resting,false,"world logout remembered")
local previous=A.current
Mock.first="Newname"
A.Capture()
eq(A.current,previous,"GUID rename preserves history")
eq(A.db.characters["Forever PvE\031Testmage Kal"],nil,"old renamed identity removed")
eq(count(A.db.characters),3)
eq(A.current.logoutAt,nil,"next live snapshot removes logout flag")

-- Existing 1.0.1 data migrates from a realm/name key and keeps history/settings.
local oldKey="old-realm\031Newname Kal"
A.db.characters[oldKey]=A.db.characters[A.currentKey]
A.db.characters[A.currentKey]=nil
A.db.characters[oldKey].rankOverride=2
A.Capture()
eq(A.current,previous,"old saved identity migrates without replacing its table")
eq(A.current.rankOverride,2,"migration keeps manual perk setting")
eq(A.db.characters[oldKey],nil,"old saved key removed")
A.current.rankOverride=nil

Mock.rested=Mock.secret
A.Capture()
eq(A.current.rested,3000,"restricted read preserves last measured balance")
eq(A.current.lastReadUnavailable,true)
has(M.Balance(M.Project(A.current,Mock.now,true)),"~")
Mock.rested=5000;Mock.level=11;Mock.xpMax=12000
A.frame.scripts.OnEvent(A.frame,"PLAYER_LEVEL_UP")
eq(A.current.xpMax,12000,"level up uses new level's XP requirement")
near(M.Project(A.current,Mock.now,true).percent,5000/120)
Mock.level=60;Mock.xpMax=0
A.Capture()
eq(A.current.atCap,true)
eq(M.Balance(M.Project(A.current,Mock.now,true)),"Max level")
Mock.level=11;Mock.xpMax=12000
A.Capture()

SlashCmdList.FOREVERRESTED("rank 5")
eq(A.current.rankOverride,5)
SlashCmdList.FOREVERRESTED("rank 6")
eq(A.current.rankOverride,5,"invalid rank rejected")
SlashCmdList.FOREVERRESTED("rank auto")
eq(A.current.rankOverride,nil)
eq(A.current.rank,3)
local traitAPI=C_Traits;C_Traits=nil
A.frame.scripts.OnEvent(A.frame,"TRAIT_CONFIG_UPDATED")
eq(A.current.rank,nil,"lost trait data becomes explicitly unknown")
C_Traits=traitAPI
A.frame.scripts.OnEvent(A.frame,"TRAIT_CONFIG_LIST_UPDATED")
eq(A.current.rank,3)

local owner=CreateFrame()
A.broker.OnEnter(owner)
eq(Mock.tip.visible,true,"hover report")
eq(Mock.tip.delay,.2,"hover auto hide")
eq(Mock.tip.anchor,owner,"anchored before real scrolling")
eq(Mock.tip.outerHeight,220,"real scrolling method completed")
local calls=Mock.scrollCalls
Mock.noGeometry=true
A.broker.OnEnter(owner)
eq(Mock.scrollCalls,calls,"missing layout coordinates skip scrolling")
Mock.noGeometry=false
Mock.after[#Mock.after]()
eq(Mock.scrollCalls,calls+1,"scrolling retried after layout is available")
local row=Mock.tip.scripts[4].OnEnter
row[1](owner,row[2])
eq(GameTooltip.visible,true,"row detail tooltip")
has(table.concat(GameTooltip.lines," "),"Zephras Isle")
A.broker.OnClick(owner,"LeftButton")
eq(Mock.tip.delay,nil,"click pins report")
eq(ForeverRestedReportAnchor:IsShown(),true)
ForeverRestedReportAnchor:Hide()
eq(Mock.tip.visible,false,"Escape closes pinned report")
SlashCmdList.FOREVERRESTED("")
eq(Mock.tip.visible,true,"slash opens roster")
SlashCmdList.FOREVERRESTED("")
eq(Mock.tip.visible,false,"slash closes roster")
A.broker.OnClick(owner,"RightButton")
eq(A.db.sort,"name")
Mock.shift=true;A.broker.OnClick(owner,"LeftButton");Mock.shift=false
eq(A.db.hideMax,true)
SlashCmdList.FOREVERRESTED("mode account")
has(A.broker.text,"Rested: ~")
SlashCmdList.FOREVERRESTED("mode current")
has(A.broker.text,"Rested ")
local api=GetXPExhaustion;GetXPExhaustion=nil
A.Capture()
eq(A.current.rested,5000,"missing API preserves measured balance")
eq(A.current.lastReadUnavailable,true)
GetXPExhaustion=api
A.Capture()
eq(A.current.rested,5000)
GetXPExhaustion=function() error("temporarily unavailable") end
A.Capture()
eq(A.current.rested,5000,"failing API preserves measured balance")
eq(A.current.lastReadUnavailable,true)
GetXPExhaustion=api
A.Capture()
local restingAPI=IsResting;IsResting=nil
A.Capture()
eq(A.current.resting,nil,"missing resting API is unknown")
IsResting=restingAPI
A.Capture()
IsResting=function() error("temporarily unavailable") end
A.Capture()
eq(A.current.resting,nil,"failing rest API is unknown, not world")
has(A.broker.text,"Unknown")
IsResting=restingAPI
A.Capture()
C_Traits.ConfigHasStagedChanges=function() return true end
eq(A.DetectRank(),nil,"uncommitted perk previews are not trusted")
C_Traits.ConfigHasStagedChanges=nil
eq(A.DetectRank(),3)

-- Sorting: current first, full alts next; unknown entries last, max levels hidden.
local rows=M.Rows({sort="full",characters={a={name="A",xpMax=100,rested=0},b={name="B",xpMax=100,rested=150},c={name="C"}}},"a",100)
eq(rows[1].key,"a")
eq(rows[2].key,"b")
eq(rows[3].key,"c")

-- Logout APIs may become unreadable after a successful playing-session read.
-- Then another character loads the same account database.
Mock.rested=4400;Mock.xpMax=10000;Mock.xp=200;Mock.level=15;Mock.rank=0
Mock.first="Barchai";Mock.guid="Player-91-druid"
A.Capture()
local druid=A.current
local druidKey=A.currentKey
eq(druid.rested,4400)
eq(druid.observedLevel,15)
Mock.now=Mock.now+10;Mock.xpMax=0;Mock.xp=nil;Mock.rested=Mock.secret
A.frame.scripts.OnEvent(A.frame,"PLAYER_LOGOUT")
eq(druid.rested,4400,"logout preserves last readable rested XP")
eq(druid.xpMax,10000,"logout preserves level XP requirement")
eq(druid.logoutAt,Mock.now)
Mock.guid="Player-91-mage";Mock.first="Testmage";Mock.level=11
Mock.xpMax=8800;Mock.xp=8485;Mock.rested=1066
A.Capture()
eq(A.db.characters[druidKey],druid,"switching characters retains prior snapshot")
eq(druid.rested,4400)
local offline=M.Project(druid,Mock.now+8*3600,false)
eq(offline.known,true,"previous character still has a usable balance")
eq(offline.estimated,true)
near(offline.amount,4525,"world logout estimate uses preserved snapshot")
local oldObserved=A.current.observedAt
Mock.level=12;Mock.rested=Mock.secret
A.frame.scripts.OnEvent(A.frame,"PLAYER_LEVEL_UP")
eq(A.current.rested,1066,"level-up doesn't delete old sample")
eq(A.current.observedLevel,11)
eq(A.current.observedAt,oldObserved)
eq(M.Project(A.current,Mock.now,true).known,false,"old-level percentage not presented as new-level reading")
Mock.rested=200;Mock.xpMax=10000;Mock.xp=50
A.frame.scripts.OnEvent(A.frame,"PLAYER_REGEN_ENABLED")
Mock.after[#Mock.after]()
eq(A.current.observedLevel,12)
eq(A.current.rested,200)
eq(A.current.lastReadUnavailable,nil,"fresh sample clears temporary restriction flag")
eq(M.Project(A.current,Mock.now,true).known,true)
eq(M.Project(A.current,Mock.now,true).cached,false)
eq(M.Status(M.Project({name="Recorded",observedAt=100},Mock.now,false)),"XP reading unavailable")
eq(M.Status(M.Project({name="Never seen"},Mock.now,false)),"Log in to record")
