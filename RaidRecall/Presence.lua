local _, R = ...
local G = R.Guild

-- Private evidence attached to one character and one confirmed guild.
-- Only completed observations are persisted. A logout, a lost permission
-- or a superseding request cannot turn an unfinished check into a failure.
local started,active
local function read(fn,...)
    if type(fn)~="function" then return end
    local ok,v=pcall(fn,...)
    if ok and R.Safe(v) then return v end
end
local function access()
    if not started or G.dev or G.Mode()~="guild" or not G.Scope() then return end
    for i=1,7 do if G.Can(i) then return G.Data() end end
end
local function current(s)
    return s and s==active and access()==s.data and s.scope==G.Scope() and s.me==G.Me()
end
local function validVersion(v)
    return type(v)=="string" and #v<=32 and v:match("^[%w_.+-]+$") and v:find("%d")
end
local function valid(row,k)
    return type(row)=="table" and type(row.name)=="string" and #row.name<=100
        and R.Clean(row.name)==row.name and k~="" and R.Key(row.name)==k
        and type(row.checked)=="number" and row.checked>=0 and row.checked<=9999999999
        and (row.version==nil and row.at==nil or validVersion(row.version)
            and type(row.at)=="number" and row.at>=0 and row.at<=9999999999)
        and (row.status=="No reply" or row.status=="Verified" and row.version~=nil)
end
local function trim(list)
    local keys={}
    for k in pairs(list) do keys[#keys+1]=k end
    if #keys<=200 then return end
    table.sort(keys,function(a,b)
        if list[a].checked~=list[b].checked then return list[a].checked>list[b].checked end
        return a<b
    end)
    for i=201,#keys do list[keys[i]]=nil end
end
local function open(data)
    if data.presence==nil then data.presence={guild={},raid={}} end
    local history=data.presence
    if type(history)~="table" or type(history.guild)~="table" or type(history.raid)~="table" then return end
    for _,list in pairs({history.guild,history.raid}) do
        for k,row in pairs(list) do if not valid(row,k) then list[k]=nil end end
    end
    trim(history.raid)
    return {scope=G.Scope(),me=G.Me(),data=data,history=history,online={},again={}}
end
local function timer(delay,callback)
    if C_Timer and type(C_Timer.After)=="function" then C_Timer.After(delay,callback) end
end
local function cooling(s)
    local previous=s.history.autoAt
    return type(previous)=="number" and previous<=R.Now() and R.Now()-previous<600
end
local function manual() return R.db and R.db.settings and R.db.settings.manualVersions end
local function schedule(s)
    if manual() or s.queued or cooling(s) or s.check then return end
    s.queued=true
    timer(5,function()
        s.queued=nil
        if not current(s) or manual() or s.check or cooling(s)
            or read(InCombatLockdown)~=false then return end
        for k,name in pairs(s.again) do
            local row=G.Roster()[k]
            if row and row.name==name and row.online then
                -- No timer chain or retry loop, including on transport failure.
                s.history.autoAt=R.Now()
                G.CheckVersions(false,s.again)
                return
            end
        end
    end)
end
function G.PresenceChanged()
    local data=access()
    if not data then active=nil return end
    if not current(active) then active=open(data) end
    local s=active
    if not s then return end
    local roster,online,returned=G.Roster(),{},false
    for k,row in pairs(s.history.guild) do
        local member=roster[k]
        if not member or member.name~=row.name then
            s.history.guild[k],s.again[k]=nil,nil
        elseif member.online then
            online[k]=row.name
            if s.initialized and row.version and row.name~=s.me and s.online[k]~=row.name then
                s.again[k],returned=row.name,true
            end
        else
            s.again[k]=nil
        end
    end
    -- Track even first-time participants so their first reply does not
    -- look like a new login on the next roster update.
    for k,row in pairs(roster) do if row.online then online[k]=row.name end end
    local check=s.check
    if check and not check.raid then
        for k,name in pairs(check.pending) do
            if online[k]~=name then check.pending[k]=nil end
        end
    end
    s.online,s.initialized=online,true
    if returned then schedule(s) end
end
function G.StartPresence()
    started=true
    G.PresenceChanged()
end

-- A raid snapshot proves membership, not connectivity. Unknown/offline
-- players may supply a positive response but cannot be marked as silent.
local function connectedRaid()
    local result={}
    if read(IsInRaid)~=true or not R.roster or not R.roster.Snapshot then return result end
    local ok,csv,missing=pcall(R.roster.Snapshot)
    if not ok or not R.Safe(csv) or type(csv)~="string" or not R.Safe(missing) or missing~=0 then return result end
    local n=0
    for line in csv:gmatch("[^\n]+") do
        local name=line:match("^([^,]+),")
        n=n+1
        if name and read(UnitIsConnected,"raid"..n)==true then result[R.Key(name)]=name end
    end
    return result
end
local function finish(s,check)
    if not current(s) or check~=s.check then return end
    local raid=check.raid and connectedRaid()
    for k,name in pairs(check.pending) do
        local member=G.Roster()[k]
        if check.raid and raid[k]==name and check.online[k]==name
            or not check.raid and member and member.online and member.name==name then
            local prior=check.list[k]
            local row=prior and prior.name==name and prior or {name=name}
            row.status,row.checked="No reply",check.at
            check.list[k]=row
            if not check.raid then s.again[k]=nil end
        end
    end
    if check.raid then trim(check.list) end
    s.check=nil
    if R.NetworkChanged then R.NetworkChanged() end
end
function G.PresenceReply(raid,name,version)
    local s=active
    if not current(s) or not validVersion(version) then return end
    local check,k=s.check,R.Key(name)
    if not check or check.raid~=raid or check.pending[k]~=name or R.Now()-check.at>60 then return end
    check.list[k]={name=name,version=version,at=R.Now(),status="Verified",checked=check.at}
    check.pending[k]=nil
    if raid then
        trim(check.list)
        -- A live raid reply from an exact guild identity is also positive
        -- evidence on the guild page. Guests never become guild members.
        local member=G.Roster()[k]
        if member and member.name==name then
            s.history.guild[k]={name=name,version=version,at=R.Now(),status="Verified",checked=check.at}
            s.again[k]=nil
        end
    else s.again[k]=nil end
end
function G.PresenceInclude(name)
    local s=active
    if not current(s) or not s.check or s.check.raid then return end
    local k=R.Key(name)
    local row=G.Roster()[k]
    if row and row.name==name and row.online then s.check.pending[k]=name end
end
function G.PresenceCheck(raid,members)
    local s=active
    if not current(s) then return end
    local check={raid=raid,at=R.Now(),pending={},list=raid and s.history.raid or s.history.guild}
    if raid then
        check.online=connectedRaid()
        for k,name in pairs(members or {}) do check.pending[k]=name end
    else
        for k,row in pairs(G.Roster()) do
            if row.online and (not members or members[k]==row.name or row.name==s.me) then check.pending[k]=row.name end
        end
    end
    s.check=check
    G.PresenceReply(raid,s.me,R.version)
    timer(60,function() finish(s,check) end)
end

function G.VersionHistory(raid)
    local s,result=active,{}
    if not current(s) then return result end
    local list=raid and s.history.raid or s.history.guild
    local function include(k,name,status,checked)
        local entry=list[k]
        if entry and entry.name~=name then entry=nil end
        local guild=raid and s.history.guild[k]
        local positive=entry
        if guild and guild.name==name and guild.version and (not entry or not entry.at or guild.at>entry.at) then
            positive=guild
        end
        result[k]={name=name,version=positive and positive.version,at=positive and positive.at,
            status=status or entry and entry.status or "Check again",checked=checked or entry and entry.checked}
    end
    for k,entry in pairs(list) do
        include(k,entry.name,not raid and s.again[k] and "Check again")
    end
    local check=s.check
    if check and check.raid==(raid==true) then
        for k,name in pairs(check.pending) do
            if not raid or check.online[k]==name then include(k,name,"Checking",check.at) end
        end
    end
    return result
end
