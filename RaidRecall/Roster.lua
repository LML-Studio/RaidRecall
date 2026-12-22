-- A seat is part of a plan. Attendance and rotation decisions are explicit
-- observations, scoped to one night. Nothing here mutates the live group.
local _, R = ...
local A = {}
R.roster = A
local roles = { "Tank", "Healer", "DPS", "Ranged DPS", "Melee DPS" }
local short = { Tank = "T", Healer = "H", DPS = "D", ["Ranged DPS"] = "R", ["Melee DPS"] = "M" }
local colors = { Tank = "8BC7FF", Healer = "70E6C4", DPS = "F3C995", ["Ranged DPS"] = "F3C995", ["Melee DPS"] = "F3C995" }
local aliases = { tank = "Tank", heal = "Healer", healer = "Healer", dps = "DPS",
    ranged = "Ranged DPS", melee = "Melee DPS", ["ranged dps"] = "Ranged DPS", ["melee dps"] = "Melee DPS" }
local played = { Present = true, Late = true, Partial = true, ["Left early"] = true }
local maxBench, maxRows = 80, 120

local function filled(s) return s and s.name and s.name ~= "" end
local function named(s) return filled(s) and s.name or R.L("Open seat") end
local function colored(role)
    return "|cff" .. (colors[role] or R.C.muted) .. (short[role] or "?") .. "|r"
end
local function matches(s, v)
    if not v then return true end
    for _, k in ipairs({ "role", "class", "spec" }) do
        if v[k] and v[k] ~= "" and R.Key(s[k] or "") ~= R.Key(v[k]) then
            if not (k == "role" and v.role == "DPS" and (s.role == "Ranged DPS" or s.role == "Melee DPS")) then
                return false
            end
        end
    end
    return true
end
local function validateName(text)
    if type(text) ~= "string" or #text > 96 or text:find("[|%z\1-\31\127,;/:\\]") then return end
    local name = R.Clean(text, 96)
    if name ~= "" and name == text:match("^ *(.-) *$") and name:find("[%a\128-\255]") then return name end
end
local function claim(t, name, kind, index)
    local absent=R.Absent(t,name)
    if absent then return absent end
    local place, n = R.Find(t, name)
    if place and (place ~= kind or n ~= index) then return R.L("Already on this team") end
    local other = R.Conflict(t, name)
    if other then return R.L("Also on") .. " " .. R.Title(other) end
end
local function prior(t, name)
    local rows = R.db.history[R.Key(name)]
    return type(rows) == "table" and rows or {}
end
local function current(t, s)
    if not filled(s) then return end
    for _, e in ipairs(prior(t, s.name)) do
        if type(e) == "table" and e.id == t.id and e.date == t.date then return e end
    end
end
local function status(t, s)
    local entry = current(t, s)
    return entry and entry.status or (s.here and "Present" or "Unknown")
end
-- Replacing today's decision never earns a second credit. Newest first, with
-- a bounded ledger per character. A voluntary pass never earns priority.
function A.Record(t, s, choice)
    local key, rows = R.Key(s.name), prior(t, s.name)
    for i = #rows, 1, -1 do
        local e = rows[i]
        if type(e) ~= "table" or (e.id == t.id and e.date == t.date) then table.remove(rows, i) end
    end
    s.here = played[choice] or false
    if choice ~= "Unknown" then
        table.insert(rows, 1, { id = t.id, date = t.date, name = s.name, role = s.role,
            class = s.class, spec = s.spec, guest = s.guest, status = choice })
        while #rows > 32 do table.remove(rows) end
    end
    R.db.history[key] = #rows > 0 and rows or nil
    if s.guest and s.here and R.Remember then R.Remember(t, s)
    elseif R.ForgetVisit then R.ForgetVisit(t, s.name) end
end
local function priority(t, s)
    local latest
    for _, e in ipairs(prior(t, s.name)) do
        if type(e) == "table" and e.id == t.id and type(e.date) == "string" and e.date < t.date
            and (played[e.status] or e.status == "Rotation") and (not latest or e.date > latest.date) then latest = e end
    end
    return latest and latest.status == "Rotation" and latest.date or nil
end
-- Prefer the most specific compatible vacancy, preserving general-purpose
-- places for subsequent names in the import. Never substitute a DPS for a
-- missing healer just because a bench exists.
local function opening(t, s, used)
    local best, score, open
    for i = 1, t.cap do
        local v = t.seats[i]
        if not filled(v) and not (used and used[i]) then
            open = true
            if matches(s, v) then
                local rank = v and ((v.role and 1 or 0) + (v.class and 2 or 0) + (v.spec and 4 or 0)) or 0
                if not score or score < rank then best, score = i, rank end
            end
        end
    end
    return best, open
end
A.Opening = opening
local function target(t, s)
    local best, open = opening(t, s)
    if open then return best end
    for i = 1, t.cap do
        local v = t.seats[i]
        if filled(v) and s.role and v.role == s.role and not v.here and not priority(t, v)
            and status(t, v) == "Unknown" then return i end
    end
end
function A.Suggest(t)
    local best, date, seat
    for i, s in ipairs(t.bench) do
        local st = status(t, s)
        if (st == "Unknown" or st == "Available") and not R.Conflict(t, s.name) then
            local credit, to = priority(t, s), target(t, s)
            if to and (not best or (credit and (not date or credit < date))) then best, date, seat = i, credit, to end
        end
    end
    return best, seat, date
end

-- Parse tab-separated sheets, simple comma-separated rows or plain full names.
-- Reject markup and malformed rows visibly rather than altering an identity.
function A.Preview(t, text)
    if not R.Safe(text) or type(text) ~= "string" then return nil, R.L("Paste at least one name.") end
    if #text >= 12000 then return nil, R.L("Split the list into smaller batches.") end
    local rows, used, names = {}, {}, {}
    local nSeat, nBench, rejected = 0, 0, 0
    for line in text:gmatch("[^\n\r]+") do
        if line:find("%S") then
            if #rows >= maxRows then return nil, R.L("Split the list into batches of 120 or fewer.") end
            local parts = {}
            for value in (line:gsub("\t", ",") .. ","):gmatch("([^,]*),") do
                parts[#parts + 1] = value:match("^ *(.-) *$")
            end
            local name, role = validateName(parts[1]), R.Key(parts[2] or "")
            local row = { name = name or ("#" .. (#rows + 1)) }
            local s = { name = name, role = aliases[role], here = false }
            for index, k in ipairs({ "class", "spec" }) do
                local v = parts[index + 2]
                if v and v ~= "" then
                    if #v > 48 or R.Clean(v, 48) ~= v then row.issue = R.L("Invalid field") else s[k] = v end
                end
            end
            if not name or #parts > 4 or line:find("|", 1, true) then row.issue = R.L("Check name or columns")
            elseif role ~= "" and not s.role then row.issue = R.L("Unknown role")
            elseif names[R.Key(name)] then row.issue = R.L("Duplicate in list")
            else row.issue = row.issue or claim(t, name) end
            if not row.issue then
                names[R.Key(name)] = true
                row.slot = opening(t, s, used)
                if row.slot then used[row.slot], nSeat = true, nSeat + 1
                elseif #t.bench + nBench < maxBench then nBench = nBench + 1
                else row.issue = R.L("Bench full") end
            end
            if row.issue then rejected = rejected + 1 else row.person = s end
            rows[#rows + 1] = row
        end
    end
    return rows, nSeat, nBench, rejected
end
function A.Import(t, text, preview)
    local check = A.Preview(t, text)
    if not check or #check ~= #preview then return false end
    for i, row in ipairs(check) do
        local old = preview[i]
        if old.name ~= row.name or old.slot ~= row.slot or old.issue ~= row.issue then return false end
        if row.person then
            for _, key in ipairs({ "role", "class", "spec" }) do
                if row.person[key] ~= old.person[key] then return false end
            end
        end
    end
    local restore, length = {}, #t.bench
    for _, row in ipairs(check) do
        if row.person and row.slot then
            local i = row.slot
            restore[i] = { seat = t.seats[i], draft = t.draft[i] }
            if not R.Assign(t, i, row.person) then
                for j, pair in pairs(restore) do t.seats[j], t.draft[j] = pair.seat, pair.draft end
                while #t.bench > length do table.remove(t.bench) end
                return false
            end
        elseif row.person then t.bench[#t.bench + 1] = row.person end
    end
    return true
end

-- Read-only, manual snapshot. The Camelot second name component is the
-- surname, not a realm. Avoid both inference of spec and any check-in here.
local function read(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, a, b = pcall(fn, ...)
    if ok and R.Safe(a) then
        if R.Safe(b) then return a, b end
        if type(b) == "nil" then return a end
    end
end
function A.Snapshot()
    if R.Guild and R.Guild.dev then return end
    local n, raid = read(GetNumGroupMembers), read(IsInRaid)
    if type(n) ~= "number" or type(raid) ~= "boolean" or n < 1 or n > (raid and 40 or 5) then return end
    if InCombatLockdown then
        local ok, combat = pcall(InCombatLockdown)
        if not ok or (type(combat) ~= "nil" and (not R.Safe(combat) or combat)) then return end
    end
    local sep = Constants and Constants.CharacterNameSeparatorConsts
    sep = sep and sep.CHARACTERNAME_SURNAME_SEPARATOR
    local list, missing = {}, 0
    for i = 1, n do
        local unit = raid and ("raid" .. i) or (i == 1 and "player" or ("party" .. (i - 1)))
        local first, last = read(UnitNameUnmodified, unit)
        if type(first) ~= "string" then first = nil end
        if first and last and last ~= "" then
            if type(sep) == "string" and type(last) == "string" then first = first .. sep .. last else first = nil end
        end
        if first and validateName(first) and first ~= UNKNOWNOBJECT and first ~= UNKNOWN then
            local role = read(UnitGroupRolesAssigned, unit)
            local class = read(UnitClass, unit)
            list[#list + 1] = table.concat({ first, ({ HEALER = "Healer", TANK = "Tank", DAMAGER = "DPS" })[role] or "",
                type(class) == "string" and R.Clean(class, 48) or "" }, ",")
        else missing = missing + 1 end
    end
    if #list > 0 then return table.concat(list, "\n"), missing end
end

local moving, undo, page, owner, mode, selected
function R.CancelRosterMove() moving = nil end
local function paragraph(p, text, x, y, width, height, size, color)
    local f = R.Text(p, text, x, y, width, height, size, color)
    if f and f.SetWordWrap then f:SetWordWrap(true) end
end
local function finish(message)
    moving, undo = nil, nil
    R.CloseModal()
    R.Changed()
    if message then R.Toast(message) end
end
local function stale()
    finish("The plan changed. Review it again.")
end
local function isCurrent(t) return R.Team() == t end
local function scroll(p, x, y, count, active, go)
    R.Text(p, active .. " / " .. count, x + 42, y, 68, 32, 14, R.C.light, "CENTER")
    if active > 1 then R.Button(p, "<", x, y, 42, 32, function() go(active - 1) end, nil, "Previous page") end
    if active < count then R.Button(p, ">", x + 110, y, 42, 32, function() go(active + 1) end, nil, "Next page") end
end
local function member(t, where, i)
    return (where == "bench" and t.bench or t.seats)[i]
end
local function slotRef(t, where, i)
    return { team = t, kind = where, index = i, value = member(t, where, i) }
end
local function valid(ref)
    return isCurrent(ref.team) and member(ref.team, ref.kind, ref.index) == ref.value
end
-- Preserve both identities and invalidate both seat-specific announcements.
-- A drag never changes check-ins or awards rotation credit.
local function exchange(ref, index, expected)
    local t, s = ref.team, ref.value
    if not valid(ref) or t.seats[index] ~= expected or not filled(s) then return stale() end
    if ref.kind == "seat" and ref.index == index then moving = nil R.Render() return end
    if ref.kind == "bench" then
        if filled(expected) and expected.here then R.Toast("Checked in. Review attendance first.") return end
        if filled(expected) then t.bench[ref.index] = expected else table.remove(t.bench, ref.index) end
    else
        t.seats[ref.index], t.draft[ref.index] = expected, nil
    end
    local draft=t.draft[index]
    local previous=filled(expected) and t.contacts[R.Key(expected.name)]
    local restore=previous and previous.state=="Assigned" and previous
    t.seats[index], t.draft[index] = s, nil
    R.UpdateAssignments(t)
    moving, selected = nil, nil
    undo = { ref = ref, index = index, expected = expected, count = #t.bench, draft=draft, date=t.date, time=t.time }
    if restore then undo.assignment=restore undo.at=restore.at end
    R.Changed()
    R.Toast(s.name .. "  ·  " .. R.L("Seat") .. " " .. index)
end
local function revert(t)
    local change = undo
    if not change or change.ref.team ~= t or change.date~=t.date or change.time~=t.time then return stale() end
    local ref, index, former = change.ref, change.index, change.expected
    if not isCurrent(t) or member(t, "seat", index) ~= ref.value or change.count ~= #t.bench
        or ((ref.kind == "seat" or filled(former)) and member(t, ref.kind, ref.index) ~= former)
        or t.draft[index] or (ref.kind == "seat" and t.draft[ref.index]) then return stale() end
    if ref.kind == "seat" then t.seats[ref.index] = ref.value
    elseif filled(former) then t.bench[ref.index] = ref.value
    else table.insert(t.bench, ref.index, ref.value) end
    t.seats[index], t.draft[index] = former, change.draft
    local row=change.assignment
    if row and row==t.contacts[R.Key(former.name)] and row.at==change.at and row.state=="Unverified" then
        row.state="Assigned"
    end
    R.UpdateAssignments(t)
    selected = nil
    finish("Move undone")
end
local function moveTo(t, index)
    local ref, dst = moving, t.seats[index]
    if not ref or ref.team ~= t or not valid(ref) then return stale() end
    if ref.kind == "bench" or (not filled(dst) and not matches(ref.value, dst)) then
        if ref.kind == "bench" and filled(dst) and dst.here then R.Toast("Checked in. Review attendance first.") return end
        if ref.kind == "bench" then
            local decision = status(t, ref.value)
            if decision == "Rotation" or decision == "Absent" or decision == "Volunteered" then
                moving = nil
                R.Render()
                R.Toast("Clear the bench decision before moving this player.")
                return
            end
        end
        local detail = filled(dst) and (dst.name .. "  ·  " .. R.L("To bench")) or R.Label(dst)
        local warning = not matches(ref.value, dst) and ("\n" .. R.L("Different role, class or specialization.")) or ""
        -- The confirmation now owns this exact pair. Escape or Cancel must
        -- leave the next seat click in edit mode, never in an armed swap.
        moving = nil
        R.Render()
        R.Confirm(R.L("Seat") .. " " .. index .. "  ·  " .. R.Title(t),
            ref.value.name .. "  /  " .. detail .. warning .. "\n" .. R.L("Plan only. No attendance credit."),
            "Move player", function() exchange(ref, index, dst) end)
    else exchange(ref, index, dst) end
end
local function beginMove(ref)
    if not valid(ref) then return stale() end
    moving = ref
    R.Go("roster", ref.team.id)
end

local paste, preview, editor, attendance
paste = function(t, seed)
    R.Modal("Paste sign-ups", 684, 356, function(p)
        R.Text(p, "One full name per line. Use commas or tabs for role, class and specialization.", 0, 0, 684, 26, 15, R.C.light)
        R.Text(p, "Tank  /  Healer  /  DPS  /  Ranged  /  Melee", 0, 29, 684, 24, 14, R.C.gold)
        local box = R.Input(p, seed or "", 0, 61, 684, 205, "Full Name, Healer, Shaman, Restoration", nil, true)
        R.Text(p, "Preview up to 120 rows. Extra sign-ups go to the bench.", 0, 273, 684, 25, 14, R.C.muted)
        R.Button(p, "Preview list", 486, 313, 198, 40, function() preview(t, box:GetText(), 1) end, "gold")
        box:SetFocus()
    end)
end
preview = function(t, text, number, missed)
    local rows, seats, bench, issues = A.Preview(t, text)
    if not rows or #rows == 0 then R.Toast(seats or "Paste at least one name.") return end
    local pages = math.ceil(#rows / 8)
    R.Modal("Review sign-ups", 732, 382, function(p)
        local summary = seats .. " " .. R.L("planned") .. "     " .. bench .. " " .. R.L("bench")
            .. "     " .. issues .. " " .. R.L("skipped")
        if missed and missed > 0 then summary = summary .. "     " .. missed .. " " .. R.L("unreadable") end
        R.Text(p, summary, 0, 0, 548, 32, 16, R.C.light)
        scroll(p, 580, 0, pages, number, function(i) preview(t, text, i, missed) end)
        for j = 1, 8 do
            local n, y = (number - 1) * 8 + j, j * 34 + 12
            local r = rows[n]
            if not r then break end
            R.Text(p, tostring(n), 0, y, 36, 30, 14, R.C.muted)
            R.Text(p, R.Raw(r.name), 38, y, 224, 30, 15, R.C.light)
            if r.issue then R.Text(p, r.issue, 270, y, 462, 30, 14, R.C.red)
            else
                local role = r.person.role and R.L(r.person.role) or R.L("Role not set")
                if r.person.class or r.person.spec then role = role .. "  /  " .. R.Label(r.person) end
                R.Text(p, role, 270, y, 334, 30, 14, R.C.muted)
                R.Text(p, r.slot and (R.L("Seat") .. " " .. r.slot) or "Bench", 610, y, 122, 30, 14, R.C.green, "RIGHT")
            end
        end
        R.Button(p, "Edit list", 0, 337, 142, 39, function() paste(t, text) end)
        R.Text(p, "Plan only. No check-ins or invites.", 156, 336, 339, 40, 14, R.C.muted)
        if seats + bench > 0 then
            R.Button(p, R.L("Add players") .. "  ·  " .. (seats + bench), 507, 337, 225, 39, function()
                if not isCurrent(t) or not A.Import(t, text, rows) then return stale() end
                finish("Sign-ups added")
            end, "gold")
        end
    end)
end

local function mark(ref, choice)
    if not valid(ref) then return stale() end
    local t, s = ref.team, ref.value
    if choice == "Absent" and ref.kind == "seat" then
        return R.Confirm("Reopen this seat?", s.name .. "\n" .. R.Label(s), "Mark absent", function()
            if not valid(ref) or not R.Assign(t, ref.index, nil) then return stale() end
            A.Record(t, s, choice)
            current(t, s).seat = ref.index
            finish("Absence recorded. Seat reopened.")
        end)
    end
    A.Record(t, s, choice)
    finish(s.name .. "  ·  " .. R.L(choice))
end
attendance = function(ref)
    local t, s = ref.team, ref.value
    local reserve = ref.kind == "bench"
    R.Modal("Attendance", 562, 191, function(p)
        R.Text(p, R.Raw(s.name), 0, 0, 332, 28, 16, R.C.light)
        R.Text(p, status(t, s), 340, 0, 222, 28, 14, R.C.green, "RIGHT")
        local options = reserve and { "Available", "Volunteered", "Rotation", "Partial", "Absent", "Unknown" }
            or { "Present", "Late", "Partial", "Left early", "Absent", "Unknown" }
        for i, choice in ipairs(options) do
            R.Button(p, choice, (i - 1) % 3 * 190, 39 + math.floor((i - 1) / 3) * 39, 181, 33,
                function() mark(ref, choice) end, status(t, s) == choice and "tabOn" or choice == "Absent" and "danger" or nil)
        end
        local note = reserve and "Rotation means available but asked to sit out. Only that decision earns priority."
            or "Absent reopens the seat. Unknown clears the check-in and keeps the seat."
        paragraph(p, note, 0, 125, 562, 60, 13, R.C.muted)
    end)
end

editor = function(t, kind, i)
    local ref, reserve = slotRef(t, kind, i), kind == "bench"
    local s = ref.value or {}
    local title = reserve and R.L("Bench") or (R.L("Seat") .. " " .. i)
    local footer = filled(s) and 238 or reserve and 157 or 200
    R.Modal(title .. "  ·  " .. R.Title(t), 644, footer + 75, function(p)
        local role, guest, picks = s.role, s.guest, {}
        local name = R.Input(p, s.name or "", 0, 4, 442, 33, "Full character name")
        local function guestText() return guest and "Guest PUG" or "Guild member" end
        R.Button(p, guestText(), 452, 4, 192, 33, function(b)
            guest = not guest
            b.label:SetText(R.L(guestText()))
        end, "link", "Click to switch between a guild member and a guest.")
        local function showChoice()
            for k, r in ipairs(roles) do
                picks[k].label:SetText((role == r and "|cff" .. R.C.gold .. "> " or "") .. R.L(r) .. (role == r and "|r" or ""))
            end
        end
        for k, r in ipairs(roles) do
            picks[k] = R.Button(p, r, (k - 1) * 130, 48, 124, 30, function()
                if role == r then role = nil else role = r end
                showChoice()
            end, "tab", "Click again to clear the role.")
        end
        showChoice()
        local class = R.Input(p, s.class or "", 0, 90, 310, 33, "Class")
        local spec = R.Input(p, s.spec or "", 320, 90, 324, 33, "Specialization")
        local function save(recruit)
            if not valid(ref) then return stale() end
            local raw = name:GetText()
            if not R.Safe(raw) then R.Toast("Check the full name.") return end
            local full = validateName(raw)
            if not full and (raw ~= "" or reserve or filled(s)) then R.Toast("Check the full name.") return end
            if full and recruit then R.Toast("Leave the name empty to recruit.") return end
            local changed = filled(s) and R.Key(full) ~= R.Key(s.name)
            if changed and (s.here or current(t, s)) then R.Toast("Clear attendance before renaming.") return end
            local issue = full and claim(t, full, kind, i)
            if issue and (not filled(s) or changed) then R.Toast(issue) return end
            local person = { name = full, role = role, guest = full and guest, here = full and s.here }
            for k, control in pairs({ class = class, spec = spec }) do
                local value = control:GetText()
                if not R.Safe(value) or #value > 48 or value:find("[%z\1-\31\127|]") then R.Toast("Check class and specialization.") return end
                person[k] = R.Clean(value, 48)
                if person[k] == "" then person[k] = nil end
            end
            if reserve then
                if i > maxBench then R.Toast("Bench full") return end
                t.bench[i] = person
            elseif not full then
                if person.role ~= s.role or person.class ~= s.class or person.spec ~= s.spec then
                    t.seats[i], t.draft[i] = person, nil
                end
            else
                local ok, why = R.Assign(t, i, person)
                if not ok then R.Toast(why or "Check the full name.") return end
            end
            if full and filled(s) and not changed and (s.here or current(t, s)) then A.Record(t, person, status(t, s)) end
            finish(full and "Player saved" or "Opening saved")
            if recruit then R.seat = i R.Go("recruit", t.id) end
        end
        if filled(s) then
            R.Text(p, "Actions below use the saved player. Save edits first.", 0, 134, 644, 26, 13, R.C.muted)
            R.Button(p, status(t, s), 0, 170, 154, 33, function() attendance(ref) end, "link", "Review attendance")
            R.Button(p, "Move / swap", 164, 170, 154, 33, function() beginMove(ref) end, "link")
            if not reserve then
                R.Button(p, "To bench", 328, 170, 154, 33, function()
                    if not valid(ref) then return stale() end
                    if #t.bench >= maxBench then R.Toast("Bench full") return end
                    if s.here then R.Toast("Checked in. Review attendance first.") return end
                    if not R.Assign(t, i, nil) then return stale() end
                    t.bench[#t.bench + 1] = s
                    finish("Moved to bench")
                end, "link")
            end
            R.Button(p, "Remove", 492, 170, 152, 33, function()
                R.Confirm("Remove from plan?", s.name .. "\n" .. R.L("Recorded attendance will stay in history."), "Remove", function()
                    if not valid(ref) then return stale() end
                    if reserve then table.remove(t.bench, i) elseif not R.Assign(t, i, nil) then return stale() end
                    finish("Player removed from plan")
                end)
            end, "danger")
            if R.InvitePlayer then
                R.Button(p, "Review invite", 0, footer + 36, 190, 33, function()
                    if not valid(ref) then return stale() end
                    local n, c, sp = name:GetText(), class:GetText(), spec:GetText()
                    if not R.Safe(n) or not R.Safe(c) or not R.Safe(sp) or n ~= s.name or role ~= s.role
                        or guest ~= s.guest or c ~= (s.class or "") or sp ~= (s.spec or "") then
                        R.Toast("Save edits before inviting.")
                        return
                    end
                    R.InvitePlayer(t, s.name)
                end, "link", "Review a live group invitation for this player.")
            end
        elseif not reserve then
            paragraph(p, "Leave the name empty to save a role, class or specialization for recruitment.", 0, 138, 644, 47, 13, R.C.muted)
            R.Button(p, "Save & recruit", 0, footer + 36, 190, 33, function() save(true) end, "link")
        end
        R.Rule(p, 0, footer - 10, 644, 1, R.C.blue, .22)
        R.Text(p, "Saving the plan does not change the live group.", 0, footer, 644, 25, 13, R.C.muted)
        R.Button(p, "Save", 483, footer + 36, 161, 33, function() save(false) end, "gold")
        if not filled(s) then name:SetFocus() end
    end)
end

local function benchPage(t, view)
    owner, mode, page, selected = t, view, 1, nil
    R.Go("bench", t.id)
end
local function roleSummary(t)
    local tanks, heal, damage, unspecified = 0, 0, 0, 0
    for i = 1, t.cap do
        local s = t.seats[i]
        if filled(s) then
            if s.role == "Tank" then tanks = tanks + 1
            elseif s.role == "Healer" then heal = heal + 1
            elseif short[s.role] then damage = damage + 1
            else unspecified = unspecified + 1 end
        end
    end
    return colored("Tank") .. " " .. tanks .. "     " .. colored("Healer") .. " " .. heal ..
        "     " .. colored("DPS") .. " " .. damage .. (unspecified > 0 and ("     ? " .. unspecified) or "")
end
local function nextCheck(t)
    for i = 1, t.cap do
        local s = t.seats[i]
        if filled(s) and not s.here then return attendance(slotRef(t, "seat", i)) end
    end
    R.Toast("No pending check-ins")
end
local function toolbar(p, t)
    if moving and not valid(moving) then moving = nil end
    if moving then
        R.Text(p, R.Raw(moving.value.name), 8, 0, 342, 31, 16, R.C.gold)
        R.Text(p, "Choose a seat to move or swap. Live group stays unchanged.", 355, 0, 540, 31, 13, R.C.light)
        R.Button(p, "Cancel", 905, 0, 133, 31, function() moving = nil R.Render() end, "link")
        return
    end
    local n, here = R.Count(t)
    R.Text(p, roleSummary(t), 8, 0, 190, 31, 14, R.C.light)
    R.Text(p, n .. " / " .. t.cap .. "  " .. R.L("planned") .. "    ·    " .. here .. "  " .. R.L("present"),
        206, 0, 322, 31, 13, R.C.muted)
    R.Button(p, "Paste list", 561, 0, 133, 31, function() paste(t) end, n == 0 and "gold" or "link", "Preview names from your sign-up sheet.")
    R.Button(p, "Read group", 698, 0, 141, 31, function()
        local text, missing = A.Snapshot()
        if text then preview(t, text, 1, missing) else R.Toast("Join a group outside combat or paste a list.") end
    end, "link", "Read a snapshot of the current group. No invites or check-ins.")
    R.Rule(p, 853, 7, 1, 17, R.C.blue, .26)
    R.Button(p, "Next check-in", 869, 0, 166, 31, function() nextCheck(t) end, n > here and "gold" or "link")
    R.Button(p, R.L("Bench") .. "  " .. #t.bench, 2, 387, 122, 30, function() benchPage(t, "bench") end, "link")
    R.Button(p, "History", 128, 387, 115, 30, function() benchPage(t, "history") end, "link")
    if undo and undo.ref.team == t then
        R.Button(p, "Undo move", 891, 387, 144, 30, function() revert(t) end, "active")
    else
        R.Button(p, "How to plan", 891, 387, 144, 30, function()
            R.Modal("Plan the night", 572, 255, function(m)
                paragraph(m, "Select a seat to add a player or save an open role. Paste a list to fill many seats at once.", 0, 0, 572, 58, 16, R.C.light)
                paragraph(m, "Drag a player onto a second seat or choose Move / swap. This only edits your plan.", 0, 68, 572, 58, 16, R.C.light)
                paragraph(m, "Use + to check in. Open a player for attendance, an absence or a move to the bench.", 0, 132, 572, 58, 16, R.C.light)
                R.Text(m, "T Tank     H Healer     D Damage     M Melee     R Ranged     ? Unset", 0, 207, 572, 42, 14, R.C.gold)
            end)
        end, "quiet")
    end
end

-- Native drag stop is delivered to the source even without an item on the
-- game cursor. Hit-test only this generation of seat buttons, once on release.
local function dragSource(button, ref, buttons)
    local active
    button:RegisterForDrag("LeftButton")
    button:SetScript("OnDragStart", function(self)
        if moving or not valid(ref) then return end
        active = true
        self.label:SetText("|cff" .. R.C.gold .. "> " .. ref.value.name .. "|r")
    end)
    button:SetScript("OnDragStop", function()
        if not active then return end
        active = false
        if not valid(ref) then return stale() end
        for i, b in ipairs(buttons) do
            if i ~= ref.index and b:IsMouseOver() then
                moving = ref
                return moveTo(ref.team, i)
            end
        end
        R.Render()
    end)
end
local function seatButton(p, t, index, buttons, x, y, width, height)
    local ref = slotRef(t, "seat", index)
    local s = ref.value
    local full, role = filled(s), s and s.role
    local title = full and s.name or R.Label(s)
    local label = full and (colored(role) .. "  " .. title) or ("+  " .. title)
    local tip = R.L("Seat") .. " " .. index .. "  ·  " .. named(s)
    local style = "row"
    if full then
        local details = R.Label(s)
        if details == R.L("Open seat") then details = R.L("Role not set") end
        if width > 360 and (s.class or s.spec) then label = label .. "    |cff" .. R.C.muted .. details .. "|r" end
        tip = tip .. "\n" .. details .. "  ·  " .. R.L(status(t, s))
            .. "\n" .. R.L("Click to edit. Drag to move or swap.")
    else
        if s and (s.class or role or s.spec) then R.Rule(p, x, y + 5, 2, height - 10, R.C.gold, .9) end
        tip = tip .. "\n" .. R.L("Assign a player or set an open role.")
    end
    if moving then
        tip = moving.value.name .. "  >  " .. title
        style = moving.kind == "seat" and moving.index == index and "current" or "row"
    end
    local check = full and not moving
    local button = R.Button(p, R.Raw(label), x, y, width - (check and 39 or 0), height, function()
        if not valid(ref) then return stale() end
        if moving then moveTo(t, index) else editor(t, "seat", index) end
    end, style, tip)
    if not full and button.label.SetTextColor then
        if s and (s.class or role or s.spec) then button.label:SetTextColor(1, .85, .57)
        else button.label:SetTextColor(.62, .72, .81) end
    end
    buttons[index] = button
    if check then
        dragSource(button, ref, buttons)
        local attendanceButton = R.Button(p, s.here and "In" or "+", x + width - 36, y, 36, height, function()
            if s.here then attendance(ref) else mark(ref, "Present") end
        end, s.here and "link" or "quiet", s.here and "Review attendance" or "Check in this player")
        if s.here and attendanceButton.label.SetTextColor then
            attendanceButton.idleColor="78e6cc"
            attendanceButton.label:SetTextColor(120/255,230/255,204/255)
        end
    end
end

-- The five strokes read in seating order. Teal means checked in, blue planned,
-- gold a specified vacancy. The adjacent count also works without colour.
local function groupHeading(p, t, first, x, y, width)
    local planned = 0
    for j = 0, 4 do
        local s = t.seats[first+j]
        local fill, alpha = R.C.muted, .2
        if filled(s) then
            planned = planned + 1
            fill, alpha = s.here and R.C.green or R.C.blue, s.here and 1 or .65
        elseif s and (s.role or s.class or s.spec) then
            fill, alpha = R.C.gold, .9
        end
        R.Rule(p, x + width - 118 + j * 14, y + 12, 11, 3, fill, alpha)
    end
    R.Text(p, R.L("Group") .. "  " .. (1 + (first - 1) / 5), x + 10, y, width - 130, 26, 14, R.C.light)
    R.Text(p, planned .. "/5", x + width - 45, y, 36, 26, 12, planned == 5 and R.C.green or R.C.muted, "RIGHT")
    R.Rule(p, x + 8, y + 26, width - 16, 1, R.C.blue, .16)
end

function R.views.roster(p, t)
    toolbar(p, t)
    local buttons, columns = {}, t.cap == 10 and 2 or 4
    local stride, tall = 1040 / columns, t.cap < 40
    local pitch = tall and 37 or 28
    local width = stride - 10
    for group = 0, t.cap / 5 - 1 do
        local x = (group % columns) * stride + 5
        local y = 38 + math.floor(group / columns) * 176
        local first = group * 5 + 1
        local block = R.Panel(p, x, y, width, 29 + pitch * 5, "132e42", .46)
        groupHeading(block, t, first, 0, 0, width)
        for j = 0, 4 do
            local top = 29 + j * pitch
            if j % 2 == 0 then R.Rule(block, 0, top, width, pitch, R.C.blue, .045) end
            seatButton(block, t, first + j, buttons, 0, top, width, pitch - 1)
        end
    end
    if tall then
        local n, here, open = R.Count(t)
        local foot = R.Panel(p, 5, 269, 1030, 102, "122B3E", .28)
        R.Text(foot, open .. "  " .. R.L("open"), 16, 13, 720, 25, 14, open > 0 and R.C.gold or R.C.green)
        R.Rule(foot, 16, 45, 715, 3, R.C.blue, .13)
        if n > 0 then R.Rule(foot, 16, 45, 715 * n / t.cap, 3, R.C.blue, .5) end
        if here > 0 then R.Rule(foot, 16, 45, 715 * here / t.cap, 3, R.C.green, 1) end
        R.Text(foot, n == 0 and "Choose an open seat or paste names to start the plan."
            or "Drag to move or swap. Use + to check in. Live groups stay unchanged.", 16, 56, 756, 28, 13, R.C.muted)
        if open > 0 then
            R.Button(foot, "Recruitment", 812, 25, 202, 33, function() R.Go("recruit", t.id) end, n == here and n > 0 and "gold" or "link")
        else R.Button(foot, "Review bench", 812, 25, 202, 33, function() benchPage(t, "bench") end, n == here and "gold" or "link") end
    end
end

local function records(t)
    local list = {}
    for _, rows in pairs(R.db.history) do
        if type(rows) == "table" then
            for _, row in ipairs(rows) do
                if type(row) == "table" and row.id == t.id and type(row.name) == "string"
                    and type(row.status) == "string" and type(row.date) == "string" then list[#list + 1] = row end
            end
        end
    end
    table.sort(list, function(a, b)
        if a.date ~= b.date then return a.date > b.date end
        return a.name < b.name
    end)
    return list
end
local function amend(t, entry)
    local kind, i = R.Find(t, entry.name)
    if kind then return attendance(slotRef(t, kind, i)) end
    local seat = entry.seat
    local restore = seat and not filled(t.seats[seat]) and matches(entry, t.seats[seat]) and not R.Conflict(t, entry.name)
    local note = restore and "Clear the absence and put this player back in the open seat?"
        or "Clear this entry? The current plan stays unchanged."
    R.Confirm("Correct history", entry.name .. "  ·  " .. R.L(entry.status) .. "\n" .. R.L(note),
        restore and "Restore player" or "Clear entry", function()
            if not isCurrent(t) or current(t, entry) ~= entry or R.Find(t, entry.name) then return stale() end
            if restore then
                if filled(t.seats[seat]) or not matches(entry, t.seats[seat]) or R.Conflict(t, entry.name) then return stale() end
                if not R.Assign(t, seat, { name = entry.name, role = entry.role, guest = entry.guest,
                    class = entry.class, spec = entry.spec, here = false }) then return stale() end
            end
            A.Record(t, entry, "Unknown")
            finish("Attendance cleared")
        end)
end
local function historyRow(p, t, row, y)
    R.Text(p, row.date, 10, y, 143, 34, 13, R.C.muted)
    R.Text(p, R.Raw(colored(row.role) .. "   " .. row.name), 157, y, 326, 34, 14, R.C.light)
    R.Text(p, row.class or row.role or "-", 494, y, 162, 34, 13, R.C.muted)
    R.Text(p, row.status, 665, y, 181, 34, 13, played[row.status] and R.C.green or R.C.gold)
    if row.date == t.date then R.Button(p, "Correct", 861, y, 168, 34, function() amend(t, row) end, "link") end
end
local function benchRow(p, t, i, y)
    local ref, s = slotRef(t, "bench", i), t.bench[i]
    R.Button(p, R.Raw(colored(s.role) .. "   " .. s.name), 0, y, 280, 34, function()
        if not valid(ref) then return stale() end
        selected = s
        R.Render()
    end, selected == s and "current" or "row", s.name .. "\n" .. R.Label(s))
    local credit = priority(t, s)
    local reason = credit and (R.L("Sat out") .. "  " .. credit) or R.Label(s)
    if reason == R.L("Open seat") then reason = R.L("Role not set") end
    R.Text(p, reason, 288, y, 216, 34, 13, credit and R.C.gold or R.C.muted)
    R.Button(p, status(t, s), 510, y, 157, 34, function() attendance(ref) end, "link", "Record the reason for sitting out.")
end
local function benchDetail(p, t, i, suggested, to)
    local ref, s = slotRef(t, "bench", i), t.bench[i]
    local detail = R.Label(s)
    if detail == R.L("Open seat") then detail = R.L("Role not set") end
    local col = R.Panel(p, 685, 85, 350, 278, "15334A", .4)
    R.Text(col, R.Raw(s.name), 16, 10, 318, 28, 17, R.C.light)
    R.Text(col, detail, 16, 40, 318, 24, 13, R.C.muted)
    R.Rule(col, 16, 73, 318, 1, R.C.blue, .21)
    R.Text(col, "Attendance", 16, 81, 153, 30, 13, R.C.muted)
    R.Button(col, status(t, s), 170, 81, 164, 30, function() attendance(ref) end, "link", "Record the reason for sitting out.")
    if suggested then
        R.Text(col, R.L("Seat") .. " " .. to, 16, 119, 85, 30, 13, R.C.gold)
        local dst = t.seats[to]
        R.Text(col, R.Raw(filled(dst) and dst.name or R.Label(dst)), 106, 119, 228, 30, 14, R.C.light, "RIGHT")
        R.Button(col, R.L("Review") .. "  ·  " .. to, 16, 171, 318, 34, function()
            if not valid(ref) then return stale() end
            local best, index = A.Suggest(t)
            if best ~= i or index ~= to then return stale() end
            moving = ref
            moveTo(t, to)
            moving = nil
        end, "gold", R.L("Review before moving") .. "\n" .. named(dst))
    end
    R.Button(col, "Edit player", 16, 226, 146, 32, function()
        if not valid(ref) then return stale() end
        editor(t, "bench", i)
    end, "link")
    R.Button(col, "Pick a seat", 170, 226, 164, 32, function() beginMove(ref) end, suggested and "link" or "gold")
end
function R.views.bench(p, t)
    moving = nil
    if owner ~= t then owner, page, mode, selected = t, 1, "bench", nil end
    local history = mode == "history"
    local list = history and records(t) or t.bench
    local pages = math.max(1, math.ceil(#list / 7))
    page = math.min(page, pages)
    local best, to, credit = A.Suggest(t)
    local start, last = 7 * (page - 1) + 1, math.min(7 * page, #list)
    local chosen
    if not history and #list > 0 then
        for i = start, last do if list[i] == selected then chosen = i break end end
        chosen = chosen or (best and best >= start and best <= last and best) or start
        selected = list[chosen]
    end
    R.Button(p, R.L("Bench") .. "  " .. #t.bench, 0, 1, 133, 31, function() benchPage(t, "bench") end, history and "tab" or "tabOn")
    R.Button(p, "History", 140, 1, 122, 31, function() benchPage(t, "history") end, history and "tabOn" or "tab")
    R.Button(p, "Roster", 278, 1, 120, 31, function() R.Go("roster", t.id) end, "link")
    if not history then
        R.Button(p, "Add reserve", 866, 1, 169, 31, function() editor(t, "bench", #t.bench + 1) end, #list == 0 and "gold" or "link")
        if undo and undo.ref.team == t then R.Button(p, "Undo move", 692, 1, 161, 31, function() revert(t) end, "active") end
    end
    if pages > 1 then scroll(p, 883, 378, pages, page, function(n) page = n selected = nil R.Render() end) end
    if #list == 0 then
        R.Text(p, history and "No attendance recorded yet" or "No reserves on this team", 0, 147, 1040, 35, 17, R.C.light, "CENTER")
        R.Text(p, history and "Check in players on the roster or record a bench decision."
            or "Add a reserve here or move a player from the roster.", 0, 185, 1040, 32, 14, R.C.muted, "CENTER")
        return
    end
    if history then
        R.Text(p, "All recorded nights for this team. Select a week to correct its entries.", 8, 40, 1024, 29, 13, R.C.muted)
    elseif best then
        local why = credit and (R.L("Sat out") .. "  " .. credit) or R.L("First compatible reserve")
        R.Text(p, R.Raw(why .. "   /   " .. t.bench[best].name .. "   >   " .. R.L("Seat") .. " " .. to), 8, 40, 782, 29, 14, R.C.gold)
        if chosen ~= best then
            R.Button(p, "View suggestion", 829, 40, 206, 29, function() page = math.ceil(best / 7) selected = nil R.Render() end, "link")
        end
    else R.Text(p, "No matching opening or unchecked player of the same role.", 8, 40, 1024, 29, 13, R.C.muted) end
    local columns = history and {{"Server time",10,143},{"Player",157,326},{"Class",494,162},{"Attendance",665,181}}
        or {{"Player",10,268},{"Role",288,216},{"Attendance",510,157,"CENTER"}}
    for _, c in ipairs(columns) do R.Text(p, c[1], c[2], 79, c[3], 26, 12, R.C.muted, c[4]) end
    local width = history and 1035 or 667
    R.Rule(p, 4, 105, width - 4, 1, R.C.blue, .23)
    for i = start, last do
        local y = 110 + (i - start) * 36
        local row = R.Panel(p, 0, y, width, 34, "1B3B51", i % 2 == 1 and .40 or .11)
        if history then historyRow(row, t, list[i], 0) else benchRow(row, t, i, 0) end
    end
    if chosen then benchDetail(p, t, chosen, chosen == best, to) end
    R.Text(p, history and "Only confirmed participation counts as attendance. Unknown clears the record."
        or "Rotation gives priority until the next run played. Volunteering and moving seats give no credit.",
        8, 378, 862, 32, 13, R.C.muted)
end
