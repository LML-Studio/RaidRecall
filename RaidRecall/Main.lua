local addon,R = ...
local L,C=R.L,R.C
local pages={{"week","Raid week",142},{"schedule","Upcoming",148},{"roster","Roster",126},{"recruit","Recruitment",167},{"bench","Bench",116},{"guests","Trusted PUGs",175},{"settings","Settings",130}}
local G=R.Guild
local member={{"community","Raid board",246},{"settings","Settings",164}}
local leader={{"community","Raid board",131},{"week","Raid week",115},{"schedule","Upcoming",121},{"roster","Roster",105},{"recruit","Recruitment",150},{"bench","Bench",99},{"guests","Trusted PUGs",153},{"settings","Settings",118}}
local accent={"c3a7ff","7ce4d3","ffac72"}
local base={"24243b","10323e","39262a"}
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
local function standards(p)
    for r=1,3 do
        local x=(r-1)*351
        local col=R.Panel(p,x,0,338,350,base[r],.96)
        local group,slots,bench,focus,draft,full=first[r],0,0,nil,nil,true
        for i=0,size[r]-1 do
            local t=teams()[group+i]
            local n,here,open,detail,saved=needs(t)
            local id=t.id
            slots,bench=slots+open,bench+#t.bench
            if open>0 then
                full=false
                if not focus or saved and (not draft or R.db.weeks[R.db.week].resume==id) then focus,draft=id,saved end
            end
            local y=120+i*48
            local b=R.Button(col,"",5,y,328,46,function() enterTeam(id,"roster") end,"quiet",
                R.Title(t).."   "..dateLabel(t).."\n"..detail.."\n"..#t.bench.." "..L("on bench"))
            R.Text(b,t.letter,9,0,25,44,20,accent[r])
            R.Text(b,n.."/"..t.cap,38,0,72,44,20,C.light)
            if open==0 then R.Art(b,"Seal",151,2,23,23) end
            R.Text(b,detail,109,1,199,22,15,open==0 and C.green or C.gold,"RIGHT")
            R.Text(b,dateLabel(t).."    "..here.." "..L("present"),77,23,231,20,15,C.muted,"RIGHT")
            R.Text(b,">",309,0,17,43,15,C.muted,"RIGHT")
        end
        local target=focus or group
        local hero=R.Button(col,"",0,0,338,118,function() enterTeam(target,"roster") end,"quiet",R.Title(teams()[target]))
        hero.light=accent[r]
        hero.hero=R.Art(hero,"Raid"..r,0,0,338,118)
        R.Art(hero,"Shade",0,17,338,101)
        R.Text(hero,R.raids[r],14,52,312,39,26,C.light)
        R.Text(hero,size[r].." x "..teams()[group].cap.."  "..L("players"),16,88,292,22,14,accent[r])
        if size[r]<4 then
            for j=1,size[r] do
                local t=teams()[group+j-1]
                local n,here,open=R.Count(t)
                local top=120+size[r]*48+8+(j-1)*40
                R.Text(col,t.letter,16,top,18,30,15,accent[r])
                R.Text(col,n.." "..L("planned").."   /   "..here.." "..L("present").."   /   "..#t.bench.." "..L("on bench"),40,top,284,30,14,C.muted)
            end
            if size[r]==1 then
                R.Button(col,full and "Review bench" or draft and "Resume recruitment" or "Recruitment",16,233,305,42,
                    function() enterTeam(target,full and "bench" or "recruit",draft) end,"active")
            end
        end
        local foot=R.Button(col,"",6,313,326,36,function() enterTeam(target,full and "bench" or "recruit",draft) end,"quiet",
            full and "Review bench" or "Recruitment")
        R.Text(foot,bench.." "..L("on bench"),8,0,130,36,14,C.muted)
        R.Text(foot,(draft and L("Resume").." "..teams()[target].letter.."   " or "")..(full and L("Full") or openingCount(slots)).."   >",134,0,183,36,16,full and C.green or C.gold,"RIGHT")
        R.Art(p,"Tip",x,349,338,34,accent[r])
    end
end
local function ledger(p)
    local sorted={}
    for _,t in ipairs(teams()) do sorted[#sorted+1]=t end
    table.sort(sorted,function(a,b) return a.date..a.time..a.id < b.date..b.time..b.id end)
    local xs={12,229,394,490,585,680}
    for i,title in ipairs({"Team","Server time","Planned","Present","Bench","Open seats"}) do
        R.Text(p,title,xs[i],0,i>2 and 91 or 150,23,14,C.gold)
    end
    for j,t in ipairs(sorted) do
        local n,here,open,detail,draft=needs(t)
        local y=25+(j-1)*49
        local b=R.Button(p,"",0,y,867,46,function() enterTeam(t.id,"roster") end,nil,detail)
        for k,txt in ipairs({R.Title(t),dateLabel(t),n.."/"..t.cap,here,#t.bench,detail}) do
            R.Text(b,tostring(txt),xs[k],0,({212,156,80,80,80,178})[k],46,16,k==1 and accent[t.raid] or k==6 and (open==0 and C.green or C.gold) or C.light)
        end
        R.Button(p,open==0 and "Review bench" or draft and "Resume" or "Recruitment",872,y,168,46,function()
            enterTeam(t.id,open==0 and "bench" or "recruit",draft)
        end,draft and "gold" or "active")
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
    R.Text(p,line,0,387,537,41,16,resume and C.gold or C.muted)
    R.Button(p,"Upcoming",552,387,195,41,function() R.Go("schedule") end)
    R.Button(p,cta,758,387,282,41,function()
        enterTeam(resume or firstNeed or R.db.team,resume and "recruit" or plans==0 and "roster" or open==0 and "bench" or "recruit",slot)
    end,"gold")
end

function R.views.settings(p)
    local s=R.db.settings
    R.Text(p,"Language",0,4,360,32,21,C.gold)
    for j,entry in ipairs(R.languages) do
        local code=entry[1]
        R.Button(p,entry[2],((j-1)%3)*173,50+math.floor((j-1)/3)*48,165,42,function()
            s.locale=code
            R.Changed()
        end,(s.locale or "enUS")==code and "active" or nil)
    end
    R.Text(p,"Untranslated text stays in English.",0,200,507,34,15,C.muted)
    R.Text(p,"Appearance",557,4,470,32,21,C.gold)
    for j,row in ipairs({{"still","Reduce motion"},{"mute","Mute sounds"},{"opaque","Opaque windows"},{"ledger","Ledger"}}) do
        local flag=row[1]
        local b=R.Button(p,"",557,46+(j-1)*49,472,43,function()
            s[flag]=not s[flag]
            R.Changed()
        end,s[flag] and "active" or nil)
        R.Text(b,row[2],24,0,317,43,16,C.light)
        R.Text(b,s[flag] and "On" or "Off",355,0,88,43,16,s[flag] and C.green or C.muted,"RIGHT")
    end
    R.Text(p,"Drag the header to move. Scroll over the header to resize.",0,276,1015,31,17,C.light)
    R.Text(p,"Use /raidrecall or set a shortcut under Key Bindings.",0,302,1015,33,16,C.muted)
    R.Button(p,"Reset windows",0,366,228,45,function() R.Align(true) end)
    R.Button(p,"Play sound",238,366,218,45,function() R.Sound("seal") end)
    if RaidRecallLocalPreview==true or G.dev then
        R.Button(p,G.dev and "Exit preview" or "Start preview",466,366,260,45,function()
            if G.dev then R.Preview() else R.Preview("member") end
        end,"active")
    end
    if G.Mode()=="guild" then
        R.Button(p,L("Dungeon referrals").."   ·   "..L(s.noReferrals and "Off" or "On"),0,229,507,36,function()
            s.noReferrals=not s.noReferrals
            G.PendingReferral()
            R.Changed()
        end,not s.noReferrals and "active" or nil)
        for id=1,7 do
            if G.Can(id) then
                R.Button(p,L("Check returning players").."   ·   "..L(s.manualVersions and "Off" or "On"),557,242,472,34,function()
                    s.manualVersions=not s.manualVersions
                    R.Changed()
                end,not s.manualVersions and "active" or nil)
                break
            end
        end
    end
    local home=G.Mode()=="solo" and not G.dev and "week" or "community"
    R.Button(p,home=="week" and "Raid week" or "Raid board",802,366,227,45,function() R.Go(home) end,"gold")
end

local function header(p,t)
    local db=R.db
    local x=0
    local nav=G.Mode()=="solo" and not G.dev and pages or G.Manage(t.id) and leader or member
    for _,item in ipairs(nav) do
        if item[1]~="week" or R.AllTeams() then
        local key=item[1]
        R.Button(p,item[2],x,0,item[3],38,function() R.Go(key) end,db.page==key and "active" or "quiet")
        x=x+item[3]+6
        end
    end
    if nav==member then
        R.Text(p,G.dev and "Member preview" or G.Mode()=="unknown" and "Checking guild access" or "Guild signups",499,0,530,38,19,C.green,"RIGHT")
    end
    local weeks=db.week
    R.Button(p,"<",0,50,39,35,function() R.SetWeek(R.Date(weeks,-7)) end,nil,"Previous week")
    R.Button(p,L("This week"),46,50,112,35,function() R.SetWeek(R.ThisWeek()) end,weeks==R.ThisWeek() and "active" or nil)
    R.Button(p,">",165,50,39,35,function() R.SetWeek(R.Date(weeks,7)) end,nil,"Next week")
    R.Text(p,weeks.."   -   "..R.Date(weeks,6):sub(6).."    /    "..L("Server time"),222,48,360,38,16,C.gold)
    if db.page=="community" then
        R.BoardTools(p,t)
    elseif db.page=="week" then
        local ledgerMode=db.settings.ledger
        R.Button(p,"Standards",725,50,149,35,function() db.settings.ledger=false R.Render() end,not ledgerMode and "active" or nil)
        R.Button(p,"Ledger",882,50,158,35,function() db.settings.ledger=true R.Render() end,ledgerMode and "active" or nil)
    elseif db.page~="settings" then
        local n,here=R.Count(t)
        R.Text(p,R.Title(t).."   /   "..dateLabel(t).."   /   "..n.."/"..t.cap.."   /   "..here.." "..L("present"),528,48,512,38,16,accent[t.raid],"RIGHT")
        for i,team in ipairs(teams()) do
            local id=team.id
            local short=({"Barrow","Hyjal","Onyxia"})[team.raid]
            if G.Manage(id) then
            R.Button(p,short.." "..team.letter.."   "..R.Count(team).."/"..team.cap,(i-1)*149,94,144,36,function()
                R.Go(db.page,id)
            end,id==db.team and "selected" or nil,R.Title(team).."   "..dateLabel(team))
            else
                R.Button(p,short.." "..team.letter,(i-1)*149,94,144,36,function() R.Go("community",id) end,"quiet","Raid board")
            end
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
        badge:SetPoint("TOPLEFT",f,"TOPLEFT",487,-6)
        badge:SetSize(321,48)
        badge.flash=R.Art(badge,"Gleam",0,0,321,48,C.green,.39)
        badge.mark=R.Art(badge,"Seal",22,3,42,42)
        badge.text=R.Text(badge,"",74,0,246,48,17,C.green)
        f.seal=badge
    end
    local badge=f.seal
    R.FitLabel(badge.text,R.Title(t).."   /   "..L("Full"),17,C.green,246)
    badge.age=0
    badge:SetAlpha(still and 1 or 0)
    if still then badge.mark:SetSize(42,42) badge.flash:SetAlpha(.3) end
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
        self.mark:SetSize(28+14*u+7*math.sin(u*math.pi),28+14*u+7*math.sin(u*math.pi))
        self.flash:SetAlpha(.23+.55*(1-u))
    end)
end
local function create()
    if R.main then return end
    local f=R.NewWindow("RaidRecallPlanner",1040,569,"Raid Recall","main")
    R.main=f
    f.caption:SetWidth(158)
    R.Text(f,"ROSTER  &  RECRUITMENT",239,15,242,37,14,C.gold)
    f.buildLabel=R.Text(f,R.version,814,15,103,37,13,C.muted,"RIGHT")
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
    R.FitLabel(f.buildLabel,G.dev and L("Local preview") or R.version,13,C.muted,103)
    if f.seal and (previous~=t or R.Count(t)<t.cap) then
        f.seal:SetScript("OnUpdate",nil)
        f.seal:Hide()
    end
    if G.Manage(t.id) then transition(f,t) else previous,remaining=nil,nil end
    header(f.body,t)
    f.content:ClearAllPoints()
    f.content:SetPoint("TOPLEFT",f.body,"TOPLEFT",0,(R.db.page=="week" or R.db.page=="community") and -102 or -145)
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
