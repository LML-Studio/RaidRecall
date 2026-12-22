-- Offline UI contract harness. The renderer is deliberately smaller than FrameXML.
local UI, frames, audio, settings = {}, {}, {}, {}
local function noop() end
local function make(kind,name,parent,layer)
    local v=setmetatable({parent=parent or UIParent,kind=kind,layer=layer or "ARTWORK",scripts={},shown=true,scale=1,alpha=1,level=parent and parent.level+1 or 0}, {__index=UI})
    frames[#frames+1]=v
    if name then _G[name]=v end
    return v
end
function UI:CreateTexture(_,layer) return make("Texture",nil,self,layer) end
function UI:CreateFontString(_,layer) return make("Text",nil,self,layer) end
function UI:SetSize(w,h) self.w,self.h=w,h end
function UI:SetWidth(w) self.w=w end
function UI:SetHeight(h) self.h=h end
function UI:GetWidth() return self.w or self.parent:GetWidth() end
function UI:GetHeight() return self.h or self.parent:GetHeight() end
function UI:SetPoint(k,p,rel,x,y)
    self.x,self.y=x or 0,-(y or 0)
    self.anchor=k
end
function UI:SetAllPoints() self.anchor="ALL" end
function UI:GetLeft() return self.x or 0 end
function UI:GetTop() return self:GetHeight() end
function UI:GetCenter() return self:GetWidth()/2,self:GetHeight()/2 end
function UI:SetFrameStrata(s) self.strata=s end
function UI:SetScale(s) self.scale=s end
function UI:GetScale() return self.scale end
function UI:GetEffectiveScale() return self.scale*(self.parent and self.parent:GetEffectiveScale() or 1) end
function UI:SetText(s) self.text=s self:run("OnTextChanged",false) end
function UI:GetText() return self.text end
function UI:SetFont(_,s) self.size=s return true end
function UI:SetJustifyH(j) self.align=j end
function UI:SetWordWrap(v) self.wrap=v end
function UI:SetVertexColor(...) self.rgb={...} end
function UI:SetColorTexture(r,g,b,a) self.rgb={r,g,b} self.alpha=a end
UI.SetTextColor=UI.SetVertexColor
function UI:SetBlendMode(m) self.blend=m end
function UI:SetTexCoord(u,v,t,b) self.uv={u,v,t,b} end
function UI:SetTexture(path) self.image=path:match("([^\\]+)$") end
function UI:SetAlpha(a) self.alpha=a end
function UI:SetScript(k,fn) self.scripts[k]=fn end
function UI:GetScript(k) return self.scripts[k] end
function UI:HookScript(k,fn)
    local old=self.scripts[k]
    self.scripts[k]=function(...) if old then old(...) end fn(...) end
end
function UI:run(k,...) if self.scripts[k] then self.scripts[k](self,...) end end
function UI:IsShown() return self.shown end
function UI:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
function UI:Hide() if self.shown then self.shown=false self:run("OnHide") end end
function UI:Show() if not self.shown then self.shown=true self:run("OnShow") end end
function UI:SetShown(v) if v then self:Show() else self:Hide() end end
function UI:IsMouseOver() return self.over end
function UI:SetFocus() self.focus=true end
function UI:ClearFocus() self.focus=false end
function UI:SetMaxLetters(n) self.max=n end
function UI:SetMaxBytes(n) self.bytes=n end
for s in ("Raise Enable SetMovable SetClampedToScreen EnableMouse EnableMouseWheel RegisterForDrag RegisterForClicks RegisterEvent UnregisterEvent SetAutoFocus SetTextInsets SetMultiLine SetFontObject SetCursorPosition HighlightText ClearAllPoints SetShadowColor SetShadowOffset SetJustifyV StartMoving StopMovingOrSizing SetClipsChildren SetScrollChild SetVerticalScroll"):gmatch("%S+") do UI[s]=noop end
UIParent=make("Frame")
UIParent:SetSize(1440,900)
SlashCmdList,UISpecialFrames={},{}
CreateFrame=make
STANDARD_TEXT_FONT="Test"
Settings={RegisterCanvasLayoutCategory=function(p,n) settings.panel=p return n end,RegisterAddOnCategory=function(c) settings.name=c end}
GetLocale=function() return "frFR" end
GetTime=function() return #audio+1 end
PlaySoundFile=function(file) audio[#audio+1]=file end
local mx,my=30,70
GetCursorPosition=function() return mx,my end
time,date=os.time,os.date
GetServerTime=function() return 1797926400 end
C_DateAndTime={GetCurrentCalendarTime=function() return {weekday=3,monthDay=22,month=12,year=2026} end}
IsInGuild=function() return false end
local R={}
for line in io.lines("RaidRecall/RaidRecall.toc") do
    local f=line:match("^([%w]+%.lua)")
    if f then assert(loadfile("RaidRecall/"..f))("RaidRecall",R) end
end
local function check(frame,name)
    if frame.kind=="Button" and frame.label and frame.label.text==name and frame:IsVisible() then return frame end
end
local function find(name)
    for _,v in ipairs(frames) do
        if check(v,name) then
            local parent=v
            while parent and parent.strata~="FULLSCREEN_DIALOG" do parent=parent.parent end
            if not R.HasModal() or parent then return v end
        end
    end
    error("Missing button "..name)
end
local function press(name) find(name):run("OnClick","LeftButton") end
local function render(tag,live)
    for _,v in ipairs(frames) do
        if v.strata=="TOOLTIP" then
            if live and v==R.main.notice then
                assert(v:IsShown() and v.parent==R.main and v.y>=R.main.content.y+430 and v.y+v.h<R.main:GetHeight() and v.x+v.w<R.main.buildLabel.x)
            elseif not live then v:run("OnUpdate",4) end
        end
    end
    if live then assert(R.main.notice and R.main.notice:IsShown()) end
    if capture then capture(tag,frames) end
end
frames[2]:run("OnEvent","ADDON_LOADED","Unrelated")
assert(not R.db)
frames[2]:run("OnEvent","ADDON_LOADED","RaidRecall")
assert(settings.name=="Raid Recall" and SLASH_RAIDRECALL1=="/raidrecall" and not SLASH_RAIDRECALL2)
assert(R.Date("2024-03-01",-1)=="2024-02-29" and R.Date("2026-12-31",1)=="2027-01-01")
assert(R.Week(2)=="2027-01-04" and R.db.week=="2026-12-21")
assert(R.Readable(R.db) and not R.Readable({schema=2}) and not R.Readable({weeks={bad=false}}))
assert(R.Clean("漢字",5)=="漢" and R.Key(" A B ")=="a b")
SlashCmdList.RAIDRECALL()
assert(R.main:IsShown() and R.db.page=="week" and #audio==1)
render("first")
local week=R.GetWeek(R.db.week)
assert(#week.teams==7)
for i,t in ipairs(week.teams) do
    assert(R.Count(t)==0 and #t.bench==0)
    local function player(j)
        return {name=({"Sora","Aela","Tarin","Oren","Nori","Kira","Eris"})[i].." "..({"Stone","Dawn","River","Birch","Lark","Vale","Snow","Wolf","Grey","Moon"})[(j-1)%10+1]..(j>10 and " "..j or ""),
        role=j<=2 and "Tank" or j<=5 and "Healer" or "DPS",here=j%7~=0}
    end
    local wanted=({10,9,10,8,20,18,39})[i]
    for j=1,wanted do assert(R.Assign(t,j,player(j))) end
    if i==2 then R.Assign(t,10,{role="Ranged DPS"}) end
    if i==4 or i==6 then
        R.Assign(t,wanted+1,{role="Tank"})
        R.Assign(t,wanted+2,{role="Healer"})
    end
    if i==7 then R.Assign(t,40,{role="Healer",class="Shaman",spec="Restoration"}) end
    if i==5 then
        for j=1,5 do t.bench[j]=player(20+j) end
        local list={}
        for j=1,25 do list[j]=player(j) list[j].reserve=j>20 end
        R.db.pools[5]={day=3,time="19:30",members=list}
    end
end
press("Ledger")
render("ledger")
press("Standards")
render("home")
local banner
for _,f in ipairs(frames) do if f.hero and f:IsVisible() and f.hero.image=="Raid2.tga" then banner=f end end
assert(banner)
banner:run("OnEnter")
banner:run("OnUpdate",.14)
render("hover1")
local x=banner.spark.x
mx=298
banner:run("OnUpdate",.2)
assert(x~=banner.spark.x and banner.glow.blend=="ADD" and #banner.motes==5)
render("hover2")
banner:run("OnLeave")
assert(not banner.glow.shown and not banner:GetScript("OnUpdate"))
R.db.settings.still=true
banner:run("OnEnter")
assert(not banner:GetScript("OnUpdate") and banner.edge.shown)
banner:run("OnLeave")
R.db.settings.still=false
banner:run("OnMouseDown")
assert(banner.pressed:IsShown())
render("pressed")
banner:run("OnMouseUp")
assert(not banner.pressed:IsShown())
banner:run("OnClick","LeftButton")
assert(R.db.team==6 and R.db.page=="roster")
render("roster")
local checked=find("In")
local before=table.concat(checked.label.rgb,",")
checked:run("OnEnter") checked:run("OnLeave")
assert(before==table.concat(checked.label.rgb,","),"Hover must restore attendance color")
press("Paste list")
assert(RaidRecallDialog:IsVisible())
render("paste")
R.CloseModal()
find("+  Tank"):run("OnClick","LeftButton")
local fields=RaidRecallDialog.body.fieldOrder
assert(#fields>=3)
fields[1]:run("OnTabPressed")
assert(fields[2].focus)
R.CloseModal()
press("Upcoming")
R.Go("schedule",5)
press("Prepare this team")
render("schedule")
press("Bench")
render("bench")
R.Go("recruit",6)
local input=R.main.content.fieldOrder[1]
input:SetText("Hyjal needs a tank")
input:run("OnTextChanged",true)
local prior=R.GetWeek(R.Week(-1)).teams[5]
local guest={name="Sela Ash",guest=true,here=true,role="Healer",spec="Restoration",class="Shaman"}
R.Remember(prior,guest).trusted=true
R.RecordContact(prior,guest.name,"Whisper")
R.Go("roster",7)
render("forty")
press("Recruitment")
assert(R.Team().recruitSeat==40)
input=R.main.content.fieldOrder[1]
input:SetText("Onyxia · Friday, 19:00 · Looking for a Restoration Shaman. Whisper for details.")
input:run("OnTextChanged",true)
R.Initialize(RaidRecallDB)
R.Go("week")
render("resume")
press("Resume recruitment")
assert(R.Team().id==7 and R.Team().recruitSeat==40 and R.main.content.fieldOrder[1]:GetText():find("Onyxia"))
render("recruit")
press("Sela Ash")
assert(find("Whisper") and find("Live invite") and find("Assign seat"))
render("profile")
R.CloseModal()
press("Detach")
assert(RaidRecallRecruitDock:IsShown() and not R.main:IsShown())
R.Go("week",1)
assert(not R.main:IsShown() and RaidRecallRecruitDock:IsShown())
render("mini")
press("Review announcement")
assert(RaidRecallDialog:IsShown() and not R.main:IsShown())
R.CloseModal()
R.Changed()
assert(not R.main:IsShown())
press("Planner")
assert(R.main:IsShown() and R.db.team==7 and R.db.page=="recruit" and not RaidRecallRecruitDock:IsShown())
press("Detach")
RaidRecall_Toggle()
press("Sela Ash")
press("Assign seat")
assert(RaidRecallDialog:IsShown())
press("Assign seat")
assert(week.teams[6].draft[19].text=="Hyjal needs a tank")
assert(select(2,R.Count(R.Team()))==34)
assert(R.Count(R.Team())==40 and not R.Team().draft[40])
assert(not RaidRecallRecruitDock:IsShown())
assert(R.main.seal:IsShown())
R.main.seal:run("OnUpdate",.23)
render("closed")
R.main.seal:run("OnUpdate",4)
R.Render()
assert(not R.main.seal:IsShown() and not R.main.seal:GetScript("OnUpdate"))
RaidRecallRecruitDock:Hide()
assert(R.Assign(R.Team(),40,{role="Healer",spec="Restoration",class="Shaman"}))
R.Go("guests")
render("guests")
UIParent:SetSize(840,532)
R.Align()
R.db.settings.still=true
R.Go("recruit")
press("Sela Ash")
press("Assign seat")
press("Assign seat")
assert(R.main.seal:IsShown() and R.main.seal.alpha==1 and R.Count(R.Team())==40)
render("still",true)
R.main.seal:run("OnUpdate",3)
assert(not R.main.seal:IsShown())
R.Assign(R.Team(),40,{role="Healer",spec="Restoration",class="Shaman"})
R.Go("roster")
press("+  Restoration Shaman")
RaidRecallDialog.body.fieldOrder[1]:SetText("Ena North")
press("Save")
assert(R.main.seal:IsShown() and R.main.seal.alpha==1)
render("stillRoster",true)
for _,locale in ipairs({"frFR","esES"}) do
    R.main.seal:run("OnUpdate",3)
    R.Assign(R.Team(),40,{role="Healer",spec="Restoration",class="Shaman"})
    R.db.settings.locale=locale
    R.Render()
    R.Assign(R.Team(),40,{name="Ena North",role="Healer",spec="Restoration",class="Shaman"})
    R.Render()
    local seal=R.main.seal
    assert(seal:IsShown() and seal.x+seal.text.x+seal.text.w<R.main.notice.x and seal.y+seal.h<R.main:GetHeight())
    render("seal"..locale)
end
R.db.settings.locale="enUS"
R.Render()
UIParent:SetSize(1440,900)
R.Align()
R.main.seal:run("OnUpdate",3)
R.Assign(R.Team(),40,{role="Healer",spec="Restoration",class="Shaman"})
R.db.settings.still=false
press("Settings")
render("settings")
R.Go("week")
local function cycle()
    for i=1,7 do
        for _,name in ipairs({"week","roster","schedule","bench","guests","recruit","settings"}) do
            R.Go(name,i)
            assert(R.db.team==i and R.db.page==name)
        end
    end
end
cycle()
local count=#frames
cycle()
assert(#frames==count,"Unbounded frame creation")
for _,entry in ipairs(R.languages) do
    R.db.settings.locale=entry[1]
    cycle()
    R.Go("week")
    if entry[1]=="frFR" then render("french") end
end
R.db.settings.locale="enUS"
R.Render()
assert(R.Key("汉字 Élan МИР")=="汉字 élan мир")
R.db.settings.mute=true
local silent=#audio
press("Settings")
assert(silent==#audio)
R.db.settings.mute=nil
local old=R.main:GetScale()
find("-"):run("OnClick","LeftButton")
assert(R.main:GetScale()<old)
R.Align(true)
assert(R.main:GetScale()==1)
UIParent:SetSize(840,532)
R.Align()
assert(R.main:GetScale()*R.main:GetWidth()<840)
R.Go("week")
render("compact")
for _,id in ipairs({2,4}) do
    R.Go("recruit",id)
    local box=R.main.content.fieldOrder[1]
    box:SetText("Draft "..id)
    box:run("OnTextChanged",true)
end
R.Initialize(RaidRecallDB)
R.Go("week")
local barrow=R.main.content.rrPool.panel[1]
local foot=barrow.rrPool.button[6]
assert(foot.rrPool.text[2].text:find("Resume D"))
foot:run("OnClick","LeftButton")
assert(R.db.team==4 and R.Team().recruitSeat==9)
R.Go("week")
press("Resume recruitment")
assert(R.db.team==4 and R.Team().recruitSeat==9)
RaidRecall_Toggle()
for _,v in ipairs(frames) do
    assert(not (v:IsVisible() and v:GetScript("OnUpdate") and v.kind=="Button"))
end
R.SetWeek(R.Week(1))
assert(R.Count(R.Team())==0)
R.Initialize(RaidRecallDB)
assert(R.db.week==R.Week(1))
C_DateAndTime.GetCurrentCalendarTime=function() return {weekday=2,monthDay=4,month=1,year=2027} end
R.Initialize(RaidRecallDB)
assert(R.db.week==R.ThisWeek() and R.db.page=="week" and R.Count(R.Team())==0)
local now=R.Team()
now.draft[1]={at=888,text="A",key=now.date.."/"..now.time.."/1///"}
assert(not R.Readable(R.db))
now.draft[1]=nil
R.db.guests.rio={name="Rio",trusted=true,visits={3}}
assert(not R.Readable(R.db))
R.db.guests.rio=nil
now.seats[1]={role="Healer",class={}}
assert(not R.Readable(R.db))
now.seats[1]=nil
assert(R.Readable(R.db))
print("Planner passed: lifecycle, motion, dock, calendar, pooled frames, locales, settings and recovery.")

-- A local preview can test both sides of an application without network
-- authority. The live plan, calendar, guild chat and guild policy stay put.
do
    local G=R.Guild
    local initial=R.db
    R.Show()
    assert(R.db.settings.noReferrals and not G.dev and not G.previewMember)
    R.Preview("member")
    assert(not G.dev and R.db==initial)
    RaidRecallLocalPreview=true
    R.Go("settings")
    press("Start preview")
    assert(G.dev and G.previewMember and R.db~=initial and R.db.team==5)
    assert(not G.Manage(5) and not G.Can(5) and not G.Data())
    assert(not G.Send("Q",{}) and not G.CheckVersions() and not G.RequestSync())
    assert(not R.PrepareChat("WHISPER","River Bell","test") and not R.roster.Snapshot())
    for _,v in ipairs({"week","schedule","roster","recruit","bench","guests"}) do
        R.Go(v,5)
        assert(R.db.page=="community" and not pcall(find,"Recruitment"))
    end
    local function previewWindow()
        local originalScale=initial.windows.main.scale
        local previous=R.main:GetScale()
        press("-")
        assert(R.main:GetScale()<previous and initial.windows.main.scale==originalScale)
        R.main.grip:run("OnDragStart")
        R.main.grip:run("OnDragStop")
        assert(R.db.windows.main.x and R.db.windows.main~=initial.windows.main)
        R.Align(true)
    end
    previewWindow()
    render("member")
    -- Physical footprint stays consistent when the global UI scale changes.
    local lw,lh=UIParent:GetWidth(),UIParent:GetHeight()
    local savedWindow=R.db.windows.main
    R.db.windows.main={}
    for _,height in ipairs({1080,1440,2160}) do
        local pixels=height*16/9
        GetPhysicalScreenSize=function() return pixels,height end
        local previousWidth
        for _,scale in ipairs({.64,1,1.35,1.875}) do
            UIParent:SetSize(pixels/scale,height/scale)
            UIParent:SetScale(scale)
            R.Align()
            local width=R.main:GetWidth()*R.main:GetEffectiveScale()
            assert(width<pixels*.54 and width>pixels*.36)
            if previousWidth then assert(math.abs(width-previousWidth)<1) end
            previousWidth=width
            if scale==1 then render("member"..height) end
            for i=1,30 do press("-") end
            assert(R.main:GetWidth()*R.main:GetEffectiveScale()>=width*.799)
            R.Align(true)
        end
    end
    GetPhysicalScreenSize=nil
    UIParent:SetSize(lw,lh)
    UIParent:SetScale(1)
    R.db.windows.main=savedWindow
    R.Align()
    press("Restoration Shaman  /  Healer")
    render("signup")
    R.CloseModal()
    UIParent:SetSize(3840,2160)
    R.Align()
    press("Restoration Shaman  /  Healer")
    local box=RaidRecallDialog.body.fieldOrder[1]
    local text=box:GetText()
    local canvas=RaidRecallDialog.canvas
    for _,dims in ipairs({{3840,2160},{840,532},{1920,1080}}) do
        UIParent:SetSize(dims[1],dims[2])
        frames[2]:run("OnEvent","UI_SCALE_CHANGED")
        assert(canvas:GetWidth()*canvas:GetScale()<dims[1] and canvas:GetHeight()*canvas:GetScale()<dims[2])
        assert(R.HasModal() and RaidRecallDialog.body.fieldOrder[1]==box and box:GetText()==text)
    end
    UIParent:SetSize(lw,lh)
    R.Align()
    press("Core")
    press("Send signup")
    assert(R.Team().response.status=="Received")
    press("Tank")
    for _,v in ipairs(frames) do
        if v:IsVisible() and v.kind=="EditBox" then assert(v:GetText()=="","stale signup field") end
    end
    press("Cancel")
    press("Leader preview")
    assert(G.Manage(5) and not G.Can(5) and not G.IsGM())
    assert(R.main.content.rrPool.button[5].rrPool.text[3].text=="2 open")
    previewWindow()
    render("leader")
    press("Signups   1")
    render("applications")
    press("Core")
    press("Cancel")
    assert(R.HasModal())
    press("Core")
    press("Core")
    assert(R.Team().response.status=="Core" and R.Team().seats[20].name=="River Bell")
    press("Update board")
    press("Update board")
    assert(R.Team().sample.planned==19)
    press("Member preview")
    assert(R.Team().response.status=="Core")
    assert(R.main.content.rrPool.button[5].rrPool.text[3].text=="1 open")
    R.db.settings.locale="frFR"
    R.Render()
    render("acceptedFR")
    R.db.settings.locale="enUS"
    R.Render()
    press("Exit preview")
    assert(not G.dev and R.db==initial and R.db==RaidRecallDB and R.Count(R.Team())==0)
    assert(not R.Team().sample and not R.Team().response)
    RaidRecallLocalPreview=nil
    IsInGuild=function() return true end
    G.Refresh()
    assert(G.Mode()=="unknown" and not G.Manage(1))
    R.Go("roster",1)
    assert(R.db.page=="community")
    NameUtil={GetUnmodifiedUnitFullName=function() return "Aster Vale" end}
    GetRealmID=function() return 32 end
    GetGuildInfo=function() return "Echo Watch" end
    local members={{"Aster Vale","Guild master",0},{"Mira Dawn","Raid officers",1},{"River Bell","Raider",2}}
    GetNumGuildMembers=function() return #members end
    GetGuildRosterInfo=function(i)
        local r=members[i]
        return r[1],r[2],r[3],nil,nil,nil,nil,nil,r.offline~=true
    end
    local expiry,delivery=nil,{}
    C_Timer={After=function(delay,fn)
        if delay==60 then expiry=fn elseif delay==.2 then delivery[#delivery+1]=fn end
    end}
    local function drain()
        while #delivery>0 do table.remove(delivery,1)() end
    end
    C_ChatInfo={RegisterAddonMessagePrefix=function() return true end,SendAddonMessage=function() return 0 end}
    G.Init()
    assert(G.Mode()=="guild" and G.IsGM() and G.Manage(2))
    R.Go("community",5)
    render("unpublished")
    press("Permissions")
    press("Raid officers")
    render("permissions")
    press("Save permissions")
    assert(G.Can(5,"Mira Dawn") and not G.Can(6,"Mira Dawn") and not G.Can(5,"River Bell"))
    press("Check versions")
    drain()
    assert(expiry==nil,"opening cached results must not request a version")
    press("Refresh")
    drain()
    local ts=GetServerTime()
    G.OnPacket("W",{tostring(ts),"2.0"},"Mira Dawn","WHISPER")
    G.OnPacket("W",{tostring(ts),"1.5"},"River Bell","WHISPER")
    members[2].offline=true
    G.Refresh()
    local h=G.VersionHistory(false)["mira dawn"]
    assert(h.version=="2.0" and h.at==ts and h.status=="Verified")
    GetServerTime=function() return ts+600 end
    expiry()
    press("Refresh")
    drain()
    GetServerTime=function() return ts+661 end
    expiry()
    assert(G.VersionHistory(false)["river bell"].status=="No reply")
    assert(G.VersionHistory(false)["river bell"].version=="1.5")
    assert(G.VersionHistory(false)["mira dawn"].version=="2.0")
    render("versions")
    R.CloseModal()
    R.db.settings.locale="frFR"
    R.Render()
    press(R.L("Check versions"))
    render("versionsFR")
    R.CloseModal()
    R.db.settings.locale="enUS"
    R.Render()
    press("Check versions")
    press("Guild reminder")
    assert(R.HasModal())
    R.CloseModal()
    for i=1,18 do R.Assign(R.Team(),i,{name="Raider "..i,role="DPS",here=i<=14}) end
    R.Assign(R.Team(),19,{role="Tank"})
    R.Assign(R.Team(),20,{role="Healer",class="Shaman",spec="Restoration"})
    press("Publish")
    press("Publish")
    assert(G.Board(R.db.week,5) and not G.Board(R.db.week,5).referrals)
    G.SetPolicy(5,{},{[R.Key("Mira Dawn")]=true})
    NameUtil.GetUnmodifiedUnitFullName=function() return "Mira Dawn" end
    G.Refresh()
    assert(G.Manage(5) and not G.Manage(1))
    R.Go("roster",5)
    assert(R.db.page=="roster")
    R.Go("roster",1)
    assert(R.db.page=="community" and not pcall(find,"Manage team"))
    R.Go("week",5)
    assert(R.db.page=="community")
    R.Go("roster",5)
    R.Modal("Test",230,50,function() end)
    NameUtil.GetUnmodifiedUnitFullName=function() return "River Bell" end
    G.Refresh()
    assert(not R.HasModal() and not G.Manage(5) and R.db.page=="community")
    assert(not pcall(find,"Permissions") and not pcall(find,"Manage team"))
    render("applicant")
    press("Sign up")
    press("Bench")
    press("Send signup")
    local shared=G.Board(R.db.week,5)
    assert(G.Mine(shared).status=="Queued")
    assert(R.Readable(R.db) and not R.Readable({guilds={bad={board=false}}}))
    local originalNeeds=shared.needs
    shared.needs=false
    assert(not R.Readable(R.db))
    shared.needs=originalNeeds
    assert(R.Readable(R.db))
    press("Settings")
    local function toggleReferrals(state)
        for _,b in ipairs(frames) do
            if b.kind=="Button" and b.tip=="Dungeon referrals" and b:IsVisible() then
                assert(b.rrPool.text[2].text==state)
                b:run("OnClick","LeftButton")
                return
            end
        end
        error("Missing referral toggle")
    end
    toggleReferrals("Off")
    assert(not R.db.settings.noReferrals)
    toggleReferrals("On")
    assert(R.db.settings.noReferrals)
    R.Go("community",5)
    for _,entry in ipairs(R.languages) do
        R.db.settings.locale=entry[1]
        R.Render()
        if entry[1]=="frFR" then render("memberFR") end
    end
    R.db.settings.locale="enUS"
    R.Render()
    press("My signup")
    G.OnPacket("B",{R.db.week,"5",tostring(shared.rev+1)},"Aster Vale","GUILD")
    assert(not G.Board(R.db.week,5))
    press("Send signup")
    press("Cancel")
    assert(not pcall(find,"Sign up") and not pcall(find,"My signup"))
    render("emptyMember")
    print("Guild UI passed: dual preview, role boundaries, approval, version evidence, stale posts and recovery.")
end
