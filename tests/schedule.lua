-- Run with Lua 5.1 in the repository root. No client, network or player data.
local R = { C={} }
assert(loadfile("RaidRecall/Core.lua"))("RaidRecall",R)
assert(loadfile("RaidRecall/Schedule.lua"))("RaidRecall",R)
function R.ThisWeek() return "2026-12-21" end
function R.Now() return 12345 end
function R.L(text) return text end
R.Raw=R.L
R.Initialize({})

local active, dialog, lastToast, accept, drafts = nil, nil, nil, nil, 0
local function region(w,h) return {w=w,h=h,buttons={},inputs={}} end
local function check(p,x,y,w,h)
    assert(x>=0 and y>=0 and x+w<=p.w and y+h<=p.h,"Out of bounds")
end
function R.Text(p,_,x,y,w,h) check(p,x,y,w,h) end
function R.Panel(p,x,y,w,h) check(p,x,y,w,h); return region(w,h) end
R.Rule=R.Panel
function R.Art(p,_,x,y,w,h) return R.Panel(p,x,y,w,h) end
function R.Button(p,label,x,y,w,h,callback)
    check(p,x,y,w,h)
    local b = region(w,h)
    b.label,b.callback=label,callback
    table.insert(p.buttons,b)
    return b
end
function R.Input(p,value,x,y,w,h,hint,callback)
    check(p,x,y,w,h)
    local input={text=value}
    function input:GetText() return self.text end
    function input:SetText(v) self.text=v; if callback then callback(v,self) end end
    function input:SetFocus() end
    function input:HighlightText() end
    p.inputs[hint]=input
    return input
end
function R.CloseModal() dialog=nil end
function R.Modal(_,w,h,build) dialog=region(w,h); build(dialog) end
function R.Confirm(_,_,_,callback) R.CloseModal(); accept=callback end
function R.Toast(text) lastToast=text end
function R.Render()
    active=region(1040,420)
    R.views.schedule(active,R.Team())
end
R.Changed=R.Render
function R.SetWeek(key)
    R.GetWeek(key)
    R.db.week=key
    R.Render()
end
assert(loadfile("RaidRecall/Recruit.lua"))("RaidRecall",R)
function R.PrepareChat(mode,target,text)
    assert(mode=="WHISPER" and target=="Mira Blue-Realm" and text:find(R.Team().date,1,true))
    drafts=drafts+1
    return true
end
local function action(label,n)
    local count=0
    for _, b in ipairs((dialog or active).buttons) do
        if b.label==label then
            count=count+1
            if count==(n or 1) then return b.callback end
        end
    end
end
local function click(label,n) assert(action(label,n),"Missing button "..label)() end
local function confirm() local fn=assert(accept); accept=nil; fn() end
local function team(id) R.db.team=id; R.Render(); return R.Team() end
local function typeIn(hint,value) dialog.inputs[hint]:SetText(value) end

local seed = team(5)
seed.seats[1]={name="Mira Blue-Realm",role="Healer",spec="Restoration",class="Shaman",here=true,guest=true}
for i=2,20 do seed.seats[i]={name="Player "..i,role="DPS"} end
for i=1,5 do seed.bench[i]={name="Reserve "..i,role="DPS"} end
local other=team(6)
other.seats[1]={name="Mira Blue-Realm"}
other.seats[2]={name="Mira Green-Realm"}
team(5)
click("Save all lineups")
assert(not R.db.pools[5])
confirm()
local pool=R.db.pools[5]
assert(#pool.members==25 and pool.members[21].reserve and not pool.members[1].here)
assert(#R.db.pools[6].members==2 and not seed.rsvp)
click("Edit player pool")
typeIn("HH:MM","24:00")
click("Save pool")
assert(dialog and R.db.pools[5].time=="19:00")
typeIn("HH:MM","20:45")
typeIn("Full character name","mira blue-realm")
click("Add")
assert(lastToast=="Already in this pool.")
typeIn("Full character name","")
click("Save pool")
for offset=1,4 do
    R.SetWeek(R.Week(offset))
    click("Prepare teams  (7)")
    confirm()
    assert(R.PrepareWeek(R.db.week)==0)
    for id=1,7 do
        local t=team(id)
        assert(t.rsvp and not next(t.rsvp.replies) and not next(t.seats) and #t.bench==0)
    end
end

R.SetWeek(R.Week(1))
local t=team(5)
assert(t.date=="2026-12-31" and t.time=="20:45")
click("Adjust this date")
click("Remove",2)
click("Save this date")
assert(#t.rsvp.members==24 and #R.db.pools[5].members==25)
click("")
click("Prepare whisper")
assert(accept and drafts==0) -- same name on Hyjal B demands a decision
confirm()
local key="mira blue-realm"
local replies=t.rsvp.replies
assert(replies[key].status=="Prepared" and drafts==1)
click("")
assert(not action("Prepare whisper"))
click("Asked")
assert(replies[key].status=="Asked")
click("Adjust this date")
assert(not dialog.inputs["HH:MM"])
click("Cancel")
click("")
click("Undo status")
confirm()
assert(not replies[key] and R.LastContact(key) and drafts==1)
click("")
click("Available")
assert(replies[key].status=="Available" and not next(t.seats))
t.seats[1]={role="Tank"}
t.seats[3]={role="Healer",class="Shaman"}
click("")
click("Assign seat")
assert(t.seats[3].name=="Mira Blue-Realm" and not t.seats[3].here)
click("")
assert(not action("Assign seat"))
R.CloseModal()
click("To review")
click("")
click("Declined")
assert(replies["player 3"].status=="Declined")
click("Show everyone")
click(">")
click(">")
click(">")
click("",2)
click("Available")
click("",2)
click("Add to bench")
assert(t.bench[1].name=="Reserve 1" and not t.bench[1].here)
click("",3)
local stale=action("Asked")
R.CloseModal()
for offset=1,4 do
    R.SetWeek(R.Week(offset))
    for id=1,7 do
        local entry=team(id)
        if entry~=t then
            assert(not next(entry.rsvp.replies) and not next(entry.seats) and #entry.bench==0)
            if id==5 then assert(#entry.rsvp.members==25) end
        end
    end
end
stale()
assert(not replies["reserve 2"] and drafts==1)
R.SetWeek(R.Week(1))
team(6)
click("")
click("Available")
click("")
click("Assign seat")
assert(not next(R.Team().seats) and dialog) -- Hyjal A already holds that player
R.CloseModal()
R.SetWeek(R.Week(4))
local fresh=team(5)
click("Adjust this date")
click("Fri")
typeIn("HH:MM","21:55")
click("Remove",2)
click("Save this date")
assert(fresh.time=="21:55" and fresh.date=="2027-01-22" and #fresh.rsvp.members==24)
click("Adjust this date")
click("Add from pool")
click("Save this date")
assert(fresh.time=="21:55" and #fresh.rsvp.members==25)
for _, member in ipairs(fresh.rsvp.members) do
    fresh.rsvp.replies[R.Key(member.name)]={status="Available", at=R.Now()}
end
fresh.rsvp.replies["player 4"].status="Declined"
fresh.rsvp.replies["player 5"].status="Asked"
fresh.seats[6]={role="Tank"}
fresh.seats[7]={name="Existing member",here=true}
local sameDay=team(6)
sameDay.date=fresh.date
sameDay.seats[1]={name="Player 8"}
team(5)
click("Place available")
assert(R.Count(fresh)==1 and #fresh.bench==0)
confirm()
local assigned,present=R.Count(fresh)
assert(assigned==18 and present==1 and #fresh.bench==5)
assert(fresh.seats[1].name=="Mira Blue-Realm" and not fresh.seats[6].name and fresh.seats[7].here)
assert(not R.Find(fresh,"Player 4") and not R.Find(fresh,"Player 5") and not R.Find(fresh,"Player 8"))
click("Place available")
assert(not accept and R.Count(fresh)==18 and #fresh.bench==5)
assert(loadfile("RaidRecall/Roster.lua"))("RaidRecall",R)
local unavailable=fresh.seats[1]
R.Assign(fresh,1,nil)
R.roster.Record(fresh,unavailable,"Absent")
R.Render()
click("Place available")
if accept then confirm() end
assert(not R.Find(fresh,unavailable.name),"An old RSVP cannot override an absence")
R.roster.Record(fresh,unavailable,"Unknown")
R.Render()
click("Place available")
confirm()
assert(R.Find(fresh,unavailable.name)=="seat")
R.SetWeek(R.Week(3))
local batch=team(5)
batch.rsvp.replies["player 2"]={status="Available",at=R.Now()}
click("Mark asked")
assert(not action("Review selection"))
click("Select all pages")
click("",1)
click("Review selection")
assert(not batch.rsvp.replies["player 4"])
confirm()
local total=0
for _, record in pairs(batch.rsvp.replies) do if record.status=="Asked" then total=total+1 end end
assert(total==22 and not batch.rsvp.replies["player 3"] and not batch.rsvp.replies[key])
assert(batch.rsvp.replies["player 2"].status=="Available" and drafts==1)
R.SetWeek(R.Week(-1))
team(5)
click("Prepare this team")
click("")
assert(not action("Prepare whisper"))
print("Schedule OK: 28 independent runs, date locks, overlap, RSVP, undo, placement, stale action and past-week guards.")
