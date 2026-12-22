-- A pool is a standing list of people. Each run owns its own list and replies.
local _, R = ...
local days = {"Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"}
local roles = {"DPS", "Tank", "Healer", "Ranged DPS", "Melee DPS"}
local validStatus = {Prepared=true, Asked=true, Available=true, Declined=true}
local page, pendingOnly, lastTeam = 1, false, nil
local maxPool = 80

local function validTime(value)
    return type(value) == "string" and #value == 5 and value:match("^%d%d:[0-5]%d$")
        and tonumber(value:sub(1,2)) < 24
end

local function validName(name)
    return type(name) == "string" and #name <= 96 and not name:find("[|%z\1-\31\127,;/\\:]")
        and name:find("[%a\128-\255]") and R.Clean(name,96) == name
end

local function person(source)
    if type(source) ~= "table" or type(source.name) ~= "string" then return end
    local name = R.Clean(source.name, 96)
    if not validName(name) or name ~= source.name then return end
    local role
    for _, value in ipairs(roles) do if source.role == value then role = value end end
    local seat = source.preferredSeat
    if type(seat) ~= "number" or seat < 1 or seat > 40 or seat%1 ~= 0 then seat = nil end
    local class, spec = R.Clean(source.class,48), R.Clean(source.spec,48)
    return {name=name, role=role, class=class~="" and class or nil, spec=spec~="" and spec or nil,
        reserve=source.reserve == true, guest=source.guest == true, preferredSeat=seat}
end

local function find(members, key)
    for i, member in ipairs(members) do
        if type(member) == "table" and R.Key(member.name) == key then return i end
    end
end

local function copyList(list)
    local copy, seen = {}, {}
    if type(list) == "table" then
        for _, item in ipairs(list) do
            local member = person(item)
            if member then
                local key = R.Key(member.name)
                if not seen[key] then copy[#copy+1], seen[key] = member, true end
            end
            if #copy >= maxPool then break end
        end
    end
    return copy
end

local function pool(t)
    local data = R.db.pools[t.id]
    if type(data) ~= "table" then data = {} end
    local day = data.day
    if type(day) ~= "number" or not days[day+1] then day = t.raid + 1 end
    return {day=day, time=validTime(data.time) and data.time or "19:00", members=copyList(data.members)}
end

local function run(t)
    local data = t.rsvp
    if type(data) ~= "table" then return end
    if type(data.replies) ~= "table" then data.replies = {} end
    if type(data.members) ~= "table" then data.members = {} end
    return data
end

local function response(data, key)
    local record = data.replies[key]
    if type(record) == "table" and validStatus[record.status] then return record.status end
end

local function locked(t)
    local data = run(t)
    local _, present = R.Count(t)
    if present > 0 or next(t.contacts) or next(t.draft) or (data and next(data.replies)) then return true end
    for _, member in ipairs(t.bench) do if member.here then return true end end
    for _, entries in pairs(R.db.history) do
        if type(entries)=="table" then
            for _, item in ipairs(entries) do
                if type(item)=="table" and item.id==t.id and item.date==t.date then return true end
            end
        end
    end
    return false
end

local function prepare(t, key)
    if R.Guild and not R.Guild.Manage(t.id) then return false end
    if run(t) then return false end
    local preset = pool(t)
    -- Don't silently reschedule a night the leader has already started planning.
    if not locked(t) and not next(t.seats) and #t.bench == 0 then
        t.date, t.time = R.Date(key, preset.day), preset.time
    end
    t.rsvp = {members=preset.members, replies={}}
    return true
end

function R.PrepareWeek(key)
    local count = 0
    for _, t in ipairs(R.GetWeek(key).teams) do
        if prepare(t, key) then count = count + 1 end
    end
    return count
end

local function mergeLineup(list, t)
    local added, skipped = 0, 0
    local function include(slot, reserve, index)
        local member = person(slot)
        if not member or find(list, R.Key(member.name)) then return end
        if #list == maxPool then skipped = skipped + 1; return end
        member.reserve, member.preferredSeat = reserve, index
        list[#list+1], added = member, added + 1
    end
    for i=1,t.cap do include(t.seats[i], false, i) end
    for _, member in ipairs(t.bench) do include(member, true) end
    return added, skipped
end

local function capturePools(key)
    local updates, total, skipped = {}, 0, 0
    for _, team in ipairs(R.GetWeek(key).teams) do
        local data = pool(team)
        local added, overflow = 0,0
        if not R.Guild or R.Guild.Manage(team.id) then added, overflow=mergeLineup(data.members,team) end
        if added > 0 then updates[team.id] = data end
        total, skipped = total + added, skipped + overflow
    end
    if skipped > 0 then R.Toast("A pool would exceed 80 players. Edit pools separately."); return end
    if total == 0 then R.Toast("No new players in this week's lineups."); return end
    R.Confirm("Save all lineups", R.L("New pool entries").."  "..total.."\n"..R.L("Add starters and reserves to their own standing pools. Prepared dates stay unchanged."),
        "Add to pools", function()
            if key ~= R.db.week then return end
            for id, data in pairs(updates) do
                if not R.Guild or R.Guild.Manage(id) then R.db.pools[id]=data end
            end
            R.Changed()
            R.Toast("Player pools saved.")
        end)
end

local function pager(p, x, y, n, total, pick)
    if total <= 1 then return end
    if n > 1 then R.Button(p, "<", x, y, 36, 32, function() pick(n-1) end, nil, "Previous page") end
    R.Text(p, n.." / "..total, x+38, y, 66, 32, 15, R.C.light, "CENTER")
    if n < total then R.Button(p, ">", x+106, y, 36, 32, function() pick(n+1) end, nil, "Next page") end
end

local function editPool(t, once)
    local key, snapshot = R.db.week, run(t)
    local poolData = pool(t)
    if once then
        if not snapshot then return end
        poolData.members, poolData.time = copyList(snapshot.members), t.time
        for d=0,6 do if R.Date(key,d) == t.date then poolData.day = d end end
    end
    local list, n, name, role, reserve = poolData.members, 1, "", 1, false
    local lock = once and locked(t)
    local function save()
        if t ~= R.Team() or key ~= R.db.week or run(t) ~= snapshot then return end
        if R.Clean(name,96) ~= "" then R.Toast("Add the typed name or clear the field first."); return end
        if not validTime(poolData.time) then R.Toast("Use 24-hour server time, for example 19:30."); return end
        if once then
            local newDate = R.Date(key, poolData.day)
            if locked(t) and (t.date ~= newDate or t.time ~= poolData.time) then
                R.Toast("This date is locked after outreach or check-in."); return
            end
            if t.date ~= newDate then
                for _, other in ipairs(R.GetWeek(key).teams) do
                    if other ~= t and other.date == newDate then
                        for _, roster in ipairs({t.seats, t.bench}) do
                            for _, member in pairs(roster) do
                                if member.name and R.Find(other,member.name) then
                                    R.Toast(member.name.."  /  "..R.Title(other).."  /  "..newDate); return
                                end
                            end
                        end
                    end
                end
            end
            t.date, t.time, snapshot.members = newDate, poolData.time, list
        else
            R.db.pools[t.id] = poolData
        end
        R.CloseModal()
        R.Changed()
        R.Toast(once and "This date updated. Standing pool unchanged." or "Pool saved for future preparations.")
    end
    local draw
    local function add()
        local clean = R.Clean(name,96)
        if not validName(clean) or clean ~= name:match("^ *(.-) *$") then R.Toast("Enter a full character name."); return end
        if find(list, R.Key(clean)) then R.Toast("Already in this pool."); return end
        if #list >= maxPool then R.Toast("Pool limit reached (80 players)."); return end
        list[#list+1] = {name=clean,role=roles[role],reserve=reserve}
        name, n = "", math.ceil(#list/5)
        draw()
    end
    draw = function()
        local title = R.L(once and "Adjust this date" or "Standing player pool").."   /   "..R.Title(t)
        R.Modal(title, 716, 392, function(p)
            R.Text(p, lock and "Time locked by replies, recruitment or attendance." or
                (once and "This week only. Re-adding a name restores its replies." or "Changes apply only to dates you have not prepared yet."),
                8, 0, 700, 26, 15, R.C.muted)
            if lock then
                R.Text(p, t.date.."   /   "..t.time.."  "..R.L("server time"), 8, 31, 700, 34, 17, R.C.gold)
            else
                for i=1,7 do
                    local d = i-1
                    R.Button(p, days[i], 8+d*68, 31, 64, 34, function() poolData.day=d; draw() end,
                        d == poolData.day and "tabOn" or "tab", once and R.Date(key,d) or days[i])
                end
                R.Text(p, "Server time", 484, 31, 125, 34, 15, R.C.light, "RIGHT")
                R.Input(p,poolData.time,620,31,88,34,"HH:MM",function(value) poolData.time=value end)
            end
            R.Input(p,name,8,79,292,34,"Full character name",function(value) name=value end)
            R.Button(p,roles[role],306,79,144,34,function() role=role%#roles+1; draw() end,nil,"Cycle role")
            R.Button(p,reserve and "Reserve" or "Regular",456,79,132,34,function() reserve=not reserve; draw() end,nil,"Switch between regular and reserve")
            R.Button(p,"Add",594,79,114,34,add,"link")
            local pages = math.max(1,math.ceil(#list/5))
            n=math.min(n,pages)
            for i=(n-1)*5+1, math.min(n*5,#list) do
                local row, index, y = list[i], i, 124+((i-1)%5)*36
                if i%2==1 then R.Rule(p,8,y,700,32,R.C.blue,.05) end
                R.Text(p,R.Raw(row.name),12,y,286,32,14,R.C.light)
                R.Button(p,row.role or "Role",306,y,144,32,function()
                    local nextRole = 1
                    for j, value in ipairs(roles) do if row.role==value then nextRole = j%#roles+1 end end
                    row.role = roles[nextRole]; draw()
                end,"link","Cycle role")
                R.Button(p,row.reserve and "Reserve" or "Regular",456,y,132,32,function()
                    row.reserve=not row.reserve; draw()
                end,"link","Switch between regular and reserve")
                R.Button(p,"Remove",594,y,114,32,function() table.remove(list,index); draw() end,"quiet",row.name)
            end
            if #list==0 then R.Text(p,"Add names above or bring in this team's roster.",8,176,700,46,17,R.C.muted,"CENTER") end
            R.Text(p, #list.." / "..maxPool.."  "..R.L("players"),8,308,340,32,15,R.C.muted)
            pager(p,566,308,n,pages,function(value) n=value; draw() end)
            R.Button(p,"Add from lineup",8,350,190,36,function()
                local added, overflow = mergeLineup(list,t)
                if added>0 then n=math.ceil(#list/5) end
                draw()
                R.Toast(overflow>0 and "Pool limit reached (80 players)." or R.L("Added").."  "..added)
            end,"link","Include this week's starters and reserves once.")
            if once then
                R.Button(p,"Add from pool",204,350,190,36,function()
                    local before = #list
                    for _, member in ipairs(pool(t).members) do
                        if not find(list,R.Key(member.name)) then
                            if #list == maxPool then
                                draw(); R.Toast("Pool limit reached (80 players)."); return
                            end
                            list[#list+1] = member
                        end
                    end
                    if #list>before then n=math.ceil(#list/5) end
                    draw(); R.Toast(R.L("Added").."  "..(#list-before))
                end,"link","Bring in missing names from the standing pool without changing this date.")
            end
            R.Button(p,"Cancel",400,350,122,36,R.CloseModal,"quiet")
            R.Button(p,once and "Save this date" or "Save pool",528,350,180,36,save,"gold")
        end)
    end
    draw()
end

-- Availability never checks a player in. Only an explicit placement changes the
-- plan. Favor requested seats, preserve incompatible vacancies and other teams.
local function place(t, member, preview)
    local slot, dest = person(member), preview or t
    if not slot or R.Find(dest,slot.name) or R.Conflict(t,slot.name) then return false, "Check this player's other assignments." end
    local absent=R.Absent(t,slot.name)
    if absent then return false,absent end
    slot.reserve = nil
    slot.preferredSeat = nil
    if member.reserve then
        if #dest.bench >= 80 then return false, "Bench is full." end
        dest.bench[#dest.bench+1] = slot
        return true
    end
    local function assign(i)
        if preview then preview.seats[i] = slot; return true end
        return R.Assign(t,i,slot)
    end
    local empty
    for i=1,t.cap do
        local need = dest.seats[i]
        if not need then
            if i==member.preferredSeat or not empty then empty=i end
        elseif not need.name then
            local compatible = true
            for _, field in ipairs({"role","class","spec"}) do
                local value = need[field]
                if value and value ~= "" and R.Key(value) ~= R.Key(slot[field] or "") and
                    not (field=="role" and value=="DPS" and (slot.role=="Ranged DPS" or slot.role=="Melee DPS")) then
                    compatible = false
                end
            end
            if compatible then return assign(i) end
        end
    end
    if empty then return assign(empty) end
    return false,"No matching seat. Review the roster."
end

local function placeAll(t, data)
    local function preview()
        local trial, players, benchCount, held = {seats={}, bench={}, cap=t.cap}, {}, 0, 0
        for i=1,t.cap do trial.seats[i]=t.seats[i] end
        for i,v in ipairs(t.bench) do trial.bench[i]=v end
        for _, member in ipairs(copyList(data.members)) do
            if response(data,R.Key(member.name))=="Available" and not R.Find(t,member.name) then
                if place(t,member,trial) then
                    players[#players+1]=member
                    if member.reserve then benchCount=benchCount+1 end
                else held=held+1 end
            end
        end
        return players, benchCount, held
    end
    local players, bench, held=preview()
    if #players==0 then
        R.Toast(held>0 and "Check absences, other teams and open roles." or "Available players are already assigned.")
        return
    end
    local message=R.Title(t).."   /   "..t.date.."\n"..(#players-bench).." "..R.L("regulars").."   /   "
        ..bench.." "..R.L("reserves").."   /   "..held.." "..R.L("skipped").."\n"
        ..R.L("Only available players with room. No invitations, check-ins or replacements.")
    R.Confirm("Place available players?",message,"Add to plan",function()
        if t~=R.Team() or run(t)~=data then return end
        local current,count=preview()
        if #current~=#players or count~=bench then R.Toast("Plan changed. Review again."); return end
        for i,member in ipairs(current) do
            if member.name~=players[i].name or member.reserve~=players[i].reserve then
                R.Toast("Plan changed. Review again."); return
            end
        end
        local placed=0
        for _,member in ipairs(current) do if place(t,member) then placed=placed+1 end end
        R.Changed()
        R.Toast(R.L("Added").."  "..placed.." / "..#players)
    end)
end

local function past(t)
    if R.db.week < R.ThisWeek() then return true end
    if C_DateAndTime and C_DateAndTime.GetCurrentCalendarTime then
        local ok, result = pcall(function()
            local now = C_DateAndTime.GetCurrentCalendarTime()
            if not R.Safe(now) or not R.Safe(now.year) or not R.Safe(now.month) or not R.Safe(now.monthDay) then return end
            local today = string.format("%04d-%02d-%02d", now.year, now.month, now.monthDay)
            if t.date ~= today then return t.date < today end
            if R.Safe(now.hour) and R.Safe(now.minute) then
                return t.time <= string.format("%02d:%02d",now.hour,now.minute)
            end
        end)
        if ok then return result end
    end
    return false
end

local function overlap(t, member)
    local key = R.Key(member.name)
    local clash = R.Conflict(t,member.name)
    if clash then return clash end
    for _, other in ipairs(R.GetWeek(R.db.week).teams) do
        if other.id ~= t.id and other.date == t.date then
            local entry = run(other)
            if entry and (response(entry,key) or find(entry.members,key)) then return other end
        end
    end
end

-- A leader may have already asked people outside the game. Select only fresh,
-- unambiguous entries and log the leader's observation without contacting anyone.
local function markAsked(t, data)
    local key, start = R.db.week, t.date.."  "..t.time
    local candidates, checked, n = {}, {}, 1
    local function eligible(member)
        local id = R.Key(member.name)
        local recent = R.LastContact and R.LastContact(member.name)
        return not response(data,id) and not t.contacts[id] and not (recent and recent.date==t.date)
            and not overlap(t,member)
    end
    for _, member in ipairs(copyList(data.members)) do
        if eligible(member) then candidates[#candidates+1]=member end
    end
    if #candidates==0 then R.Toast("Review previous contacts and shared players individually."); return end
    local function commit()
        if t~=R.Team() or key~=R.db.week or run(t)~=data or start~=t.date.."  "..t.time then return end
        for i, member in ipairs(candidates) do
            if checked[i] and (not find(data.members,R.Key(member.name)) or not eligible(member)) then
                R.Toast("Plan changed. Review again."); return
            end
        end
        for i, member in ipairs(candidates) do
            if checked[i] then
                data.replies[R.Key(member.name)]={status="Asked",at=R.Now()}
                if R.RecordContact then R.RecordContact(t,member.name,"Asked") end
            end
        end
        R.Changed()
        R.Toast("Requests recorded. Nothing sent.")
    end
    local draw
    draw=function()
        local count=0
        for i=1,#candidates do if checked[i] then count=count+1 end end
        R.Modal(R.L("Already asked").."   /   "..R.Title(t),696,376,function(p)
            R.Text(p,start.."   /   "..R.L("Check only people you already contacted."),8,2,680,28,16,R.C.light)
            R.Text(p,"Shared players, contacts and replies need individual review.",8,32,680,24,15,R.C.muted)
            R.Button(p,count==#candidates and "Clear all" or "Select all pages",8,64,178,32,function()
                for i=1,#candidates do checked[i]=count~=#candidates end
                draw()
            end)
            R.Text(p,count.." / "..#candidates.."  "..R.L("selected"),201,64,294,32,15,R.C.gold)
            pager(p,546,64,n,math.ceil(#candidates/6),function(value) n=value; draw() end)
            for i=(n-1)*6+1, math.min(n*6,#candidates) do
                local member, y=candidates[i],106+((i-1)%6)*36
                local btn=R.Button(p,"",8,y,680,33,function()
                    checked[i]=not checked[i]
                    draw()
                end,checked[i] and "current" or "row",member.name)
                R.Text(btn,R.Raw(member.name),12,0,340,33,14,R.C.light)
                R.Text(btn,member.reserve and "Reserve" or "Regular",360,0,145,33,13,R.C.muted)
                R.Text(btn,checked[i] and "Selected" or "Skip",511,0,154,33,13,checked[i] and R.C.green or R.C.muted,"RIGHT")
            end
            R.Button(p,"Cancel",8,331,156,36,R.CloseModal,"quiet")
            if count>0 then
                R.Button(p,"Review selection",448,331,240,36,function()
                    R.Confirm("Record existing requests?",R.Title(t).."   /   "..start.."\n"..count.."  "..R.L("selected")
                        .."\n"..R.L("Mark as Asked without sending anything. Undo each status individually."),"Mark asked",commit)
                end,"gold")
            end
        end)
    end
    draw()
end

local function reminder(t, data, member)
    local name, key = member.name, R.Key(member.name)
    local start, week = t.date.."  "..t.time, R.db.week
    local status = response(data,key)
    local clash = overlap(t,member)
    local last = R.LastContact and R.LastContact(name)
    local message = R.L("Hi! Are you available for").." "..R.Title(t).." "..R.L("on").." "..t.date.." "..R.L("at").." "
        ..t.time.." "..R.L("server time")..(member.reserve and " "..R.L("as a reserve") or "").."?"
    local function fresh()
        return t == R.Team() and R.db.week == week and run(t) == data and start == t.date.."  "..t.time
            and find(data.members,key) and response(data,key) == status
    end
    local function record(value)
        if not fresh() then return end
        data.replies[key] = value and {status=value,at=R.Now()} or nil
        if (value=="Prepared" or value=="Asked") and R.RecordContact then
            R.RecordContact(t,name,value=="Prepared" and "Reminder" or "Asked")
        end
        R.CloseModal()
        R.Changed()
        if value=="Prepared" then R.Toast("Review chat and press Enter yourself. Record Asked after sending.")
        elseif value then R.Toast(name.."   /   "..R.L(value))
        else R.Toast("Returned to the review list. No message sent.") end
    end
    local function draft()
        if not fresh() or status or past(t) then return end
        if not R.PrepareChat then R.Toast("Select and copy the question instead."); return end
        local success, reason = R.PrepareChat("WHISPER",name,message)
        if success then record("Prepared") else R.Toast(reason or "Select and copy the question instead.") end
    end
    local function review()
        local other = overlap(t,member)
        local recent = R.LastContact and R.LastContact(name)
        if other or t.contacts[key] or (recent and recent.date==t.date) then
            local label = other and R.Title(other) or t.contacts[key] and R.Title(t) or recent.team
            R.Confirm("Check for another request", name.."   /   "..label.."   /   "..t.date.."\n"
                ..R.L("Prepare a whisper for this team?").."  "..R.Title(t), "Use this team", draft)
        else draft() end
    end
    R.Modal(name.."   /   "..R.L(status or "Review"),662,324,function(p)
        R.Text(p,R.Title(t).."   /   "..start.."  "..R.L("server time"),8,0,646,32,18,R.C.gold)
        local detail = R.L(member.reserve and "Reserve" or "Regular").."   /   "..R.L(member.role or "Role unknown")
        if clash then detail = detail.."   /   "..R.L("Also on").."  "..R.Title(clash) end
        R.Text(p,detail,8,33,646,26,15,clash and R.C.gold or R.C.light)
        local history = "No recorded contact"
        if last then
            local ok, stamp = pcall(date,"%b %d, %H:%M",last.at)
            history = R.L("Last contact").."   /   "..R.L(last.kind).."   /   "..last.team.."   /   "
                ..(ok and R.Safe(stamp) and stamp or R.L("Unknown"))
        end
        R.Text(p,history,8,61,646,26,15,R.C.muted)
        if not status and not past(t) then
            local box = R.Input(p,message,8,98,646,62,"",nil,true)
            R.Button(p,"Select text",8,169,148,36,function()
                box:SetText(message); box:SetFocus(); box:HighlightText()
            end,nil,"Copy the question and choose the recipient yourself.")
            R.Button(p,"Prepare whisper",439,169,215,36,function()
                local text = box:GetText()
                if not R.Safe(text) or text ~= message then
                    R.Toast("Use Select text to restore the original question."); return
                end
                review()
            end,"gold","Opens one draft. Verify the recipient and press Enter in chat yourself.")
        else
            local note = status=="Prepared" and "Draft prepared. Delivery is unknown. Check chat before marking Asked."
                or status=="Asked" and "Waiting for a reply. No automatic follow-up."
                or not status and "This run has started. Reminders are closed."
                or "Availability and attendance are independent. Update check-in on the roster."
            R.Text(p,note,8,103,646,48,16,R.C.light)
            if status then
                R.Button(p,"Undo status",8,169,168,36,function()
                    R.Confirm("Return to review?",name.."   /   "..start.."\n"..R.L("This clears the reply for this date only. Contact history stays visible."),
                        "Clear status",function() record(nil) end)
                end,nil,"Restore this name to the reminder list.")
            end
            if status=="Available" then
                if R.Find(t,name) then
                    R.Text(p,"On this team",336,169,318,36,16,R.C.green,"RIGHT")
                else
                    R.Button(p,member.reserve and "Add to bench" or "Assign seat",439,169,215,36,function()
                        if not fresh() then return end
                        local ok, why = place(t,member)
                        if not ok then R.Toast(why); return end
                        R.CloseModal(); R.Changed(); R.Toast("Added to the plan. No invitation sent.")
                    end,"gold","Add this player to the plan only.")
                end
            end
        end
        R.Text(p,"Record manually. These buttons never send messages.",8,227,646,32,15,R.C.muted)
        for i, value in ipairs({"Asked","Available","Declined"}) do
            R.Button(p,value,8+(i-1)*218,270,210,40,function()
                if value ~= status then record(value) end
            end,value==status and "tabOn" or "tab")
        end
    end)
end

local function calendar()
    if R.Guild and R.Guild.dev then R.Toast("Local preview") return end
    if InCombatLockdown and InCombatLockdown() then R.Toast("Open the calendar outside combat."); return end
    if not ToggleCalendar or not pcall(ToggleCalendar) then R.Toast("Calendar unavailable. Use the in-game calendar manually.") end
end

local function totals(list, data)
    local reserve, ready, waiting, unanswered = 0,0,0,0
    for _, member in ipairs(list) do
        if member.reserve then reserve=reserve+1 end
        if data then
            local state = response(data,R.Key(member.name))
            if state=="Available" then ready=ready+1
            elseif state=="Asked" or state=="Prepared" then waiting=waiting+1
            elseif not state then unanswered=unanswered+1 end
        end
    end
    return reserve,ready,waiting,unanswered
end

function R.views.schedule(p,t)
    if lastTeam ~= t then page, pendingOnly, lastTeam = 1, false, t end
    local key, data, preset = R.db.week, run(t), pool(t)
    local missing, teamCount = 0, 0
    for _, team in ipairs(R.GetWeek(key).teams) do
        if not R.Guild or R.Guild.Manage(team.id) then
            teamCount=teamCount+1
            if not run(team) then missing=missing+1 end
        end
    end
    R.Text(p,"Upcoming",8,0,124,32,16,R.C.light)
    for i=1,4 do
        local week = R.Week(i)
        local range = week:sub(6).."  -  "..R.Date(week,6):sub(6)
        R.Button(p,range,136+(i-1)*134,0,130,32,function()
            if key~=week then R.SetWeek(week) end
        end,week==key and "tabOn" or "tab",week.."   -   "..R.Date(week,6))
    end
    R.Rule(p,889,7,1,18,R.C.blue,.22)
    R.Button(p,"Calendar",910,0,121,32,calendar,"link","Toggle the game calendar to check existing invitations. No sync or invitations.")

    -- Recurring choices are kept together, apart from the selected date.
    R.Rule(p,5,48,282,360,"15334A",.38)
    R.Text(p,"Standing pool",21,62,250,26,16,R.C.light)
    R.Text(p, R.L(days[preset.day+1]).."   ·   "..preset.time.."  "..R.L("server time"),21,91,250,23,13,R.C.muted)
    local reserve = totals(preset.members)
    local total = #preset.members
    local regulars = total - reserve
    R.Text(p,regulars.." "..R.L("regulars"),21,127,119,23,14,R.C.light)
    R.Text(p,reserve.." "..R.L("reserves"),144,127,127,23,14,R.C.muted,"RIGHT")
    if total == 0 then
        R.Rule(p,21,155,250,3,R.C.blue,.2)
    else
        local split = math.floor(250 * regulars / total)
        if regulars > 0 then R.Rule(p,21,155,split,3,R.C.green,.78) end
        if reserve > 0 then R.Rule(p,21+split,155,250-split,3,R.C.gold,.78) end
    end
    R.Button(p,"Edit player pool",21,176,250,31,function() editPool(t,false) end,not data and total == 0 and "gold" or "link","Set recurring start time, players and reserves.")
    R.Text(p,"Applies to unprepared dates only.",21,213,250,39,13,R.C.muted)
    R.Rule(p,21,262,250,1,R.C.blue,.18)
    R.Text(p,"All teams",21,272,250,24,15,R.C.light)
    R.Button(p,"Save all lineups",21,297,250,31,function() capturePools(key) end,"link","Merge new names from every roster into its own standing pool.")
    R.Text(p,"Keeps existing names.",21,327,250,26,13,R.C.muted)

    if missing > 0 then
        R.Button(p,R.L("Prepare teams").."  ("..missing..")",21,361,250,32,function()
            R.Confirm("Prepare this week?",key.."   -   "..R.Date(key,6).."\n"..R.L("Copy standing pools for unprepared teams. Existing plans stay intact. No messages or attendance carry over."),
                "Prepare teams",function()
                    if key~=R.db.week then return end
                    local n = R.PrepareWeek(key)
                    R.Changed(); R.Toast(R.L("Teams prepared").."  "..n)
                end)
        end,"link","Prepare all missing teams for this week without sending anything.")
    else
        R.Text(p,teamCount.." / "..teamCount.."  "..R.L("prepared"),21,361,250,32,13,R.C.green,"CENTER")
    end
    if not data then
        R.Text(p,R.Title(t).."    ·    "..key.."  -  "..R.Date(key,6):sub(6),334,119,670,32,17,R.C.light,"CENTER")
        R.Text(p,total==0 and "Your pool is empty. Add regulars or bring in this week's lineup first."
            or "Copy regulars and reserves into a separate list for this week.",334,161,670,34,14,R.C.muted,"CENTER")
        R.Button(p,"Prepare this team",563,217,212,35,function()
            if R.Team()~=t or key~=R.db.week or not prepare(t,key) then return end
            R.Changed(); R.Toast("Team prepared. Nothing sent.")
        end,total>0 and "gold" or "link","Start with fresh replies. Attendance and messages never carry over.")
        R.Text(p,"Already planned lineups keep their own start times.",334,266,670,29,13,R.C.muted,"CENTER")
        return
    end
    local list = copyList(data.members)
    local _, available, waiting, remaining = totals(list,data)
    R.Text(p,t.date.."   ·   "..t.time.."  "..R.L("server time"),312,47,466,30,16,R.C.light)
    R.Button(p,"Adjust this date",829,47,202,30,function() editPool(t,true) end,#list==0 and "gold" or "link","Change only this date. Your standing pool stays intact.")
    R.Text(p, available.." "..R.L("available").."    ·    "..waiting.." "..R.L("pending").."    ·    "..remaining.." "..R.L("to review"),
        312,79,707,24,13,R.C.muted)
    local visible = {}
    for _, member in ipairs(list) do
        if not pendingOnly or not response(data,R.Key(member.name)) then visible[#visible+1]=member end
    end
    local pages = math.max(1,math.ceil(#visible/6))
    page = math.min(page,pages)
    if #visible > 0 then
        R.Text(p,"Player",322,111,270,23,12,R.C.muted)
        R.Text(p,"Roster",583,111,120,23,12,R.C.muted)
        R.Text(p,"Role",707,111,137,23,12,R.C.muted)
        R.Text(p,"Reply",859,111,154,23,12,R.C.muted,"RIGHT")
        R.Rule(p,310,135,721,1,R.C.blue,.21)
    end
    for i=(page-1)*6+1,math.min(page*6,#visible) do
        local member, y = visible[i], 140+((i-1)%6)*36
        local state = response(data,R.Key(member.name))
        if i%2==1 then R.Rule(p,310,y,721,34,R.C.blue,.05) end
        local button = R.Button(p,"",310,y,721,34,function() reminder(t,data,member) end,"row",
            member.name.."   /   "..R.L("Review a reminder or record a reply."))
        R.Text(button,R.Raw(member.name),12,0,257,34,14,R.C.light)
        R.Text(button,member.reserve and "Reserve" or "Regular",273,0,120,34,13,R.C.muted)
        R.Text(button,member.role or "Role unknown",397,0,137,34,13,R.C.muted)
        local color = state=="Available" and R.C.green or state=="Declined" and R.C.red or state and R.C.light or R.C.blue
        R.Text(button,state or "Review",540,0,163,34,13,color,"RIGHT")
    end
    if #visible==0 then
        R.Text(p,#list==0 and "No players yet. Use Adjust this date to add names." or "All requests reviewed.",
            324,201,692,38,15,R.C.muted,"CENTER")
    end
    if #list>0 then
        R.Button(p,pendingOnly and "Show everyone" or "To review",310,374,158,32,function()
            page, pendingOnly = 1, not pendingOnly
            R.Render()
        end,pendingOnly and "tabOn" or "link","Filter out prepared drafts and recorded replies.")
    end
    if remaining>0 then
        R.Button(p,"Mark asked",474,374,158,32,function() markAsked(t,data) end,available>0 and "link" or "gold",
            "Record people you already contacted elsewhere. No messages sent.")
    end
    if available>0 then
        R.Button(p,"Place available",640,374,222,32,function() placeAll(t,data) end,"gold",
            "Review all available players for this date, including those hidden by filters.")
    end
    pager(p,886,374,page,pages,function(n) page=n; R.Render() end)
end
