local _, R = ...
local C = {gold="ffda92",ink="0b1723",muted="9fb5c6",light="f2f2e9",green="7ee3cd",red="ffa18c",blue="86cdf8"}
R.C = C
local function rgb(c)
    return tonumber(c:sub(1,2),16)/255,tonumber(c:sub(3,4),16)/255,tonumber(c:sub(5,6),16)/255
end
local function position(v,p,x,y,w,h)
    v:ClearAllPoints()
    v:SetPoint("TOPLEFT",p,"TOPLEFT",x,-y)
    v:SetSize(w,h)
end
local function tint(t,c,alpha)
    t:SetVertexColor(rgb(c))
    t:SetAlpha(alpha or 1)
end
local function art(p,layer,file)
    local t = p:CreateTexture(nil,layer)
    t:SetTexture(R.media..file..".tga")
    return t
end
local function font(f,size,color)
    local face=GameFontNormal and GameFontNormal:GetFont() or STANDARD_TEXT_FONT
    if not f:SetFont(face,size,"") then f:SetFontObject(GameFontNormal) end
    f:SetTextColor(rgb(color))
end
local function label(p)
    local f=p:CreateFontString(nil,"OVERLAY","GameFontNormal")
    f:SetJustifyV("MIDDLE")
    f:SetWordWrap(false)
    f:SetShadowOffset(0,-1)
    f:SetShadowColor(0,0,0,.45)
    return f
end
local function fit(f,txt,size,c,w)
    font(f,size,c)
    f:SetText(txt)
    if f.GetUnboundedStringWidth then
        local width=f:GetUnboundedStringWidth()
        if width>w then font(f,math.max(11,math.floor(size*w/width)),c) end
    end
end
R.FitLabel=fit
-- Children stay with the parent that owns their draw layer. No global reparenting.
local function take(p,kind,make)
    local pool=p.rrPool
    if not pool then pool={} p.rrPool=pool end
    local group=pool[kind]
    if not group then group={n=0} pool[kind]=group end
    group.n=group.n+1
    local v=group[group.n]
    if not v then v=make(p) group[group.n]=v end
    v:Show()
    return v
end
local function endHover(b)
    b:SetScript("OnUpdate",nil)
    b.glow:Hide()
    b.edge:Hide()
    b.spark:Hide()
    for _,mote in ipairs(b.motes or {}) do mote:Hide() end
    b.under:Hide()
    b.pressed:Hide()
    if b.hero then b.hero:SetAlpha(1) end
    if b.hoverLabel then
        b.hoverLabel:SetTextColor(rgb(b.idleColor))
        b.hoverLabel=nil
    end
    if b.ownsTip and GameTooltip and GameTooltip:IsOwned(b) then GameTooltip:Hide() end
    b.ownsTip=nil
end
function R.Clear(p)
    if not p.rrPool then return end
    p.fieldOrder=nil
    for kind,group in pairs(p.rrPool) do
        for i=1,group.n do
            local v=group[i]
            if kind=="button" then
                endHover(v)
                v:SetScript("OnClick",nil)
                v:SetScript("OnDragStart",nil)
                v:SetScript("OnDragStop",nil)
                v:SetScript("OnReceiveDrag",nil)
                v:RegisterForDrag()
                v.tip=nil
                v.hero=nil
            elseif kind=="scroller" then
                v.edit.callback=nil
                v.edit:ClearFocus()
                v.edit:SetText("")
            elseif kind=="input" then
                v.callback=nil
                v:ClearFocus()
                v:SetText("")
            end
            if kind~="text" and kind~="texture" and kind~="rule" then R.Clear(v) end
            v:Hide()
        end
        group.n=0
    end
end
function R.Text(p,text,x,y,w,h,size,c,align)
    local f=take(p,"text",label)
    position(f,p,x,y,w,h)
    f:SetJustifyH(align or "LEFT")
    f:SetWordWrap(false)
    if h>=(size or 15)*2.5 or tostring(text):find("\n") then
        f:SetWordWrap(true)
        font(f,size or 15,c or C.light)
        f:SetText(R.L(text))
    else fit(f,R.L(text),size or 15,c or C.light,w) end
    return f
end
function R.Art(p,file,x,y,w,h,c,alpha)
    local t=take(p,"texture",function(parent) return parent:CreateTexture(nil,"BACKGROUND") end)
    t:SetTexture(R.media..file..".tga")
    position(t,p,x,y,w,h)
    -- The three original raid paintings are 512 x 256. Crop to cover.
    if t.SetTexCoord then
        local u,v=1,1
        if file:match("^Raid[123]$") then
            u,v=math.min(1,w/(2*h)),math.min(1,2*h/w)
        end
        t:SetTexCoord(.5-u/2,.5+u/2,.5-v/2,.5+v/2)
    end
    tint(t,c or "ffffff",alpha)
    return t
end
function R.Rule(p,x,y,w,h,c,a)
    local t=take(p,"rule",function(parent) return parent:CreateTexture(nil,"BORDER",nil,-1) end)
    position(t,p,x,y,w,h)
    local r,g,b=rgb(c or C.muted)
    t:SetColorTexture(r,g,b,a or 1)
    return t
end
function R.Panel(p,x,y,w,h,c,a)
    local v=take(p,"panel",function(parent)
        local f=CreateFrame("Frame",nil,parent)
        f.fill=f:CreateTexture(nil,"BACKGROUND",nil,-8)
        f.fill:SetAllPoints()
        return f
    end)
    position(v,p,x,y,w,h)
    local r,g,b=rgb(c or C.ink)
    v.fill:SetColorTexture(r,g,b,a or 1)
    return v
end
local lastSound=-1
function R.Sound(name)
    if R.db.settings.mute or not PlaySoundFile then return end
    local now=GetTime()
    if name=="click" and now-lastSound<.085 then return end
    lastSound=now
    pcall(PlaySoundFile,R.media..name..".ogg","SFX")
end
local function follow(b,dt)
    b.elapsed=b.elapsed+dt
    if dt>0 and b.elapsed<.025 then return end
    b.life=b.life+b.elapsed
    b.elapsed=0
    local w,h=b:GetWidth(),b:GetHeight()
    local x,y=w/2,h/2
    local moving=not R.db.settings.still
    if moving and b:GetLeft() and b:GetTop() then
        local mx,my=GetCursorPosition()
        local scale=b:GetEffectiveScale()
        x=math.min(w,math.max(0,mx/scale-b:GetLeft()))
        y=math.min(h,math.max(0,b:GetTop()-my/scale))
    end
    local radius=math.min(w*.93,h*2.8,190)
    local extent=math.min(h,radius)
    local a=moving and math.min(1,.3+b.life*8) or 1
    local pulse=moving and math.sin(b.life*4) or 0
    position(b.glow,b,math.min(w-radius,math.max(0,x-radius/2)),math.min(h-extent,math.max(0,y-extent/2)),radius,extent)
    b.glow:SetAlpha(((b.hero and .31 or .17)+.035*pulse)*a)
    local sweep=math.max(0,math.min(w-12,x-6))
    position(b.spark,b,sweep,h-8,12,12)
    b.spark:SetAlpha(.82+.16*pulse)
    b.edge:SetAlpha(a*(b.hero and .95 or .70))
    if b.hero then
        b.hero:SetAlpha(.94+.055*pulse)
        if moving then
            if not b.motes then
                b.motes={}
                for k=1,5 do
                    local mote=art(b,"ARTWORK","Spark")
                    mote:SetBlendMode("ADD")
                    tint(mote,b.light or C.gold)
                    b.motes[k]=mote
                end
            end
            for k,mote in ipairs(b.motes) do
                local u=(b.life*.71+k*.23)%1
                local d=4+8*math.sin(u*math.pi)
                local px=x+math.cos(k*2.4+b.life*2)*(11+u*34)
                local py=y+12-u*43+math.sin(k*2.4)*9
                position(mote,b,math.max(2,math.min(w-d-2,px)),math.max(2,math.min(h-d-2,py)),d,d)
                mote:SetAlpha(.96*math.sin(u*math.pi))
                mote:Show()
            end
        end
    end
end
local function enter(b)
    if b.resizing then return end
    b.life,b.elapsed=0,0
    if b.style=="tab" or b.style=="link" or b.style=="quiet" then
        b.hoverLabel=b.label
        b.label:SetTextColor(rgb(C.light))
    end
    b.under:Show()
    b.glow:Show()
    b.edge:Show()
    b.spark:Show()
    follow(b,0)
    if not R.db.settings.still then b:SetScript("OnUpdate",follow) end
    if b.tip and GameTooltip then
        GameTooltip:SetOwner(b,"ANCHOR_RIGHT")
        GameTooltip:SetText(b.tip,1,.91,.72,1,true)
        GameTooltip:Show()
        b.ownsTip=true
    end
end
local function makeButton(p)
    local b=CreateFrame("Button",nil,p)
    b.wash=b:CreateTexture(nil,"BACKGROUND",nil,-1)
    b.wash:SetAllPoints()
    b.mark=b:CreateTexture(nil,"BORDER")
    b.base=art(b,"BACKGROUND","Tab")
    b.base:SetAllPoints()
    b.under=art(b,"BORDER","Tab")
    b.under:SetAllPoints()
    tint(b.under,C.green,.10)
    b.glow=art(b,"ARTWORK","Gleam")
    b.glow:SetBlendMode("ADD")
    b.edge=b:CreateTexture(nil,"ARTWORK")
    b.edge:SetColorTexture(.5,.94,.85,1)
    b.spark=art(b,"OVERLAY","Spark")
    tint(b.spark,C.gold)
    b.pressed=art(b,"BORDER","Tab")
    b.pressed:SetAllPoints()
    tint(b.pressed,"192334",.55)
    b:SetScript("OnMouseDown",function(self) self.pressed:Show() end)
    b:SetScript("OnMouseUp",function(self) self.pressed:Hide() end)
    b.label=label(b)
    b.label:SetJustifyH("CENTER")
    b:SetScript("OnEnter",enter)
    b:SetScript("OnLeave",endHover)
    b:SetScript("OnHide",endHover)
    endHover(b)
    return b
end
-- A full button silhouette is reserved for the next action.
-- Reset every property on reuse: a roster row can later become a tab.
function R.Button(p,text,x,y,w,h,fn,style,tip)
    local b=take(p,"button",makeButton)
    position(b,p,x,y,w,h)
    b.light=nil
    b.style=style
    local row=style=="row" or style=="current"
    local tab=style=="tab" or style=="tabOn"
    local active=style=="active" or style=="selected" or style=="tabOn" or style=="current"
    local primary=style=="gold"
    local inset=row and 10 or 4
    b.label:SetJustifyH(row and "LEFT" or "CENTER")
    position(b.label,b,inset,0,math.max(1,w-inset*2),h)
    position(b.edge,b,3,h-2,w-6,1)
    local s=R.L(text)
    b:Enable()
    b:RegisterForClicks("LeftButtonUp")
    b.label:SetShadowColor(0,0,0,primary and 0 or .4)
    local color=primary and C.ink or style=="danger" and C.red or active and C.green
        or style=="link" and C.blue or (style=="quiet" or tab) and C.muted or C.light
    b.idleColor=color
    fit(b.label,s,primary and 14 or h<=23 and 12 or 13,color,w-inset*2)
    b.base:SetShown(primary)
    if primary then tint(b.base,"ffcf76",.97) end
    local wash=style=="current" and .10 or style=="selected" and .13 or style=="active" and .08
        or (not style and s~="") and .075 or style=="danger" and .05 or 0
    b.wash:SetShown(wash>0)
    if wash>0 then
        local r,g,blue=rgb(active and C.green or style=="danger" and C.red or C.blue)
        b.wash:SetColorTexture(r,g,blue,wash)
    end
    b.mark:SetShown(active)
    if active then
        if style=="current" then position(b.mark,b,0,3,2,h-6)
        else position(b.mark,b,tab and 7 or 1,h-2,w-(tab and 14 or 2),2) end
        b.mark:SetColorTexture(.39,.86,.76,style=="active" and .52 or .95)
    end
    tint(b.glow,primary and "ffd676" or "89e9fa")
    b.tip=tip and R.L(tip) or (b.label.IsTruncated and b.label:IsTruncated() and s or nil)
    b:SetScript("OnClick",function(self,which)
        if R.AllowAction and not R.AllowAction(self) then return end
        R.Sound("click")
        if fn then fn(self,which) end
    end)
    return b
end

local function makeInput(p)
    local e=CreateFrame("EditBox",nil,p)
    e:SetAutoFocus(false)
    e:SetTextInsets(9,9,5,5)
    e:SetFontObject(GameFontNormal)
    font(e,14,C.light)
    local bg=e:CreateTexture(nil,"BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(.018,.05,.08,.96)
    e.line=e:CreateTexture(nil,"ARTWORK")
    e.line:SetColorTexture(.34,.68,.8,.8)
    e.hint=label(e)
    e.hint:SetJustifyH("LEFT")
    e:SetScript("OnEditFocusGained",function(self) self.line:SetColorTexture(1,.83,.51,1) end)
    e:SetScript("OnEditFocusLost",function(self) self.line:SetColorTexture(.34,.68,.8,.8) end)
    e:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    e:SetScript("OnTextChanged",function(self,user)
        local value=self:GetText()
        if not R.Safe(value) then return end
        self.hint:SetShown(value=="")
        if user and self.callback then self.callback(value,self) end
    end)
    return e
end
function R.Input(p,value,x,y,w,h,placeholder,onChange,multi)
    local e
    if multi then
        local scroller=take(p,"scroller",function(parent)
            local frame=CreateFrame("ScrollFrame",nil,parent)
            local fill=frame:CreateTexture(nil,"BACKGROUND")
            fill:SetAllPoints()
            fill:SetColorTexture(.018,.05,.08,.96)
            local input=makeInput(frame)
            frame:SetScrollChild(input)
            frame.edit=input
            frame:EnableMouse(true)
            frame:EnableMouseWheel(true)
            frame:SetScript("OnMouseDown",function() input:SetFocus() end)
            frame:SetScript("OnMouseWheel",function(self,n)
                self:SetVerticalScroll(math.max(0,math.min(self:GetVerticalScrollRange(),self:GetVerticalScroll()-n*36)))
            end)
            input:SetScript("OnCursorChanged",function(_,_,cy,_,ch)
                if not frame:IsVisible() or not cy or not ch then return end
                local offset=frame:GetVerticalScroll()
                local top=-cy
                if top<offset then frame:SetVerticalScroll(math.max(0,top))
                elseif top+ch>offset+frame:GetHeight() then frame:SetVerticalScroll(top+ch-frame:GetHeight()) end
            end)
            frame:SetScript("OnHide",function() input.callback=nil input:ClearFocus() end)
            return frame
        end)
        position(scroller,p,x,y,w,h)
        scroller:SetVerticalScroll(0)
        e=scroller.edit
        e:SetSize(w,h)
    else
        e=take(p,"input",makeInput)
        position(e,p,x,y,w,h)
    end
    e:SetMultiLine(not not multi)
    if e.SetMaxBytes then e:SetMaxBytes(multi and 48000 or 1024) end
    e:SetMaxLetters(multi and 12000 or 256)
    e:SetScript("OnEnterPressed",not multi and function(self) self:ClearFocus() end or nil)
    position(e.hint,e,10,0,w-20,math.min(38,h))
    position(e.line,e,0,h-2,w,2)
    fit(e.hint,R.L(placeholder or ""),13,C.muted,w-20)
    e:SetText(value or "")
    e:SetCursorPosition(0)
    e.hint:SetShown((value or "")=="")
    e.callback=onChange
    p.fieldOrder=p.fieldOrder or {}
    local fields=p.fieldOrder
    local index=#fields+1
    fields[index]=e
    e:SetScript("OnTabPressed",function(self)
        if #fields==1 then self:ClearFocus() return end
        local step=IsShiftKeyDown and IsShiftKeyDown() and -1 or 1
        fields[(index-1+step)%#fields+1]:SetFocus()
    end)
    return e
end

local windows={}
local function clamp(value,lo,hi) return math.min(hi,math.max(lo,value)) end
-- Convert a physical screen target to UIParent units. The addon never changes
-- the game's global scale. Manual zoom and saved positions remain authoritative.
local function nativeScale(h)
    local ui=UIParent.GetEffectiveScale and UIParent:GetEffectiveScale() or 1
    if type(ui)~="number" or ui<=0 then return 1 end
    local pixels=h*ui
    if type(GetPhysicalScreenSize)=="function" then
        local ok,_,height=pcall(GetPhysicalScreenSize)
        if ok and type(height)=="number" and height>=720 and h>0 then
            pixels,ui=height,height/h
        end
    elseif pixels<1000 then return 1 end
    local target=clamp(1.04+(pixels-1440)/2400,.91,1.52)
    return target/ui
end
local function align(f)
    local saved=R.db.windows[f.key]
    if not saved then
        saved=f.key=="dock" and {x=UIParent:GetWidth()*.33,y=UIParent:GetHeight()*.28} or {}
        R.db.windows[f.key]=saved
    end
    local w,h=UIParent:GetWidth(),UIParent:GetHeight()
    local fit=math.min((w-12)/f:GetWidth(),(h-12)/f:GetHeight())
    local standard=math.min(fit,nativeScale(h))
    local scale=math.max(.1,clamp(tonumber(saved.scale) or standard,standard*.8,fit))
    f:SetScale(scale)
    f:ClearAllPoints()
    local dx=math.max(0,(w/scale-f:GetWidth())*.5)
    local dy=math.max(0,(h/scale-f:GetHeight())*.5)
    f:SetPoint("CENTER",UIParent,"CENTER",clamp((saved.x or 0)/scale,-dx,dx),clamp((saved.y or 0)/scale,-dy,dy))
end
local function remember(f)
    local x,y=f:GetCenter()
    local cx,cy=UIParent:GetCenter()
    local saved=R.db.windows[f.key]
    if x and cx then saved.x,saved.y=x*f:GetScale()-cx,y*f:GetScale()-cy end
end
local function zoom(f,scale)
    R.db.windows[f.key].scale=scale
    align(f)
    R.db.windows[f.key].scale=f:GetScale()
end
local modal,toast
local function fitDialog(f)
    f:SetScale(math.min(R.main and R.main:GetScale() or 1,
        (UIParent:GetWidth()-16)/f:GetWidth(),(UIParent:GetHeight()-16)/f:GetHeight()))
end
function R.Align(reset)
    for _,f in ipairs(windows) do
        if reset then R.db.windows[f.key]=nil end
        align(f)
    end
    if modal and modal:IsShown() then fitDialog(modal.canvas) end
    if toast and toast:IsShown() then toast:SetScale(math.min(1,UIParent:GetWidth()/632)) end
end
function R.NewWindow(name,w,h,title,key)
    local f=CreateFrame("Frame",name,UIParent)
    f:Hide()
    f.key=key
    local main=key=="main"
    f:SetSize(w+56,h+84)
    f:SetFrameStrata(key=="dock" and "DIALOG" or "HIGH")
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetMovable(true)
    f.shell=art(f,"BACKGROUND","Shell")
    f.shell:SetAllPoints()
    f.logo=art(f,"ARTWORK","Horn")
    position(f.logo,f,21,main and 10 or 13,main and 33 or 36,main and 33 or 36)
    f.caption=R.Text(f,title,62,main and 9 or 13,w-159,35,main and 17 or 16,C.light)
    f.body=CreateFrame("Frame",nil,f)
    position(f.body,f,28,main and 0 or 60,w,main and h+49 or h)
    local grip=CreateFrame("Frame",nil,f)
    f.grip=grip
    position(grip,f,12,7,main and 173 or w-98,main and 38 or 46)
    grip:EnableMouse(true)
    grip:SetScript("OnEnter",function(self)
        if GameTooltip then
            GameTooltip:SetOwner(self,"ANCHOR_TOP")
            GameTooltip:SetText(R.L("Drag the header to move. Scroll over the header to resize."),1,.91,.72,1,true)
            GameTooltip:Show()
        end
    end)
    grip:SetScript("OnLeave",function(self)
        if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    grip:RegisterForDrag("LeftButton")
    grip:SetScript("OnDragStart",function() grip:GetScript("OnLeave")(grip) f:StartMoving() end)
    local function stop()
        f:StopMovingOrSizing()
        remember(f)
    end
    grip:SetScript("OnDragStop",stop)
    grip:SetScript("OnHide",function() grip:GetScript("OnLeave")(grip) f:StopMovingOrSizing() end)
    grip:EnableMouseWheel(true)
    grip:SetScript("OnMouseWheel",function(_,n) zoom(f,f:GetScale()+n*.055) end)
    R.Button(f,"-",w-78,main and 12 or 16,30,29,function() zoom(f,f:GetScale()-.08) end,"quiet","Smaller")
    R.Button(f,"+",w-46,main and 12 or 16,30,29,function() zoom(f,f:GetScale()+.08) end,"quiet","Larger")
    f.close=R.Button(f,"x",w-12,main and 12 or 16,35,29,function() f:Hide() end,"quiet","Hide")
    local resize=R.Button(f,"//",w+6,h+57,32,21,nil,"quiet","Drag to resize")
    resize:RegisterForDrag("LeftButton")
    resize:SetScript("OnDragStart",function(self)
        self.resizing=true
        local sx,sy=GetCursorPosition()
        local scale=f:GetScale()
        self:SetScript("OnUpdate",function()
            local x,y=GetCursorPosition()
            zoom(f,scale+2*math.max(-600,((x-sx)-(y-sy)))/(UIParent:GetEffectiveScale()*(w+h)))
        end)
    end)
    local function finishResize(self) self.resizing=nil endHover(self) end
    resize:SetScript("OnHide",finishResize)
    resize:SetScript("OnDragStop",finishResize)
    resize:SetScript("OnLeave",function(self) if not self.resizing then endHover(self) end end)
    if main then
        -- A second drag surface remains reachable when the tab strip is full.
        local rail=CreateFrame("Frame",nil,f)
        position(rail,f,29,h+51,w-27,27)
        rail:EnableMouse(true)
        rail:EnableMouseWheel(true)
        rail:RegisterForDrag("LeftButton")
        for _,event in ipairs({"OnMouseWheel","OnDragStart","OnDragStop","OnHide"}) do
            rail:SetScript(event,grip:GetScript(event))
        end
    end
    windows[#windows+1]=f
    align(f)
    f:HookScript("OnShow",function()
        align(f)
        f.shell:SetAlpha(R.db.settings.opaque and 1 or .96)
    end)
    if name and UISpecialFrames then table.insert(UISpecialFrames,name) end
    return f
end

function R.CloseModal()
    if modal then
        modal:Hide()
        R.Clear(modal.body)
    end
end
function R.HasModal() return modal and modal:IsShown() or false end
local modalToken=0
function R.ModalToken() return modalToken end
function R.Modal(title,w,h,build)
    modalToken=modalToken+1
    R.CloseModal()
    if not modal then
        modal=CreateFrame("Frame","RaidRecallDialog",UIParent)
        modal:Hide()
        modal:SetFrameStrata("FULLSCREEN_DIALOG")
        modal:SetAllPoints(UIParent)
        modal:EnableMouse(true)
        local dim=modal:CreateTexture(nil,"BACKGROUND")
        dim:SetAllPoints()
        dim:SetColorTexture(.005,.013,.024,.65)
        local canvas=CreateFrame("Frame",nil,modal)
        canvas:SetPoint("CENTER")
        local shell=art(canvas,"BACKGROUND","Shell")
        shell:SetAllPoints()
        modal.canvas=canvas
        modal.body=CreateFrame("Frame",nil,canvas)
        modal.title=label(canvas)
        modal.title:SetJustifyH("LEFT")
        modal.exit=R.Button(canvas,"x",0,0,32,30,R.CloseModal,"quiet","Close")
        modal:SetScript("OnHide",function(self)
            R.Clear(self.body)
            if R.AfterDialog then R.AfterDialog() end
        end)
        if UISpecialFrames then table.insert(UISpecialFrames,"RaidRecallDialog") end
    end
    local f=modal.canvas
    f:SetSize(w+56,h+86)
    fitDialog(f)
    position(modal.title,f,28,13,w-47,36)
    fit(modal.title,R.L(title),17,C.gold,w-47)
    position(modal.exit,f,w-4,15,32,30)
    position(modal.body,f,28,57,w,h)
    modal:Show()
    build(modal.body)
end
function R.Confirm(title,message,accept,fn,cancel)
    R.Modal(title,530,184,function(p)
        local f=R.Text(p,message,2,0,526,124,16,C.light)
        f:SetWordWrap(true)
        font(f,14,C.light)
        R.Button(p,"Cancel",4,138,148,38,function()
            R.CloseModal()
            if cancel then cancel() end
        end)
        R.Button(p,accept,290,138,235,38,function() R.CloseModal() fn() end,"gold")
    end)
end
local function expire(self,dt)
    self.ttl=self.ttl-dt
    if self.ttl<=0 then self:Hide()
    elseif not R.db.settings.still then self:SetAlpha(math.min(1,self.ttl*4)) end
end
function R.Toast(msg)
    local main=R.main
    if main and main:IsShown() and not (modal and modal:IsShown()) then
        if toast then toast:Hide() end
        if not main.notice then
            local notice=CreateFrame("Frame",nil,main)
            main.notice=notice
            notice:SetFrameStrata("TOOLTIP")
            position(notice,main,289,main:GetHeight()-32,595,23)
            notice.message=label(notice)
            position(notice.message,notice,0,0,595,23)
            notice.message:SetJustifyH("CENTER")
            notice:SetScript("OnUpdate",expire)
        end
        local notice=main.notice
        fit(notice.message,R.L(msg),13,C.gold,595)
        notice.ttl=3.5
        notice:SetAlpha(1)
        notice:Show()
        return
    end
    if not toast then
        toast=CreateFrame("Frame",nil,UIParent)
        toast:SetFrameStrata("TOOLTIP")
        toast:SetPoint("TOP",UIParent,"TOP",0,-42)
        toast:SetSize(612,60)
        local bg=art(toast,"BACKGROUND","Shell")
        bg:SetAllPoints()
        toast.message=label(toast)
        position(toast.message,toast,17,4,578,52)
        toast.message:SetJustifyH("CENTER")
        toast.message:SetWordWrap(true)
        font(toast.message,16,C.gold)
        toast:SetScript("OnUpdate",expire)
    end
    toast:SetScale(math.min(1,UIParent:GetWidth()/632))
    toast.message:SetText(R.L(msg))
    toast.ttl=3.5
    toast:SetAlpha(1)
    toast:Show()
end
