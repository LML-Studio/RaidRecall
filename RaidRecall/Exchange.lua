local _, R = ...
local G = R.Guild

-- A post is a public snapshot. Only its publisher owns the private replies.
-- Revisions order snapshots. A new publisher, schedule or reopening starts
-- a new signup round so delayed replies cannot move to another night.
local roles = {Tank=true, Healer=true, DPS=true, ["Melee DPS"]=true, ["Ranged DPS"]=true}
local preferences = {Core=true, Bench=true, Either=true, Withdraw=true}
local decisions = {Received=true, Core=true, Bench=true, Declined=true, Withdrawn=true}
local scope, partial, versions, throttle, census, lastAttempt, directed, dispatched, waitingSince
local startRaidCheck, raidCensus

local function key(week,id) return week.."/"..id end
local function metadata(id)
    local raid = id<=4 and 1 or id<=6 and 2 or 3
    return ({10,20,40})[raid], R.Title({raid=raid,letter=string.char(64+id-({0,4,6})[raid])})
end
local function weekOK(week)
    if type(week)~="string" or #week~=10 then return false end
    local first=R.ThisWeek()
    for i=0,4 do if week==R.Date(first,7*i) then return true end end
    return false
end
local function scheduled(week,day,clock)
    if type(clock)~="string" or not clock:match("^%d%d:[0-5]%d$") or clock>="24:00" then return false end
    for i=0,6 do if day==R.Date(week,i) then return true end end
    return false
end
local function revision(old) return math.max(R.Now()*100,(old or 0)+1) end
local function number(s,min,max)
    if type(s)=="string" and #s<=13 and s:match("^%d+$") then
        local n=tonumber(s)
        if n>=min and n<=max then return n end
    end
end
local function stamp(s) return number(s,1,revision()+6000) end
local function label(s)
    return type(s)=="string" and #s<=48 and not s:find("[%%~]") and R.Clean(s)==s
end
local function optional(s) if s~="" then return s end end

-- Saved exchanges are local input as well. Reject incomplete records before
-- rebuilding the transport. Preserve all original data for recovery.
local function savedEntry(e)
    return type(e)=="table" and type(e.name)=="string" and e.name~="" and
        type(e.rev)=="number" and preferences[e.preference] and
        (e.status=="Queued" or decisions[e.status]) and
        (roles[e.role] or e.preference=="Withdraw" and e.role=="") and
        label(e.class or "") and label(e.spec or "")
end
function G.Readable(guilds)
    if guilds==nil then return true end
    if type(guilds)~="table" then return false end
    for scopeName,d in pairs(guilds) do
        if type(scopeName)~="string" or type(d)~="table" then return false end
        for _,field in ipairs({"policies","board","mine","inbox"}) do
            if type(d[field])~="table" then return false end
        end
        for id,rule in pairs(d.policies) do
            if type(id)~="number" or id<1 or id>7 or id%1~=0 or type(rule)~="table"
                or type(rule.rev)~="number" or type(rule.master)~="string"
                or type(rule.ranks)~="table" or type(rule.names)~="table" then return false end
            for rank,title in pairs(rule.ranks) do
                if type(rank)~="number" or rank<1 or rank>9 or type(title)~="string" then return false end
            end
            for name,value in pairs(rule.names) do
                if type(name)~="string" or value~=true then return false end
            end
        end
        for k,p in pairs(d.board) do
            if type(p)~="table" or type(p.week)~="string" or not p.week:match("^%d%d%d%d%-%d%d%-%d%d$")
                or type(p.id)~="number" or p.id<1 or p.id>7 or p.id%1~=0 or k~=key(p.week,p.id)
                or type(p.leader)~="string" or type(p.rev)~="number" then return false end
            if not p.withdrawn then
                if p.cap~=metadata(p.id) or type(p.title)~="string" or type(p.round)~="number"
                    or type(p.needs)~="table" or type(p.planned)~="number" or type(p.here)~="number"
                    or type(p.date)~="string" or type(p.time)~="string" then return false end
                local open=p.cap-p.planned
                for _,s in ipairs(p.needs) do
                    if type(s)~="table" or type(s.count)~="number" or s.count<=0
                        or s.role and not roles[s.role] or not label(s.class or "") or not label(s.spec or "") then return false end
                    open=open-s.count
                end
                if open~=0 then return false end
            end
        end
        for k,e in pairs(d.mine) do if not d.board[k] or not savedEntry(e) then return false end end
        for k,list in pairs(d.inbox) do
            if not d.board[k] or type(list)~="table" then return false end
            for name,e in pairs(list) do
                if not savedEntry(e) or R.Key(e.name)~=name then return false end
            end
        end
    end
    return true
end
local function notify() if R.NetworkChanged then R.NetworkChanged() end end
local function member(name)
    local row=G.Roster()[R.Key(name)]
    return row and row.name==name
end
local function online()
    return not G.dev and G.Mode()=="guild" and G.Data() and member(G.Me())
end
local function session()
    if scope~=G.Scope() or not partial then
        scope,partial,versions,throttle,census,raidCensus=G.Scope(),{},{},{},nil,nil
    end
end
local function prune(d)
    for _,list in ipairs({d.board,d.mine,d.inbox}) do
        for k in pairs(list) do
            if type(k)~="string" or not weekOK(k:sub(1,10)) or not k:match("^..........%/[1-7]$") then list[k]=nil end
        end
    end
end
function G.StartExchange()
    session()
    if online() then prune(G.Data()) end
    startRaidCheck()
end
function G.Board(week,id)
    local d=G.Data()
    if not d or not weekOK(week) or type(id)~="number" then return end
    local p=d.board[key(week,id)]
    if type(p)=="table" and not p.withdrawn and p.week==week and p.id==id and
        (G.dev or (member(p.leader) and G.Can(id,p.leader))) then return p end
end
local function current(p)
    return online() and type(p)=="table" and G.Board(p.week,p.id)==p
end
local function store(d,p)
    local k=key(p.week,p.id)
    local old=d.board[k]
    if not old or p.withdrawn or old.leader~=p.leader or old.round~=p.round or old.date~=p.date or old.time~=p.time then
        d.mine[k],d.inbox[k]=nil,nil
    end
    d.board[k]=p
end

-- B fragments repeat the header and hold up to five distinct needs. No
-- partial snapshot becomes visible, even if local queue admission fails.
local function broadcast(p,target)
    local header={p.week,tostring(p.id),tostring(p.rev)}
    if p.withdrawn then return G.Send("B",header,target) end
    local pieces,chunk={},{}
    for _,s in ipairs(p.needs) do
        local item={s.role or "",s.class or "",s.spec or "",tostring(s.count)}
        local length=#table.concat(chunk,"~")+#table.concat(item,"~")+2
        if #chunk>=20 or length>150 then
            pieces[#pieces+1]=chunk
            chunk={}
        end
        for _,v in ipairs(item) do chunk[#chunk+1]=v end
    end
    pieces[#pieces+1]=chunk
    for index,items in ipairs(pieces) do
        local fields={p.week,tostring(p.id),tostring(p.rev),tostring(p.round),p.date,p.time,
            tostring(p.planned),tostring(p.here),p.referrals and "1" or "0",tostring(index),tostring(#pieces)}
        for _,v in ipairs(items) do fields[#fields+1]=v end
        if not G.Send("B",fields,target) then return false end
    end
    return true
end
function G.Describe(t,week)
    if not scheduled(week,t.date,t.time) then return nil,"Check the team date and time." end
    local p={week=week,id=t.id,date=t.date,time=t.time,title=R.Title(t),cap=t.cap,needs={}}
    p.planned,p.here=R.Count(t)
    local groups={}
    for i=1,t.cap do
        local s=t.seats[i] or {}
        if not s.name then
            if s.role and not roles[s.role] or not label(s.class or "") or not label(s.spec or "") then
                return nil,"Check the open roles, classes and specializations."
            end
            local group=table.concat({s.role or "",s.class or "",s.spec or ""},"~")
            if not groups[group] then
                groups[group]={role=s.role,class=s.class,spec=s.spec,count=0}
                p.needs[#p.needs+1]=groups[group]
            end
            groups[group].count=groups[group].count+1
        end
    end
    return p
end
function G.Publish(t,enabled,referrals)
    local week=R.db.week
    if not online() or not t or not G.Can(t.id) or not weekOK(week) or R.db.weeks[week].teams[t.id]~=t then
        return false,"Check your team access and choose this week or the next four weeks."
    end
    local d,k=G.Data(),key(week,t.id)
    local old=d.board[k]
    local p,err={week=week,id=t.id}
    if enabled then
        p,err=G.Describe(t,week)
        if not p then return false,err end
    end
    -- A queue can fill between fragments. Never reuse the failed revision.
    lastAttempt=revision(math.max(lastAttempt or 0,old and old.rev or 0))
    p.leader,p.rev,p.withdrawn=G.Me(),lastAttempt,not enabled
    if enabled then
        p.referrals=referrals==true
        p.round=old and not old.withdrawn and old.leader==p.leader and old.date==t.date and old.time==t.time
            and old.round or p.rev
    end
    if not broadcast(p) then return false,"Unable to queue the board. Try again." end
    store(d,p)
    notify()
    return true
end
local function receiveBoard(f,sender,week,id,rev)
    if not G.Can(id,sender) then return end
    local d,k=G.Data(),key(week,id)
    local old=d.board[k]
    if old and (old.rev>rev or old.rev==rev and R.Key(old.leader)>=R.Key(sender)) then return end
    local cap,title=metadata(id)
    local p={week=week,id=id,rev=rev,leader=sender,cap=cap,title=title,withdrawn=#f==3}
    if not p.withdrawn then
        if #f<11 or #f>31 or (#f-11)%4~=0 or not scheduled(week,f[5],f[6]) then return end
        local index,total=number(f[10],1,cap),number(f[11],1,cap)
        p.round,p.date,p.time=number(f[4],1,rev),f[5],f[6]
        p.planned,p.here,p.referrals=number(f[7],0,cap),number(f[8],0,cap),f[9]=="1"
        if not index or not total or index>total or not p.round or not p.here or not p.planned or p.here>p.planned
            or f[9]~="0" and f[9]~="1" or #f==11 and total>1 then return end
        local list={}
        for i=12,#f,4 do
            local n=number(f[i+3],1,cap)
            if not n or f[i]~="" and not roles[f[i]] or not label(f[i+1]) or not label(f[i+2]) then return end
            list[#list+1]={role=optional(f[i]),class=optional(f[i+1]),spec=optional(f[i+2]),count=n}
        end
        local buffer=partial[k]
        if not buffer or buffer.rev~=rev or buffer.sender~=sender then
            buffer={sender=sender,rev=rev,total=total,header=table.concat(f,"~",1,9)}
            partial[k]=buffer
        end
        if buffer.total~=total or buffer.header~=table.concat(f,"~",1,9) then return end
        buffer[index]=list
        local sum=p.planned
        p.needs={}
        for i=1,total do
            if not buffer[i] then return end
            for _,s in ipairs(buffer[i]) do
                p.needs[#p.needs+1]=s
                sum=sum+s.count
            end
        end
        if sum~=cap then return end
    end
    partial[k]=nil
    store(d,p)
    notify()
end

function G.Inbox(week,id)
    local result,p={},G.Board(week,id)
    if p and p.leader==G.Me() then
        for _,entry in pairs(G.Data().inbox[key(week,id)] or {}) do
            if type(entry)=="table" and (G.dev or member(entry.name)) then result[#result+1]=entry end
        end
        table.sort(result,function(a,b) return R.Key(a.name)<R.Key(b.name) end)
    end
    return result
end
function G.Mine(p)
    if p and G.Board(p.week,p.id)==p then
        local e=G.Data().mine[key(p.week,p.id)]
        if e and e.name==G.Me() and e.publisher==p.leader and e.round==p.round then return e end
    end
end
local function submit(p,e)
    return G.Send("J",{p.week,tostring(p.id),tostring(p.round),tostring(e.rev),e.role,e.class or "",e.spec or "",
        e.preference},p.leader)
end
local function validChoice(role,class,spec,pref)
    return preferences[pref] and (roles[role] or pref=="Withdraw" and role=="") and label(class) and label(spec)
end
function G.Signup(p,role,class,spec,pref)
    if not current(p) or p.leader==G.Me() then return false,"Review the current posting." end
    role,class,spec=role or "",class or "",spec or ""
    if not validChoice(role,class,spec,pref) then return false,"Check your role, class and specialization." end
    if pref=="Withdraw" then role,class,spec="","","" end
    local old=G.Mine(p)
    if old and old.preference==pref and old.role==role and old.class==optional(class) and old.spec==optional(spec) then
        if old.status=="Queued" or old.status=="Received" then submit(p,old) end
        return true
    end
    if old and (old.status=="Core" or old.status=="Bench") and pref~="Withdraw" then
        return false,"Withdraw before changing an accepted signup."
    end
    local e={name=G.Me(),publisher=p.leader,round=p.round,role=role,class=optional(class),spec=optional(spec),preference=pref,
        status="Queued",rev=revision(old and old.rev)}
    if G.Roster()[R.Key(p.leader)].online and not submit(p,e) then
        return false,"Could not queue your signup. Try again."
    end
    G.Data().mine[key(p.week,p.id)]=e
    notify()
    return true
end
local function acknowledge(p,e)
    return G.Send("A",{p.week,tostring(p.id),tostring(p.round),tostring(e.rev),e.status},e.name)
end
local function receiveSignup(p,f,sender,rev)
    if #f~=8 or p.leader~=G.Me() or not validChoice(f[5],f[6],f[7],f[8]) then return end
    local d,k=G.Data(),key(p.week,p.id)
    local list=d.inbox[k] or {}
    local name=R.Key(sender)
    local old=list[name]
    if old and old.rev>=rev then
        if old.rev==rev then acknowledge(p,old) end
        return
    end
    if not old then
        local count=0
        for _ in pairs(list) do count=count+1 end
        if count>=160 then return end
    end
    local unchanged=old and old.role==f[5] and old.class==optional(f[6]) and old.spec==optional(f[7]) and old.preference==f[8]
    if old and (old.status=="Core" or old.status=="Bench") and f[8]~="Withdraw" and unchanged then
        old.rev=rev
        acknowledge(p,old)
        return
    end
    local e={name=sender,role=f[5],class=optional(f[6]),spec=optional(f[7]),preference=f[8],
        status=f[8]=="Withdraw" and "Withdrawn" or "Received",rev=rev}
    list[name],d.inbox[k]=e,list
    acknowledge(p,e)
    notify()
end
local function receiveDecision(p,f,sender,rev)
    local e=G.Mine(p)
    if #f~=5 or p.leader~=sender or not e or e.rev~=rev or not decisions[f[5]] then return end
    if e.status~="Queued" and e.status~="Received" then return end
    if (e.preference=="Withdraw")~=(f[5]=="Withdrawn") then return end
    if (f[5]=="Core" or f[5]=="Bench") and e.preference~="Either" and f[5]~=e.preference then return end
    e.status=f[5]
    notify()
end
local function review(p,e)
    if not current(p) or p.leader~=G.Me() or R.db.week~=p.week or not e or e.status~="Received"
        or not member(e.name) then return end
    local list=G.Data().inbox[key(p.week,p.id)]
    local t=R.db.weeks[p.week].teams[p.id]
    if list and list[R.Key(e.name)]==e and t.date==p.date and t.time==p.time then return t end
end
local function decide(p,e,decision)
    -- The local decision is durable even if its whisper is lost. Replaying
    -- the same request returns this decision without repeating placement.
    e.status=decision
    acknowledge(p,e)
    notify()
    return true
end
function G.Accept(p,e,choice)
    local t=review(p,e)
    if not t then return false,"Review the current posting." end
    local conflict=R.Absent(t,e.name)
    if conflict then return false,conflict end
    if R.Find(t,e.name) then return false,"Already on this team" end
    if R.Conflict(t,e.name) then return false,"Already scheduled on another team." end
    local i=R.roster.Opening(t,e)
    choice=choice or (e.preference=="Either" and (i and "Core" or "Bench") or e.preference)
    if choice~="Core" and choice~="Bench" or e.preference~="Either" and e.preference~=choice then
        return false,"Check the player's preference."
    end
    local person={name=e.name,role=e.role,class=e.class,spec=e.spec}
    if choice=="Bench" then
        if #t.bench>=80 then return false,"Bench full" end
        t.bench[#t.bench+1]=person
    else
        if not i then return false,"No matching opening." end
        local ok,err=R.Assign(t,i,person)
        if not ok then return false,err end
    end
    return decide(p,e,choice)
end
function G.Decline(p,e)
    if not review(p,e) then return false,"Review the current posting." end
    return decide(p,e,"Declined")
end

local function allow(k,seconds)
    local now=R.Now()
    if throttle[k] and throttle[k]>now then return false end
    throttle[k]=now+seconds
    for name,untilTime in pairs(throttle) do if untilTime<=now then throttle[name]=nil end end
    return true
end
local function versionCooldown(data,field)
    local previous=data and data[field]
    return type(previous)=="number" and previous<=R.Now() and R.Now()-previous<600
end
local function read(fn,...)
    if type(fn)~="function" then return end
    local ok,value=pcall(fn,...)
    if ok and R.Safe(value) then return value end
end

-- Authorize the exact data again at delivery time. A queued packet can
-- outlive a role, a posting, a sign-up or even its recipient.
function G.CurrentMessage(kind,f,target)
    if kind=="W" then
        for i=1,7 do if target and G.Can(i,target) then return true end end
        return false
    end
    if kind=="V" then
        if census~=f[1] or (target and (not directed or directed[R.Key(target)]~=target)) then return false end
        if target and (R.db.settings.manualVersions or read(InCombatLockdown)~=false) then return false end
        for i=1,7 do if G.Can(i) then return true end end
        return false
    end
    if kind~="B" and kind~="A" and kind~="J" then return true end
    local id=tonumber(f[2])
    if not id or not weekOK(f[1]) then return false end
    local d=G.Data()
    local k=key(f[1],id)
    if kind=="B" then
        local p=d and d.board[k]
        return p and p.leader==G.Me() and p.rev==tonumber(f[3]) and G.Can(id)
            and (not p.withdrawn)==(#f>3)
    end
    local p=G.Board(f[1],id)
    if not p or p.round~=tonumber(f[3]) then return false end
    if kind=="J" then
        local e=G.Mine(p)
        return e and p.leader==target and e.rev==tonumber(f[4]) and e.preference==f[8]
            and e.role==f[5] and (e.class or "")==f[6] and (e.spec or "")==f[7]
            and (e.status=="Queued" or e.status=="Received")
    end
    local row=d.inbox[k] and d.inbox[k][R.Key(target)]
    return row and row.name==target and row.rev==tonumber(f[4]) and row.status==f[5] and p.leader==G.Me()
end
local function retry(p,k)
    local e=G.Mine(p)
    if e and (e.status=="Queued" or e.status=="Received") then submit(p,e) end
end
function G.RequestSync()
    if not online() then return false end
    session()
    local d=G.Data()
    prune(d)
    if not G.Send("Q",{}) then return false end
    for k,p in pairs(d.board) do
        if G.Board(p.week,p.id)==p and p.leader~=G.Me() then retry(p,k) end
    end
    return true
end
local function sync(sender)
    if not allow("Q"..sender,2) then return end
    for k,p in pairs(G.Data().board) do
        if weekOK(p.week) then
            if p.leader==G.Me() and G.Can(p.id) then broadcast(p,sender)
            elseif p.leader==sender and G.Board(p.week,p.id)==p then retry(p,k) end
        end
    end
end
-- Raid checks are independent of guild transport. No name, guild, team or
-- authority field is accepted on this prefix. Only the sender of the RAID
-- query receives each version, by addon whisper.
local raidPrefix="RR2LMLRAID"
local raidFrame,answerAfter,scanAfter,sequence=nil,0,0,0
local answered={}
local function manager()
    if G.dev then return false end
    for id=1,7 do if G.Manage(id) then return true end end
    return false
end
local function available()
    return not G.dev and raidFrame and C_ChatInfo and type(C_ChatInfo.SendAddonMessage)=="function"
        and C_Timer and type(C_Timer.After)=="function" and read(InCombatLockdown)==false and read(IsInRaid)==true
end
local function raidMembers()
    if not available() or not R.roster or type(R.roster.Snapshot)~="function" then return end
    local ok,csv,missing=pcall(R.roster.Snapshot)
    if not ok or not R.Safe(csv) or type(csv)~="string" or not R.Safe(missing) or missing~=0 then return end
    local members,count,position={},0
    for line in csv:gmatch("[^\n]+") do
        local name=line:match("^([^,]+),")
        local k=R.Key(name)
        if k=="" or members[k] then return end
        count=count+1
        members[k]=name
        if name==G.Me() then position=count end
    end
    if position and count==read(GetNumGroupMembers) then return members,position end
end
local function sendRaid(text,target)
    local result=read(C_ChatInfo.SendAddonMessage,raidPrefix,text,target and "WHISPER" or "RAID",target)
    return result==true or result==0
end
local function answerRaid(sender,nonce,issued,now)
    if now<answerAfter or now-issued>=15 or issued>now+2 or (answered[sender] or 0)>now
        or versionCooldown(R.db,"versionReplyAt") then return end
    local members,position=raidMembers()
    if not members or members[R.Key(sender)]~=sender then return end
    for name,expires in pairs(answered) do if expires<=now then answered[name]=nil end end
    answered[sender],answerAfter=now+600,now+600
    R.db.versionReplyAt=now
    local owner=G.Me()
    -- Stagger by raid index and recheck both names at send time. Never
    -- fall back to a broadcast if the requester's whisper is unavailable.
    C_Timer.After(.2+.1*(position-1),function()
        if G.dev or owner~=G.Me() or R.Now()-issued>=15 then return end
        local current=raidMembers()
        if current and current[R.Key(sender)]==sender then sendRaid("W~"..nonce.."~"..R.version,sender) end
    end)
end
local function receiveRaid(_,event,tag,text,channel,sender)
    if event=="GROUP_ROSTER_UPDATE" then
        if not raidCensus then return end
        local members=R.Now()-raidCensus.at<=60 and raidMembers()
        if not members then
            raidCensus,versions=nil,{}
        else
            for k,name in pairs(raidCensus.members) do
                if members[k]~=name then raidCensus.members[k],versions[k]=nil,nil end
            end
        end
        return
    end
    if G.dev or not R.Safe(tag) or tag~=raidPrefix or not R.Safe(channel) or not R.Safe(text)
        or type(text)~="string" or #text>50 or not R.Safe(sender) or type(sender)~="string"
        or #sender>96 or sender==G.Me() or sender=="" or R.Clean(sender)~=sender then return end
    local now=R.Now()
    if channel=="RAID" then
        local nonce,issued=text:match("^V~((%d%d%d%d%d%d%d%d%d%d)%-%d%d%d)$")
        if nonce then answerRaid(sender,nonce,tonumber(issued),now) end
    elseif channel=="WHISPER" and raidCensus then
        local check=raidCensus
        local nonce,version=text:match("^W~([%d%-]+)~([%w_.+-]+)$")
        local k=R.Key(sender)
        if nonce~=check.nonce or #version>32 or not version:find("%d") or versions[k] or check.members[k]~=sender
            or check.owner~=G.Me() or now-check.at>60 or now<check.at or not manager() then return end
        local members=raidMembers()
        if not members or members[k]~=sender then return end
        versions[k]=version
        if G.PresenceReply then G.PresenceReply(true,sender,version) end
        if R.VersionChanged then R.VersionChanged() end
    end
end
startRaidCheck=function()
    if raidFrame or not R.roster or not R.roster.Snapshot or not C_ChatInfo or not C_Timer or type(C_Timer.After)~="function"
        or type(C_ChatInfo.SendAddonMessage)~="function" or type(CreateFrame)~="function" then return end
    local result=read(C_ChatInfo.RegisterAddonMessagePrefix,raidPrefix)
    if result~=true and result~=0 and not (result==1 and read(C_ChatInfo.IsAddonMessagePrefixRegistered,raidPrefix)==true) then return end
    raidFrame=read(CreateFrame,"Frame")
    if not raidFrame then return end
    raidFrame:RegisterEvent("CHAT_MSG_ADDON")
    raidFrame:RegisterEvent("GROUP_ROSTER_UPDATE")
    raidFrame:SetScript("OnEvent",receiveRaid)
end
local function checkRaid()
    local now=R.Now()
    if now<scanAfter then return false,"One check per 10 minutes." end
    local members=raidMembers()
    if not members then return false,"Raid check unavailable. Check the raid roster outside combat." end
    sequence=(sequence+1)%1000
    local nonce=string.format("%010d-%03d",now,sequence)
    if not sendRaid("V~"..nonce) then return false,"Could not send the raid version check." end
    scanAfter,R.db.versionScanAt=now+600,now
    raidCensus={nonce=nonce,at=now,owner=G.Me(),members=members}
    census,versions=nil,{[R.Key(G.Me())]=R.version}
    if G.PresenceCheck then G.PresenceCheck(true,members) end
    notify()
    return true
end
function G.CheckVersions(raid,targets)
    if raid~=nil and type(raid)~="boolean" then return false,"Choose a guild or raid check." end
    if not manager() then return false,"Team management access required." end
    if versionCooldown(R.db,"versionScanAt") then return false,"One check per 10 minutes." end
    session()
    if raid==true then return checkRaid() end
    if not online() then return false,"Guild roster unavailable." end
    local nonce=tostring(R.Now())
    local selected
    if targets then
        if R.db.settings.manualVersions or read(InCombatLockdown)~=false then return false end
        selected={}
        local count=0
        for k,name in pairs(targets) do
            if count>=5 then break end
            if k==R.Key(name) and name~=G.Me() and member(name) and G.Send("V",{nonce},name) then
                selected[k]=name
                count=count+1
            end
        end
        if count==0 then return false end
    elseif not G.Send("V",{nonce}) then return false,"Could not queue the version check." end
    R.db.versionScanAt=R.Now()
    raidCensus,census,versions,directed,dispatched,waitingSince=nil,nonce,{},selected,nil,R.Now()
    return true
end
-- Queue admission does not prove the client accepted a message. Begin
-- waiting only for recipients whose query was accepted by the transport.
function G.VersionDispatched(nonce,target)
    if nonce~=census or not online() then return end
    local first=not dispatched
    dispatched=dispatched or {}
    if target then dispatched[R.Key(target)]=target end
    if first then
        waitingSince=R.Now()
        versions[R.Key(G.Me())]=R.version
        if G.PresenceCheck then G.PresenceCheck(false,target and dispatched or nil) end
    elseif G.PresenceInclude and target then G.PresenceInclude(target) end
    if R.VersionChanged then R.VersionChanged() end
end
function G.Versions(raid)
    session()
    if raidCensus and R.Now()-raidCensus.at>60 then raidCensus,versions=nil,{} end
    if G.dev or raid~=nil and raid~=(raidCensus~=nil) then return {} end
    return versions
end
function G.OnPacket(kind,f,sender,channel)
    if not online() or sender==G.Me() or not member(sender) or type(f)~="table" then return end
    session()
    if kind=="V" and (channel=="GUILD" or channel=="WHISPER") and #f==1
        and number(f[1],math.max(1,R.Now()-60),R.Now()+2) then
        if versionCooldown(R.db,"versionReplyAt") then return end
        local authorized=false
        for i=1,7 do if G.Can(i,sender) then authorized=true break end end
        if authorized and G.Send("W",{f[1],R.version},sender) then R.db.versionReplyAt=R.Now() end
        return
    end
    if channel=="GUILD" then
        if kind=="Q" and #f==0 then return sync(sender) end
    elseif channel=="WHISPER" then
        if kind=="W" and census and #f==2 and f[1]==census and R.Now()-waitingSince<60
            and (not G.PresenceCheck or dispatched and (not directed or dispatched[R.Key(sender)]==sender))
            and not versions[R.Key(sender)]
            and type(f[2])=="string" and #f[2]<=32 and f[2]:match("^[%w_.+-]+$") and f[2]:find("%d") then
            versions[R.Key(sender)]=f[2]
            if G.PresenceReply then G.PresenceReply(false,sender,f[2]) end
            if R.VersionChanged then R.VersionChanged() end
        end
    else return end
    if kind~="B" and kind~="A" and kind~="J" then return end
    local week,id,rev=f[1],number(f[2],1,7),stamp(f[3])
    if not id or not rev or not weekOK(week) then return end
    if kind=="B" then return receiveBoard(f,sender,week,id,rev) end
    if channel~="WHISPER" then return end
    local p=G.Board(week,id)
    local request=stamp(f[4])
    if not p or p.round~=rev or not request then return end
    if kind=="J" then receiveSignup(p,f,sender,request)
    else receiveDecision(p,f,sender,request) end
end
