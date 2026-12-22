local _, R = ...
local G, C, L = R.Guild, R.C, R.L

-- The tick uses pooled textures so all font packs show the same state.
-- An inherited rank gets only the tick. The outline denotes a direct toggle.
local function tick(p,x,y)
    for j=0,2 do R.Rule(p,x+j,y+j,2,2,C.green,1) end
    for j=1,5 do R.Rule(p,x+2+j,y+2-j,2,2,C.green,1) end
end
local function choice(p,name,x,y,w,selected,fn)
    local b=R.Button(p,R.Raw(name),x,y,w,27,fn,selected and "current" or "row",R.Raw(name))
    local color=selected and C.green or C.muted
    local alpha=selected and .92 or .56
    R.Rule(b,9,7,13,1,color,alpha)
    R.Rule(b,9,19,13,1,color,alpha)
    R.Rule(b,9,8,1,11,color,alpha)
    R.Rule(b,21,8,1,11,color,alpha)
    if selected then tick(b,11,13) end
    b.label:ClearAllPoints()
    b.label:SetPoint("TOPLEFT",b,"TOPLEFT",30,0)
    b.label:SetSize(w-38,27)
    R.FitLabel(b.label,name,13,selected and C.green or C.light,w-38)
end

-- Edits stay in this dialog until the guild master chooses a scope.
function G.EditPolicy(t)
    if not t or G.dev or not G.IsGM() or R.Team()~=t or not G.Data() then return end
    local owner,scope,week=G.Me(),G.Scope(),R.db.week
    local draft,titles,rows=G.Policy(t.id),G.RankNames(),G.Roster()
    local revisions,counts,players={},{},{}
    for i=1,7 do revisions[i]=G.Policy(i).rev end
    for key,row in pairs(rows) do
        counts[row.rank]=(counts[row.rank] or 0)+1
        if row.rank>0 then players[#players+1]=key end
    end
    table.sort(players)
    local function current()
        if G.dev or G.Scope()~=scope or G.Me()~=owner or not G.IsGM() or R.db.week~=week or R.Team()~=t then
            return false
        end
        local ranks=G.RankNames()
        for i=1,9 do if ranks[i]~=titles[i] then return false end end
        for i=1,7 do if G.Policy(i).rev~=revisions[i] then return false end end
        return true
    end
    local function guard()
        if current() then return true end
        R.CloseModal()
        R.Toast("Access changed")
        return false
    end
    local edit,confirm
    local search,page="",1
    local function save(all)
        if not guard() then return end
        G.Refresh()
        if not guard() or not R.HasModal() then return end
        local ok,err
        if all then ok,err=G.SetAllPolicies(draft.ranks,draft.names)
        else ok,err=G.SetPolicy(t.id,draft.ranks,draft.names) end
        if not ok then
            if all then edit() end
            R.Toast(err)
            return
        end
        R.CloseModal()
        R.Toast(L("Access changed").."   /   "..(all and L("All seven teams") or R.Title(t)).."   /   "..L("Queued"))
    end
    confirm=function()
        if not guard() then return end
        R.Modal("Apply to all teams?",510,145,function(p)
            R.Rule(p,0,3,2,60,C.red,.85)
            R.Text(p,"This replaces access for all seven teams.",16,4,486,28,16,C.light)
            R.Text(p,"The guild master always has access.",16,34,486,26,13,C.muted)
            R.Rule(p,0,83,510,1,C.muted,.22)
            R.Button(p,"Cancel",0,99,124,32,edit,"quiet")
            R.Button(p,"All seven teams",296,99,214,32,function() save(true) end,"gold")
        end)
    end
    edit=function()
        if not guard() then return end
        R.Modal("Team access",808,439,function(p)
            R.Art(p,"Raid"..t.raid,0,0,154,54)
            R.Text(p,R.Title(t),169,1,294,26,17,C.light)
            R.Text(p,L("Guild master").."   /   "..owner,169,27,294,22,13,C.muted)
            R.Text(p,"The guild master always has access.",475,0,333,54,13,C.green,"RIGHT")
            R.Rule(p,0,62,808,1,C.muted,.22)
            R.Rule(p,349,78,1,287,C.muted,.2)
            local left=R.Panel(p,0,73,333,309,C.ink,0)
            local right=R.Panel(p,366,73,442,309,C.ink,0)
            R.Text(right,"Players",10,0,137,29,15,C.gold)
            local list=R.Panel(right,0,41,442,268,C.ink,0)
            local draw
            local function toggle(set,key)
                if not guard() then return end
                set[key]=not set[key] or nil
                draw()
            end
            draw=function()
                R.Clear(left)
                R.Clear(list)
                R.Text(left,"Ranks",8,0,186,29,15,C.gold)
                R.Text(left,"Players",204,0,121,29,12,C.muted,"RIGHT")
                R.Rule(left,0,36,333,1,C.muted,.17)
                R.Rule(list,0,0,442,1,C.muted,.17)
                local y=43
                for i=1,9 do
                    if titles[i] or counts[i] or draft.ranks[i] then
                        local selected=draft.ranks[i]
                        R.Text(left,tostring(i),0,y,26,27,12,C.muted,"CENTER")
                        if titles[i] then
                            choice(left,titles[i],28,y,255,selected,function() toggle(draft.ranks,i) end)
                        else
                            R.Text(left,L("Rank").." "..i.."   /   "..L("Unknown"),38,y,232,27,13,C.muted)
                        end
                        R.Text(left,tostring(counts[i] or 0),285,y,38,27,13,selected and C.green or C.light,"RIGHT")
                        y=y+29
                    end
                end
                local shown={}
                local needle=R.Key(search)
                for _,key in ipairs(players) do
                    if key:find(needle,1,true) then shown[#shown+1]=key end
                end
                local pages=math.max(1,math.ceil(#shown/8))
                page=math.min(pages,math.max(1,page))
                for i=1,8 do
                    local key=shown[(page-1)*8+i]
                    if not key then break end
                    local row,y=rows[key],2+(i-1)*29
                    local selected=draft.names[key]
                    local inherited=draft.ranks[row.rank]
                    choice(list,row.name,0,y,266,selected,function() toggle(draft.names,key) end)
                    local rank=titles[row.rank] or L("Rank").." "..row.rank
                    if inherited then tick(list,277,y+13) end
                    R.Text(list,R.Raw(rank),292,y,146,27,12,
                        inherited and C.green or C.muted,"LEFT")
                end
                if #shown==0 then
                    R.Text(list,L("Players").."   ·   0",6,39,430,27,13,C.muted,"CENTER")
                end
                if page>1 then
                    R.Button(list,"<",0,238,47,27,function() page=page-1 draw() end,"link","Previous page")
                end
                R.Text(list,#shown.."   /   "..#players.."       ·       "..page.." / "..pages,
                    52,238,338,27,12,C.muted,"CENTER")
                if page<pages then
                    R.Button(list,">",395,238,47,27,function() page=page+1 draw() end,"link","Next page")
                end
            end
            R.Input(right,search,149,0,293,29,"Search",function(value)
                search,page=value,1
                draw()
            end)
            draw()
            R.Rule(p,0,386,808,1,C.muted,.26)
            R.Button(p,"Cancel",0,398,104,32,R.CloseModal,"quiet")
            R.Button(p,"All seven teams",119,398,186,32,confirm,"link","This replaces access for all seven teams.")
            R.Text(p,"Only this team",348,398,223,32,13,C.muted,"RIGHT")
            R.Button(p,"Save permissions",586,398,222,32,function() save(false) end,"gold",R.Title(t))
        end)
    end
    edit()
end
