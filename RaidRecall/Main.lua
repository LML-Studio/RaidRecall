local addon,R = ...
local L,C=R.L,R.C
local pages={{"week","Raid week",142},{"schedule","Upcoming",148},{"roster","Roster",126},{"recruit","Recruitment",167},{"bench","Bench",116},{"guests","Trusted PUGs",175},{"settings","Settings",130}}
local G=R.Guild
local member={{"community","Raid board",246},{"settings","Settings",164}}
local leader={{"community","Raid board",131},{"week","Raid week",115},{"schedule","Upcoming",121},{"roster","Roster",105},{"recruit","Recruitment",150},{"bench","Bench",99},{"guests","Trusted PUGs",153},{"settings","Settings",118}}
local accent={"c3a7ff","7ce4d3","ffac72"}
local days={"Mon","Tue","Wed","Thu","Fri","Sat","Sun"}
local first={1,5,7}
local size={4,2,1}
local function teams() return R.db.weeks[R.db.week].teams end
local function dateLabel(t)
    for i=0,6 do
        if R.Date(R.db.week,i)==t.date then return L(days[i+1]).." "..t.date:sub(-2).."   "..t.time end
    end
    return t.date.." "..t.time
end
local function openingCount(n)
    if n==1 and L("open")=="libres" then return "1 libre" end
    return n.." "..L("open")
end
local function needs(t)
    local n,here,open=R.Count(t)
    local detail,targets={},{}
    local draft
    for i=1,t.cap do
        local s=t.seats[i]
        if not (s and s.name) then
            local text=R.Label(s)
            if text~=L("Open seat") then
                if not targets[text] then detail[#detail+1]=text end
                targets[text]=(targets[text] or 0)+1
            end
            if t.draft[i] and (not draft or i==t.recruitSeat) then draft=i end
        end
    end
    for j,text in ipairs(detail) do
        if targets[text]>1 then detail[j]=targets[text].."x "..text end
    end
    return n,here,open,open==0 and L("Full") or #detail>0 and table.concat(detail," + ") or openingCount(open),draft
end
local function enterTeam(id,page,seat)
    R.seat=seat
    R.Go(page,id,seat)
end
local function meter(p,x,y,w,filled,capacity,color)
    R.Rule(p,x,y,w,3,C.muted,.16)
    if filled>0 then R.Rule(p,x,y,math.max(1,w*filled/capacity),3,color,.84) end
    for i=5,capacity-1,5 do R.Rule(p,x+math.floor(w*i/capacity),y,1,3,C.ink,1) end
end
local function standards(p)
    -- Read each raid down one shared set of columns. The artwork also
    -- takes you straight back to the most recent unfinished composition.
    for j,heading in ipairs({"Team","Server time","Planned","Present","Bench","Open seats"}) do
        R.Text(p,heading,({12,345,504,665,745,819})[j],0,({235,148,149,73,66,191})[j],25,12,C.muted,j==6 and "RIGHT" or "LEFT")
    end
    local y=28
    for r=1,3 do
        local rowHeight=({42,49,68})[r]
        local height=size[r]*rowHeight
        local col=R.Panel(p,0,y,1040,height,"0a1a28",.56)
        local group,slots,bench,focus,draft=first[r],0,0
        for i=0,size[r]-1 do
            local t=teams()[group+i]
            local n,here,open,detail,saved=needs(t)
            local id=t.id
            slots,bench=slots+open,bench+#t.bench
            if open>0 and (not focus or saved and (not draft or R.db.weeks[R.db.week].resume==id)) then
                focus,draft=id,saved
            end
            local row=R.Button(col,"",258,i*rowHeight,782,rowHeight,function() enterTeam(id,"roster") end,
                "row",R.Title(t).."   "..dateLabel(t).."\n"..detail)
            if i>0 then R.Rule(row,13,0,753,1,C.muted,.13) end
            R.Text(row,t.letter,23,0,27,rowHeight,15,accent[r])
            R.Text(row,dateLabel(t),87,0,152,rowHeight,13,C.light)
            R.Text(row,n.."/"..t.cap,246,0,54,rowHeight,14,C.light)
            meter(row,304,math.floor(rowHeight/2),68,n,t.cap,accent[r])
            R.Text(row,here,411,0,54,rowHeight,14,here>0 and C.light or C.muted)
            R.Text(row,#t.bench,491,0,54,rowHeight,14,C.muted)
            if open==0 then R.Art(row,"Seal",641,(rowHeight-17)/2,17,17) end
            R.Text(row,detail,open==0 and 660 or 549,0,open==0 and 92 or 203,rowHeight,13,open==0 and C.green or C.gold,"RIGHT")
            R.Text(row,">",758,0,18,rowHeight,12,C.muted,"RIGHT")
        end
        local target=focus or group
        local h=height-25
        local hero=R.Button(col,"",0,0,258,h,function() enterTeam(target,"roster") end,"row",R.Title(teams()[target]))
        hero.light=accent[r]
        hero.hero=R.Art(hero,"Raid"..r,0,0,258,h)
        R.Art(hero,"Shade",0,0,258,h)
        R.Text(hero,R.raids[r],14,h-36,232,32,r==3 and 17 or 19,C.light)
        local foot=R.Button(col,"",0,h,258,25,function() enterTeam(target,slots==0 and "bench" or "recruit",draft) end,"row",
            slots==0 and "Review bench" or "Recruitment")
        R.Text(foot,bench.." "..L("on bench"),12,0,93,25,12,C.muted)
        R.Text(foot,(draft and L("Resume").." "..teams()[target].letter.."   " or "")..(slots==0 and L("Full") or openingCount(slots)).."   >",105,0,143,25,12,slots==0 and C.green or accent[r],"RIGHT")
        R.Rule(col,0,0,2,height,accent[r],.9)
        y=y+height+6
    end
end
local function ledger(p)
    local sorted={}
    for _,t in ipairs(teams()) do sorted[#sorted+1]=t end
    table.sort(sorted,function(a,b) return a.date..a.time..a.id < b.date..b.time..b.id end)
    local xs={12,229,394,490,585,680}
    for i,title in ipairs({"Team","Server time","Planned","Present","Bench","Open seats"}) do
        R.Text(p,title,xs[i],0,i>2 and 91 or 150,23,12,C.muted)
    end
    for j,t in ipairs(sorted) do
        local n,here,open,detail,draft=needs(t)
        local y=25+(j-1)*49
        local b=R.Button(p,"",0,y,867,46,function() enterTeam(t.id,"roster") end,"row",detail)
        R.Rule(b,6,45,851,1,C.muted,.13)
        for k,txt in ipairs({R.Title(t),dateLabel(t),n.."/"..t.cap,here,#t.bench,detail}) do
            R.Text(b,tostring(txt),xs[k],0,({212,156,80,80,80,178})[k],46,14,k==1 and accent[t.raid] or k==6 and (open==0 and C.green or C.gold) or C.light)
        end
        R.Button(p,open==0 and "Review bench" or draft and "Resume" or "Recruitment",872,y+7,168,32,function()
            enterTeam(t.id,open==0 and "bench" or "recruit",draft)
        end,"link")
    end
end
function R.views.week(p)
    local plans,open,firstNeed,resume,slot=0,0
    for _,t in ipairs(teams()) do
        local n,_,vacant,_,draft=needs(t)
        plans,open=plans+n,open+vacant
        if not firstNeed and vacant>0 then firstNeed=t.id end
        if draft and (not resume or t.id==R.db.weeks[R.db.week].resume) then resume,slot=t.id,draft end
    end
    if R.db.settings.ledger then ledger(p) else standards(p) end
    local cta=resume and "Resume recruitment" or plans==0 and "Build roster" or open==0 and "Review bench" or "Review open seats"
    local line=plans==0 and "Choose a team to paste names or prepare next week." or plans.." "..L("planned").."   /   "..openingCount(open)
    if resume then
        local t=teams()[resume]
        line=R.Title(t).."   /   #"..slot.."   /   "..R.Label(t.seats[slot])
    end
    R.Rule(p,0,381,1040,1,C.muted,.19)
    R.Text(p,line,8,387,774,40,13,resume and C.gold or C.muted)
    R.Button(p,cta,806,390,234,34,function()
        enterTeam(resume or firstNeed or R.db.team,resume and "recruit" or plans==0 and "roster" or open==0 and "bench" or "recruit",slot)
    end,"gold")
end

function R.views.settings(p)
    local s=R.db.settings
    local function section(x,w,title)
        R.Text(p,title,x,1,w,28,17,C.light)
        R.Rule(p,x,36,w,1,C.muted,.28)
    end
    section(0,410,"Language")
    section(469,571,"Appearance")
    for j,entry in ipairs(R.languages) do
        local code=entry[1]
        local x=((j-1)%2)*205
        R.Button(p,entry[2],x,51+math.floor((j-1)/2)*37,195,32,function()
            s.locale=code
            R.Changed()
        end,(s.locale or "enUS")==code and "current" or "row")
    end
    R.Text(p,"Untranslated text stays in English.",10,244,389,35,13,C.muted)
    local function toggle(index,key,title,inverted)
        local enabled=not not s[key]
        if inverted then enabled=not enabled end
        local b=R.Button(p,"",469,45+index*40,571,38,function()
            s[key]=not s[key]
            if key=="noReferrals" then G.PendingReferral() end
            R.Changed()
        end,"row",title)
        R.Text(b,title,9,0,371,38,14,C.light)
        R.Text(b,enabled and "On" or "Off",386,0,126,38,13,enabled and C.green or C.muted,"RIGHT")
        R.Rule(b,523,15,32,9,enabled and C.green or C.muted,.25)
        R.Rule(b,enabled and 543 or 524,13,11,13,enabled and C.green or C.muted,.98)
        R.Rule(b,8,37,553,1,C.muted,.12)
    end
    for j,row in ipairs({{"still","Reduce motion"},{"mute","Mute sounds"},{"opaque","Opaque windows"},{"ledger","Ledger"}}) do
        toggle(j-1,row[1],row[2])
    end
    if G.Mode()=="guild" then
        toggle(4,"noReferrals","Dungeon referrals",true)
        for id=1,7 do
            if G.Can(id) then toggle(5,"manualVersions","Check returning players",true) break end
        end
    end
    R.Rule(p,0,305,1040,1,C.muted,.20)
    R.Text(p,"Drag the header to move. Scroll over the header to resize.",6,315,675,25,13,C.muted)
    R.Text(p,"Use /raidrecall or set a shortcut under Key Bindings.",6,340,675,25,13,C.muted)
    R.Button(p,"Reset windows",0,385,158,32,function() R.Align(true) end,"link")
    R.Button(p,"Play sound",171,385,146,32,function() R.Sound("seal") end,"link")
    if RaidRecallLocalPreview==true or G.dev then
        R.Button(p,G.dev and "Exit preview" or "Start preview",349,385,189,32,function()
            if G.dev then R.Preview() else R.Preview("member") end
        end,"active")
    end
    local home=G.Mode()=="solo" and not G.dev and "week" or "community"
    R.Button(p,home=="week" and "Raid week" or "Raid board",831,384,209,34,function() R.Go(home) end,"gold")
end

local function header(p,t)
    local db=R.db
    local nav=G.Mode()=="solo" and not G.dev and pages or G.Manage(t.id) and leader or member
    local x=163
    local total=0
    for _,item in ipairs(nav) do
        if item[1]~="week" or R.AllTeams() then total=total+item[3] end
    end
    local ratio=math.min(.79,751/total)
    R.Rule(p,0,45,1040,1,C.muted,.22)
    R.Rule(p,154,15,1,23,C.muted,.26)
    for _,item in ipairs(nav) do
        local key=item[1]
        if key~="week" or R.AllTeams() then
            local w=math.floor(item[3]*ratio)
            R.Button(p,item[2],x,10,w,35,function() R.Go(key) end,db.page==key and "tabOn" or "tab")
            x=x+w
        end
    end
    if nav==member then
        R.Text(p,G.dev and "Member preview" or G.Mode()=="unknown" and "Checking guild access" or "Guild signups",539,11,370,32,13,C.green,"RIGHT")
    end
    if db.page=="settings" then
        R.Text(p,"Settings",0,54,573,30,14,C.gold)
        return
    end
    local weeks=db.week
    R.Button(p,"<",0,50,28,28,function() R.SetWeek(R.Date(weeks,-7)) end,"link","Previous week")
    R.Text(p,weeks.."   –   "..R.Date(weeks,6):sub(6),27,50,154,28,13,C.light,"CENTER")
    R.Button(p,">",182,50,28,28,function() R.SetWeek(R.Date(weeks,7)) end,"link","Next week")
    R.Button(p,"This week",219,50,129,28,function() R.SetWeek(R.ThisWeek()) end,weeks==R.ThisWeek() and "quiet" or "link")
    if db.page~="week" and db.page~="community" then
        R.Rule(p,355,57,1,14,C.muted,.29)
        R.Text(p,"Server time",370,50,160,28,12,C.muted)
    end
    if db.page=="community" then
        R.BoardTools(p,t)
    elseif db.page=="week" then
        local ledgerMode=db.settings.ledger
        R.Button(p,"Standards",813,50,117,29,function() db.settings.ledger=false R.Render() end,not ledgerMode and "tabOn" or "tab")
        R.Button(p,"Ledger",937,50,103,29,function() db.settings.ledger=true R.Render() end,ledgerMode and "tabOn" or "tab")
    else
        local n,here=R.Count(t)
        R.Text(p,R.Title(t).."   /   "..dateLabel(t).."   /   "..n.."/"..t.cap.."   /   "..here.." "..L("present"),532,50,505,28,13,accent[t.raid],"RIGHT")
        for i,team in ipairs(teams()) do
            local id=team.id
            local short=({"Barrow","Hyjal","Onyxia"})[team.raid]
            local canManage=G.Manage(id)
            local name=short.." "..team.letter..(canManage and "   "..R.Count(team).."/"..team.cap or "")
            R.Button(p,name,(i-1)*149,83,144,29,function()
                R.Go(canManage and db.page or "community",id)
            end,id==db.team and "tabOn" or "tab",canManage and R.Title(team).."   "..dateLabel(team) or "Raid board")
        end
    end
end
-- Only a real local transition to a complete team earns the seal.
local previous,remaining
local function transition(f,t)
    local _,_,open=R.Count(t)
    local sealed=previous==t and remaining and remaining>0 and open==0
    previous,remaining=t,open
    if not sealed then return end
    R.Sound("seal")
    local still=R.db.settings.still
    if not f.seal then
        local badge=CreateFrame("Frame",nil,f)
        badge:SetPoint("TOPLEFT",f,"TOPLEFT",28,-(f:GetHeight()-38))
        badge:SetSize(254,36)
        badge.flash=R.Art(badge,"Gleam",0,0,254,36,C.green,.39)
        badge.mark=R.Art(badge,"Seal",0,4,27,27)
        badge.text=R.Text(badge,"",39,0,213,36,13,C.green)
        f.seal=badge
    end
    local badge=f.seal
    R.FitLabel(badge.text,R.Title(t).."   /   "..L("Full"),13,C.green,213)
    badge.age=0
    badge:SetAlpha(still and 1 or 0)
    if still then badge.mark:SetSize(27,27) badge.flash:SetAlpha(.3) end
    badge:Show()
    badge:SetScript("OnUpdate",function(self,dt)
        self.age=self.age+dt
        local age=self.age
        if age>=2.1 or not still and R.db.settings.still then
            self:SetScript("OnUpdate",nil)
            self:Hide()
            return
        end
        if still then return end
        local u=math.min(1,age/.23)
        self:SetAlpha(math.min(1,age*11,(2.1-age)*3))
        self.mark:SetSize(17+10*u+5*math.sin(u*math.pi),17+10*u+5*math.sin(u*math.pi))
        self.flash:SetAlpha(.23+.55*(1-u))
    end)
end
local function create()
    if R.main then return end
    local f=R.NewWindow("RaidRecallPlanner",1040,513,"Raid Recall","main")
    R.main=f
    f.caption:SetWidth(118)
    f.buildLabel=R.Text(f,R.version,895,565,143,23,12,C.muted,"RIGHT")
    f:HookScript("OnHide",function(self)
        if R.CancelRosterMove then R.CancelRosterMove() end
        previous,remaining=nil,nil
        if self.notice then self.notice:Hide() end
        if self.seal then self.seal:SetScript("OnUpdate",nil) self.seal:Hide() end
        R.Clear(self.body)
        R.Clear(self.content)
        R.CloseModal()
    end)
    f.content=CreateFrame("Frame",nil,f.body)
end
function R.Render()
    local f=R.main
    if not f or not f:IsShown() then return end
    R.Clear(f.body)
    R.Clear(f.content)
    f.shell:SetAlpha(R.db.settings.opaque and 1 or .96)
    local t=R.Team()
    R.db.page=R.Page(R.db.page,t.id)
    R.FitLabel(f.buildLabel,G.dev and L("Local preview") or R.version,12,C.muted,143)
    if f.seal and (previous~=t or R.Count(t)<t.cap) then
        f.seal:SetScript("OnUpdate",nil)
        f.seal:Hide()
    end
    if G.Manage(t.id) then transition(f,t) else previous,remaining=nil,nil end
    header(f.body,t)
    R.Rule(f.body,0,562,1040,1,C.muted,.17)
    f.content:ClearAllPoints()
    f.content:SetPoint("TOPLEFT",f.body,"TOPLEFT",0,(R.db.page=="week" or R.db.page=="community") and -91 or R.db.page=="settings" and -93 or -127)
    f.content:SetSize(1040,420)
    R.views[R.db.page](f.content,t)
end
function R.Changed()
    R.Render()
    if R.RefreshDock then R.RefreshDock() end
end
function R.Go(page,id,index)
    if R.CancelRosterMove and (page~="roster" or id and id~=R.db.team) then R.CancelRosterMove() end
    R.CloseModal()
    if id and id~=R.db.team then R.seat=index end
    R.db.page,R.db.team=R.Page(page,id or R.db.team),id or R.db.team
    R.Render()
end
function R.SetWeek(key)
    if R.CancelRosterMove then R.CancelRosterMove() end
    R.CloseModal()
    if R.db.page=="community" and (key<R.ThisWeek() or key>R.Week(4)) then return R.Toast("Check your team access and choose this week or the next four weeks.") end
    R.GetWeek(key)
    R.db.week=key
    R.seat=nil
    R.Changed()
end
function R.Show()
    if not R.db then return end
    create()
    if R.db.lastWeek~=R.ThisWeek() then R.Initialize(R.db) R.seat=nil end
    R.main:Show()
    R.main:Raise()
    R.Sound("open")
    R.Changed()
end
function RaidRecall_Toggle()
    if R.main and R.main:IsShown() then R.main:Hide() else R.Show() end
end
BINDING_HEADER_RAIDRECALL="Raid Recall"
BINDING_NAME_RAIDRECALL_TOGGLE="Toggle Raid Recall"
local function addOptions()
    if not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory) then return end
    local panel=CreateFrame("Frame",nil,UIParent)
    panel:Hide()
    R.Art(panel,"Horn",20,24,68,68)
    R.Text(panel,"Raid Recall",102,30,320,54,28,C.gold)
    R.Text(panel,"Use /raidrecall or set a shortcut under Key Bindings.",28,110,525,45,16,C.light)
    R.Button(panel,"Raid week",28,180,205,43,function()
        if SettingsPanel and SettingsPanel:IsShown() and HideUIPanel then HideUIPanel(SettingsPanel) end
        R.Show() R.Go("week")
    end,"gold")
    R.Button(panel,"Settings",245,180,202,43,function()
        if SettingsPanel and SettingsPanel:IsShown() and HideUIPanel then HideUIPanel(SettingsPanel) end
        R.Show() R.Go("settings")
    end)
    local category=Settings.RegisterCanvasLayoutCategory(panel,"Raid Recall")
    Settings.RegisterAddOnCategory(category)
end
local events=CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent",function(self,event,name)
    if event=="ADDON_LOADED" then
        if name~=addon then return end
        self:UnregisterEvent("ADDON_LOADED")
        if not R.Readable(RaidRecallDB) then
            print("Raid Recall | Saved data requires a different version. Changes disabled.")
            return
        end
        RaidRecallDB=type(RaidRecallDB)=="table" and RaidRecallDB or {}
        R.Initialize(RaidRecallDB)
        if R.db.settings.noReferrals==nil then R.db.settings.noReferrals=true end
        G.Init()
        SLASH_RAIDRECALL1="/raidrecall"
        SlashCmdList.RAIDRECALL=RaidRecall_Toggle
        self:RegisterEvent("DISPLAY_SIZE_CHANGED")
        self:RegisterEvent("UI_SCALE_CHANGED")
        pcall(addOptions)
    else R.Align(false) end
end)
