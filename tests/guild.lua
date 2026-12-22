-- Simulated Camelot API. No chat leaves this process.
local frame, clock, timers, sent, packets = {}, 1800000000, {}, {}, {}
function GetServerTime() return clock end
function CreateFrame() return frame end
function frame:RegisterEvent(event) self[event]=true end
function frame:SetScript(name,fn) self[name]=fn end
local function fire(event,...) assert(frame[event]) frame:OnEvent(event,...) end
local function receive(sender,text,channel)
    fire("CHAT_MSG_ADDON","RR2LML",text,channel or "GUILD",sender)
end
C_Timer={After=function(delay,fn)
    assert(delay>=.2)
    timers[#timers+1]=fn
end}
local function drain()
    local count=0
    while #timers>0 do
        count=count+1 assert(count<150)
        table.remove(timers,1)()
    end
end
C_ChatInfo={
    RegisterAddonMessagePrefix=function(prefix) assert(prefix=="RR2LML") return 0 end,
    SendAddonMessage=function(prefix,text,channel,target)
        assert(prefix=="RR2LML" and #text<=240)
        sent[#sent+1]={text=text,channel=channel,target=target}
        return 0
    end
}
local secret={}
function issecretvalue(v) return v==secret end
local guild,first,last="Green","Rose","Nuit"
Constants={CharacterNameSeparatorConsts={CHARACTERNAME_SURNAME_SEPARATOR=" "}}
function UnitNameUnmodified() return first,last end
function GetRealmID() return 41 end
function GetGuildInfo() return guild end
local rows={
    {"Blue Moon","Member",0,true},
    {"Rose Nuit","Guild Master",2,true},
    {"Rose Sun","Citizen",3,true},
    {"Dawn","Citizen",3,false}
}
function GetNumGuildMembers() return #rows end
function GetGuildRosterInfo(i)
    local row=rows[i]
    return row[1],row[2],row[3],nil,nil,nil,nil,nil,row[4]
end
local R={db={}}
for _,file in ipairs({"Core","Guild"}) do
    assert(loadfile("RaidRecall/"..file..".lua"))("RaidRecall",R)
end
local G=R.Guild
local sync,access=0,0
function G.RequestSync() sync=sync+1 end
function R.AccessChanged() access=access+1 end
function G.OnPacket(kind,f,sender,ch) packets[#packets+1]={kind,f,sender,ch} end
G.Init()
assert(G.Mode()=="unknown" and not G.Manage(1) and not G.Can(1))
function IsInGuild() return false end
fire("PLAYER_LOGIN")
assert(G.Mode()=="solo" and G.Manage(1) and not G.Manage(8) and not G.Send("Q",{}))
function IsInGuild() return true end
fire("PLAYER_GUILD_UPDATE")
assert(G.Me()=="Rose Nuit" and G.Mode()=="guild" and G.Scope() and sync==1)
fire("GUILD_ROSTER_UPDATE")
assert(sync==1 and G.IsGM("Blue Moon") and not G.IsGM() and not G.Can(1))
assert(not G.SetPolicy(1,{[2]=true},{}) and not G.Send("P",{}))
assert(not G.Send("B",{string.rep("a",239)}) and not G.Send("Q",{},"Dawn"))
assert(not G.Send("B",{"|c"}) and not G.Send("B",{secret}))
assert(not G.Send("B",{"date","1"}))
assert(not G.Send("J",{"private"}))
assert(G.Send("J",{"","word~%7E","",0},"Rose Sun"))
assert(#sent==0)
drain()
assert(#sent==1 and sent[1].channel=="WHISPER" and sent[1].target=="Rose Sun")
receive("Rose Sun",sent[1].text,"WHISPER")
assert(#packets==1 and packets[1][2][2]=="word~%7E" and packets[1][2][4]=="0")
receive("Blue Moon","B~%xx")
receive("Blue Moon","B~|c")
receive("Blue Moon","A~invalid")
receive("Blue Moon","UNKNOWN")
receive("Blue Moon",string.rep("X",241))
receive("Blue Moon",secret)
receive(secret,"Q")
receive("Rose","Q")
receive("Rose Nuit","Q")
receive("Blue Moon","Q","PARTY")
fire("CHAT_MSG_ADDON","WRONG","Q","GUILD","Blue Moon")
assert(#packets==1)
receive("Rose Sun","P~5~12~2~Guild Master")
receive("Blue","P~5~12~2~Guild Master")
receive("Blue Moon","P~5~12~2~Guild Master~invalid")
assert(not G.Manage(5))
receive("Blue Moon","P~5~12~2~Guild Master~rose sun")
assert(G.Manage(5) and G.Can(5,"Rose Sun") and not G.Can(5,"Dawn"))
assert(not G.Manage(6) and not G.Can(5,"Rose"))
G.Policy(5).ranks[2]=nil
assert(G.Manage(5))
receive("Blue Moon","P~5~11~")
assert(G.Manage(5))
assert(G.Send("B",{"date","5"}))
receive("Blue Moon","P~5~13~")
assert(not G.Manage(5))
drain()
assert(sync==2 and #sent==1)
assert(G.Send("Q",{}))
G.dev=true
G.Refresh()
assert(G.Manage(7) and not G.Can(7,"Blue Moon") and not G.IsGM("Blue Moon"))
assert(not G.Scope() and not G.Data() and not G.Send("V",{}))
receive("Blue Moon","P~5~14~2~Guild Master")
G.previewMember=true
assert(not G.Manage(7))
G.dev=false
G.Refresh()
drain()
assert(#sent==1)
assert(not G.Manage(5))
rows[3][1]="Rose Nuit"
fire("GUILD_ROSTER_UPDATE")
assert(not G.Manage(5) and not G.Data() and not G.Send("Q",{}))
rows[3][1]="Rose Sun"
rows[2][3]=secret
fire("GUILD_ROSTER_UPDATE")
assert(not G.Manage(5))
rows[2][3]=2
first,last="Blue","Moon"
fire("GUILD_ROSTER_UPDATE")
assert(G.IsGM() and G.Manage(7) and not G.Manage(0))
assert(G.SetPolicy(7,{[2]=true},{["rose sun"]=true}))
assert(not G.SetPolicy(7,{[11]=true},{}) and not G.SetPolicy(7,{}, {nobody=true}))
drain()
assert(sent[#sent].text=="P~7~1800000000~2~Guild Master~rose sun" and sent[#sent].channel=="GUILD")
assert(G.Can(7,"Rose Nuit") and G.Can(7,"Rose Sun"))
rows[2][2]="New Officers"
fire("GUILD_ROSTER_UPDATE")
assert(not G.Can(7,"Rose Nuit") and not G.Policy(7).ranks[2] and G.Can(7,"Rose Sun"))
rows[2][2],rows[2][3]="Guild Master",1
rows[4][2],rows[4][3]="Citizen",2
fire("GUILD_ROSTER_UPDATE")
assert(not G.Can(7,"Rose Nuit") and not G.Can(7,"Dawn"))
rows[4][3]=3
rows[2][2],rows[2][3]="Citizen",3
fire("GUILD_ROSTER_UPDATE")
assert(not G.Can(7,"Rose Nuit") and G.Can(7,"Rose Sun"))
drain()
local before=#sent
receive("Rose Sun","Q")
receive("Rose Sun","Q")
drain()
assert(#sent==before+2 and sent[#sent].target=="Rose Sun")
assert(not G.SetAllPolicies({[8]=true},{}))
function GuildControlGetNumRanks() return 4 end
function GuildControlGetRankName(i) return ({"Member","Équipe","Vacant","Different"})[i] end
fire("GUILD_ROSTER_UPDATE")
assert(G.RankNames()[1]=="Équipe" and not G.RankNames()[3])
assert(not G.SetAllPolicies({[3]=true},{}))
function GuildControlGetNumRanks() return 10 end
function GuildControlGetRankName(i)
    if i==1 then return "Member" end
    if i==4 then return "Citizen" end
    return string.rep("É",20)..i
end
fire("GUILD_ROSTER_UPDATE")
local tooLarge={}
for i=1,9 do tooLarge[i]=true end
assert(not G.SetAllPolicies(tooLarge,{}))
assert(G.Policy(1).rev==0 and G.Policy(7).rev==clock)
GuildControlGetNumRanks,GuildControlGetRankName=nil,nil
fire("GUILD_ROSTER_UPDATE")
for i=1,114 do assert(G.Send("V",{})) end
assert(not G.SetAllPolicies({[3]=true},{}))
assert(G.Policy(1).rev==0 and G.Policy(7).rev==clock)
for i=1,6 do assert(G.Send("V",{})) end
assert(not G.Send("V",{}))
guild="Other"
fire("PLAYER_GUILD_UPDATE")
drain()
assert(#sent==before+2 and not G.Can(7,"Rose Sun"))
guild="Green"
fire("PLAYER_GUILD_UPDATE")
drain()
local old=#sent
assert(G.SetAllPolicies({[3]=true},{}))
drain()
assert(#sent==old+7)
for i=1,7 do assert(G.Can(i,"Rose Sun") and G.Policy(i).ranks[3]) end
rows[1][3],rows[2][3]=3,0
rows[1][2],rows[2][2]="Citizen","Member"
fire("GUILD_ROSTER_UPDATE")
assert(not G.Can(7,"Rose Sun") and not G.IsGM() and access>4)

-- End-to-end smoke test with the production exchange and queue.
local week="2026-12-21"
function R.ThisWeek() return week end
R.Initialize(R.db)
assert(loadfile("RaidRecall/Exchange.lua"))("RaidRecall",R)
G.StartExchange()
local t=R.GetWeek(week).teams[7]
assert(not G.Publish(t,true,false))
receive("Rose Nuit","P~7~1800000000~3~Previous title")
assert(not G.Manage(7))
receive("Rose Nuit","P~7~1800000001~3~Citizen")
assert(G.Publish(t,true,false))
local post=G.Board(week,7)
assert(post and post.cap==40 and post.leader=="Blue Moon")
local start=#sent
drain()
assert(#sent==start+2 and sent[start+1].text:match("^B~") and sent[start+2].text=="Q")
receive("Rose Sun",table.concat({"J",week,7,post.round,clock*100,"Healer","Shaman","Restoration","Core"},"~"),"WHISPER")
drain()
assert(#G.Inbox(week,7)==1 and sent[#sent].text:match("^A~") and sent[#sent].target=="Rose Sun")
receive("Rose Nuit","P~7~1800000002~")
assert(not G.Board(week,7) and not G.Publish(t,true,false))
-- Delayed transport must revalidate the current recipient, round and response.
local seq=clock*100+100
local function postRemote()
    seq=seq+2
    receive("Rose Sun",table.concat({"B",week,7,seq,seq,"2026-12-25","19:00",39,0,0,1,1,"Healer","Shaman","Restoration",1},"~"))
    local offer=G.Board(week,7)
    assert(offer and offer.leader=="Rose Sun" and G.Signup(offer,"Healer","Shaman","Restoration","Core"))
    return offer
end
local function requests()
    local n=0
    for _,msg in ipairs(sent) do if msg.text:match("^J~2026") then n=n+1 end end
    return n
end
receive("Rose Nuit","P~7~1800000003~~rose sun")
postRemote()
receive("Rose Nuit","P~7~1800000004~")
drain()
assert(requests()==0,"revoked publisher received private data")
receive("Rose Nuit","P~7~1800000005~~rose sun")
postRemote()
receive("Rose Sun",table.concat({"B",week,7,seq+1},"~"))
drain()
assert(requests()==0,"withdrawn post received private data")
local offer=postRemote()
assert(G.Signup(offer,nil,nil,nil,"Withdraw"))
drain()
assert(requests()==1 and sent[#sent].text:match("~Withdraw$"))
offer=postRemote()
local saved=G.Mine(offer)
saved.name="Rose Nuit"
assert(not G.Mine(offer) and G.RequestSync())
drain()
assert(requests()==1 and saved.name=="Rose Nuit")
saved.name=G.Me()
assert(G.Mine(offer)==saved and R.Readable(R.db))
print("Guild identity, queue revalidation, team rights, replay, revocation and transport passed")
