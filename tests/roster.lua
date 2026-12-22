-- Lua 5.1, from the repository root. Every character is fictional.
local R = { C = { muted = "AAAAAA", gold = "ffda92" } }
for _, f in ipairs({ "Core", "Roster", "Recruit" }) do
    assert(loadfile("RaidRecall/" .. f .. ".lua"))("RaidRecall", R)
end
function R.ThisWeek() return "2026-12-21" end
function R.Now() return 1000 end
function R.L(text) return text end
R.Raw = R.L
R.Initialize({})
local A = R.roster
local teams = R.GetWeek(R.db.week).teams
local function player(n, role)
    return {name = "Member " .. n, role = role or "DPS"}
end
local t = teams[7]
t.seats[4] = {role = "Healer"}
t.seats[40] = {role = "Healer", class = "Shaman", spec = "Restoration"}
t.draft[40] = "prior"
local text = "Amber Hill\tHealer\tShaman\tRestoration\r\nAmber Dale, Tank\nAMBER HILL\n|cBAD\nBob,Warrior"
local preview, seats, bench, rejected = A.Preview(t, text)
assert(#preview == 5 and seats == 2 and bench == 0 and rejected == 3)
assert(preview[1].slot == 40 and preview[2].slot == 1)
assert(t.draft[40] and R.Count(t) == 0)
assert(A.Import(t, text, preview))
assert(t.seats[40].class == "Shaman" and t.seats[1].role == "Tank" and not t.draft[40])
assert(not A.Import(t, text, preview), "must recheck stale preview")
assert(not A.Preview(t, string.rep("A\n", 121)))
local before = R.Count(t)
local actual = R.Assign
R.Assign = function(team, index, s)
    if index == 3 then return false end
    return actual(team, index, s)
end
assert(not A.Import(t, "One\nTwo", A.Preview(t, "One\nTwo")))
assert(R.Count(t) == before)
R.Assign = actual
assert(R.Assign(teams[1], 1, player(1)))
assert(A.Preview(teams[2], "Member 1")[1].issue)
assert(not A.Preview(teams[5], "Member 1")[1].issue)
local h = teams[5]
local list = {}
for n = 1, 25 do list[#list + 1] = "Caller " .. n .. ", DPS" end
text = table.concat(list, "\n")
preview, seats, bench = A.Preview(h, text)
assert(seats == 20 and bench == 5 and A.Import(h, text, preview))
local _, present = R.Count(h)
assert(present == 0 and #h.bench == 5 and not next(R.db.history))
local old = R.GetWeek(R.Week(-1)).teams[5]
local s = h.bench[4]
for i = 1, 2 do A.Record(old, s, "Rotation") end
assert(#R.db.history[R.Key(s.name)] == 1 and A.Suggest(h) == 4)
A.Record(old, s, "Volunteered")
assert(A.Suggest(h) == 1)
A.Record(old, s, "Rotation")
A.Record(h, s, "Absent")
assert(A.Suggest(h) == 1)
A.Record(h, s, "Unknown")
assert(A.Suggest(h) == 4)
h.seats[1] = {role = "Healer"}
assert(not A.Suggest(h), "DPS cannot satisfy a healer opening")
h.seats[1] = player(44)

-- A snapshot skips restricted surnames without joining, inviting or checking in.
function GetNumGroupMembers() return 3 end
function IsInRaid() return true end
Constants = { CharacterNameSeparatorConsts = { CHARACTERNAME_SURNAME_SEPARATOR = " " } }
function UnitNameUnmodified(unit)
    if unit == "raid1" then return "River", "Frost" end
    if unit == "raid2" then return "River", "Masked" end
    error("restricted")
end
function issecretvalue(value) return value == "Masked" end
function InCombatLockdown() return false end
function UnitClass() return "Druid" end
function UnitGroupRolesAssigned() return "HEALER" end
local snap, missing = A.Snapshot()
assert(snap == "River Frost,Healer,Druid" and missing == 2)
function InCombatLockdown() return true end
assert(not A.Snapshot())

-- Layout and gesture harness. Checks bounds on content and nested panels.
local active, modal, confirm, hover
local function frame(w, height, parent)
    return {w=w, h=height, buttons=parent and parent.buttons or {}, inputs={}}
end
local function bounds(p,x,y,w,height)
    assert(x >= 0 and y >= 0 and x+w <= p.w and y+height <= p.h, "outside content bounds")
end
function R.Text(p, label, x, y, w, height) bounds(p,x,y,w,height) end
function R.Panel(p,x,y,w,height) bounds(p,x,y,w,height) return frame(w,height,p) end
R.Rule=R.Panel
function R.Art(p,_,x,y,w,h) return R.Panel(p,x,y,w,h) end
function R.Button(p, text, x, y, w, height, callback)
    bounds(p,x,y,w,height)
    local b = {text=text, onClick=callback, label={SetText=function() end}}
    function b:SetScript(k, v) self[k] = v end
    function b:RegisterForDrag() end
    function b:IsMouseOver() return hover == self end
    p.buttons[#p.buttons + 1] = b
    return b
end
function R.Input(p, value, x, y, w, height, hint)
    bounds(p,x,y,w,height)
    local e = {text=value, SetFocus=function() end}
    function e:GetText() return self.text end
    p.inputs[hint] = e
    return e
end
function R.Modal(_,w,height,build) modal=frame(w,height) build(modal) end
function R.CloseModal() modal=nil end
function R.Confirm(_,_,_,fn) R.CloseModal() confirm=fn end
function R.Toast() end
function R.Render()
    active=frame(1040,420)
    R.views[R.db.page](active,R.Team())
end
R.Changed=R.Render
function R.Go(view, id) R.CloseModal() R.db.page, R.db.team = view, id R.Render() end
local function find(text, n, exact)
    n = n or 1
    for _, b in ipairs((modal or active).buttons) do
        if b.text == text or (not exact and b.text:find(text, 1, true)) then
            n = n - 1
            if n == 0 then return b end
        end
    end
    error("missing button " .. text)
end
local function click(text, index, exact)
    local b=find(text,index,exact)
    b.onClick(b)
end
for id = 1,7 do R.Go("bench", id) R.Go("roster", id) end
R.Go("roster",4)
click("+  Open seat")
click("Healer")
modal.inputs.Class.text = "Shaman"
modal.inputs.Specialization.text = "Restoration"
click("Save", 1, true)
assert(teams[4].seats[1].spec == "Restoration" and R.Count(teams[4]) == 0)
teams[4].draft[1] = "Reviewed copy"
click("+  Restoration Shaman")
click("Save", 1, true)
assert(teams[4].draft[1] == "Reviewed copy")
click("+  Restoration Shaman")
modal.inputs["Full character name"].text = "Member 1"
click("Save", 1, true)
assert(modal and R.Count(teams[4]) == 0, "same-night conflict must keep the form open")
modal.inputs["Full character name"].text = "Member River"
click("Save", 1, true)
assert(not teams[4].draft[1] and R.Count(teams[4]) == 1)
R.Go("roster", 7)
click("Amber Hill")
click("Guild member")
click("Save", 1, true)
click("+", 2, true)
local guest = R.db.guests["amber hill"]
assert(t.seats[40].here and guest and #guest.visits == 1)
click("Amber Hill")
click("Present")
click("Absent")
assert(t.seats[40].name, "absence must be confirmed")
confirm()
assert(not t.seats[40].name and t.seats[40].spec == "Restoration" and not R.db.guests["amber hill"])
click("History")
click("Correct")
confirm()
assert(t.seats[40].name == "Amber Hill" and not t.seats[40].here)

R.Go("roster",5)
local backup=h.seats[3]
local priorDraft={text="A private draft",at=123,where="Guild"}
h.seats[3],h.draft[3]={},priorDraft
R.Render()
local moving=find("Caller 2",1)
hover=find("+  Open seat")
moving:OnDragStart()
moving:OnDragStop()
assert(not h.draft[3])
click("Undo move")
assert(h.draft[3]==priorDraft and h.seats[2].name=="Caller 2")
h.seats[3],h.draft[3]=backup,nil
R.Render()
local source=find("Caller 2",1)
hover=find("Caller 3")
source:OnDragStart()
source:OnDragStop()
assert(h.seats[3].name == "Caller 2")
click("Undo move")
assert(h.seats[3].name == "Caller 3")
click("Caller 2")
click("Move / swap")
click("Caller 3")
assert(h.seats[3].name == "Caller 2")
click("Undo move")
local assigned=R.RecordContact(h,h.seats[1].name,"Invite")
assigned.seat,assigned.state=1,"Assigned"
click("Bench")
click("Review")
assert(h.bench[4].name == "Caller 24")
confirm()
assert(h.seats[1].name == "Caller 24" and #h.bench == 5)
click("Undo move")
assert(h.bench[4].name == "Caller 24")
assert(assigned.state=="Assigned" and assigned.seat==1 and assigned.at==1000)
h.seats[1],h.draft[1]={},priorDraft
R.Render()
click("Review")
confirm()
assert(not h.draft[1])
click("Undo move")
assert(h.draft[1]==priorDraft and #h.bench==5)
R.Go("roster", 3)
click("Paste list")
modal.inputs["Full Name, Healer, Shaman, Restoration"].text = text
click("Preview list")
click(">", 1, true)
click("Add players")
assert(R.Count(teams[3]) == 10 and #teams[3].bench == 15 and #h.bench == 5)
click("Bench")
click(">",1,true)
click("Pick a seat")
click("Cancel")
assert(#teams[3].bench == 15)
print("Roster checks passed: previews, isolation, 7 teams, gestures, attendance, history, restricted snapshot and rotation")
