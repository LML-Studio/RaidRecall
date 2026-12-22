local _, R = ...
local G, C, L = R.Guild, R.C, R.L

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
        R.Modal("Apply to all teams?",558,193,function(p)
            local banner=R.Panel(p,0,4,558,76,"392633",.9)
            R.Art(banner,"Seal",14,10,54,54)
            R.Text(banner,"This replaces access for all seven teams.",84,4,456,68,17,C.light)
            R.Text(p,"The guild master always has access.",4,86,550,34,14,C.muted,"CENTER")
            R.Button(p,"Cancel",4,143,180,40,edit)
            R.Button(p,"All seven teams",272,143,282,40,function() save(true) end,"gold")
        end)
    end
    edit=function()
        if not guard() then return end
        R.Modal("Team access",838,513,function(p)
            local header=R.Panel(p,0,0,838,65,"15344a",.96)
            R.Art(header,"Raid"..t.raid,0,0,130,65)
            R.Text(header,R.Title(t),146,3,308,31,19,C.gold)
            R.Text(header,L("Guild master").."   /   "..owner,146,31,308,29,14,C.light)
            R.Art(header,"Seal",465,10,46,46)
            R.Text(header,"The guild master always has access.",524,4,300,56,15,C.green)

            local left=R.Panel(p,0,74,372,378,"11283a",.98)
            local right=R.Panel(p,382,74,456,378,"11283a",.98)
            R.Text(right,"Players",14,6,132,31,17,C.gold)
            local list=R.Panel(right,10,45,436,324,C.ink,.35)
            local draw
            local function toggle(set,key)
                if not guard() then return end
                set[key]=not set[key] or nil
                draw()
            end
            draw=function()
                R.Clear(left)
                R.Clear(list)
                R.Text(left,"Ranks",14,6,190,31,17,C.gold)
                R.Text(left,"Players",226,6,132,31,14,C.muted,"RIGHT")
                for i=1,9 do
                    local y=44+(i-1)*36
                    local selected=draft.ranks[i]
                    R.Text(left,tostring(i),8,y,27,32,15,C.muted,"CENTER")
                    if titles[i] then
                        local label=(selected and "[x]  " or "[ ]  ")..titles[i]
                        R.Button(left,R.Raw(label),38,y,270,32,function() toggle(draft.ranks,i) end,
                            selected and "selected" or nil,R.Raw(titles[i]))
                    else
                        R.Text(left,L("Rank").." "..i.."   /   "..L("Unknown"),38,y,270,32,14,C.muted,"CENTER")
                    end
                    R.Text(left,tostring(counts[i] or 0),310,y,50,32,15,selected and C.green or C.light,"CENTER")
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
                    local row,y=rows[key],(i-1)*36
                    local selected=draft.names[key]
                    local inherited=draft.ranks[row.rank]
                    local label=(selected and "[x]  " or "[ ]  ")..row.name
                    R.Button(list,R.Raw(label),0,y,272,32,function() toggle(draft.names,key) end,
                        selected and "selected" or nil,R.Raw(row.name))
                    local rank=titles[row.rank] or L("Rank").." "..row.rank
                    R.Text(list,R.Raw((inherited and "[x]  " or "")..rank),282,y,148,32,14,
                        inherited and C.green or C.muted,"LEFT")
                end
                if page>1 then
                    R.Button(list,"<",0,290,51,32,function() page=page-1 draw() end,nil,"Previous page")
                end
                R.Text(list,#shown.."   /   "..#players.."       ·       "..page.." / "..pages,
                    60,290,316,32,14,C.muted,"CENTER")
                if page<pages then
                    R.Button(list,">",385,290,51,32,function() page=page+1 draw() end,nil,"Next page")
                end
            end
            R.Input(right,search,150,5,296,33,"Search",function(value)
                search,page=value,1
                draw()
            end)
            draw()
            R.Button(p,"Cancel",0,465,140,41,R.CloseModal,"quiet")
            R.Button(p,"All seven teams",162,465,216,41,confirm,nil,"This replaces access for all seven teams.")
            R.Text(p,"Only this team",385,465,176,41,14,C.muted,"RIGHT")
            R.Button(p,"Save permissions",578,465,260,41,function() save(false) end,"gold",R.Title(t))
        end)
    end
    edit()
end
