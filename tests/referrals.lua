-- Offline Forever party and guild fixtures. No client or transport.
local R={Guild={},C={}}
local G=R.Guild
for _,file in ipairs({"Core","Locale","Referrals"}) do
    assert(loadfile("RaidRecall/"..file..".lua"))("RaidRecall",R)
end
local now,scope,kind,combat=200000,"Guild A","party",false
local owner,allowed="Leader Stone",true
GetServerTime=function() return now end
C_DateAndTime={GetCurrentCalendarTime=function()
    return {year=2026,month=12,monthDay=22,weekday=3,hour=15,minute=30}
end}
R.Initialize({})
local current,nextWeek=R.ThisWeek(),R.Week(1)
local need={role="Healer",class="Shaman",spec="Restoration",count=1}
local board={referrals=true,leader=owner,id=7,week=current,date="2026-12-25",time="20:00",
    planned=39,cap=40,rev=1,title="Onyxia's Lair A",needs={need}}
local roster={[R.Key(owner)]={name=owner}}
function G.Roster() return roster end
function G.Me() return "Guild Member" end
function G.Mode() return scope and "guild" or "solo" end
function G.Scope() return scope end
function G.Can(id,name) return allowed and id==7 and name==owner end
function G.Board(week,id)
    assert(week==current or week==nextWeek)
    if board.week==week and board.id==id then return board end
end
local name="Étoile Moon"
local party={party1={name,"Chaman","SHAMAN","HEALER"},party2={owner,"Shaman","SHAMAN","HEALER"},
    party3={"Twin Stone","Warrior","WARRIOR","TANK"},party4={"Twin Moon","Shaman","SHAMAN","NONE"}}
local secret={}
issecretvalue=function(v) return v==secret end
UnitIsPlayer=function(token) return party[token]~=nil end
UnitIsConnected=UnitIsPlayer
NameUtil={GetUnmodifiedUnitFullName=function(token) return party[token][1] end}
UnitClass=function(token) return party[token][2],party[token][3] end
UnitGroupRolesAssigned=function(token) return party[token][4] end
InCombatLockdown=function() return combat end
IsInInstance=function() return kind~="none",kind end
IsInRaid=function() return kind=="raid" end
local registered,dispatch={},nil
function CreateFrame()
    assert(not dispatch)
    return {
        RegisterEvent=function(_,event) registered[event]=true end,
        SetScript=function(_,_,fn) dispatch=fn end,
    }
end
local function event(e,...) assert(registered[e]) dispatch(nil,e,...) end
local function forbidden() error("Unexpected side effect") end
SendChatMessage,G.Send,InviteUnit,R.Remember,R.RecordContact=forbidden,forbidden,forbidden,forbidden,forbidden
local modal,confirm,selected,draft,prepare,chatAvailable,edits
local calls,buttons=0,{}
function R.HasModal() return modal~=nil end
function R.CloseModal() modal,confirm,buttons=nil,nil,{} end
function R.Confirm(title,_,_,fn)
    assert(not modal)
    modal,confirm=title,function() R.CloseModal() fn() end
end
function R.Modal(title,w,h,build)
    R.CloseModal()
    modal=title
    build({})
end
function R.Input(_,text,x,y,w,h,_,fn)
    draft,edits=text,fn
    return {HighlightText=function() selected=true end}
end
function R.Button(_,label,x,y,w,h,fn) buttons[label]=fn end
function R.Toast() assert(not combat) end
function R.Panel() return {} end
R.Rule=R.Panel
function R.Art() end
function R.Text() end
function R.PrepareChat(mode,target,text)
    assert(mode=="WHISPER" and not combat)
    calls=calls+1
    prepare={target,text}
    return chatAvailable
end
local reward="LFG_COMPLETION_REWARD"
G.StartReferrals()
G.StartReferrals()
assert(not G.PendingReferral() and not registered.BOSS_KILL)
for _,zone in ipairs({"raid","pvp","none"}) do
    kind=zone
    event(reward)
    assert(not modal and not G.CheckReferral())
end
kind="party"
for _,flag in ipairs({"dev","solo","optout","withdrawn","unauthorized","full","expired","mismatch","secret","unknown","count"}) do
    G.dev=flag=="dev"
    scope=flag~="solo" and "Guild A" or nil
    R.db.settings.noReferrals=flag=="optout"
    board.referrals=flag~="withdrawn"
    allowed=flag~="unauthorized"
    board.planned=flag=="full" and 40 or 39
    board.date=flag=="expired" and "2026-12-21" or "2026-12-25"
    need.class=flag=="mismatch" and "Priest" or "Shaman"
    party.party1[1]=flag=="secret" and secret or name
    party.party1[4]=flag=="unknown" and "NONE" or "HEALER"
    need.count=flag=="count" and 0 or 1
    event(reward)
    assert(not modal and not G.PendingReferral(),flag)
    event("PLAYER_LOGOUT")
end
need.count=1
event("GROUP_ROSTER_UPDATE")
event("ENCOUNTER_END",42,"First boss",1,5,0)
event("ENCOUNTER_END",42,"First boss",1,5,1)
assert(not modal and not G.PendingReferral() and calls==0)
local before=party
party={party1={"New Player","Mage","MAGE","NONE"}}
event("GROUP_ROSTER_UPDATE")
assert(not G.CheckReferral() and not modal,"a new group inherited the previous candidate")
party=before
event("GROUP_ROSTER_UPDATE")
kind="none"
assert(G.CheckReferral() and confirm)
confirm()
assert(modal and draft:find("Restoration Shaman") and calls==0)
board.rev=2
buttons["Prepare whisper"]()
assert(not modal and calls==0)
now=now+901
assert(not G.CheckReferral())
kind,combat="party",true
event(reward)
assert(G.PendingReferral() and not modal and not G.CheckReferral())
combat,modal=false,"Existing form"
event("PLAYER_REGEN_ENABLED")
assert(G.PendingReferral() and modal=="Existing form" and not G.CheckReferral())
R.CloseModal()
event("PLAYER_REGEN_ENABLED")
assert(modal and calls==0 and not G.PendingReferral())
edits("/guild No")
buttons["Prepare whisper"]()
assert(calls==0)
edits("Thanks for the run!")
buttons["Prepare whisper"]()
assert(calls==1 and selected and modal)
chatAvailable=true
buttons["Prepare whisper"]()
assert(calls==2 and prepare[1]==name and prepare[2]=="Thanks for the run!" and not modal)
event(reward)
assert(not modal and calls==2 and not G.CheckReferral())
now=now+901
board.week,board.date=nextWeek,"2027-01-01"
party.party4[4]="HEALER"
event(reward)
assert(modal and buttons["Next   1 / 2"])
buttons["Next   1 / 2"]()
scope="Guild B"
buttons["Prepare whisper"]()
assert(not modal and calls==2)
now=now+901
event(reward)
assert(modal)
board.referrals=false
buttons["Prepare whisper"]()
assert(not modal and calls==2)
assert(not next(R.db.guests) and not next(R.db.history) and not next(R.Team().contacts))
now=now+901
board.referrals=true
local focus={}
GetCurrentKeyBoardFocus=function() return focus end
event(reward)
assert(not modal and G.PendingReferral())
focus=nil
event("PLAYER_REGEN_ENABLED")
assert(modal and calls==2)
now=now+601
buttons["Prepare whisper"]()
assert(not modal and calls==2)
-- The fallback keeps the entire surname and never joins secret components.
NameUtil=nil
Constants={CharacterNameSeparatorConsts={CHARACTERNAME_SURNAME_SEPARATOR=" "}}
UnitNameUnmodified=function(token)
    if token=="party1" then return "Étoile","Moon" end
    return "Twin",secret
end
for _,code in ipairs({"enUS","frFR","esES","deDE","ptBR","ruRU","zhCN","zhTW"}) do
    R.db.settings.locale=code
    now=now+901
    event(reward)
    assert(modal and #draft<=240 and draft:find("Restoration Shaman") and draft:find(board.title,1,true)
        and draft:find(board.date,1,true) and draft:find(board.time,1,true),code)
    buttons["Prepare whisper"]()
    assert(prepare[1]==name and prepare[2]==draft and not modal)
end
print("Offline dungeon referrals passed: event scope, manual confirmation, permissions, expiry, combat, exact names, draft only")
