local _, R = ...
local G = R.Guild
local C, L = R.C, R.L
local roles = { HEALER="Healer", DAMAGER="DPS", TANK="Tank" }
local lifetime, cooldown = 600, 900
local group, watcher, expiryArmed, lastPrompt
local prepared={}

-- Keep at most one short-lived party. No guest, contact or guild records.
local function read(fn,...)
    if type(fn) ~= "function" then return end
    local ok,a,b = pcall(fn,...)
    if not ok or not R.Safe(a) then return end
    if R.Safe(b) then return a,b end
    return a
end

local function scope()
    if R.db and not R.db.settings.noReferrals and not G.dev and G.Mode()=="guild" then
        return G.Scope()
    end
end

local function current()
    local guild,now=scope(),R.Now()
    if group and (group.scope~=guild or now>=group.expires) then group=nil end
    for key,record in pairs(prepared) do
        if record.scope~=guild or now>=record.expires then prepared[key]=nil end
    end
    return group
end

local function armExpiry()
    if expiryArmed or not C_Timer or not C_Timer.After then return end
    local finish=group and group.expires
    for _,record in pairs(prepared) do finish=math.min(finish or record.expires,record.expires) end
    if not finish then return end
    expiryArmed=true
    C_Timer.After(math.max(1,finish-R.Now()),function()
        expiryArmed=false
        current()
        armExpiry()
    end)
end

local function inDungeon()
    local inside,kind=read(IsInInstance)
    return inside==true and kind=="party" and read(IsInRaid)==false
end

local function fullName(unit)
    if NameUtil and NameUtil.GetUnmodifiedUnitFullName then
        return read(NameUtil.GetUnmodifiedUnitFullName,unit)
    end
    local ok,first,last=pcall(UnitNameUnmodified,unit)
    if not ok or not R.Safe(first) or type(first)~="string" then return end
    if type(last)=="nil" then return first end
    if not R.Safe(last) or type(last)~="string" then return end
    if last=="" then return first end
    local constants=Constants and Constants.CharacterNameSeparatorConsts
    local separator=constants and constants.CHARACTERNAME_SURNAME_SEPARATOR
    if type(separator)=="string" and separator~="" then return first..separator..last end
end

local function teammate(unit,roster)
    -- Forever's Camelot NameUtil includes the surname. Never target a short
    -- version of a name if any part of the identity is inaccessible.
    if read(UnitIsPlayer,unit)~=true or read(UnitIsConnected,unit)~=true then return end
    if UnitIsInMyGuild and read(UnitIsInMyGuild,unit)~=false then return end
    local name=fullName(unit)
    if type(name)~="string" or name=="" or name~=R.Clean(name,96)
        or name==UNKNOWN or name==UNKNOWNOBJECT or name:find("[/\\:;,]") then return end
    local key=R.Key(name)
    if roster[key] or prepared[key] or key==R.Key(G.Me()) then return end
    local class,token=read(UnitClass,unit)
    local assigned=read(UnitGroupRolesAssigned,unit)
    local role=roles[assigned]
    if role and type(class)=="string" and class~="" then
        return {name=name,key=key,role=role,class=class,token=R.Key(token)}
    end
end

local function serverStamp()
    local now=read(C_DateAndTime and C_DateAndTime.GetCurrentCalendarTime)
    if not now then return end
    for _,k in ipairs({"year","month","monthDay","hour","minute","weekday"}) do
        if not R.Safe(now[k]) or type(now[k])~="number" then return end
    end
    return string.format("%04d-%02d-%02d %02d:%02d",now.year,now.month,now.monthDay,now.hour,now.minute)
end

local function openPosts()
    local stamp,posts=serverStamp(),{}
    if not stamp then return posts end
    local thisWeek=R.ThisWeek()
    for _,week in ipairs({thisWeek,R.Date(thisWeek,7)}) do
        for id=1,7 do
            local post=G.Board(week,id)
            if post and post.referrals==true and type(post.planned)=="number" and type(post.cap)=="number"
                and post.planned<post.cap and type(post.needs)=="table" and type(post.rev)=="number"
                and type(post.date)=="string" and type(post.time)=="string" and type(post.title)=="string"
                and post.date.." "..post.time>stamp and G.Can(id,post.leader) then
                posts[#posts+1]=post
            end
        end
    end
    return posts
end

local function capture()
    local guild=scope()
    if not guild then group,prepared=nil,{} return end
    if not inDungeon() then return end
    -- Leave an uncompleted party behind on replacement. A simple exit can
    -- still recover the last group for a deliberate manual review.
    if group and not group.complete then group=nil end
    if #openPosts()==0 then return end
    local roster=G.Roster()
    if not roster then return end
    local players={}
    for i=1,4 do
        local person=teammate("party"..i,roster)
        if person then players[#players+1]=person end
    end
    if #players==0 then return end
    group={scope=guild,players=players,expires=R.Now()+lifetime}
    armExpiry()
    return group
end

local function compatible(person,need)
    -- An assigned damage role cannot identify melee vs ranged. Neither the
    -- assigned role nor the class proves a specialization.
    if type(need.count)~="number" or need.count<1 or need.role~=person.role then return false end
    local wanted=R.Key(need.class)
    return wanted=="" or wanted==R.Key(person.class) or wanted==person.token
end

local function matches()
    local snapshot=current()
    local result={}
    if not snapshot then return result end
    local roster=G.Roster()
    if not roster then return result end
    for _,post in ipairs(openPosts()) do
        for _,need in ipairs(post.needs) do
            for _,person in ipairs(snapshot.players) do
                if not roster[person.key] and type(need)=="table" and compatible(person,need) then
                    local tag=table.concat({post.week,post.id,post.rev,post.leader,post.date,post.time,
                        need.role,R.Clean(need.class),R.Clean(need.spec),person.key},"\n")
                    result[#result+1]={post=post,need=need,person=person,tag=tag}
                end
            end
        end
    end
    return result
end

local function ready()
    return read(InCombatLockdown)==false and not R.HasModal()
end

local function review(snapshot,list,index)
    local choice=list[index]
    local person,need,post=choice.person,choice.need,choice.post
    local function valid()
        if read(InCombatLockdown)~=false then return false end
        if snapshot==current() then
            local fresh=matches()
            for i,row in ipairs(fresh) do if row.tag==choice.tag then return fresh,i end end
        end
        R.CloseModal()
        R.Toast("The party or opening changed. Check again.")
        return false
    end
    local wanted=R.Clean(R.Clean(need.spec).." "..R.Clean(need.class).." "..L(need.role))
    local message=string.format(L("Thanks for the run! Our guild is looking for %s for %s on %s at %s server time. Interested?"),
        wanted,post.title,post.date,post.time)
    R.Modal("Dungeon referrals",568,291,function(p)
        R.Art(p,"Horn",0,1,45,45)
        R.Text(p,R.Raw(person.name),54,0,258,24,17,C.light)
        R.Text(p,person.class.."   /   "..L(person.role),54,24,258,21,13,C.green)
        R.Text(p,post.title,324,0,244,24,15,C.light,"RIGHT")
        R.Text(p,post.date.."   "..post.time,324,24,244,21,13,C.muted,"RIGHT")
        R.Rule(p,0,53,568,1,C.muted,.27)
        R.Text(p,L("Looking for").."   ·   "..wanted,2,61,564,24,14,C.gold)
        R.Text(p,"Check their specialization and interest. Only you can send the whisper.",2,86,564,22,13,C.muted)
        local box=R.Input(p,message,0,118,568,73,"",function(value) message=value end,true)
        R.Text(p,"Edit the draft here or select the text to copy it.",2,196,564,25,12,C.muted)
        R.Rule(p,0,233,568,1,C.muted,.23)
        R.Button(p,"Dismiss",0,249,105,32,function()
            if group==snapshot then group=nil end
            R.CloseModal()
        end,"quiet")
        if #list>1 then
            R.Button(p,L("Next").."   "..index.." / "..#list,113,249,171,32,function()
                local fresh,i=valid()
                if fresh then review(snapshot,fresh,i%#fresh+1) end
            end,"link")
        end
        R.Button(p,"Prepare whisper",339,249,229,32,function()
            if not valid() then return end
            if #message>240 or not message:find("%S") or message:find("^%s*/") or message:find("[|%z\1-\31\127]") then
                return R.Toast("Use 1–240 bytes. No commands, links or line breaks.")
            end
            local success,why
            if R.PrepareChat then success,why=R.PrepareChat("WHISPER",person.name,message) end
            if not success then
                box:HighlightText()
                return R.Toast(why or "Select and copy the text instead.")
            end
            prepared[person.key]={scope=snapshot.scope,expires=R.Now()+lifetime}
            group=nil
            armExpiry()
            R.CloseModal()
            R.Toast("Review the whisper and press Enter yourself.")
        end,"gold")
    end)
end

local function offer()
    if not current() or not group.complete or not ready() then return false end
    local list=matches()
    if #list==0 then return false end
    group.pending=false
    lastPrompt=R.Now()
    review(group,list,1)
    return true
end

function G.PendingReferral()
    return current()~=nil and group.pending==true and #matches()>0
end

function G.CheckReferral()
    if not ready() then return false end
    if not scope() then
        group,prepared=nil,{}
        R.Toast("Dungeon suggestions require a live guild and your permission.")
        return false
    end
    if current() and group.complete and offer() then return true end
    local snapshot=capture() or current()
    if not snapshot or #matches()==0 then
        R.Toast("No recent party member with a known role and class matches an enabled opening.")
        return false
    end
    R.Confirm("Dungeon complete?",
        "Confirm that you finished the dungeon with this party. You can then review a possible raid recruit privately.",
        "Yes, review",function()
            if current()~=snapshot or not ready() then return end
            snapshot.complete=true
            if not offer() then R.Toast("The party or opening changed. Check again.") end
        end)
    return true
end

local function onEvent(_,event,...)
    if event=="PLAYER_LOGOUT" or not scope() then group,prepared=nil,{} return end
    current()
    if event=="LFG_COMPLETION_REWARD" then
        if not inDungeon() or (lastPrompt and R.Now()-lastPrompt<cooldown) then return end
        local snapshot=capture()
        if not snapshot then return end
        snapshot.complete,snapshot.pending=true,true
    elseif event=="ENCOUNTER_END" then
        -- Success describes this boss only. There is no final-boss flag.
        local success=select(5,...)
        if R.Safe(success) and success==1 and not (group and group.complete) then capture() end
        return
    elseif event=="GROUP_ROSTER_UPDATE" or event=="PLAYER_ENTERING_WORLD" then
        if not current() or not group.complete then capture() end
        return
    end
    if current() and group.pending and ready() then
        local focus=GetCurrentKeyBoardFocus or (ChatFrameUtil and ChatFrameUtil.GetActiveWindow)
        if focus then
            local ok,box=pcall(focus)
            if not ok or type(box)~="nil" then return end
        end
        offer()
    end
end

function G.StartReferrals()
    if watcher or G.dev then return end
    watcher=CreateFrame("Frame")
    watcher:SetScript("OnEvent",onEvent)
    for _,event in ipairs({"PLAYER_ENTERING_WORLD","GROUP_ROSTER_UPDATE","ENCOUNTER_END",
        "LFG_COMPLETION_REWARD","PLAYER_REGEN_ENABLED","PLAYER_LOGOUT"}) do
        -- The shared API listing does not imply every Forever build emits it.
        pcall(watcher.RegisterEvent,watcher,event)
    end
end
