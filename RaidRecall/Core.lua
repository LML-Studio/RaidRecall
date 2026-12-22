local _, R = ...
R.views = {}
R.raids = {"Barrow Deeps", "Hyjal Summit", "Onyxia's Lair"}
R.media = "Interface\\AddOns\\RaidRecall\\Media\\"
R.version = "0.1.0-alpha.3"

function R.Safe(v)
    if issecretvalue and issecretvalue(v) then return false end
    if canaccessvalue and not canaccessvalue(v) then return false end
    if type(v) == "table" then
        if issecrettable and issecrettable(v) then return false end
        if canaccesstable and not canaccesstable(v) then return false end
    end
    return v ~= nil
end

function R.Clean(s, limit)
    if not R.Safe(s) or type(s) ~= "string" then return "" end
    s = s:gsub("[|%z\1-\31\127]", " "):gsub(" +", " "):match("^ *(.-) *$")
    if limit and #s > limit then
        while limit > 0 and s:byte(limit+1) >= 128 and s:byte(limit+1) < 192 do limit = limit - 1 end
        s = s:sub(1,limit):gsub(" +$","")
    end
    return s
end

-- Byte-oriented locale rules can lowercase part of a UTF-8 code point.
local case={}
local caps="ÀÁÂÃÄÅÆÇÈÉÊËÌÍÎÏÐÑÒÓÔÕÖØÙÚÛÜÝÞŸŒŠŽАБВГДЕЁЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯ"
local small="àáâãäåæçèéêëìíîïðñòóôõöøùúûüýþÿœšžабвгдеёжзийклмнопрстуфхцчшщъыьэюя"
for i=1,#caps,2 do case[caps:sub(i,i+1)]=small:sub(i,i+1) end
function R.Key(name)
    local key=R.Clean(name):gsub("[A-Z]",string.lower):gsub("[\194-\223][\128-\191]",case)
    return key
end

function R.Now()
    return GetServerTime and GetServerTime() or time()
end

-- Calendar arithmetic is independent of DST, UTC offsets and local midnight.
local function length(year, month)
    if month == 2 then
        return year%4 == 0 and (year%100 ~= 0 or year%400 == 0) and 29 or 28
    end
    return (month == 4 or month == 6 or month == 9 or month == 11) and 30 or 31
end
local function stamp(y,m,d) return string.format("%04d-%02d-%02d", y,m,d) end
function R.Date(key, days)
    local y,m,d = key:match("^(%d+)%-(%d+)%-(%d+)$")
    y,m,d = tonumber(y),tonumber(m),tonumber(d)+days
    while d > length(y,m) do
        d,m = d-length(y,m),m+1
        if m > 12 then y,m = y+1,1 end
    end
    while d < 1 do
        m = m-1
        if m == 0 then y,m = y-1,12 end
        d = d+length(y,m)
    end
    return stamp(y,m,d)
end
function R.ThisWeek()
    local info
    if C_DateAndTime and C_DateAndTime.GetCurrentCalendarTime then
        local ok, v = pcall(C_DateAndTime.GetCurrentCalendarTime)
        if ok and R.Safe(v) and v.weekday and v.monthDay and v.year and v.month then info = v end
    end
    if info then return R.Date(stamp(info.year,info.month,info.monthDay), -((info.weekday+5)%7)) end
    local d = date("*t", R.Now())
    return R.Date(stamp(d.year,d.month,d.day),-((d.wday+5)%7))
end
function R.Week(n) return R.Date(R.ThisWeek(), n*7) end

function R.GetWeek(key)
    local weeks = R.db.weeks
    local w = weeks[key] or {}
    weeks[key] = w
    w.teams = w.teams or {}
    for id=1,7 do
        local r = id <= 4 and 1 or id <= 6 and 2 or 3
        local t = w.teams[id] or {}
        w.teams[id] = t
        t.id,t.raid,t.letter,t.cap = id,r,string.char(64+id-({0,4,6})[r]),({10,20,40})[r]
        t.date,t.time = t.date or R.Date(key,r+1),t.time or "19:00"
        for _,k in ipairs({"seats","bench","draft","contacts"}) do t[k] = t[k] or {} end
    end
    return w
end
local function typed(s,fields,kind)
    for field in fields:gmatch("%S+") do
        if s[field]~=nil and type(s[field])~=kind then return false end
    end
    return true
end
local function validRow(s)
    return type(s)=="table" and typed(s,"name role class spec text key where date team kind state status","string")
        and typed(s,"at invite id seat","number")
end
-- Refuse an unknown shape without replacing personal planning history.
function R.Readable(db)
    if db==nil then return true end
    if type(db)~="table" or db.schema and db.schema~=1 then return false end
    if R.Guild and R.Guild.Readable and not R.Guild.Readable(db.guilds) then return false end
    for _,k in ipairs({"weeks","guests","settings","pools","windows","history"}) do
        if db[k]~=nil and type(db[k])~="table" then return false end
    end
    for key,w in pairs(db.weeks or {}) do
        if type(key)~="string" or not key:match("^%d%d%d%d%-%d%d%-%d%d$") or type(w)~="table" or type(w.teams)~="table" then return false end
        for i=1,7 do
            local t=w.teams[i]
            if type(t)~="table" or type(t.date)~="string" or type(t.time)~="string" then return false end
            for _,k in ipairs({"seats","bench","draft","contacts"}) do
                if type(t[k])~="table" then return false end
                for _,s in pairs(t[k]) do
                    if not validRow(s) or k=="draft" and (not s.text or s.at and not s.where)
                        or k=="bench" and not s.name then return false end
                end
            end
        end
    end
    for _,guest in pairs(db.guests or {}) do
        if not validRow(guest) or not guest.name or type(guest.visits)~="table" then return false end
        for _,v in pairs(guest.visits) do
            if not validRow(v) or not v.date or not v.team then return false end
        end
    end
    for _,history in pairs(db.history or {}) do
        if type(history)~="table" then return false end
        for _,v in pairs(history) do
            if not validRow(v) or not v.date or not v.name or not v.status then return false end
        end
    end
    for _,v in pairs(db.windows or {}) do
        if type(v)~="table" or v.x and type(v.x)~="number" or v.y and type(v.y)~="number" then return false end
    end
    return true
end
function R.Initialize(db)
    R.db = db
    db.schema = 1
    for _,k in ipairs({"weeks","guests","history","settings","pools","windows"}) do
        if type(db[k]) ~= "table" then db[k] = {} end
    end
    db.team = (type(db.team)=="number" and db.team>=1 and db.team<=7 and db.team%1==0) and db.team or 1
    local week = R.ThisWeek()
    if db.lastWeek ~= week or not db.weeks[db.week] then db.week,db.page = week,"week" end
    db.lastWeek = week
    db.page = R.views[db.page] and db.page or "week"
    R.GetWeek(db.week)
end
function R.Team() return R.db.weeks[R.db.week].teams[R.db.team] end
function R.Title(t) return R.raids[t.raid].." "..t.letter end
function R.Count(t)
    local n,here = 0,0
    for i=1,t.cap do
        local s=t.seats[i]
        if s and s.name then n=n+1 if s.here then here=here+1 end end
    end
    return n,here,t.cap-n
end
function R.Find(t,name)
    local k=R.Key(name)
    if k=="" then return end
    for i=1,t.cap do
        local s=t.seats[i]
        if s and R.Key(s.name)==k then return "seat",i end
    end
    for i,s in ipairs(t.bench) do if R.Key(s.name)==k then return "bench",i end end
end
function R.Conflict(t,name)
    for _,w in pairs(R.db.weeks) do
        for _,other in ipairs(w.teams) do
            if t~=other and t.date==other.date and R.Find(other,name) then return other end
        end
    end
end
function R.Label(s)
    if s then
        local label=R.Clean((s.spec or "").." "..(s.class or ""))
        if label~="" then return label end
        if s.role and s.role~="" then return R.L(s.role) end
    end
    return R.L("Open seat")
end
function R.Absent(t,name)
    for _,record in ipairs(R.db.history[R.Key(name)] or {}) do
        if record.id==t.id and record.date==t.date and record.status=="Absent" then
            return R.L("Absent").."   /   "..R.L("Bench").."  >  "..R.L("History").."  >  "..R.L("Correct")
        end
    end
end
function R.UpdateAssignments(t)
    for _,row in pairs(t.contacts or {}) do
        if row.state=="Assigned" then
            local kind,index=R.Find(t,row.name)
            if kind=="seat" then row.seat=index else row.state="Unverified" end
        end
    end
end
function R.Assign(t,i,person)
    if type(i)~="number" or i%1~=0 or i<1 or i>t.cap then return false,"Invalid seat" end
    local old = t.seats[i]
    local s
    if person then
        s = {}
        for k,v in pairs(person) do s[k]=v end
        if s.name then
            s.name=R.Clean(s.name)
            if s.name=="" then return false,"Enter a name" end
            local where,index=R.Find(t,s.name)
            if where and (where~="seat" or index~=i) then return false,"Already on this team" end
        end
    elseif old and old.name then
        s = {role=old.role,class=old.class,spec=old.spec}
    end
    t.seats[i],t.draft[i]=s,nil
    if old and old.name then R.UpdateAssignments(t) end
    return true
end
