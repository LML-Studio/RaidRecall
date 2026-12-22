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
    R.Button(p,"<",x,y,40,32,function() show(math.max(1,page-1)) end)
    R.Text(p,page.." / "..count,x+41,y,w-82,32,15,C.muted,"CENTER")
    R.Button(p,">",x+w-40,y,40,32,function() show(math.min(count,page+1)) end)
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
            R.Text(p,post.date.."   "..post.time.."    ·    "..post.leader,0,0,650,27,17,C.green)
            R.Text(p,"Choose a role and your preferred placement.",0,37,646,25,16,C.light)
            for i,v in ipairs({"Tank","Healer","DPS","Melee DPS","Ranged DPS"}) do
                R.Button(p,v,(i-1)*131,72,125,39,function() role=v show() end,v==role and "selected" or nil)
            end
            R.Text(p,"Class",0,118,310,23,14,C.muted)
            R.Text(p,"Specialization",328,118,311,23,14,C.muted)
            R.Input(p,class,0,145,320,37,"Class",function(v) class=v end)
            R.Input(p,spec,328,145,321,37,"Specialization",function(v) spec=v end)
            for i,v in ipairs({"Core","Bench","Either"}) do
                R.Button(p,v,(i-1)*219,198,211,39,function() pref=v show() end,v==pref and "selected" or nil)
            end
            R.Text(p,G.dev and "No messages leave this preview." or "Only your character and signup go to the raid leader.",0,252,647,29,15,C.muted)
            if former and former.preference~="Withdraw" then
                R.Button(p,"Withdraw",0,309,171,40,function()
                    R.Confirm("Cancel signup?",post.title.."   /   "..post.date.."   "..post.time.."\n"..L("The leader reviews your seat after withdrawal."),
                        "Confirm withdrawal",function() submit("Withdraw") end,show)
                end,"danger")
            end
            R.Button(p,"Cancel",185,309,163,40,R.CloseModal)
            if former and (former.status=="Core" or former.status=="Bench") then
                R.Text(p,"Withdraw before changing an accepted signup.",359,301,291,51,15,C.gold,"RIGHT"):SetWordWrap(true)
            else
                R.Button(p,"Send signup",365,309,284,40,function() submit(pref) end,"gold")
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
            R.Text(p,t.date.."  "..t.time.."      "..count.."/"..t.cap.."   ·   "..here.." "..L("present").."   ·   "..open.." "..L("open"),0,0,625,34,19,C.gold)
            R.Text(p,G.dev and "No messages leave this preview." or "Share open needs with guild members. Keep names and notes private.",0,46,630,40,15,C.light)
            R.Button(p,L("Dungeon referrals").."     "..L(allow and "On" or "Off"),0,94,620,44,function() allow=not allow show() end,allow and "selected" or nil)
            local reset=old and (not owner(old) or old.date~=t.date or old.time~=t.time)
            R.Text(p,reset and "Changing the time or leader starts a fresh signup list." or "Update the board after changing your plan.",0,158,630,49,16,reset and C.red or C.muted)
            if old then
                R.Button(p,"Unpublish",0,253,173,42,function()
                    R.Confirm("Unpublish","Remove this announcement and close signups?","Remove",function() share(false) end)
                end,"danger")
            end
            R.Button(p,"Cancel",186,253,157,42,R.CloseModal)
            R.Button(p,old and "Update board" or "Publish",354,253,273,42,function()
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
                local row=R.Panel(p,0,43+(i-1)%5*64,802,60,"112c3d",.9)
                R.Text(row,R.Raw(e.name),11,3,190,26,17,C.light)
                R.Text(row,vacancy(e),11,29,354,24,14,C.muted)
                R.Text(row,L("Preference").."  ·  "..L(e.preference),208,5,168,23,15,C.gold,"RIGHT")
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
                            R.Button(row,j==3 and "Decline" or choice,393+(j-1)*135,10,129,40,function()
                                R.Confirm("Review signup",e.name.."   /   "..vacancy(e).."\n"..post.title.."   ·   "..post.date.."   "..post.time,
                                    j==3 and "Decline" or choice,function() choose(choice) end,function() show(page) end)
                            end,j==3 and "danger" or j==1 and "gold" or "active")
                        end
                    end
                end
            end
            pages(p,0,376,212,math.ceil(#entries/5),page,show)
            R.Button(p,"Manual entry",269,372,219,39,function() R.Go("roster",t.id) end)
            R.Button(p,"Update board",501,372,301,39,function() publish(t,post) end,"gold")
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
                R.Button(tab,"Guild",0,0,237,39,function() choose(false) row() end,not raid and "selected" or nil)
                R.Button(tab,"Live raid",245,0,241,39,function() choose(true) row() end,raid and "selected" or nil)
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
        R.Button(p,G.previewMember and "Leader preview" or "Member preview",593,50,238,35,function()
            R.Preview(G.previewMember and "leader" or "member")
        end,"active")
        R.Button(p,"Exit preview",838,50,202,35,function() R.Preview() end,"danger")
    elseif G.Mode()=="guild" then
        if G.IsGM() then R.Button(p,"Permissions",578,50,216,35,function() G.EditPolicy(t) end,"active") end
        if G.Can(t.id) then
            R.Button(p,"Check versions",802,50,238,35,function() versions(t) end)
        end
    end
end
local function details(p,t,post,lead)
    local panel=R.Panel(p,529,0,511,374,"112637",.96)
    local header=R.Button(panel,"",0,0,511,112,function()
        if lead then R.Go("roster",t.id) elseif post then signup(t,post) else G.Refresh() end
    end,"quiet",lead and "Manage team" or post and "Sign up" or "Refresh")
    header.hero=R.Art(header,"Raid"..t.raid,0,0,511,112)
    R.Art(header,"Shade",0,0,511,112)
    R.Text(header,R.Title(t),18,42,472,37,25,C.light)
    local line=post and post.date.."   "..post.time.."   ·   "..post.leader or L("Not announced")
    R.Text(header,line,20,79,470,24,16,colors[t.raid])
    local shown=post or lead and G.Describe(t,R.db.week)
    if shown then
        local headline=shown.planned.."/"..t.cap.."  "..L("planned").."    ·    "..shown.here.." "..L("present")
        R.Text(panel,headline,15,116,472,31,17,C.green)
        local needs=shown.needs
        local list=R.Panel(panel,14,150,483,110,"081b2b",.8)
        local function draw(page)
            R.Clear(list)
            if #needs==0 then R.Text(list,"Full",14,25,452,51,19,C.green,"CENTER") end
            for j=(page-1)*3+1,math.min(page*3,#needs) do
                local row=needs[j]
                local y=(j-1)%3*36
                local w=#needs>3 and 324 or 479
                if post and not owner(post) then
                    R.Button(list,vacancy(row),2,y,w,34,function() signup(t,post,row) end,"active","Sign up")
                else R.Text(list,vacancy(row),11,y,w-13,34,16,C.gold) end
            end
            pages(list,332,38,146,math.ceil(#needs/3),page,draw)
        end
        draw(1)
    else
        R.Text(panel,G.Mode()=="unknown" and "Checking guild access" or "Waiting for a shared raid",14,151,482,48,20,C.muted,"CENTER")
    end
    if lead then
        if owner(post) then
            local n=#inbox(t)
            R.Button(panel,L("Signups").."   "..n,14,268,232,41,function() applications(t,post) end,"active")
        elseif post then
            R.Button(panel,"My signup",14,268,232,41,function() signup(t,post) end,"active")
        else R.Text(panel,"Ready to share",15,268,230,41,15,C.green) end
        R.Button(panel,"Manage team",255,268,240,41,function() R.Go("roster",t.id) end)
        R.Button(panel,post and "Update board" or "Publish",14,319,481,43,function() publish(t,post) end,"gold")
    elseif post then
        local e=mine(t,post)
        local label=e and L(e.preference).."   ·   "..L(e.status) or L("Choose your placement")
        if e and (e.status=="Core" or e.status=="Bench") then label=L("Your status").."   ·   "..L(e.status) end
        if e and e.status=="Withdrawn" then label=L("Withdrawn").."  ·  "..L("The leader reviews your seat after withdrawal.") end
        R.Text(panel,label,16,271,472,34,17,C.green,"CENTER")
        R.Button(panel,e and "My signup" or "Sign up",14,318,482,43,function() signup(t,post) end,"gold")
    end
end
function R.views.community(p,t)
    R.Text(p,"Team",12,0,202,26,15,C.gold)
    R.Text(p,"Server time",215,0,133,26,15,C.gold)
    R.Text(p,"Open seats",350,0,153,26,15,C.gold,"RIGHT")
    local post=board(t)
    local lead=canLead(t.id)
    for id,team in ipairs(R.GetWeek(R.db.week).teams) do
        local v=board(team)
        local selected=id==t.id
        local row=R.Button(p,"",0,30+(id-1)*49,513,46,function() R.Go("community",id) end,selected and "active" or "quiet",R.Title(team))
        row.light=colors[team.raid]
        R.Text(row,R.Title(team),12,1,198,43,17,selected and C.green or colors[team.raid])
        if v then
            R.Text(row,v.date:sub(6).."  "..v.time,215,1,135,43,15,C.light)
            local n=v.cap-v.planned
            local label=n==0 and L("Full") or n.." "..L("open")
            if n==1 and L("open")=="libres" then label="1 libre" end
            R.Text(row,label,349,1,151,43,16,n==0 and C.green or C.gold,"RIGHT")
        else R.Text(row,"Not announced",215,1,284,43,15,C.muted,"RIGHT") end
    end
    details(p,t,post,lead)
    if G.dev then R.Text(p,"No messages leave this preview.",4,392,994,40,16,C.gold)
    else
        R.Button(p,"Retry sync",0,388,196,42,function()
            G.Refresh()
            if not G.RequestSync() then R.Toast("No active guild roster.") end
        end)
        if not R.db.settings.noReferrals and G.Mode()=="guild" then
            R.Button(p,"Dungeon referrals",203,388,310,42,G.CheckReferral,G.PendingReferral() and "gold" or nil)
        end
        if G.lastError then R.Text(p,G.lastError,531,388,509,42,15,C.red)
        elseif lead then R.Text(p,"Update the board after changing your plan.",532,388,508,42,15,C.muted)
        elseif post then R.Text(p,"Only your character and signup go to the raid leader.",530,388,506,42,15,C.muted) end
    end
end
