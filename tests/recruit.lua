-- Run with Lua 5.1 from the repository root. Fictional identities only.
local R = {C={}, L=function(s) return s end}
R.Raw=R.L
assert(loadfile("RaidRecall/Core.lua"))("RaidRecall",R)
assert(loadfile("RaidRecall/Recruit.lua"))("RaidRecall",R)
local week,now="2026-12-21",1797926400
function R.ThisWeek() return week end
function R.Now() return now end
date=os.date
R.Initialize({})
local function noop() end
local function frame(w,h) return {w=w,h=h,buttons={},input={},text={}} end
local function bounds(p,x,y,w,h)
    assert(x>=0 and y>=0 and x+w<=p.w and y+h<=p.h)
end
local main,modal,accept,window,toast
function R.Button(p,s,x,y,w,h,press)
    bounds(p,x,y,w,h)
    p.buttons[s]=press
    return {label={SetText=noop}}
end
function R.Panel(p,x,y,w,h)
    bounds(p,x,y,w,h)
    return frame(w,h)
end
R.Rule=R.Panel
function R.Art(p,_,x,y,w,h) return R.Panel(p,x,y,w,h) end
function R.Text(p,s,x,y,w,h)
    bounds(p,x,y,w,h)
    p.text[s]=true
    return {SetText=noop,SetWordWrap=noop}
end
function R.Input(p,value,x,y,w,h,hint,edit)
    bounds(p,x,y,w,h)
    p.input[hint]=edit
    return {SetScript=noop,SetMaxLetters=noop,SetMaxBytes=noop,SetFocus=noop,HighlightText=noop}
end
function R.Clear(p) p.buttons,p.input,p.text={},{},{} end
function R.NewWindow(_,w,h)
    window={body=frame(w,h),Show=function(self) self.visible=true end,
        Hide=function(self) self.visible=false self.hidden() end,
        HookScript=function(self,_,fn) self.hidden=fn end,
        IsShown=function(self) return self.visible end}
    return window
end
function R.Modal(_,w,h,build) modal=frame(w,h) build(modal) end
function R.CloseModal() modal=nil end
function R.Confirm(_,_,_,fn) R.CloseModal() accept=fn end
function R.Toast(s) toast=s end
function R.Render()
    main=frame(1040,420)
    R.views[R.db.page](main,R.Team())
end
function R.Changed() R.Render() R.RefreshDock() end
function R.Go(page,id) R.db.page,R.db.team=page,id R.Render() end
local function click(s,p) assert((p or modal or main).buttons[s],s)() end
local function confirm() local fn=assert(accept) accept=nil fn() end
local box,active,posts,attempts={text=""},nil,0,0
function box:GetText() return self.text end
function box:SetText(text) self.text=text end
function box:SetTellTarget(target) self.name=target end
function box:GetTellTarget() return self.name end
function box:SetChannelTarget(target) self.id=target end
function box:GetChannelTarget() return self.id end
function box:SetChatType(mode) self.mode=mode end
function box:GetChatType() return self.mode end
box.UpdateHeader=noop
DEFAULT_CHAT_FRAME={}
ChatFrameUtil={
    GetActiveWindow=function() return active end,
    ChooseBoxForSend=function() return box end,
    OpenChat=function() active=box return box end,
}
local zone,combat,member,disabled="Stormwind",false,false,false
function InCombatLockdown() return combat end
function GetRealZoneText() return zone end
function IsInGuild() return true end
function GetGuildInfo() return "Sample guild" end
function GetChannelList() return 5,"LookingForGroup",disabled,7,"Custom",false end
function GetChannelName(name) return name=="LookingForGroup" and 5 or 7 end
C_ChatInfo={
    GetChannelInfoFromIdentifier=function(id)
        return {channelType=id==5 and 1 or 3,localID=id,zoneChannelID=26,instanceID=1}
    end,
    SendChatMessage=function() posts=posts+1 end,
}
local name="Mira Amber-Example"
C_PartyInfo={CanInvite=function() return true end,InviteUnit=function(n) assert(n==name) attempts=attempts+1 end}
function IsInRaid() return false end
function GetNumGroupMembers() return member and 2 or 0 end
function GetUnitName(token) return token=="player" and "Leader Example" or name end
function issecretvalue(v) return v=="restricted" end
assert(not R.PrepareChat("WHISPER","restricted","Hi"))
assert(not R.PrepareChat("WHISPER",name,"/invite Other"))
assert(not R.PrepareChat("WHISPER",name,"Hello\nworld"))
assert(not R.PrepareChat("CHANNEL",5,"Hello"))
box.text="Existing"
assert(not R.PrepareChat("WHISPER",name,"Hi") and box.text=="Existing")
box.text=""
combat=true
assert(not R.PrepareChat("WHISPER",name,"Hi"))
combat=false
assert(R.PrepareChat("WHISPER",name,"Hi") and box.name==name and box.text=="Hi")
active,box.text=nil,""

R.Go("recruit",7)
local t=R.Team()
assert(not next(t.draft),"visiting a tab must not lock the schedule")
for j=1,39 do R.Assign(t,j,{name="Player "..j}) end
R.Assign(t,40,{role="Healer",class="Shaman",spec="Restoration"})
R.Changed()
main.input["Your public announcement"]("Healer wanted")
click("Detach")
assert(window.visible and t.draft[40].text=="Healer wanted")
R.Go("recruit",6)
assert(not next(R.Team().draft))
local function review()
    click("Review announcement",window.body)
    assert(not modal.buttons["7. Custom"])
    click("5. LookingForGroup")
end
review()
zone="Elwynn"
click("Open in chat")
assert(not active and not t.draft[40].at)
review()
disabled=true
click("Open in chat")
assert(not active and not t.draft[40].at)
disabled=false
review()
click("Open in chat")
assert(active and box.mode=="CHANNEL" and box.id==5 and box.text=="Healer wanted")
active,box.text=nil,""
review()
click("Prepare again")
assert(not active and toast=="Just prepared. Review your chat first.")
R.CloseModal()
now=now+30
R.Go("recruit",7)
R.Initialize(R.db)
R.Render()
assert(t.draft[40].text=="Healer wanted" and t.recruitSeat==40)

local past=R.GetWeek(R.Week(-1)).teams[5]
local guest={name=name,role="Healer",class="Shaman",spec="Restoration",guest=true}
assert(not R.Remember(past,guest))
guest.here=true
local g=R.Remember(past,guest)
R.Remember(past,guest)
assert(#g.visits==1)
R.ForgetVisit(past,name)
assert(not R.db.guests[R.Key(name)])
g=R.Remember(past,guest)
g.trusted=true
R.Changed()
click(name)
click("Whisper")
modal.input[""]("Private invitation")
click("Open whisper")
assert(box.mode=="WHISPER" and box.name==name and box.text=="Private invitation")
active,box.text=nil,""
assert(R.LastContact(name).kind=="Whisper")
for _,v in pairs(t.contacts[R.Key(name)]) do assert(v~="Private invitation") end
click(name)
click("Live invite")
confirm()
assert(attempts==0)
now=now+30
member=true
click(name)
click("Live invite")
confirm()
assert(attempts==0)
UNKNOWNOBJECT="Unknown"
local readName=GetUnitName
GetUnitName=function(token) return token=="player" and "Leader Example" or UNKNOWNOBJECT end
click(name)
click("Live invite")
confirm()
assert(attempts==0,"temporary names must block invitations")
GetUnitName=readName
member=false
click(name)
click("Live invite")
confirm()
assert(attempts==1)
click(name)
click("Available")
click("Assign seat")
confirm()
assert(t.seats[40].name==name and not t.seats[40].here and not t.draft[40])
assert(not window.body.buttons["Review announcement"])
assert(t.contacts[R.Key(name)].state=="Assigned")
R.Assign(t,40,nil)
R.Changed()
assert(t.seats[40].role=="Healer" and not t.draft[40])
assert(t.contacts[R.Key(name)].state~="Assigned" and R.LastContact(name))
R.db.history[R.Key(name)]={{name=name,id=t.id,date=t.date,status="Absent"}}
click(name)
click("Assign seat")
assert(not accept and not t.seats[40].name)
R.CloseModal()
R.db.history[R.Key(name)]=nil
assert(not window.body.buttons["Review announcement"])
now=now+30
click("Review announcement")
click("5. LookingForGroup")
week=R.Week(1)
click("Open in chat")
assert(not active and posts==0)
R.Go("guests",6)
click(name)
click("Remove from guest book")
confirm()
assert(not R.db.guests[R.Key(name)] and R.LastContact(name))
print("Recruit: chat, routing, stale drafts, contacts, visits, membership and assignment passed.")
