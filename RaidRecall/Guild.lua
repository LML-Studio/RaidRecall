local _, R = ...
local G = {}
R.Guild = G
local prefix, mode = "RR2LML", "unknown"
local me, scope, master, synced, registered
local roster, ranksByIndex, queue, requests = {}, {}, {}, {}

local function read(fn,...)
    if type(fn) ~= "function" then return end
    local ok, a = pcall(fn,...)
    if ok and R.Safe(a) then return a end
end
local function integer(n,lo,hi)
    return R.Safe(n) and type(n)=="number" and n>=lo and n<=hi and n%1==0
end
local function valid(s)
    return R.Safe(s) and type(s)=="string" and #s>0 and #s<=100 and R.Clean(s)==s
end
local function player()
    local full=read(NameUtil and NameUtil.GetUnmodifiedUnitFullName,"player")
    if valid(full) then return full end
    if type(UnitNameUnmodified)~="function" then return end
    local ok,first,last=pcall(UnitNameUnmodified,"player")
    if not ok or not valid(first) then return end
    if type(last)=="nil" or R.Safe(last) and last=="" then return first end
    local c=Constants and Constants.CharacterNameSeparatorConsts
    local sep=c and c.CHARACTERNAME_SURNAME_SEPARATOR
    if valid(last) and type(sep)=="string" then return first..sep..last end
end
local function guildKey()
    local name=read(GetGuildInfo,"player")
    local realm=read(GetRealmID) or read(GetNativeRealmID) or read(GetRealmName)
    if valid(name) and (integer(realm,1,2147483647) or valid(realm)) then
        return tostring(realm).."/"..R.Key(name)
    end
end

-- Roster indexes start at zero, guild control starts at one. If the two
-- views disagree during a rename or reorder, suspend that rank's access.
local function rankNames(rows)
    local titles,ambiguous,seen={},{},{}
    local count=read(GuildControlGetNumRanks)
    if integer(count,1,10) then
        for i=1,count do
            local title=read(GuildControlGetRankName,i)
            if valid(title) then titles[i-1]=title end
        end
    end
    for _,row in pairs(rows) do
        local rank=row.rank
        if not valid(row.rankName) or titles[rank] and titles[rank]~=row.rankName then
            ambiguous[rank]=true
        else
            titles[rank]=row.rankName
        end
    end
    for rank,title in pairs(titles) do
        if seen[title] then ambiguous[rank],ambiguous[seen[title]]=true,true end
        seen[title]=rank
    end
    for rank in pairs(ambiguous) do titles[rank]=nil end
    return titles
end
function G.RankNames()
    local names={}
    if not G.dev then for i,title in pairs(ranksByIndex) do names[i]=title end end
    return names
end

-- Only a complete roster with one guild master and our exact full name
-- can establish authority. Never collapse surnames or infer officer ranks.
local function snapshot()
    if IsLoggedIn and read(IsLoggedIn)~=true then return "unknown" end
    local member=read(IsInGuild)
    local who=player()
    if member==false then return "solo",who end
    if member~=true then return "unknown" end
    local key,n=guildKey(),read(GetNumGuildMembers)
    if not key or not valid(who) or not integer(n,1,5000) then return "unknown" end
    local rows,gm={},nil
    for i=1,n do
        local ok,name,title,rank,_,_,_,_,_,online=pcall(GetGuildRosterInfo,i)
        if not ok or not valid(name) or not integer(rank,0,9) then return "unknown" end
        local k=R.Key(name)
        if rows[k] or rank==0 and gm then return "unknown" end
        if rank==0 then gm=k end
        rows[k]={name=name,rank=rank,rankName=valid(title) and title or "",
            online=R.Safe(online) and online==true}
    end
    if not gm or not rows[R.Key(who)] then return "unknown" end
    return "guild",rows[R.Key(who)].name,key,gm,rows
end

function G.Mode() return mode end
function G.Me() return me end
function G.Scope() if not G.dev then return scope end end
function G.Roster() return G.dev and {} or roster end
function G.Data()
    if G.dev or not scope or type(R.db.guilds)~="table" then return end
    local d=R.db.guilds[scope]
    if d==nil then d={} R.db.guilds[scope]=d end
    if type(d)~="table" then return end
    for _,k in ipairs({"policies","board","inbox","mine"}) do
        if d[k]==nil then d[k]={} end
        if type(d[k])~="table" then return end
    end
    return d
end
local function member(name)
    if G.dev or not scope then return end
    if type(name)=="nil" then name=me end
    if valid(name) then return roster[R.Key(name)] end
end
function G.IsGM(name)
    local row=member(name)
    return row~=nil and row.rank==0
end
local function policy(id)
    local d=G.Data()
    local p=d and d.policies[id]
    if type(p)=="table" and p.master==master and integer(p.rev,1,9999999999)
        and type(p.ranks)=="table" and type(p.names)=="table" then return p end
end
function G.Policy(id)
    local out={ranks={},names={},rev=0}
    local p=policy(id)
    if p then
        out.rev=p.rev
        for i=1,9 do
            if ranksByIndex[i] and p.ranks[i]==ranksByIndex[i] then out.ranks[i]=true end
        end
        for k,v in pairs(p.names) do if v==true and roster[k] then out.names[k]=true end end
    end
    return out
end
function G.Can(id,name)
    if not integer(id,1,7) then return false end
    local row=member(name)
    if not row then return false end
    if row.rank==0 then return true end
    local p=policy(id)
    return p~=nil and (p.names[R.Key(row.name)]==true
        or ranksByIndex[row.rank]~=nil and p.ranks[row.rank]==ranksByIndex[row.rank])
end
function G.Manage(id)
    if not integer(id,1,7) then return false end
    if G.dev then return not G.previewMember end
    return mode=="solo" or G.Can(id)
end

-- Bound both the serialized payload and the amount of queued work.
-- Replies and signup decisions must never fall back to a guild broadcast.
local function allowed(kind,whisper)
    if kind=="B" or kind=="P" then return true end
    if whisper then return kind=="J" or kind=="A" or kind=="W" or kind=="V" end
    return kind=="Q" or kind=="V"
end
local function encode(kind,fields)
    if not valid(kind) or not kind:match("^[A-Z]+$") or type(fields)~="table" or #fields>64 then return end
    local parts={kind}
    for i=1,#fields do
        local s=fields[i]
        if not R.Safe(s) then return end
        if type(s)=="number" then s=tostring(s) end
        if type(s)~="string" or #s>240 or s:find("[|%z\1-\31\127]") then return end
        parts[i+1]=s:gsub("%%","%%25"):gsub("~","%%7E")
    end
    local text=table.concat(parts,"~")
    if #text<=240 then return text end
end
local scheduled
local function pump()
    scheduled=false
    local item=table.remove(queue,1)
    if not item then return end
    local dest=item.target and member(item.target)
    if not G.dev and scope==item.scope and me==item.owner and member(me) and read(IsInGuild)==true
        and guildKey()==scope and (not item.target or dest and dest.online)
        and (not item.policy or G.IsGM() and G.Policy(tonumber(item.fields[1])).rev==tonumber(item.fields[2]))
        and (not item.team or G.Can(item.team))
        and (not G.CurrentMessage or G.CurrentMessage(item.kind,item.fields,item.target)) then
        local result=read(C_ChatInfo.SendAddonMessage,prefix,item.text,item.target and "WHISPER" or "GUILD",item.target)
        if result~=true and result~=0 then
            G.lastError="Guild message not sent"
            if R.NetworkChanged then R.NetworkChanged() end
            if item.kind=="V" and R.HasModal and R.HasModal() then R.Toast(G.lastError) end
        elseif item.kind=="V" and G.VersionDispatched then
            G.VersionDispatched(item.fields[1],item.target)
        end
    end
    if #queue>0 then scheduled=true C_Timer.After(0.2,pump) end
end
local function prepare(kind,fields,target)
    if not registered or not member(me) or not C_Timer or not C_Timer.After or #queue>=120 then return false end
    local text=encode(kind,fields)
    if not text or not allowed(kind,type(target)~="nil") or kind=="P" and not G.IsGM() then return false end
    local team
    if kind=="B" or kind=="A" then
        team=tonumber(fields[2])
        if not G.Can(team) then return false end
    end
    if type(target)~="nil" then
        local dest=member(target)
        if not dest or not dest.online then return false end
        target=dest.name
    end
    return {text=text,scope=scope,owner=me,target=target,team=team,policy=kind=="P",kind=kind,fields=fields}
end
local function enqueue(items)
    for _,item in ipairs(items) do queue[#queue+1]=item end
    if not scheduled then scheduled=true C_Timer.After(0.2,pump) end
end
function G.Send(kind,fields,target)
    local item=prepare(kind,fields,target)
    if not item then return false end
    enqueue({item})
    return true
end
local function policyFields(id,p)
    local fields={id,p.rev,""}
    for i=1,9 do
        if ranksByIndex[i] and p.ranks[i]==ranksByIndex[i] then
            fields[3]=fields[3]..i
            fields[#fields+1]=p.ranks[i]
        end
    end
    for k,v in pairs(p.names) do if v==true and roster[k] then fields[#fields+1]=k end end
    return fields
end
local function broadcast(id,p,target)
    return G.Send("P",policyFields(id,p),target)
end
local function buildPolicy(id,ranks,names)
    if type(ranks)~="table" or type(names)~="table" then return false,"Invalid permissions" end
    local p={master=master,ranks={},names={},rev=math.max(R.Now(),G.Policy(id).rev+1)}
    for rank,v in pairs(ranks) do
        if not integer(rank,0,9) then return false,"Invalid guild rank" end
        if rank>0 and v==true then
            if not ranksByIndex[rank] then return false,"Invalid guild rank" end
            p.ranks[rank]=ranksByIndex[rank]
        end
    end
    for key,v in pairs(names) do
        if not roster[key] then return false,"Unknown guild member" end
        if v==true then p.names[key]=true end
    end
    return p
end
-- Validate the complete batch before admitting any packet or changing any
-- local policy. Network delivery is still independent for each team.
local function savePolicies(first,last,ranks,names)
    local d=G.Data()
    if not integer(first,1,7) or not G.IsGM() or not d then return false,"Guild master only" end
    local updates,items={},{}
    for id=first,last do
        local p,err=buildPolicy(id,ranks,names)
        if not p then return false,err end
        local item=prepare("P",policyFields(id,p))
        if not item or #queue+#items>=120 then
            return false,"Cannot queue permissions. Check guild sync or select fewer names."
        end
        updates[id]=p
        items[#items+1]=item
    end
    for id,p in pairs(updates) do d.policies[id]=p end
    enqueue(items)
    if G.PresenceChanged then G.PresenceChanged() end
    if R.AccessChanged then R.AccessChanged() end
    return true
end
function G.SetPolicy(id,ranks,names) return savePolicies(id,id,ranks,names) end
function G.SetAllPolicies(ranks,names) return savePolicies(1,7,ranks,names) end
local replay
local function acceptPolicy(f,sender)
    if not G.IsGM(sender) or #f<3 or not f[1]:match("^[1-7]$") or not f[2]:match("^%d+$") then return end
    local id,rev=tonumber(f[1]),tonumber(f[2])
    if not integer(id,1,7) or not integer(rev,1,9999999999) or rev<=G.Policy(id).rev
        or not f[3]:match("^[1-9]*$") or not G.Data() then return end
    local p={master=master,ranks={},names={},rev=rev}
    local cursor=4
    for n in f[3]:gmatch(".") do
        local rank=tonumber(n)
        if not valid(f[cursor]) or p.ranks[rank] then return end
        p.ranks[rank]=f[cursor]
        cursor=cursor+1
    end
    for i=cursor,#f do
        if not roster[f[i]] then return end
        p.names[f[i]]=true
    end
    G.Data().policies[id]=p
    if G.PresenceChanged then G.PresenceChanged() end
    if R.AccessChanged then R.AccessChanged() end
    if not replay and C_Timer and C_Timer.After then
        local pending={key=scope}
        replay=pending
        C_Timer.After(2,function()
            if replay~=pending then return end
            replay=nil
            if pending.key==G.Scope() and G.RequestSync then G.RequestSync() end
        end)
    end
end
local function receive(tag,text,channel,sender)
    if not registered or not R.Safe(tag) or tag~=prefix or not R.Safe(channel)
        or channel~="GUILD" and channel~="WHISPER" or not R.Safe(text) or type(text)~="string"
        or #text>240 or text:find("[|%z\1-\31\127]") then return end
    local row=member(sender)
    if not row or row.name==me then return end
    local fields={}
    for s in (text.."~"):gmatch("([^~]*)~") do
        fields[#fields+1]=s:gsub("%%7E","~"):gsub("%%25","%%")
    end
    local kind=table.remove(fields,1)
    if not allowed(kind,channel=="WHISPER") or encode(kind,fields)~=text then return end
    if kind=="P" then return acceptPolicy(fields,row.name) end
    if kind=="Q" and #fields==0 and channel=="GUILD" and G.IsGM() then
        local now=R.Now()
        if not requests[row.name] or requests[row.name]+10<=now then
            requests[row.name]=now
            for id=1,7 do
                local p=policy(id)
                if p then broadcast(id,p,row.name) end
            end
        end
    end
    if G.OnPacket then G.OnPacket(kind,fields,row.name,channel) end
end
function G.Refresh()
    if G.dev then
        queue,requests,synced,replay={},{},nil,nil
        mode,me,scope,master,roster,ranksByIndex="unknown",nil,nil,nil,{},{}
        if G.PresenceChanged then G.PresenceChanged() end
        return
    end
    local old,previous,rows,owner=mode,scope,roster,me
    local gm=master
    mode,me,scope,master,roster=snapshot()
    roster=roster or {}
    local previousRanks=ranksByIndex
    ranksByIndex=scope and rankNames(roster) or {}
    local changed=previous~=scope or gm~=master or old~=mode or owner~=me
    if changed then queue,requests,synced,replay={},{},nil,nil end
    for i=1,9 do
        if previousRanks[i]~=ranksByIndex[i] then changed=true break end
    end
    if not changed then
        for key,r in pairs(rows) do
            if not roster[key] or roster[key].rank~=r.rank then changed=true break end
        end
    end
    if G.PresenceChanged then G.PresenceChanged() end
    if changed then
        if R.AccessChanged then R.AccessChanged() end
    elseif R.NetworkChanged then R.NetworkChanged() end
    if scope and scope~=synced and registered and G.Data() then
        synced=scope
        if G.IsGM() then
            for id=1,7 do
                local p=policy(id)
                if p then broadcast(id,p) end
            end
        end
        if G.RequestSync then G.RequestSync() end
    end
end
function G.Init()
    if R.db.guilds==nil then R.db.guilds={} end
    local chat=C_ChatInfo
    local rc=read(chat and chat.RegisterAddonMessagePrefix,prefix)
    registered=(rc==true or rc==0 or rc==1 and read(chat.IsAddonMessagePrefixRegistered,prefix)==true)
        and type(chat.SendAddonMessage)=="function"
    local frame=CreateFrame("Frame")
    for _,event in ipairs({"PLAYER_LOGIN","PLAYER_GUILD_UPDATE","GUILD_ROSTER_UPDATE","CHAT_MSG_ADDON","PLAYER_REGEN_ENABLED"}) do
        frame:RegisterEvent(event)
    end
    frame:SetScript("OnEvent",function(_,event,...)
        if G.dev then return end
        if event=="CHAT_MSG_ADDON" then return receive(...) end
        if event=="PLAYER_REGEN_ENABLED" and mode~="unknown" then return end
        G.Refresh()
        if (event=="PLAYER_LOGIN" or event=="PLAYER_GUILD_UPDATE") and read(IsInGuild)==true then
            read(C_GuildInfo and C_GuildInfo.GuildRoster or GuildRoster)
        end
    end)
    if G.StartExchange then G.StartExchange() end
    if G.StartReferrals then G.StartReferrals() end
    G.Refresh()
    if G.StartPresence then G.StartPresence() end
end
