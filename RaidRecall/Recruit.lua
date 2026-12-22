local _, R = ...
local L, C = R.L, R.C
local floor, min, max = math.floor, math.min, math.max

-- The client owns sending. Never parse commands, replace an existing draft,
-- listen to whispers or infer delivery from the chat edit box.
local function read(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, value = pcall(fn, ...)
    if ok and R.Safe(value) then return value end
    return nil
end

local function validName(name)
    return R.Safe(name) and type(name) == "string" and #name > 0 and #name <= 96
        and name:find("[%a\128-\255]") and not name:find("[%z\1-\31\127|/\\:;,]") and name == R.Clean(name, 96)
end

local function validText(value)
    return R.Safe(value) and type(value) == "string" and #value <= 240
        and value:find("%S") and not value:find("^%s*/") and not value:find("[%z\1-\31\127|]")
end

local function channels()
    local result = {}
    if read(IsInGuild) then
        local guild = read(GetGuildInfo, "player")
        if type(guild) == "string" then
            result[#result + 1] = {mode="GUILD", name=L("Guild").."  ·  "..guild}
        end
    end
    local zone = read(GetRealZoneText)
    if type(zone) ~= "string" or zone == "" or not GetChannelList then return result end
    local ok, list = pcall(function() return { GetChannelList() } end)
    if not ok then return result end
    for i = 1, #list, 3 do
        local id, title, disabled = list[i], list[i + 1], list[i + 2]
        if R.Safe(id) and type(id) == "number" and id > 0 and R.Safe(title)
            and type(title) == "string" and R.Safe(disabled) and not disabled then
            local info = read(C_ChatInfo and C_ChatInfo.GetChannelInfoFromIdentifier, id)
            if info and R.Safe(info.channelType) and info.channelType == 1
                and R.Safe(info.localID) and info.localID == id and R.Safe(info.zoneChannelID)
                and R.Safe(info.instanceID) and read(GetChannelName, title) == id then
                result[#result + 1] = {mode="CHANNEL", target=id, name=id..". "..title, zone=zone,
                    instance=info.instanceID, definition=info.zoneChannelID}
            end
        end
    end
    return result
end

function R.GuildRoute()
    for _,c in ipairs(channels()) do if c.mode=="GUILD" then return c end end
end

local function available(route)
    for _, c in ipairs(channels()) do
        if route and c.mode == route.mode and c.name == route.name and c.zone == route.zone
            and c.target == route.target and c.instance == route.instance
            and c.definition == route.definition then return true end
    end
    return false
end

local function openChat(mode, target, message, route)
    if read(InCombatLockdown) ~= false then return false, "Chat preparation unavailable in combat." end
    if not validText(message) then return false, "Use 1–240 bytes. No commands, links or line breaks." end
    if mode == "WHISPER" then
        if not validName(target) then return false, "Check the full character name." end
    elseif (mode ~= "GUILD" and mode ~= "CHANNEL") or not route or route.mode ~= mode
        or route.target ~= target or not available(route) then
        return false, "Channel changed. Choose it again."
    end

    local chat = ChatFrameUtil
    if not chat or not chat.OpenChat or not DEFAULT_CHAT_FRAME then return false end
    local active = chat.GetActiveWindow()
    if issecretvalue and issecretvalue(active) then return false end
    if canaccessvalue and not canaccessvalue(active) then return false end
    local box = chat.ChooseBoxForSend(DEFAULT_CHAT_FRAME)
    if not R.Safe(box) or (box.IsForbidden and read(box.IsForbidden, box) ~= false)
        or (box.IsProtected and read(box.IsProtected, box) ~= false) then return false end
    if active or read(box.GetText, box) ~= "" then return false, "Finish the existing chat draft first." end
    if read(chat.OpenChat, nil, DEFAULT_CHAT_FRAME) ~= box or read(chat.GetActiveWindow) ~= box
        or read(box.GetText, box) ~= "" then return false end
    if mode == "WHISPER" then box:SetTellTarget(target) end
    if mode == "CHANNEL" then box:SetChannelTarget(target) end
    box:SetChatType(mode)
    box:UpdateHeader()
    if read(box.GetChatType, box) ~= mode then return false end
    if mode == "WHISPER" and read(box.GetTellTarget, box) ~= target then return false end
    if mode == "CHANNEL" and read(box.GetChannelTarget, box) ~= target then return false end
    if mode ~= "WHISPER" and not available(route) then return false end
    box:SetText(message)
    return read(box.GetText, box) == message
end

function R.PrepareChat(mode, target, message, route)
    if R.Guild and R.Guild.dev then return false,"Local preview" end
    local ok, success, reason = pcall(openChat, mode, target, message, route)
    if ok and success then return true end
    return false, ok and reason or "Chat unavailable. Copy the text manually."
end

local function stamp(at)
    if type(at) ~= "number" then return L("Never") end
    return read(date, "%b %d, %H:%M", at) or L("Previous contact")
end

local function tally(row)
    if not row then return L("Never contacted") end
    return L(row.kind).."  ·  "..stamp(row.at).."  ·  "..row.team
end

function R.LastContact(name)
    local key, last = R.Key(name)
    for _, week in pairs(R.db.weeks) do
        for _, t in ipairs(week.teams) do
            local row = t.contacts and t.contacts[key]
            if type(row) == "table" and type(row.at) == "number" and type(row.kind) == "string"
                and type(row.team) == "string" and (not last or row.at > last.at) then last = row end
        end
    end
    return last
end

function R.RecordContact(t, name, kind)
    if not validName(name) then return end
    local key = R.Key(name)
    local row = t.contacts[key]
    if type(row) ~= "table" or row.date ~= t.date then row = {name=name, date=t.date} end
    row.at, row.kind, row.team = R.Now(), kind, R.Title(t)
    t.contacts[key] = row
    return row
end

-- Store only facts the leader has explicitly confirmed. No performance log.
function R.Remember(t, person)
    if not person or not person.guest or not person.here or not validName(person.name) then return end
    local key = R.Key(person.name)
    local g = R.db.guests[key]
    if type(g) ~= "table" or type(g.visits) ~= "table" then
        g = {name=person.name, visits={}}
        R.db.guests[key] = g
    end
    for i = #g.visits, 1, -1 do
        local v = g.visits[i]
        if v.date == t.date and v.id == t.id then table.remove(g.visits, i) end
    end
    local v = {date=t.date, id=t.id, team=R.Title(t), role=person.role, spec=person.spec, class=person.class}
    table.insert(g.visits, 1, v)
    table.sort(g.visits, function(a,b) return a.date > b.date end)
    while #g.visits > 32 do table.remove(g.visits) end
    return g
end

function R.ForgetVisit(t, name)
    local key = R.Key(name)
    local g = R.db.guests[key]
    if type(g) ~= "table" or type(g.visits) ~= "table" then return end
    for i = #g.visits, 1, -1 do
        local v = g.visits[i]
        if v.date == t.date and v.id == t.id then table.remove(g.visits, i) end
    end
    if #g.visits == 0 then R.db.guests[key] = nil end
end

local function fits(need, v)
    if not need then return true end
    for _, field in ipairs({"role", "class", "spec"}) do
        local value = need[field]
        if value and value ~= "" and R.Key(value) ~= R.Key(v[field] or "")
            and not (value == "DPS" and v.role and v.role:find("DPS", 1, true)) then return false end
    end
    return true
end

local function guests(t, index, all, query)
    local list = {}
    local need = index and t.seats[index]
    for _, g in pairs(R.db.guests) do
        if type(g) == "table" and validName(g.name) and type(g.visits) == "table" and g.visits[1]
            and (not query or R.Key(g.name):find(query, 1, true)) then
            local match
            for _, v in ipairs(g.visits) do
                if fits(need, v) then match = v break end
            end
            if all or (g.trusted and match and not R.Find(t,g.name) and not R.Conflict(t,g.name)) then
                list[#list+1] = {name=g.name, visit=match or g.visits[1], g=g, match=match}
            end
        end
    end
    table.sort(list, function(a,b)
        if not a.g.trusted ~= not b.g.trusted then return a.g.trusted end
        if not a.match ~= not b.match then return a.match ~= nil end
        if a.visit.date ~= b.visit.date then return a.visit.date > b.visit.date end
        return a.name < b.name
    end)
    return list
end

local function vacancy(t,i)
    return type(i) == "number" and i%1 == 0 and i >= 1 and i <= t.cap and not (t.seats[i] and t.seats[i].name)
end

local function today()
    local info=read(C_DateAndTime and C_DateAndTime.GetCurrentCalendarTime)
    if info and R.Safe(info.year) and R.Safe(info.month) and R.Safe(info.monthDay) then
        return string.format("%04d-%02d-%02d",info.year,info.month,info.monthDay)
    end
end

local function current(t, week)
    local w = R.db.weeks[week]
    local day = today()
    return w and w.teams[t.id] == t and week >= R.ThisWeek() and (not day or t.date>=day)
end

local function context(t, i)
    local week, when, slot = R.db.week, t.date..t.time, i and t.seats[i]
    local label = i and R.Label(slot)
    return function()
        if current(t,week) and t.date..t.time == when and R.db.week == week and R.Team() == t
            and (not i or (vacancy(t,i) and slot == t.seats[i] and R.Label(slot) == label)) then return true end
        R.Toast("The team, date or seat changed. Review the current plan.")
        return false
    end
end

local function selectSeat(t)
    if vacancy(t,R.seat) then t.recruitSeat=R.seat end
    R.seat=nil
    if vacancy(t,t.recruitSeat) then return t.recruitSeat end
    for i = 1,t.cap do
        if vacancy(t,i) and t.seats[i] then t.recruitSeat=i return i end
    end
    for i = 1,t.cap do
        if vacancy(t,i) then t.recruitSeat=i return i end
    end
    t.recruitSeat=nil
end

local function needLabel(t,i)
    return "#"..i.."  "..R.Label(t.seats[i])
end

local function title(t)
    return R.Title(t).."  ·  "..t.date.."  "..t.time
end

local function draftKey(t,i)
    local need = t.seats[i] or {}
    return table.concat({t.date, t.time, i, need.role or "", need.class or "", need.spec or ""}, "/")
end

local function draft(t,i)
    local key = draftKey(t,i)
    local d = t.draft[i]
    if type(d) ~= "table" or d.key ~= key or type(d.text) ~= "string" then
        d = {key=key, text=title(t).."  ·  "..L("Looking for").." "..R.Label(t.seats[i])..". "..L("Whisper for details.")}
    end
    return d
end

local function manual(text, message, target)
    R.Modal("Copy message", 520, 174, function(p)
        R.Text(p, message, 16, 6, 488, 38, 15, C.gold)
        R.Text(p, target, 16, 45, 488, 24, 15, C.light)
        local input = R.Input(p,text,16,75,488,56,"",nil,true)
        R.Text(p, "Copy, verify the destination in chat, then press Enter.",16,138,488,26,14,C.muted)
        input:SetFocus()
        input:HighlightText()
    end)
end

local function prepared()
    R.Toast("Check the recipient and press Enter in chat. Delivery unverified.")
end

local function messageText(p,text,x,y,w,h,size)
    local line = R.Text(p,"",x,y,w,h,size,C.light)
    line:SetWordWrap(true)
    line:SetText(text)
end

-- Hold one reviewed public draft in a small window, independent of which
-- team is currently selected in the full planner. Never persist channel IDs.
local dock, pin
local function isLive(t, i, week, d)
    return (not R.Guild or R.Guild.Manage(t.id)) and current(t,week) and vacancy(t,i) and t.draft[i] == d
        and draftKey(t,i) == d.key
end

local function preview(t,i,week,d)
    if not isLive(t,i,week,d) then return R.Toast("Search closed or outdated.") end
    local routes, selected = channels()
    local text = d.text
    if not validText(text) then return R.Toast("Use 1–240 bytes. No commands, links or line breaks.") end
    local function show(page)
        local pages = max(1,math.ceil(#routes / 4))
        R.Modal("Review announcement", 578, 351, function(p)
            R.Text(p, title(t).."  ·  "..needLabel(t,i),10,1,558,26,15,C.light)
            R.Rule(p,10,34,2,84,C.gold,.56)
            messageText(p,text,24,32,544,89,14)
            local previous = d.at and L("Last prepared").."  "..stamp(d.at).."  ·  "..d.where or L("No previous attempt")
            R.Text(p,previous,10,124,558,20,12,d.at and C.gold or C.muted)
            R.Text(p, "Choose one joined channel where recruitment is allowed.",10,152,558,23,13,C.light)
            for j = 1,4 do
                local route = routes[(page-1)*4+j]
                if route then
                    R.Button(p,route.name,10+((j-1)%2)*281,182+floor((j-1)/2)*33,276,31,function()
                        selected = route
                        show(page)
                    end, selected == route and "current" or "row",route.name)
                end
            end
            if #routes == 0 then
                R.Text(p, "No verified channels. Copy this message and choose a destination in chat.",10,182,558,65,14,C.muted)
            end
            if pages > 1 then
                R.Button(p,page.." / "..pages.."  >",466,254,102,29,function() show(page%pages+1) end,"link")
            end
            R.Text(p, selected and selected.name or "No channel selected",10,254,440,29,13,selected and C.green or C.muted)
            R.Rule(p,10,294,558,1,C.muted,.25)
            local function finish(copy)
                if not isLive(t,i,week,d) or d.text ~= text then
                    R.CloseModal()
                    return R.Toast("Search closed or outdated.")
                end
                if not copy and (not selected or not available(selected)) then
                    R.Toast("Channel changed. Choose it again.")
                    return preview(t,i,week,d)
                end
                if d.at and R.Now()-d.at < 5 then return R.Toast("Just prepared. Review your chat first.") end
                R.CloseModal()
                local label = copy and L("Manual copy") or selected.name
                d.at, d.where = R.Now(), label
                R.Changed()
                if copy then return manual(text,L("Select the text to copy it."),label) end
                local ok, err = R.PrepareChat(selected.mode,selected.target,text,selected)
                if ok then prepared() else manual(text,err,label) end
            end
            R.Button(p,"Copy text",10,310,159,32,function() finish(true) end,selected and "link" or "gold")
            R.Button(p,d.at and "Prepare again" or "Open in chat",332,310,236,32,function()
                if not selected then return R.Toast("Choose a channel first.") end
                finish(false)
            end,selected and "gold" or "quiet","Verify the destination, then press Enter in chat.")
        end)
    end
    show(1)
end

function R.RefreshDock()
    if not dock or not dock:IsShown() or not pin then return end
    local p, t, i, week, d = dock.body,pin.team,pin.index,pin.week,pin.draft
    R.Clear(p)
    if not isLive(t,i,week,d) then
        dock:Hide()
        if not R.main or not R.main:IsShown() then R.Toast("Search closed or outdated.") end
        return
    end
    R.Text(p,title(t),4,0,364,20,12,C.muted)
    R.Text(p,needLabel(t,i),4,21,364,24,16,C.gold)
    R.Rule(p,4,53,2,50,C.green,.6)
    local full=R.Clean(d.text,240)
    local excerpt=R.Clean(full,100)
    messageText(p,excerpt==full and full or excerpt.."…",16,51,352,54,13)
    R.Text(p,d.at and L("Last prepared").."  "..stamp(d.at).."  ·  "..d.where or "Ready for review",4,110,364,20,12,C.muted)
    R.Button(p,"Planner",0,138,109,31,function()
        if not isLive(t,i,week,d) then R.RefreshDock() return end
        dock:Hide()
        R.SetWeek(week)
        R.seat=i
        R.Go("recruit",t.id,i)
        R.Show()
    end,"link")
    R.Button(p,"Review announcement",119,138,249,31,function() preview(t,i,week,d) end,"gold",
        excerpt==full and "Choose a live channel. Nothing is sent automatically."
            or R.Raw(full.."\n"..L("Choose a live channel. Nothing is sent automatically.")))
end

function R.CloseDock()
    if dock and dock:IsShown() then dock:Hide() end
end

function R.ToggleDock()
    local t = R.Team()
    local i = selectSeat(t)
    if dock and dock:IsShown() and pin.team == t and pin.index == i and pin.draft == t.draft[i] then
        dock:Hide()
    elseif not i or not current(t,R.db.week) then
        R.Toast("Choose an open seat in a current or future week.")
    else
        if not dock then
            dock = R.NewWindow("RaidRecallRecruitDock",372,174,"Recruitment","dock")
            dock:HookScript("OnHide",function()
                R.Clear(dock.body)
                pin=nil
                if R.db.page=="recruit" then R.Render() end
            end)
        end
        t.draft[i]=draft(t,i)
        R.GetWeek(R.db.week).resume=t.id
        pin = {team=t,index=i,week=R.db.week,draft=t.draft[i]}
        if R.main then R.main:Hide() end
        dock:Show()
        R.RefreshDock()
    end
    R.Render()
end

-- Keep an outreach attempt distinct from an RSVP, assignment, or invite.
local function candidate(t,name,i)
    local key = R.Key(name)
    local row = t.contacts[key]
    if type(row) ~= "table" or row.date ~= t.date then
        row = {name=name, date=t.date}
        t.contacts[key] = row
    end
    row.seat = i
    return row
end

local function allowed(t,name)
    if R.Conflict(t,name) then return false, "On another team this date. Review the roster first." end
    local last = R.LastContact(name)
    if last and R.Now()-last.at < 5 then return false, "Just prepared. Review your chat first." end
    return true
end

-- UnitInParty and UnitInRaid expect unit tokens. Check every readable live
-- identity and fail closed if the roster is still loading or restricted.
local function absentFromGroup(name)
    local n, raid = read(GetNumGroupMembers), read(IsInRaid)
    if type(n)~="number" or n<0 or n>40 or raid==nil then return false end
    local key = R.Key(name)
    local function different(token)
        local unit = read(GetUnitName,token,true)
        if not validName(unit) or unit==UNKNOWNOBJECT or unit==UNKNOWN then return false end
        local observed=R.Key(unit)
        if observed==key or observed:match("^([^-]+)")==key or key:match("^([^-]+)")==observed then return false end
        -- A partial name must not make a member look absent while the group loads.
        if key:sub(1,#observed+1)==observed.." " or observed:sub(1,#key+1)==key.." " then return false end
        return true
    end
    if not different("player") then return false end
    for j=1,raid and n or n-1 do
        if not different((raid and "raid" or "party")..j) then return false end
    end
    return true
end

local function invite(t,name,i,check)
    local row = t.contacts[R.Key(name)]
    local warning = row and row.invite and L("Invite attempted").."  "..stamp(row.invite)
        or tally(R.LastContact(name))
    R.Confirm("Invite to live group?",name.."\n"..title(t).."\n"..warning.."\n"..L("Verify the live group before inviting."),
        "Invite now",function()
        if not check() then return end
        local ok, err = allowed(t,name)
        if not ok then return R.Toast(err) end
        if R.Guild and (R.Guild.dev or not R.Guild.Manage(t.id)) then return R.Toast("Invitation unavailable") end
        local api = C_PartyInfo
        if read(InCombatLockdown) ~= false or not api or not api.InviteUnit
            or read(api.CanInvite) ~= true or not absentFromGroup(name) then
            return R.Toast("Invitation unavailable. Verify your live group and permissions.")
        end
        local row = candidate(t,name,i)
        row.invite = R.Now()
        R.RecordContact(t,name,"Invite")
        local attempted = pcall(api.InviteUnit,name)
        R.Changed()
        R.Toast(attempted and "Invite attempted. Verify the live group." or "Invite blocked. Check your group before retrying.")
    end)
end

function R.InvitePlayer(t,name)
    if not validName(name) then return R.Toast("Check the full character name.") end
    local kind, index = R.Find(t,name)
    if not kind then return R.Toast("Review the current roster first.") end
    local check=context(t)
    invite(t,name,kind=="seat" and index or nil,function()
        if not check() then return false end
        local where,slot=R.Find(t,name)
        if kind==where and index==slot then return true end
        R.Toast("Review the current roster first.")
        return false
    end)
end

local function whisper(t,name,i,check)
    local target = i and needLabel(t,i) or L("Reserve")
    local text = L("Hi! Are you available for").." "..title(t).." ("..target..")?"
    R.Modal("Review whisper",554,216,function(p)
        R.Text(p,R.Raw(name),10,0,534,24,17,C.light)
        R.Text(p,tally(R.LastContact(name)),10,25,534,20,12,C.muted)
        local input=R.Input(p,text,10,52,534,65,"",function(value) text=value end,true)
        input:SetMaxLetters(240)
        R.Text(p,"Only the contact and time are saved. Confirm with Enter in chat.",10,120,534,46,13,C.muted)
        R.Button(p,"Open whisper",323,171,221,32,function()
            if not check() then return end
            local ok, err = allowed(t,name)
            if not ok then return R.Toast(err) end
            if not validText(text) then return R.Toast("Use 1–240 bytes. No commands, links or line breaks.") end
            R.CloseModal()
            local row = candidate(t,name,i)
            R.RecordContact(t,name,"Whisper")
            row.state="Unverified"
            R.Changed()
            local ready, reason = R.PrepareChat("WHISPER",name,text)
            if ready then prepared() else manual(text,reason,name) end
        end,"gold")
    end)
end

local function profile(t,i,name,g,v)
    local check = context(t,i)
    local key = R.Key(name)
    local row = t.contacts[key]
    if type(row) ~= "table" or row.date ~= t.date then row = {} end
    local selected = v or (g and g.visits[1])
    R.Modal("Contact details",602,342,function(p)
        R.Text(p,R.Raw(name),8,1,395,28,18,C.light)
        if g then
            R.Button(p,g.trusted and "Trusted" or "Mark trusted",428,0,166,29,function()
                g.trusted = not g.trusted
                R.Changed()
                profile(t,i,name,g,v)
            end,g.trusted and "tabOn" or "link","Private shortlist on this character.")
        end
        R.Text(p,title(t).."  ·  "..(i and needLabel(t,i) or L("Reserve")),8,32,586,25,14,C.gold)
        R.Text(p,L("Last contact").."  ·  "..tally(R.LastContact(name)),8,56,586,23,12,C.muted)
        if selected then
            R.Button(p,selected.date.."  ·  "..selected.team.."  ·  "..R.Label(selected).."    >",0,82,594,28,function()
                for j,visit in ipairs(g.visits) do
                    if visit==selected then profile(t,i,name,g,g.visits[(j % #g.visits)+1]) break end
                end
            end,"row","Cycle through confirmed visits.")
        else
            R.Text(p,"Candidate only. Check in a guest to record participation.",8,82,586,28,13,C.muted)
        end
        R.Rule(p,8,118,586,1,C.muted,.22)
        R.Text(p,L("This team").."  ·  "..L(row.state or "No reply recorded")..
            (row.invite and "  ·  "..L("Invite attempted").."  "..stamp(row.invite) or ""),8,127,586,24,14,C.light)
        for j,state in ipairs({"Waiting","Available","Declined","Unverified"}) do
            R.Button(p,state,8+(j-1)*148,155,142,29,function()
                if not check() then return end
                candidate(t,name,i).state=state
                R.Changed()
                profile(t,i,name,g,v)
            end,row.state == state and "tabOn" or "tab","Record the response for this date only.")
        end
        local conflict = R.Find(t,name) or R.Conflict(t,name)
        local warning = R.Absent(t,name) or conflict and "Already planned on this date. Check rosters before inviting."
            or (i and selected and not fits(t.seats[i],selected) and "Role mismatch. Choose a compatible seat or visit.")
            or "A planned seat and a live invitation are separate decisions."
        R.Text(p,warning,8,188,586,46,13,conflict and C.red or C.muted)
        R.Button(p,"Whisper",415,242,179,33,function()
            if check() then whisper(t,name,i,check) end
        end,"gold")
        R.Button(p,row.invite and "Review invite" or "Live invite",205,242,175,33,function()
            if check() then invite(t,name,i,check) end
        end)
        R.Button(p,"Assign seat",8,242,175,33,function()
            if not check() then return end
            if not i then return R.Toast("Choose an open seat first.") end
            if R.Absent(t,name) or conflict or (selected and not fits(t.seats[i],selected)) then return R.Toast(warning) end
            R.Confirm("Confirm assignment",name.."\n"..title(t).."\n"..needLabel(t,i),"Assign seat",function()
                if not check() then return end
                if R.Absent(t,name) then return R.Toast(R.Absent(t,name)) end
                local person = selected or t.seats[i] or {}
                local ok, err = R.Assign(t,i,{name=name,guest=true,role=person.role,class=person.class,spec=person.spec})
                if not ok then return R.Toast(err) end
                candidate(t,name,i).state="Assigned"
                R.Changed()
                R.Toast("Seat assigned. Verify attendance on arrival.")
            end)
        end)
        if g then
            R.Rule(p,8,290,586,1,C.muted,.2)
            R.Button(p,"Remove from guest book",8,299,281,30,function()
                R.Confirm("Remove guest?",name.."\n"..L("Delete private visits and trust. Rosters and contact attempts stay unchanged."),
                    "Remove",function() R.db.guests[key]=nil R.Changed() end)
            end,"quiet")
        end
    end)
end

local function newGuest(t)
    local name, class, spec, day = "", "", "", t.date
    if today() and day>today() then day=R.Date(day,-7) end
    local roles = {"Tank","Healer","DPS","Ranged DPS","Melee DPS"}
    local role = 1
    R.Modal("Record a past guest",546,240,function(p)
        R.Text(p,R.Title(t),12,0,522,26,17,C.light)
        R.Text(p,"Record someone who actually played on this team.",12,26,522,23,13,C.muted)
        R.Input(p,name,12,59,324,32,"Full character name",function(x) name=x end)
        R.Input(p,day,345,59,189,32,"YYYY-MM-DD",function(x) day=x end)
        R.Button(p,roles[role],12,102,163,32,function(b)
            role=role%#roles+1
            b.label:SetText(L(roles[role]))
        end,nil,"Cycle role")
        R.Input(p,class,184,102,154,32,"Class",function(x) class=x end)
        R.Input(p,spec,348,102,186,32,"Specialization",function(x) spec=x end)
        R.Text(p,"Private on this character. Mark trusted after saving.",12,144,522,26,13,C.muted)
        R.Button(p,"Confirm participation",269,190,265,33,function()
            if not validName(name) then return R.Toast("Check the full character name.") end
            local y,m,d=day:match("^(%d%d%d%d)%-(%d%d)%-(%d%d)$")
            if not y or tonumber(m)<1 or tonumber(m)>12 or tonumber(d)<1 or tonumber(d)>31
                or day>(today() or R.Date(R.ThisWeek(),6)) or R.Date(day,0)~=day then return R.Toast("Check the date.") end
            local visit = {id=t.id,date=day,raid=t.raid,letter=t.letter}
            local g = R.Remember(visit,{name=name,guest=true,here=true,role=roles[role],
                class=R.Clean(class,28),spec=R.Clean(spec,42)})
            R.CloseModal()
            R.Changed()
            profile(t,selectSeat(t),name,g)
        end,"gold")
    end)
end

local function addCandidate(t,i)
    local check = context(t,i)
    local name = ""
    R.Modal("New candidate",490,141,function(p)
        R.Text(p,title(t).."  ·  "..needLabel(t,i),8,0,474,29,14,C.light)
        R.Input(p,name,8,40,474,33,"Full character name",function(value) name=value end)
        R.Button(p,"Review candidate",243,96,239,32,function()
            if not check() then return end
            if not validName(name) then return R.Toast("Check the full character name.") end
            local existing=t.contacts[R.Key(name)]
            if not existing or not existing.seat then candidate(t,name,i) end
            R.Changed()
            profile(t,i,name,R.db.guests[R.Key(name)])
        end,"gold")
    end)
end

local guestPage, filter, trustedOnly = 1, "", false
function R.views.guests(p,t)
    local i = selectSeat(t)
    local list = guests(t,i,true,R.Key(filter))
    if trustedOnly then
        for j=#list,1,-1 do
            if not list[j].g.trusted then table.remove(list,j) end
        end
    end
    local perPage=9
    local pages = max(1,math.ceil(#list/perPage))
    guestPage = min(pages,guestPage)
    R.Text(p,L("Private guest book").."  ·  "..#list,10,1,245,32,17,C.light)
    local query = filter
    local function search() filter=R.Clean(query,96) guestPage=1 R.Render() end
    local input = R.Input(p,filter,269,2,235,30,"Full name or part",function(q) query=q end)
    input:SetScript("OnEnterPressed",search)
    R.Button(p,"Search",508,2,88,30,search,"link")
    R.Button(p,"Trusted only",611,2,142,30,function() trustedOnly=not trustedOnly guestPage=1 R.Render() end,
        trustedOnly and "tabOn" or "tab")
    R.Button(p,"Recruitment",765,2,132,30,function() R.Go("recruit",t.id) end,"link")
    R.Button(p,"Record visit",906,1,134,32,function() newGuest(t) end,"gold")
    R.Text(p,"Guest",12,47,217,21,12,C.muted)
    R.Text(p,"Played",247,47,240,21,12,C.muted)
    R.Text(p,"Role",492,47,170,21,12,C.muted)
    R.Text(p,"Last contact",676,47,220,21,12,C.muted)
    R.Rule(p,0,70,1040,1,C.muted,.26)
    if #list == 0 then
        R.Art(p,"Horn",494,143,52,52,C.gold,.83)
        R.Text(p,filter ~= "" and "No matching guest. Clear the search and try again."
            or "Check in a guest on the roster or record their last visit here.",36,198,968,42,14,C.muted,"CENTER")
    end
    for j=1,perPage do
        local e = list[(guestPage-1)*perPage+j]
        if e then
            local y = 75+(j-1)*33
            local function inspect() profile(t,i,e.name,e.g,e.visit) end
            R.Button(p,R.Raw(e.name),2,y,232,31,inspect,"row",e.name)
            R.Text(p,e.visit.date.."  ·  "..e.visit.team,247,y,236,31,13,C.light)
            R.Text(p,R.Label(e.visit),492,y,172,31,13,e.match and C.green or C.muted)
            local last = R.LastContact(e.name)
            R.Text(p,last and L(last.kind).."  ·  "..stamp(last.at) or "Never contacted",676,y,220,31,13,C.muted)
            R.Button(p,e.g.trusted and "Trusted" or "Details",916,y,120,31,inspect,e.g.trusted and "link" or "quiet")
            R.Rule(p,8,y+31,1024,1,C.muted,.095)
        end
    end
    R.Text(p,i and L("Recruiting for").."  ·  "..needLabel(t,i) or "All seats filled",12,382,682,32,13,i and C.gold or C.green)
    if pages>1 then
        R.Button(p,"Previous",724,382,106,32,function() guestPage=(guestPage-2)%pages+1 R.Render() end,"link")
        R.Text(p,guestPage.." / "..pages,835,382,76,32,13,C.muted,"CENTER")
        R.Button(p,"Next",916,382,116,32,function() guestPage=guestPage%pages+1 R.Render() end,"link")
    end
end

local function contacts(t,i)
    local rows, seen = {}, {}
    for key, row in pairs(t.contacts) do
        if type(row)=="table" and row.date == t.date and row.seat and validName(row.name) then
            local g = R.db.guests[key]
            rows[#rows+1] = {name=row.name, g=g, row=row}
            seen[key] = true
        end
    end
    table.sort(rows,function(a,b)
        if (a.row.seat==i) ~= (b.row.seat==i) then return a.row.seat==i end
        if a.row.at ~= b.row.at then return (a.row.at or 0)>(b.row.at or 0) end
        return a.name < b.name
    end)
    if i then
        for _, item in ipairs(guests(t,i,false)) do
            if not seen[R.Key(item.name)] then rows[#rows+1]=item end
        end
    end
    return rows
end

local candidatePage, lastTeam, lastSeat = 1
local function contactRows(p,t,i)
    if lastTeam ~= t or lastSeat ~= i then candidatePage=1 lastTeam=t lastSeat=i end
    local list = contacts(t,i)
    local perPage = 5
    local pages = max(1,math.ceil(#list / perPage))
    candidatePage=min(candidatePage,pages)
    R.Rule(p,280,180,760,1,C.muted,.22)
    R.Text(p,L("Follow-up & trusted matches").."  ·  "..#list,282,191,362,28,16,C.light)
    if i then R.Button(p,"Add candidate",655,191,148,28,function() addCandidate(t,i) end,"link") end
    R.Button(p,"Guest book",809,191,126,28,function() R.Go("guests",t.id) end,"link")
    if pages>1 then
        R.Button(p,candidatePage.."/"..pages.."  >",944,191,96,28,function()
            candidatePage=candidatePage%pages+1 R.Render()
        end,"quiet","Next candidates")
    end
    if #list == 0 then
        R.Text(p,"No candidates yet. Add a name or mark a past guest as trusted.",282,244,746,45,14,C.muted)
        return
    end
    R.Text(p,"Guest",291,226,192,20,12,C.muted)
    R.Text(p,"This team",499,226,185,20,12,C.muted)
    R.Text(p,"Last contact",700,226,216,20,12,C.muted)
    R.Rule(p,280,248,760,1,C.muted,.18)
    for j=1,perPage do
        local item=list[(candidatePage-1)*perPage+j]
        if item then
            local y=251+(j-1)*33
            local row = item.row
            local last=R.LastContact(item.name)
            local function inspect()
                local target = i
                if row then target = vacancy(t,row.seat) and row.seat or nil end
                profile(t,target,item.name,item.g,item.visit)
            end
            R.Button(p,R.Raw(item.name),281,y,208,31,inspect,"row",item.name)
            R.Text(p,row and "#"..row.seat.."  ·  "..L(row.state or "Candidate")
                or L("Trusted").."  ·  "..R.Label(item.visit),499,y,191,31,13,row and C.gold or C.green)
            R.Text(p,last and L(last.kind).."  ·  "..stamp(last.at) or "Never contacted",700,y,211,31,13,C.muted)
            R.Button(p,"Review",924,y,116,31,inspect,"link")
            R.Rule(p,281,y+31,759,1,C.muted,.09)
        end
    end
end

-- Each set of five segments follows the actual seat order. Gold marks
-- open slots and a second stroke singles out the seat under review.
local function seatStrip(p,t,seat)
    local pitch=240/t.cap
    for j=1,t.cap do
        local gap=j%5==0 and 3 or 1
        local x=10+(j-1)*pitch
        R.Rule(p,x,87,pitch-gap,4,vacancy(t,j) and C.gold or C.green,j==seat and 1 or .55)
        if j==seat then R.Rule(p,x,93,pitch-gap,2,C.gold) end
    end
end

function R.views.recruit(p,t)
    local i = selectSeat(t)
    local open, position = {}, 1
    for j=1,t.cap do
        if vacancy(t,j) then
            open[#open+1] = j
            if j==i then position=#open end
        end
    end
    local perPage=10
    local page = floor((position-1)/perPage)+1
    local pages = max(1,math.ceil(#open/perPage))
    local rail = R.Panel(p,0,0,258,420,"0D2336",.46)
    R.Art(rail,"Raid"..t.raid,0,0,258,81)
    R.Art(rail,"Shade",0,0,258,81)
    R.Text(rail,"Open seats",10,46,181,28,16,C.light)
    R.Text(rail,tostring(#open),193,46,53,28,19,i and C.gold or C.green,"RIGHT")
    seatStrip(rail,t,i)
    if not i then
        local planned,here=R.Count(t)
        for k,summary in ipairs({{"Planned",planned},{"Present",here},{"Bench",#t.bench}}) do
            local top=112+(k-1)*31
            R.Text(rail,summary[1],10,top,165,27,13,C.muted)
            R.Text(rail,tostring(summary[2]),180,top,66,27,14,C.light,"RIGHT")
        end
        R.Art(p,"Seal",305,96,69,69)
        R.Text(p,"All seats filled",397,98,618,31,19,C.green)
        R.Text(p,"The search is closed. Review attendance on the roster.",397,131,618,35,14,C.muted)
        R.Button(p,"Roster",397,180,163,33,function() R.Go("roster",t.id) end,"gold")
        return
    end
    for j=1,perPage do
        local n=open[(page-1)*perPage+j]
        if n then
            R.Button(rail,needLabel(t,n),5,102+(j-1)*27,248,26,function() R.seat=n R.Render() end,
                i==n and "current" or "row",needLabel(t,n))
        end
    end
    R.Rule(rail,9,376,240,1,C.muted,.20)
    R.Button(rail,"Edit roster",4,383,121,29,function() R.Go("roster",t.id) end,"link")
    if pages>1 then
        R.Button(rail,"<",129,383,31,29,function() R.seat=open[((page-2)%pages)*perPage+1] R.Render() end,"quiet","Previous page")
        R.Text(rail,page.." / "..pages,161,383,56,29,12,C.light,"CENTER")
        R.Button(rail,">",219,383,31,29,function() R.seat=open[(page%pages)*perPage+1] R.Render() end,"quiet","Next page")
    end
    contactRows(p,t,i)
    local d,week,slot = draft(t,i), R.db.week,t.seats[i]
    if t.draft[i]==d then R.GetWeek(week).resume=t.id end
    R.Text(p,"Announcement",282,0,531,19,12,C.muted)
    R.Text(p,needLabel(t,i),282,19,550,28,18,C.gold)
    R.Button(p,pin and pin.draft==d and "Close mini window" or "Detach",844,11,196,30,R.ToggleDock,"link",
        "Keep this search in a movable window while the planner is closed.")
    local function edit(value)
        if t.seats[i]~=slot or d.key~=draftKey(t,i) then return end
        d.text=value
        t.draft[i]=d
        R.GetWeek(week).resume=t.id
        if pin and pin.draft==d then R.RefreshDock() end
    end
    local input=R.Input(p,d.text,282,54,758,65,"Your public announcement",edit,true)
    input:SetMaxLetters(240)
    R.Text(p,d.at and L("Last prepared").."  "..stamp(d.at).."  ·  "..d.where or "Edits are saved for this seat",
        282,127,495,22,12,C.muted)
    R.Text(p,"Choose a channel at review. Press Enter in chat to post.",282,149,495,22,13,C.light)
    R.Button(p,"Review announcement",792,131,248,34,function()
        if t.seats[i]~=slot or d.key~=draftKey(t,i) then return R.Toast("Search closed or outdated.") end
        t.draft[i]=d
        R.GetWeek(week).resume=t.id
        preview(t,i,week,d)
    end,"gold")
end
