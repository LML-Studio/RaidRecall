-- Fake server clock, login boundaries and delayed transport. No WoW calls.
local now,timers,queries=1800000000,{},0
local scope,allowed,combat="Cedar",true,false
local data={Cedar={},Willow={}}
local me,first,other,guest="River Moss","Dawn Vale","Dawn Hill","Dawn Sky"
local roster,raid,connected={},{},{}
for _,name in ipairs({me,first,other}) do roster[name:lower()]={name=name,online=true} end
C_Timer={After=function(delay,callback)
    timers[#timers+1]={at=now+delay,fn=callback}
end}
local function advance(n)
    local untilTime=now+n
    while true do
        table.sort(timers,function(a,b) return a.at<b.at end)
        if not timers[1] or timers[1].at>untilTime then break end
        local task=table.remove(timers,1)
        now=task.at
        task.fn()
    end
    now=untilTime
end
function InCombatLockdown() return combat end
function IsInRaid() return true end
function UnitIsConnected(unit) return connected[tonumber(unit:sub(5))] end
local G,R
local function login()
    timers={}
    G={}
    R={Guild=G,roster={}}
    assert(loadfile("RaidRecall/Core.lua"))("RaidRecall",R)
    function R.Now() return now end
    function G.Mode() return "guild" end
    function G.Scope() return scope end
    function G.Data() return data[scope] end
    function G.Can(id) return allowed and id==7 end
    function G.Me() return me end
    function G.Roster() return roster end
    function R.roster.Snapshot() return table.concat(raid,",,\n")..",,",0 end
    function G.CheckVersions(isRaid)
        assert(not isRaid and not G.dev and allowed and not combat)
        queries=queries+1
        G.PresenceCheck(false)
    end
    assert(loadfile("RaidRecall/Presence.lua"))("RaidRecall",R)
    G.StartPresence()
end
local function record(name,isRaid) return G.VersionHistory(isRaid)[name:lower()] end
local function online(name,on)
    roster[name:lower()].online=on
    G.PresenceChanged()
end
login()
advance(10)
assert(queries==0 and not next(G.VersionHistory()))
G.PresenceCheck(false)
assert(record(me).version==R.version and record(first).status=="Checking")
advance(1)
local when=now
G.PresenceReply(false,first,"1.1")
G.PresenceReply(false,first,"1.9")
G.PresenceReply(false,"Dawn","3")
assert(record(first).at==when and record(first).version=="1.1" and not record("Dawn"))
advance(60)
assert(record(other).status=="No reply" and record(first).status=="Verified")
online(first,false)
login()
advance(10)
assert(record(first).version=="1.1" and record(first).status=="Verified" and queries==0)
assert(record(other).status=="No reply" and not record(other).version)
online(first,true)
assert(record(first).status=="Check again")
for i=1,30 do G.PresenceChanged() end
advance(5)
assert(queries==1 and record(first).status=="Checking")
advance(60)
assert(record(first).status=="No reply" and record(first).version=="1.1")
assert(record(first).at==when and record(first).checked>when)
online(first,false)
login()
assert(record(first).status=="No reply" and record(first).version=="1.1")
online(first,true)
combat=true
advance(10)
combat=false
assert(queries==1 and record(first).status=="Check again")
G.PresenceCheck(false)
G.PresenceReply(false,first,"2.0")
G.PresenceReply(false,other,"3.0")
advance(60)
G.PresenceCheck(false)
online(first,false)
advance(60)
assert(record(first).status=="Verified" and record(first).version=="2.0")
online(other,false)
advance(600)
online(first,true)
online(other,true)
advance(5)
assert(queries==2)
G.PresenceReply(false,other,"3.1")
G.PresenceReply(false,first,"2.1")
advance(60)
online(first,false)
online(first,true)
advance(10)
assert(queries==2)
login()
allowed=false
G.PresenceChanged()
advance(5)
assert(queries==2 and not next(G.VersionHistory()))
allowed=true
G.PresenceChanged()
G.dev=true
G.PresenceChanged()
advance(5)
assert(queries==2 and not next(G.VersionHistory()))
G.dev=false
scope="Willow"
G.PresenceChanged()
assert(not record(first))
scope="Cedar"
G.PresenceChanged()
assert(record(first).version=="2.1")
raid={me,first,guest}
connected={true,true,true}
local members={[me:lower()]=me,[first:lower()]=first,[guest:lower()]=guest}
G.PresenceCheck(true,members)
assert(record(first,true).version=="2.1" and record(first,true).status=="Checking")
G.PresenceReply(true,guest,"1.4")
advance(60)
assert(record(first,true).status=="No reply" and record(first,true).version=="2.1")
assert(record(guest,true).version=="1.4" and not record(guest,false))
G.PresenceCheck(true,members)
connected[3]=false
advance(60)
assert(record(guest,true).status=="Verified")
login()
assert(record(guest,true).version=="1.4")
G.PresenceCheck(true,members)
G.PresenceReply(true,first,"2.2")
assert(record(first).version=="2.2" and record(first,true).version=="2.2" and not record(guest))
local copy=record(guest,true)
copy.version="Invalid"
assert(record(guest,true).version=="1.4")
for i=1,205 do
    local name="Traveler "..i
    now=now+1
    G.PresenceCheck(true,{[name:lower()]=name})
    G.PresenceReply(true,name,"4.2")
end
local count=0
for _ in pairs(G.VersionHistory(true)) do count=count+1 end
assert(count==200 and record("Traveler 205",true) and not record("Traveler 1",true))

-- Exercise the real lifecycle and packet hooks against mocked game APIs.
local listener,transport
local onlineNow=true
local sent={}
function IsInGuild() return true end
function GetGuildInfo() return "Cedar" end
function GetRealmID() return 14 end
function GetNumGuildMembers() return 2 end
NameUtil={GetUnmodifiedUnitFullName=function() return me end}
function GetGuildRosterInfo(i)
    if i==1 then return me,"Guild Master",0,nil,nil,nil,nil,nil,true end
    return first,"Recruit",4,nil,nil,nil,nil,nil,onlineNow
end
function CreateFrame()
    local frame={}
    function frame:RegisterEvent() end
    function frame:SetScript(_,fn) listener=fn end
    return frame
end
C_ChatInfo={
    RegisterAddonMessagePrefix=function() return true end,
    SendAddonMessage=function(tag,text,channel,target)
        assert(tag=="RR2LML" and (channel=="GUILD" and not target or channel=="WHISPER" and target==first))
        if text:match("^V~") and #sent>=3 then assert(channel=="WHISPER") end
        sent[#sent+1]=text
        return 0
    end
}
local db={settings={}}
local function reload()
    timers={}
    local addon={db=db}
    for _,file in ipairs({"Core","Guild","Exchange","Presence"}) do
        assert(loadfile("RaidRecall/"..file..".lua"))("RaidRecall",addon)
    end
    function addon.Now() return now end
    function addon.ThisWeek() return "2026-12-21" end
    transport=addon.Guild
    transport.Init()
end
reload()
assert(transport.CheckVersions())
advance(1)
local nonce=assert(sent[2]:match("^V~(%d+)$"))
listener(nil,"CHAT_MSG_ADDON","RR2LML","W~"..nonce.."~3.4","WHISPER",first)
assert(transport.VersionHistory()[first:lower()].version=="3.4")
onlineNow=false
reload()
advance(6)
assert(#sent==3 and transport.VersionHistory()[first:lower()].status=="Verified")
assert(not transport.CheckVersions())
advance(600)
onlineNow=true
for i=1,12 do listener(nil,"GUILD_ROSTER_UPDATE") end
advance(6)
assert(#sent==4 and sent[4]:match("^V~"))
advance(60)
local row=transport.VersionHistory()[first:lower()]
assert(row.status=="No reply" and row.version=="3.4" and row.checked>row.at)
reload()
advance(10)
assert(#sent==5 and sent[5]=="Q","reload must preserve the automatic check cooldown")
onlineNow=false
listener(nil,"GUILD_ROSTER_UPDATE")
onlineNow=true
listener(nil,"GUILD_ROSTER_UPDATE")
advance(519)
assert(#sent==5 and not transport.CheckVersions())
db.settings.manualVersions=true
advance(180)
onlineNow=false
listener(nil,"GUILD_ROSTER_UPDATE")
onlineNow=true
listener(nil,"GUILD_ROSTER_UPDATE")
advance(600)
assert(#sent==5,"no idle scan or automatic query when disabled")
local previously=transport.VersionHistory()[first:lower()].checked
C_ChatInfo.SendAddonMessage=function() return 7 end
assert(transport.CheckVersions())
advance(62)
assert(transport.VersionHistory()[first:lower()].checked==previously,"failed dispatch counted as silence")
advance(600)
db.settings.manualVersions=false
assert(transport.CheckVersions(false,{[first:lower()]=first}))
db.settings.manualVersions=true
advance(62)
assert(transport.VersionHistory()[first:lower()].checked==previously,"canceled check counted as silence")
advance(600)
db.settings.manualVersions=false
function GetNumGuildMembers() return 3 end
local previousRoster=GetGuildRosterInfo
function GetGuildRosterInfo(i)
    if i==3 then return other,"Recruit",4,nil,nil,nil,nil,nil,true end
    return previousRoster(i)
end
listener(nil,"GUILD_ROSTER_UPDATE")
C_ChatInfo.SendAddonMessage=function(_,_,_,name) return name==first and 7 or 0 end
assert(transport.CheckVersions(false,{[first:lower()]=first,[other:lower()]=other}))
advance(62)
assert(transport.VersionHistory()[first:lower()].checked==previously)
assert(transport.VersionHistory()[other:lower()].status=="No reply")
-- A busy queue delays a query. Measure the reply window from dispatch.
advance(600)
local busyNonce
C_ChatInfo.SendAddonMessage=function(_,text)
    if text:match("^V~") then busyNonce=text:sub(3) end
    return 0
end
for i=1,50 do assert(transport.Send("Q",{})) end
assert(transport.CheckVersions())
advance(61)
assert(busyNonce and transport.VersionHistory()[first:lower()].status=="Checking")
listener(nil,"CHAT_MSG_ADDON","RR2LML","W~"..busyNonce.."~3.5","WHISPER",first)
assert(transport.VersionHistory()[first:lower()].version=="3.5","delivery time lost in the queue")
advance(11)
listener(nil,"CHAT_MSG_ADDON","RR2LML","W~"..busyNonce.."~9.0","WHISPER",other)
assert(transport.VersionHistory()[other:lower()].status=="No reply")
print("Presence OK: durable positives, ten-minute guard, partial dispatch, cancellations, guests and expiry")
