-- Public snapshots and private plans have distinct views and storage.
local _, R = ...
local G,L,C=R.Guild,R.L,R.C
local colors={"c3a7ff","7ce4d3","ffac72"}
local original,lab,versionPanel
local function owner(p) return p and p.leader==(G.dev and "Aster Vale" or G.Me()) and G.Manage(p.id) end
local function board(t)
    if G.dev then return t.sample end
    return G.Board(R.db.week,t.id)
end
local function mine(t,p)
    if G.dev then return t.response end
    return G.Mine(p)
end
local function inbox(t)
    if G.dev then return t.response and {t.response} or {} end
    return G.Inbox(R.db.week,t.id)
end
local function canLead(id) return G.Manage(id) and (G.dev or G.Can(id)) end
function R.AllTeams()
    for id=1,7 do if not G.Manage(id) then return false end end
    return true
end
function R.Page(page,id)
    if page=="settings" or page=="community" then return page end
    if page=="week" and not R.AllTeams() or not G.Manage(id) then return "community" end
    return page
end
function R.AccessChanged()
    if not R.db then return end
    R.CancelRosterMove()
    R.CloseModal()
    R.CloseDock()
    R.seat,versionPanel=nil,nil
    if R.main then
        if R.main.notice then R.main.notice:Hide() end
        if R.main.seal then R.main.seal:Hide() end
    end
    R.db.page=R.Page(R.db.page,R.db.team)
    R.Render()
end
function R.AllowAction()
    if not R.db then return false end
    if R.Page(R.db.page,R.db.team)~=R.db.page then R.AccessChanged() return false end
    return true
end
local deferred
function R.AfterDialog()
    versionPanel=nil
    if deferred then
        deferred=nil
        if R.db.page=="community" then R.Render() end
    end
end
-- A burst of private replies only repaints the visible census, once per batch.
function R.VersionChanged()
    local panel=versionPanel
    if not panel or panel.pending or not R.HasModal() then return end
    local function flush()
        panel.pending=nil
        if panel==versionPanel and panel.token==R.ModalToken() and panel.panel:IsVisible() then panel.refresh() end
    end
    if C_Timer and C_Timer.After then
        panel.pending=true
        C_Timer.After(.35,flush)
    else flush() end
end
function R.NetworkChanged()
    if R.HasModal() then
        deferred=true
        if versionPanel and versionPanel.token==R.ModalToken() and versionPanel.panel:IsVisible() then versionPanel.refresh() end
        return
    end
    if R.db.page=="community" then R.Render() end
end
local function sample(t,enabled,referrals)
    if enabled then
        local p,reason=G.Describe(t,R.db.week)
        if not p then return false,reason end
        if not t.sample or t.sample.date~=p.date or t.sample.time~=p.time then t.response=nil end
        p.leader,p.referrals="Aster Vale",referrals
        t.sample=p
    else t.sample,t.response=nil,nil end
    return true
end
-- A separately installed, local-only companion can expose this sandbox.
-- It never changes RaidRecallDB or grants guild or network authority.
function R.Preview(role)
    if not G.dev and (RaidRecallLocalPreview~=true or not role) then return end
    R.CloseModal()
    R.CloseDock()
    if role then
        local first=not G.dev
        if first then
            original,lab=R.db,{settings={}}
            for k,v in pairs(original.settings) do
                if type(v)=="string" or type(v)=="boolean" then lab.settings[k]=v end
            end
        end
        G.dev,G.previewMember=true,role=="member"
        G.Refresh()
        G.PendingReferral()
        R.Initialize(lab)
        if first then
            R.db.team=5
            for _,t in ipairs(R.GetWeek(R.db.week).teams) do
                for i=1,t.cap-(t.id%3) do t.seats[i]={name="Demo "..t.id.." "..i,role="DPS",here=i%4~=0} end
                if not t.seats[t.cap] then t.seats[t.cap]={role="Healer",class="Shaman",spec="Restoration"} end
                if t.id==5 then t.seats[19]={role="Tank"} end
                sample(t,true,false)
            end
        end
        R.db.page="community"
    else
        G.dev,G.previewMember=nil,nil
        R.Initialize(original)
        lab,original=nil,nil
        G.Refresh()
    end
    R.AccessChanged()
    R.Align(false)
end
local function done(ok,reason)
    if ok then R.CloseModal() R.Changed() else R.Toast(reason or "Retry") end
end
local function pages(p,x,y,w,count,page,show)
    if count<2 then return end
    R.Button(p,"<",x,y,40,32,function() show(math.max(1,page-1)) end,"link")
    R.Text(p,page.." / "..count,x+41,y,w-82,32,13,C.muted,"CENTER")
    R.Button(p,">",x+w-40,y,40,32,function() show(math.min(count,page+1)) end,"link")
end
local function vacancy(s)
    local name=R.Label(s)
    if s.role and name~=L(s.role) then name=name.."  /  "..L(s.role) end
    return (s.count and s.count>1 and s.count.." × " or "")..name
end
local function signup(t,post,initial)
    local former=mine(t,post)
    local source=initial or former or {}
    local role=source.role and source.role~="" and source.role or "DPS"
    local pref=former and former.preference~="Withdraw" and former.preference or "Either"
    local class,spec=source.class or "",source.spec or ""
    local function submit(choice)
        if t~=R.Team() or board(t)~=post then return R.Toast("Review the current posting.") end
        if G.dev then
            if former and (former.status=="Bench" or former.status=="Core") and choice~="Withdraw" then
                return R.Toast("Withdraw before changing an accepted signup.")
            end
            t.response={name="River Bell",role=role,class=class~="" and class or nil,spec=spec~="" and spec or nil,
                preference=choice,status=choice=="Withdraw" and "Withdrawn" or "Received"}
            done(true)
        else done(G.Signup(post,role,class,spec,choice)) end
    end
    local function show()
        R.Modal(L("My signup").."   /   "..R.Title(t),650,354,function(p)
            R.Text(p,post.date.."   "..post.time.."    ·    "..post.leader,0,0,650,24,14,C.green)
            R.Text(p,"Role",0,36,646,23,13,C.muted)
            for i,v in ipairs({"Tank","Healer","DPS","Melee DPS","Ranged DPS"}) do
                R.Button(p,v,(i-1)*131,60,125,32,function() role=v show() end,v==role and "tabOn" or "tab")
            end
            R.Text(p,"Class",0,106,310,23,13,C.muted)
            R.Text(p,"Specialization",328,106,311,23,13,C.muted)
            R.Input(p,class,0,132,320,35,"",function(v) class=v end)
            R.Input(p,spec,328,132,321,35,"",function(v) spec=v end)
            R.Text(p,"Preference",0,180,646,23,13,C.muted)
            for i,v in ipairs({"Core","Bench","Either"}) do
                R.Button(p,v,(i-1)*219,204,211,32,function() pref=v show() end,v==pref and "tabOn" or "tab")
            end
            R.Text(p,G.dev and "No messages leave this preview." or "Only your character and signup go to the raid leader.",0,252,647,29,13,C.muted)
            R.Rule(p,0,294,650,1,C.muted,.16)
            if former and former.preference~="Withdraw" then
                R.Button(p,"Withdraw",0,311,130,34,function()
                    R.Confirm("Cancel signup?",post.title.."   /   "..post.date.."   "..post.time.."\n"..L("The leader reviews your seat after withdrawal."),
                        "Confirm withdrawal",function() submit("Withdraw") end,show)
                end,"danger")
            end
            R.Button(p,"Cancel",former and (former.status=="Core" or former.status=="Bench") and 188 or 294,311,143,34,R.CloseModal,"quiet")
            if former and (former.status=="Core" or former.status=="Bench") then
                R.Text(p,"Withdraw before changing an accepted signup.",359,301,291,51,15,C.gold,"RIGHT"):SetWordWrap(true)
            else
                R.Button(p,"Send signup",452,311,197,34,function() submit(pref) end,"gold")
            end
        end)
    end
    show()
end
local function publish(t,old)
    local allow=old and old.referrals==true or false
    local function share(enabled)
        if t~=R.Team() or not canLead(t.id) or board(t)~=old then return R.Toast("Review the current posting.") end
        local fn=G.dev and sample or G.Publish
        local ok,err=fn(t,enabled,allow)
        done(ok,err)
        if ok then R.Toast(G.dev and "No messages leave this preview." or "Board updated") end
    end
    local function show()
        local count,here,open=R.Count(t)
        R.Modal(R.Title(t).."   /   "..L("Guild signups"),631,304,function(p)
            R.Text(p,t.date.."  "..t.time.."      "..count.."/"..t.cap.."   ·   "..here.." "..L("present").."   ·   "..open.." "..L("open"),0,0,625,34,15,C.green)
            R.Text(p,G.dev and "No messages leave this preview." or "Share open needs with guild members. Keep names and notes private.",0,46,630,40,14,C.light)
            R.Button(p,L("Dungeon referrals").."     "..L(allow and "On" or "Off"),0,97,322,34,function() allow=not allow show() end,allow and "tabOn" or "tab")
            local reset=old and (not owner(old) or old.date~=t.date or old.time~=t.time)
            R.Text(p,reset and "Changing the time or leader starts a fresh signup list." or "Update the board after changing your plan.",0,158,630,49,14,reset and C.red or C.muted)
            R.Rule(p,0,234,630,1,C.muted,.16)
            if old then
                R.Button(p,"Unpublish",0,253,144,34,function()
                    R.Confirm("Unpublish","Remove this announcement and close signups?","Remove",function() share(false) end)
                end,"danger")
            end
            R.Button(p,"Cancel",255,253,145,34,R.CloseModal,"quiet")
            R.Button(p,old and "Update board" or "Publish",413,253,216,34,function()
                if reset then
                    R.Confirm("Reschedule?","Changing the time or leader starts a fresh signup list.","Publish",function() share(true) end)
                else share(true) end
            end,"gold")
        end)
    end
    show()
end

local function applications(t,post)
    local function show(page)
        if t~=R.Team() or board(t)~=post or not owner(post) then return R.CloseModal() end
        local entries=inbox(t)
        R.Modal(L("Applications").."   /   "..R.Title(t).."    ·    "..post.date,802,415,function(p)
            local n=R.Count(t)
            R.Text(p,n.."/"..t.cap.."   ·   "..#t.bench.." "..L("on bench"),0,0,276,30,17,C.green)
            R.Text(p,"Update the board after changing your plan.",277,0,520,30,14,C.gold,"RIGHT")
            if #entries==0 then R.Text(p,"No signups yet.",0,99,802,41,20,C.muted,"CENTER") end
            for i=(page-1)*5+1,math.min(page*5,#entries) do
                local e=entries[i]
                local row=R.Panel(p,0,43+(i-1)%5*64,802,60,"112c3d",i%2==1 and .47 or .12)
                R.Text(row,R.Raw(e.name),11,3,190,26,15,C.light)
                R.Text(row,vacancy(e),11,29,354,24,13,C.muted)
                R.Text(row,L("Preference").."  ·  "..L(e.preference),208,5,168,23,13,C.gold,"RIGHT")
                local function choose(choice)
                    if board(t)~=post or not owner(post) or t~=R.Team() or e.status~="Received" then
                        return R.Toast("Review the current posting.")
                    end
                    if G.dev then
                        if choice=="Core" then
                            local slot=R.roster.Opening(t,e)
                            if not slot then return R.Toast("No matching opening.") end
                            if R.Find(t,e.name) then return R.Toast("Already on this team") end
                            R.Assign(t,slot,{name=e.name,role=e.role,class=e.class,spec=e.spec})
                        elseif choice=="Bench" then
                            if R.Find(t,e.name) then return R.Toast("Already on this team") end
                            t.bench[#t.bench+1]={name=e.name,role=e.role,class=e.class,spec=e.spec}
                        end
                        e.status=choice
                    else
                        local act=choice=="Declined" and G.Decline or G.Accept
                        local ok,err=act(post,e,choice)
                        if not ok then return R.Toast(err) end
                    end
                    R.Changed()
                    show(page)
                end
                if e.status~="Received" then
                    local status=e.status
                    if status=="Withdrawn" and R.Find(t,e.name) then status="Withdrawn · Review roster" end
                    R.Text(row,status,394,9,390,42,17,e.status=="Withdrawn" and C.red or C.green,"RIGHT")
                else
                    for j,choice in ipairs({"Core","Bench","Declined"}) do
                        if j==3 or e.preference==choice or e.preference=="Either" then
                            R.Button(row,j==3 and "Decline" or choice,393+(j-1)*135,14,129,32,function()
                                R.Confirm("Review signup",e.name.."   /   "..vacancy(e).."\n"..post.title.."   ·   "..post.date.."   "..post.time,
                                    j==3 and "Decline" or choice,function() choose(choice) end,function() show(page) end)
                            end,j==3 and "danger" or "link")
                        end
                    end
                end
            end
            pages(p,0,376,212,math.ceil(#entries/5),page,show)
            R.Button(p,"Manual entry",389,375,176,34,function() R.Go("roster",t.id) end,"link")
            R.Button(p,"Update board",582,375,220,34,function() publish(t,post) end,"gold")
        end)
    end
    show(1)
end
local function reminder(t)
    if not G.Can(t.id) then return end
    local route=R.GuildRoute()
    R.Modal("Review guild message",615,224,function(p)
        local note=R.Text(p,"Copy or prepare one guild message. No reply does not prove the add-on is missing.",0,1,611,49,16,C.muted)
        note:SetWordWrap(true)
        local box=R.Input(p,L("Please install Raid Recall for guild signups. You can also contact a raid leader to sign up manually."),0,55,615,95,"Guild reminder",nil,true)
        R.Button(p,"Cancel",0,178,182,40,R.CloseModal)
        R.Button(p,"Prepare guild chat",299,178,315,40,function()
            if not G.Can(t.id) or t~=R.Team() then return R.CloseModal() end
            local ok,msg=R.PrepareChat("GUILD",nil,box:GetText(),route)
            if ok then R.CloseModal() else box:SetFocus() box:HighlightText() R.Toast(msg) end
        end,"gold")
    end)
end
local function versions(t)
    if not G.Can(t.id) then return end
    local raid,page,filter=false,1,""
    local function check()
        local ok,reason=G.CheckVersions(raid)
        if not ok then R.Toast(reason or "No active guild roster.") end
    end
    R.Modal(L("Check versions").."    ·    "..L("One check per 10 minutes."),870,490,function(p)
        local body=R.Panel(p,0,50,870,365,"091c2c",.94)
        local function draw()
            if not G.Can(t.id) or t~=R.Team() then return R.CloseModal() end
            R.Clear(body)
            local history=G.VersionHistory(raid)
            local rows,seen,online={}, {},{}
            local function add(name,live)
                local k=R.Key(name)
                if not seen[k] and k:find(filter,1,true) then
                    rows[#rows+1]=name
                    seen[k],online[k]=true,live
                end
            end
            if raid then
                local ok,active=pcall(IsInRaid)
                local list=ok and R.Safe(active) and active==true and R.roster.Snapshot() or ""
                for line in (list or ""):gmatch("[^\n]+") do
                    local name=line:match("^([^,]+)")
                    if name then add(name,true) end
                end
                for _,entry in pairs(history) do if entry.version then add(entry.name,false) end end
            else
                for _,entry in pairs(G.Roster()) do add(entry.name,entry.online) end
            end
            table.sort(rows,function(a,b)
                if online[R.Key(a)]~=online[R.Key(b)] then return online[R.Key(a)] end
                return a<b
            end)
            local n=math.max(1,math.ceil(#rows/8))
            page=math.max(1,math.min(page,n))
            for i,label in ipairs({"Player",raid and "Live raid" or "Guild","Last version","Last verified","Latest check"}) do
                R.Text(body,label,({12,241,363,513,695})[i],2,({217,113,144,176,161})[i],32,14,C.gold)
            end
            local yes,active=0,0
            local replies=G.Versions(raid)
            for index,name in ipairs(rows) do
                local k=R.Key(name)
                local row,live=history[k] or {},online[k]
                if live then
                    active=active+1
                    if replies[k] and row.status=="Verified" then yes=yes+1 end
                end
                if index>(page-1)*8 and index<=page*8 then
                    local y=36+(index-1)%8*35
                    local stamp=row.at and date("%Y-%m-%d %H:%M",row.at) or "—"
                    local status=row.status or "—"
                    if not live and status=="Checking" then status="—" end
                    local state=raid and (live and "Live raid" or "History") or (live and "Online" or "Offline")
                    R.Text(body,R.Raw(name),12,y,218,33,16,C.light)
                    R.Text(body,state,241,y,112,33,15,live and C.green or C.muted)
                    R.Text(body,R.Raw(row.version or "—"),363,y,144,33,15,C.blue)
                    R.Text(body,stamp,513,y,178,33,15,C.muted)
                    R.Text(body,status,695,y,161,33,15,status=="Verified" and C.green or status=="—" and C.muted or C.gold)
                end
            end
            pages(body,9,326,203,n,page,function(i) page=i draw() end)
            R.Text(body,yes.." / "..active.."    "..L("Reply"),227,326,205,33,14,C.muted,"CENTER")
            R.Button(body,"Refresh",453,321,155,37,check)
            R.Button(body,"Guild reminder",616,321,244,37,function() reminder(t) end,"gold")
        end
        local function tabs()
            local tab=R.Panel(p,0,0,487,40,"091c2c",.5)
            local function choose(value)
                if value==raid then return end
                raid,page=value,1
                draw()
            end
            local function row()
                R.Clear(tab)
                R.Button(tab,"Guild",0,0,237,35,function() choose(false) row() end,not raid and "tabOn" or "tab")
                R.Button(tab,"Live raid",245,0,241,35,function() choose(true) row() end,raid and "tabOn" or "tab")
            end
            row()
        end
        tabs()
        R.Input(p,"",511,0,359,39,"Search",function(value) filter,page=R.Key(value),1 draw() end)
        versionPanel={panel=p,refresh=draw,token=R.ModalToken()}
        draw()
        R.Text(p,"Copy or prepare one guild message. No reply does not prove the add-on is missing.",0,427,658,57,15,C.muted):SetWordWrap(true)
        R.Button(p,"Close",682,437,188,39,R.CloseModal)
    end)
end
function R.BoardTools(p,t)
    if G.dev then
        R.Button(p,G.previewMember and "Leader preview" or "Member preview",708,50,172,28,function()
            R.Preview(G.previewMember and "leader" or "member")
        end,"link")
        R.Button(p,"Exit preview",888,50,152,28,function() R.Preview() end,"quiet")
    elseif G.Mode()=="guild" then
        if G.IsGM() then R.Button(p,"Permissions",728,50,135,28,function() G.EditPolicy(t) end,"link") end
        if G.Can(t.id) then
            R.Button(p,"Check versions",871,50,169,28,function() versions(t) end,"link")
        end
    end
end

local function sync()
    G.Refresh()
    if not G.RequestSync() then R.Toast("No active guild roster.") end
end

-- One stroke per party of five. A fraction of a stroke is one to four players.
local function occupancy(panel,shown)
    local parties=shown.cap/5
    local span=(484+4)/parties
    for i=1,parties do
        local x=18+(i-1)*span
        local filled=math.min(5,math.max(0,shown.planned-(i-1)*5))
        local width=(span-4)*filled/5
        if filled>0 then R.Rule(panel,x,151,width,3,C.green,.91) end
        if filled<5 then R.Rule(panel,x+width,151,span-4-width,3,"395668",.86) end
    end
end

local function needs(panel,t,shown,editable)
    local items=shown.needs
    if #items==0 then
        R.Art(panel,"Seal",18,201,38,38)
        R.Text(panel,"Full",67,201,410,38,17,C.green)
        return
    end
    R.Text(panel,"Open needs",18,163,305,30,13,C.muted)
    local list=R.Panel(panel,18,162,484,145,C.ink,0)
    local function draw(page)
        R.Clear(list)
        pages(list,338,0,146,math.ceil(#items/3),page,draw)
        for i=(page-1)*3+1,math.min(page*3,#items) do
            local row=items[i]
            local y=35+(i-1)%3*36
            local name=vacancy(row)
            if editable then
                local b=R.Button(list,name,0,y,484,34,function() signup(t,shown,row) end,"row",L("Sign up").."   ·   "..name)
                b.label:SetWidth(443)
                R.FitLabel(b.label,name,14,C.light,443)
                R.Text(b,">",456,0,24,34,14,C.green,"RIGHT")
            else
                R.Text(list,name,3,y,477,34,14,C.light)
            end
            if i%3~=0 and i<#items then R.Rule(list,0,y+34,484,1,C.muted,.10) end
        end
    end
    draw(1)
end

local function details(p,t,post,lead,announced)
    local panel=R.Panel(p,520,0,520,374,"112636",.74)
    local shown,issue=post
    if not post and lead then shown,issue=G.Describe(t,R.db.week) end
    local selfOwned=owner(post)
    local header=panel
    if post or lead then
        header=R.Button(panel,"",0,0,520,103,function()
            if lead then R.Go("roster",t.id) else signup(t,post) end
        end,"row",lead and "Manage team" or "Sign up")
    end
    local landscape=R.Art(header,"Raid"..t.raid,0,0,520,103)
    if header~=panel then header.hero,header.light=landscape,colors[t.raid] end
    R.Art(header,"Shade",0,0,520,103)
    R.Text(header,R.Title(t),18,38,481,32,21,C.light)
    local caption=shown and shown.date.."   "..shown.time.."    ·    "..(post and post.leader or L("Not announced"))
        or t.cap.." "..L("players")
    R.Text(header,caption,19,70,480,25,13,colors[t.raid])
    if shown then
        R.Text(panel,shown.planned.."/"..t.cap.."   "..L("planned"),18,110,239,33,15,C.light)
        R.Text(panel,shown.here.." "..L("present"),268,110,234,33,13,C.muted,"RIGHT")
        occupancy(panel,shown)
        needs(panel,t,shown,post and not selfOwned)
    elseif lead then
        R.Text(panel,issue,18,158,484,66,14,C.gold,"CENTER"):SetWordWrap(true)
    else
        local state=G.Mode()=="unknown" and "Checking guild access" or announced and "Not announced" or "No published raids yet."
        R.Text(panel,state,18,171,484,40,17,C.light,"CENTER")
        if G.dev then
            R.Text(panel,"Waiting for a shared raid",18,224,484,32,13,C.muted,"CENTER")
        else
            R.Button(panel,"Retry sync",172,225,176,34,sync,"active")
        end
        return
    end

    R.Rule(panel,18,316,484,1,C.muted,.18)
    if lead then
        if selfOwned then
            R.Button(panel,L("Signups").."   "..#inbox(t),7,328,141,34,function() applications(t,post) end,"link")
        elseif post then
            R.Button(panel,"My signup",7,328,141,34,function() signup(t,post) end,"link")
        elseif shown then
            R.Text(panel,"Ready to share",18,328,129,34,13,C.muted)
        end
        R.Button(panel,"Manage team",151,328,164,34,function() R.Go("roster",t.id) end,"link")
        R.Button(panel,post and "Update board" or "Publish",321,328,181,34,function() publish(t,post) end,"gold")
    elseif post then
        local e=mine(t,post)
        local label=e and L(e.preference).."   ·   "..L(e.status) or L("Choose your placement")
        if e and (e.status=="Core" or e.status=="Bench") then label=L("Your status").."   ·   "..L(e.status) end
        if e and e.status=="Withdrawn" then label=L("Withdrawn").."  ·  "..L("The leader reviews your seat after withdrawal.") end
        R.Text(panel,label,18,320,291,50,13,e and C.green or C.muted):SetWordWrap(true)
        R.Button(panel,e and "My signup" or "Sign up",321,328,181,34,function() signup(t,post) end,"gold")
    end
end

function R.views.community(p,t)
    local teams=R.GetWeek(R.db.week).teams
    local posts,announced={},false
    for id,team in ipairs(teams) do
        posts[id]=board(team)
        if posts[id] then announced=true end
    end
    local post=posts[t.id]
    local lead=canLead(t.id)
    R.Text(p,"Team",12,0,107,24,12,C.muted)
    if announced then
        R.Text(p,"Server time",122,0,136,24,12,C.muted)
        R.Text(p,"Planned",262,0,97,24,12,C.muted,"RIGHT")
        R.Text(p,"Open seats",367,0,111,24,12,C.muted,"RIGHT")
    else
        R.Text(p,"Not announced",122,0,356,24,12,C.muted,"RIGHT")
    end
    local y=24
    local raid
    for id,team in ipairs(teams) do
        local v=posts[id]
        local selected=id==t.id
        if raid~=team.raid then
            raid=team.raid
            R.Text(p,R.raids[raid],11,y,156,32,15,colors[raid])
            R.Rule(p,172,y+16,205,1,colors[raid],.24)
            R.Text(p,team.cap.." "..L("players"),386,y,92,32,12,C.muted,"RIGHT")
            y=y+32
        end
        local row=R.Button(p,"",0,y,500,35,function() R.Go("community",id) end,selected and "current" or "row",R.Title(team))
        row.light=colors[team.raid]
        R.Text(row,L("Team").."   "..team.letter,22,0,98,35,14,selected and C.green or C.light)
        if v then
            local n=v.cap-v.planned
            local label=n==0 and L("Full") or n.." "..L("open")
            if n==1 and L("open")=="libres" then label="1 libre" end
            R.Text(row,v.date:sub(6).."   "..v.time,122,0,136,35,13,C.light)
            R.Text(row,label,367,0,111,35,13,n==0 and C.green or C.gold,"RIGHT")
            R.Text(row,v.planned.."/"..v.cap,262,0,97,35,13,C.light,"RIGHT")
        elseif announced then
            R.Text(row,"—",122,0,136,35,13,C.muted)
            R.Text(row,"Not announced",262,0,216,35,13,C.muted,"RIGHT")
        else
            -- With no posted dates, show the format without implying any vacancies.
            local groups=team.cap/5
            for i=1,groups do R.Rule(row,482-(groups-i+1)*22,16,18,3,colors[raid],selected and .65 or .23) end
            if canLead(id) then R.Text(row,"Leader",122,0,140,35,13,C.muted) end
        end
        if selected then R.Text(row,">",481,0,17,35,14,C.green,"CENTER") end
        y=y+36
    end
    details(p,t,post,lead,announced)
    if G.dev or post or lead or G.lastError or not R.db.settings.noReferrals then
        R.Rule(p,0,384,1040,1,C.muted,.17)
    end
    if G.dev then
        R.Text(p,"No messages leave this preview.",10,387,1024,32,13,C.muted)
    else
        local left=0
        if post or lead then
            R.Button(p,"Retry sync",0,388,157,30,sync,"link")
            left=165
        end
        if not R.db.settings.noReferrals and G.Mode()=="guild" then
            R.Button(p,"Dungeon referrals",left,388,225,30,G.CheckReferral,G.PendingReferral() and "active" or "link")
        end
        local hint=G.lastError or lead and "Update the board after changing your plan." or post and "Only your character and signup go to the raid leader."
        if hint then R.Text(p,hint,401,387,633,32,13,G.lastError and C.red or C.muted,"RIGHT") end
    end
end
