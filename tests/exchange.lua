-- Two independent clients, one manual transport. All names are fictional.
local lead,applicant,peer="Tower Light","Amber Hill","Amber Lake"
local roster,wire,week,now={},{},"2026-12-21",1800000000
for _,name in ipairs({lead,applicant,peer}) do roster[name:lower()]={name=name,online=true} end
local function client(name,data)
    local R={Guild={}}
    local G=R.Guild
    for _,file in ipairs({"Core","Roster","Exchange"}) do
        assert(loadfile("RaidRecall/"..file..".lua"))("RaidRecall",R)
    end
    function R.ThisWeek() return week end
    function R.Now() return now end
    R.Initialize({})
    data=data or {board={},mine={},inbox={}}
    function G.Me() return name end
    function G.Mode() return "guild" end
    function G.Scope() return "fixture" end
    function G.Roster() return roster end
    function G.Can(id,n) return (n or name)==lead end
    function G.Manage(id) return G.Can(id) end
    function G.Data() return data end
    function G.Send(kind,f,target)
        if target and not roster[target:lower()].online then return false end
        local text=kind.."~"..table.concat(f,"~")
        assert(#text<=240 and #f<=64 and not text:find("PRIVATE"))
        wire[#wire+1]={kind=kind,f=f,target=target,sender=name}
        return true
    end
    G.StartExchange()
    return G,R
end
local L,R=client(lead)
local M=client(applicant)
local function deliver(g,kind,index)
    local msg=table.remove(wire,index or 1)
    assert(msg and msg.kind==kind and (not msg.target or msg.target==g.Me()))
    g.OnPacket(kind,msg.f,msg.sender,msg.target and "WHISPER" or "GUILD")
    return msg.f
end
local t=R.GetWeek(week).teams[7]
for i=1,39 do t.seats[i]={name="PRIVATE "..i,here=i==1} end
t.draft[40]={text="PRIVATE draft"}
t.seats[40]={role="Healer",class="Shaman",spec="Restoration"}
assert(L.Publish(t,true,true))
local b=deliver(M,"B")
local p=M.Board(week,7)
assert(p.leader==lead and p.planned==39 and p.here==1 and p.cap==40 and p.referrals)
assert(#p.needs==1 and p.needs[1].spec=="Restoration" and not M.Board(week,6))
assert(not M.Publish(t,true,false))
M.OnPacket("B",{week,"7",tostring(p.rev+1)},peer,"GUILD")
assert(M.Board(week,7)==p)
assert(not M.Signup(p,"Healer","|cffffaa00","Restoration","Core"))
assert(M.Signup(p,"Healer","Shaman","Restoration","Core"))
assert(wire[1].target==lead and M.Mine(p).status=="Queued")
L.OnPacket("J",wire[1].f,applicant,"GUILD")
assert(#L.Inbox(week,7)==0)
local j=deliver(L,"J")
local ack=deliver(M,"A")
assert(M.Mine(p).status=="Received" and #M.Inbox(week,7)==0)
local e=L.Inbox(week,7)[1]
local post=L.Board(week,7)
assert(L.Publish(t,true,false))
deliver(M,"B")
assert(not L.Accept(post,e) and L.Inbox(week,7)[1]==e)
post,p=L.Board(week,7),M.Board(week,7)
assert(M.Mine(p).status=="Received")
local other=R.GetWeek(week).teams[1]
other.date=t.date
other.seats[1]={name=applicant}
assert(not L.Accept(post,e))
other.seats[1]=nil
assert(L.Accept(post,e) and R.Count(t)==40 and not t.draft[40])
assert(not L.Accept(post,e) and not t.seats[40].here)
deliver(M,"A")
M.OnPacket("A",ack,lead,"WHISPER")
assert(M.Mine(p).status=="Core")
assert(M.Signup(p,"Healer","Shaman","Restoration","Core"))
assert(M.Mine(p).status=="Core" and #wire==0)
assert(not M.Signup(p,"DPS","Mage","Frost","Bench"))
L.OnPacket("J",j,applicant,"WHISPER")
deliver(M,"A")
assert(#L.Inbox(week,7)==1)
assert(L.Publish(t,true,false))
deliver(M,"B")
p=M.Board(week,7)
assert(#p.needs==0 and p.planned==40 and M.Mine(p).status=="Core")
assert(L.Publish(t,false))
deliver(M,"B")
M.OnPacket("B",b,lead,"GUILD")
assert(not M.Board(week,7))
assert(L.Publish(t,true))
deliver(M,"B")
L.OnPacket("J",j,applicant,"WHISPER")
assert(#L.Inbox(week,7)==0)

local h=R.GetWeek(week).teams[5]
for i=1,20 do h.seats[i]={role="Tank",class="Warrior",spec="Spec "..i} end
assert(L.Publish(h,true))
assert(#wire>1)
deliver(M,"B",#wire)
assert(not M.Board(week,5))
while #wire>0 do deliver(M,"B") end
p=M.Board(week,5)
assert(#p.needs==20 and p.needs[20].spec=="Spec 20")
roster[lead:lower()].online=false
assert(M.Signup(p,"DPS","Mage","Frost","Either"))
assert(#wire==0 and M.Mine(p).status=="Queued")
M=client(applicant,M.Data())
roster[lead:lower()].online=true
assert(L.RequestSync())
deliver(M,"Q")
deliver(L,"J")
deliver(M,"A")
assert(M.Mine(p).status=="Received")
post=L.Board(week,5)
e=L.Inbox(week,5)[1]
assert(not L.Accept(post,e,"Core"))
assert(L.Accept(post,e) and #h.bench==1)
deliver(M,"A")
assert(M.Mine(p).status=="Bench")
assert(M.Signup(p,"DPS","Mage","Frost","Either") and #wire==0 and M.Mine(p).status=="Bench")
assert(M.Signup(p,nil,nil,nil,"Withdraw"))
deliver(L,"J")
deliver(M,"A")
assert(M.Mine(p).status=="Withdrawn" and #h.bench==1)
assert(M.Signup(p,"DPS","Mage","Frost","Core"))
deliver(L,"J")
deliver(M,"A")
assert(not L.Accept(post,e))
assert(L.Decline(post,L.Inbox(week,5)[1]))
deliver(M,"A")
assert(M.Mine(p).status=="Declined")
assert(M.Signup(p,"DPS","Mage","Frost","Bench"))
local stale=deliver(L,"J")
deliver(M,"A")
local previous=L.Inbox(week,5)[1]
h.time="20:00"
assert(L.Publish(h,true))
while #wire>0 do deliver(M,"B") end
assert(not M.Mine(M.Board(week,5)) and not L.Accept(L.Board(week,5),previous))
L.OnPacket("J",stale,applicant,"WHISPER")
assert(#L.Inbox(week,5)==0)
assert(L.CheckVersions() and not L.CheckVersions())
deliver(M,"V")
deliver(L,"W")
assert(L.Versions()[applicant:lower()]==R.version and not L.Versions()[peer:lower()])
assert(L.Versions(false)[applicant:lower()]==R.version and not next(L.Versions(true)))
local can=M.Can
function M.Can(id,n) return n==peer or can(id,n) end
for i=1,50 do M.OnPacket("V",{tostring(now)},peer,"WHISPER") end
assert(#wire==0,"multiple officers should not trigger more replies")
now=now+599
M.OnPacket("V",{tostring(now)},peer,"WHISPER")
assert(#wire==0 and not L.CheckVersions())
now=now+1
M.OnPacket("V",{tostring(now)},peer,"WHISPER")
assert(#wire==1 and wire[1].kind=="W" and wire[1].target==peer)
wire={}
M.Can=can
M.dev=true
assert(not M.CheckVersions() and not M.Signup(p,"DPS","","","Bench") and not M.RequestSync())
M.dev=false
week=R.Week(1)
assert(not M.Board(p.week,p.id))
M.StartExchange()
assert(not next(M.Data().board) and not next(M.Data().mine))
print("Exchange OK: private replies, replays, offline retry, placement, fragmented needs, census and expiry")

-- A separate, mocked raid transport. Two players have the same first name,
-- one is unguilded. Neither names nor guild permissions travel as payloads.
assert(not L.CheckVersions(true))
local frames,sent,timers={},{},{}
local group={lead,applicant,peer}
local raiding,combat=true,false
Constants={CharacterNameSeparatorConsts={CHARACTERNAME_SURNAME_SEPARATOR=" "}}
function IsInRaid() return raiding end
function InCombatLockdown() return combat end
function GetNumGroupMembers() return #group end
function UnitNameUnmodified(unit)
    local n=tonumber(unit:match("^raid(%d+)$"))
    return group[n]:match("^(%w+) (%w+)$")
end
function CreateFrame()
    local frame={}
    function frame:RegisterEvent(event) self[event]=true end
    function frame:SetScript(_,fn) self.receive=fn end
    frames[#frames+1]=frame
    return frame
end
local prefix="RR2LMLRAID"
C_ChatInfo={
    RegisterAddonMessagePrefix=function(tag) assert(tag==prefix) return 0 end,
    SendAddonMessage=function(tag,text,channel,target)
        assert(tag==prefix and #text<=50 and not text:find(" "))
        assert(channel=="RAID" and not target or channel=="WHISPER" and target==lead)
        sent[#sent+1]={text=text,channel=channel,target=target}
        return 0
    end
}
C_Timer={After=function(delay,fn)
    assert(delay>=.2 and delay<5)
    timers[#timers+1]=fn
end}
local host=client(lead)
local outsider,guestR=client(peer)
local guildmate=client(applicant)
guestR.version="0.2-guest"
function outsider.Mode() return "solo" end
function outsider.Scope() return nil end
function outsider.Roster() return {} end
function outsider.Data() return nil end
function outsider.Manage() return true end
local function packet(i,channel,sender,text,tag)
    local frame=frames[i]
    assert(frame.CHAT_MSG_ADDON)
    frame:receive("CHAT_MSG_ADDON",tag or prefix,text,channel,sender)
end
assert(not guildmate.CheckVersions(true) and not guildmate.CheckVersions() and not host.CheckVersions("raid"))
host.dev=true
assert(not host.CheckVersions(true))
host.dev=false
combat=true
assert(not host.CheckVersions(true))
combat=false
raiding=false
assert(not host.CheckVersions(true))
raiding=true
group[2]=peer
assert(not host.CheckVersions(true))
group[2]=applicant
assert(#sent==0 and host.CheckVersions(true) and not host.CheckVersions(true))
assert(not host.CheckVersions(false),"guild check replaced a live raid check")
local query=sent[1].text
assert(#sent==1 and query:match("^V~%d+%-%d+$"))
packet(2,"RAID",lead,"P~7~1~2")
packet(2,"RAID",lead,query,"RR2LML")
packet(2,"WHISPER",lead,query)
packet(2,"RAID","Tower",query)
packet(2,"RAID",lead,query.."~extra")
outsider.dev=true
packet(2,"RAID",lead,query)
outsider.dev=false
assert(#timers==0)
for _=1,10 do packet(2,"RAID",lead,query) end
packet(3,"RAID",lead,query)
assert(#timers==2 and #sent==1)
table.remove(timers,1)()
table.remove(timers,1)()
assert(#sent==3)
local answer=sent[2].text
assert(sent[2].target==lead and answer=="W"..query:sub(2).."~0.2-guest")
packet(1,"RAID",peer,answer)
packet(1,"WHISPER",peer,(answer:gsub("%d+%-","1-")))
packet(1,"WHISPER","Amber",answer)
packet(1,"WHISPER",peer,answer.."~extra")
group[3]="Third Person"
packet(1,"WHISPER",peer,answer)
packet(1,"WHISPER",group[3],answer)
group[3]=peer
assert(not host.Versions()[peer:lower()] and not host.Versions()["third person"])
packet(1,"WHISPER",peer,answer)
packet(1,"WHISPER",peer,sent[3].text)
packet(1,"WHISPER",applicant,sent[3].text)
assert(host.Versions()[peer:lower()]=="0.2-guest" and host.Versions()[applicant:lower()]==R.version)
assert(host.Versions(true)[peer:lower()]=="0.2-guest" and not next(host.Versions(false)))
group[3]="Third Person"
frames[1]:receive("GROUP_ROSTER_UPDATE")
assert(not host.Versions()[peer:lower()] and host.Versions()[applicant:lower()]==R.version)
group[3]=peer
now=now+599
assert(not host.CheckVersions(true) and not host.CheckVersions(false))
now=now+1
assert(host.CheckVersions(true))
packet(2,"RAID",lead,query)
assert(#timers==0)
packet(2,"RAID",lead,sent[4].text)
combat=true
table.remove(timers,1)()
combat=false
assert(#sent==4)
packet(1,"WHISPER",peer,answer)
assert(not host.Versions()[peer:lower()])
now=now+61
packet(1,"WHISPER",peer,"W"..sent[4].text:sub(2).."~4.0")
assert(not host.Versions()[peer:lower()])
raiding=false
frames[1]:receive("GROUP_ROSTER_UPDATE")
assert(not next(host.Versions()))
raiding=true
now=now+600
assert(host.CheckVersions(false) and not host.CheckVersions(true))
now=now+599
assert(not host.CheckVersions(true))
now=now+1
assert(host.CheckVersions(true))
print("Raid census OK: guild members and guests, private replies, cooldown, scope, expiry, role and combat guards")
