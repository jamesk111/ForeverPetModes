local _, F = ...
local G = F.training
local win, render, returnFromMap
local gold = {0.93,0.76,0.45}
local ivory = {0.95,0.91,0.82}
local dim = {0.73,0.74,0.68}
local green = {0.68,0.88,0.66}
local amber = {0.90,0.56,0.36}

local function text(parent,font,color)
    local f = parent:CreateFontString(nil,"OVERLAY",font or "GameFontHighlightSmall")
    f:SetTextColor(unpack(color or ivory))
    f:SetJustifyH("LEFT")
    f:SetJustifyV("MIDDLE")
    return f
end
local function rect(parent, color, layer)
    local t = parent:CreateTexture(nil,layer or "BACKGROUND")
    t:SetColorTexture(unpack(color))
    return t
end
local function region(f,x,y,width,height)
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT",x,-y)
    f:SetSize(width,height)
    f.viewHeight = height
end
local function line(parent,x,y,w,h)
    local t = rect(parent,{0.56,0.46,0.30,0.6},"BORDER")
    region(t,x,y,w,h)
    return t
end
local function control(parent, caption, callback)
    local b = CreateFrame("Button",nil,parent)
    b.fill = rect(b,{0.14,0.15,0.13,1})
    b.fill:SetAllPoints()
    local edge = b:CreateTexture(nil,"BORDER")
    edge:SetAllPoints()
    F.skinTexture(edge,"Edge",6,4)
    edge:SetVertexColor(0.74,0.70,0.58)
    b.edge = edge
    b.label = text(b,nil,ivory)
    b.label:SetPoint("LEFT",5,0)
    b.label:SetPoint("RIGHT",-5,0)
    b.label:SetJustifyH("CENTER")
    b.label:SetWordWrap(false)
    b.label:SetText(caption)
    b:SetScript("OnDisable",function(self) self:SetAlpha(0.42) end)
    b:SetScript("OnEnable",function(self) self:SetAlpha(1) end)
    local hover = b:CreateTexture(nil,"HIGHLIGHT")
    hover:SetAllPoints()
    hover:SetColorTexture(1,0.91,0.72,0.12)
    b:SetScript("OnClick",callback)
    return b
end
local function active(b,on)
    if on then
        b.fill:SetColorTexture(0.16,0.25,0.18,1)
        b.label:SetTextColor(unpack(green))
        if b.edge then b.edge:SetVertexColor(0.93,0.76,0.45) end
    else
        b.fill:SetColorTexture(0.12,0.13,0.12,1)
        b.label:SetTextColor(unpack(ivory))
        if b.edge then b.edge:SetVertexColor(0.74,0.70,0.58) end
    end
end

local function updateThumb(list, offset, viewH)
    local h = viewH or (list.GetHeight and list:GetHeight()) or list.viewHeight or list.layoutHeight or 0
    local maxScroll = math.max(0, (list.totalHeight or 0) - h)
    local show = maxScroll > 0 and h > 0
    list.track:SetShown(show)
    list.thumb:SetShown(show)
    if list.scrollBar then list.scrollBar:SetShown(show) end
    if not show then return end
    local thumbH = math.max(18, math.floor(h * h / list.totalHeight))
    local travel = math.max(0, h - thumbH)
    local y = math.floor(travel * (math.min(maxScroll, math.max(0, offset)) / maxScroll))
    list.thumb:ClearAllPoints()
    list.thumb:SetSize(5, thumbH)
    list.thumb:SetPoint("TOP", list.track, "TOP", 0, -y)
end

local function scroller(parent)
    local f = CreateFrame("ScrollFrame",nil,parent)
    local body = CreateFrame("Frame",nil,f)
    f:SetScrollChild(body)
    f.backdrop = rect(f,{0.060,0.068,0.062,0.85},"BACKGROUND")
    f.backdrop:SetAllPoints()
    f.frameEdges = {}
    for _, side in ipairs({
        {"TOPLEFT","TOPRIGHT",0,1},{"BOTTOMLEFT","BOTTOMRIGHT",0,1},
        {"TOPLEFT","BOTTOMLEFT",1,0},{"TOPRIGHT","BOTTOMRIGHT",1,0},
    }) do
        local e = rect(f,{0.42,0.36,0.24,0.45},"BORDER")
        e:SetPoint(side[1])
        e:SetPoint(side[2])
        if side[3] > 0 then e:SetWidth(side[3]) end
        if side[4] > 0 then e:SetHeight(side[4]) end
        f.frameEdges[#f.frameEdges+1] = e
    end
    local bar = CreateFrame("Frame",nil,f)
    bar:SetWidth(11)
    bar:SetPoint("TOPLEFT",f,"TOPRIGHT",1,0)
    bar:SetPoint("BOTTOMLEFT",f,"BOTTOMRIGHT",1,0)
    bar:EnableMouse(true)
    f.scrollBar = bar
    f.track = rect(bar,{0.08,0.09,0.085,0.85},"BORDER")
    f.track:SetWidth(5)
    f.track:SetPoint("TOP",bar,"TOP",0,0)
    f.track:SetPoint("BOTTOM",bar,"BOTTOM",0,0)
    f.thumb = rect(bar,{0.68,0.56,0.34,0.88},"ARTWORK")
    bar:Hide()
    f.track:Hide()
    f.thumb:Hide()
    local function viewHeight(self)
        local h = self.GetHeight and self:GetHeight() or 0
        if not h or h <= 0 then h = self.viewHeight or self.layoutHeight or 0 end
        return h
    end
    local function scrubToCursor()
        local h = viewHeight(f)
        local maxScroll = math.max(0, (f.totalHeight or 0) - h)
        local top = bar.GetTop and bar:GetTop()
        local _, cy = GetCursorPosition()
        local scale = bar.GetEffectiveScale and bar:GetEffectiveScale() or 1
        if not top or not cy or maxScroll <= 0 or h <= 0 then return end
        local thumbH = math.max(18, math.floor(h * h / f.totalHeight))
        local travel = math.max(1, h - thumbH)
        local localY = math.max(0, math.min(travel, top - (cy / scale) - thumbH * 0.5))
        local nextOffset = maxScroll * (localY / travel)
        f:SetVerticalScroll(nextOffset)
        updateThumb(f, nextOffset, h)
    end
    bar:SetScript("OnMouseDown",function(self)
        scrubToCursor()
        self:SetScript("OnUpdate", scrubToCursor)
    end)
    bar:SetScript("OnMouseUp",function(self) self:SetScript("OnUpdate", nil) end)
    bar:SetScript("OnHide",function(self) self:SetScript("OnUpdate", nil) end)
    f:EnableMouseWheel(true)
    f:SetScript("OnMouseWheel",function(self,delta)
        local step = self.rowHeight or 30
        local current = self:GetVerticalScroll() or 0
        local h = viewHeight(self)
        local maxScroll = math.max(0, (self.totalHeight or 0) - h)
        local nextOffset = math.max(0, math.min(maxScroll, current - delta * step))
        self:SetVerticalScroll(nextOffset)
        updateThumb(self, nextOffset, h)
    end)
    f:SetScript("OnVerticalScroll",function(self,offset)
        updateThumb(self, offset or 0, viewHeight(self))
    end)
    f.body, f.rows = body, {}
    return f
end
local function finishRows(list,n,height,width)
    for i=n+1,#list.rows do list.rows[i]:Hide() end
    list.rowHeight, list.totalHeight = height, n * height
    list.body:SetSize(width,math.max(1,list.totalHeight))
    local current = list:GetVerticalScroll() or 0
    local h = list.GetHeight and list:GetHeight() or 0
    if not h or h <= 0 then h = list.viewHeight or list.layoutHeight or 0 end
    local maxScroll = math.max(0,list.totalHeight - h)
    if current > maxScroll then
        current = maxScroll
        list:SetVerticalScroll(current)
    end
    updateThumb(list, current, h)
end
local function listRow(list,i,w,h)
    local row = list.rows[i]
    if not row then
        row = CreateFrame("Button",nil,list.body)
        row.fill = rect(row,{0.12,0.13,0.12,1})
        row.fill:SetAllPoints()
        row.bar = rect(row,gold,"ARTWORK")
        row.bar:SetPoint("TOPLEFT")
        row.bar:SetPoint("BOTTOMLEFT")
        row.bar:SetWidth(2)
        row.bar:Hide()
        row.sep = rect(row,{0.34,0.30,0.22,0.28},"BORDER")
        row.sep:SetPoint("BOTTOMLEFT")
        row.sep:SetPoint("BOTTOMRIGHT")
        row.sep:SetHeight(1)
        row.icon = row:CreateTexture(nil,"ARTWORK")
        row.icon:SetTexCoord(0.08,0.92,0.08,0.92)
        row.title = text(row,"GameFontHighlight",ivory)
        row.note = text(row,nil,dim)
        row.title:SetWordWrap(false)
        row.note:SetWordWrap(false)
        local rowHover = row:CreateTexture(nil,"HIGHLIGHT")
        rowHover:SetAllPoints()
        rowHover:SetColorTexture(1,0.91,0.72,0.09)
        row:SetScript("OnClick",function(self) self.choose() end)
        list.rows[i] = row
    end
    region(row,0,(i-1)*h,w,h-1)
    row:Show()
    return row
end

local function choose(skill,rank,source)
    win.skill, win.rank, win.detail = skill, rank, true
    win.source, win.sourceRank = source,rank
    win.sources:SetVerticalScroll(0)
    render()
end

local function selectedPet(w)
    if w.petChoice == "active" then return G.pet end
    if type(w.petChoice) == "number" then
        if G.pet and G.pet.id == w.petChoice then return G.pet end
        return G.storage().pets[w.petChoice]
    end
    return G.goalPet()
end

local function attachTip(frame, title, body)
    frame:SetScript("OnEnter",function(self)
        if not GameTooltip or not GameTooltip.SetOwner then return end
        GameTooltip:SetOwner(self,"ANCHOR_TOP")
        GameTooltip:SetText(type(title)=="function" and title(self) or title)
        local extra = type(body)=="function" and body(self) or body
        if extra and extra~="" then GameTooltip:AddLine(extra,1,1,1,true) end
        GameTooltip:Show()
    end)
    frame:SetScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
end

local function formatCoins(copper)
    if not copper or copper <= 0 then return nil end
    if C_CurrencyInfo and C_CurrencyInfo.GetCoinTextureString then
        return C_CurrencyInfo.GetCoinTextureString(copper)
    end
    if GetCoinTextureString then return GetCoinTextureString(copper) end
    local g = math.floor(copper / 10000)
    local s = math.floor((copper % 10000) / 100)
    local c = copper % 100
    local parts = {}
    if g > 0 then parts[#parts + 1] = g .. "g" end
    if s > 0 then parts[#parts + 1] = s .. "s" end
    if c > 0 then parts[#parts + 1] = c .. "c" end
    return table.concat(parts, " ")
end

local function paintHeaderPortrait(w, pet)
    if pet and pet == G.pet and SetPortraitTexture and UnitExists and not issecretvalue(UnitExists("pet")) and UnitExists("pet") then
        SetPortraitTexture(w.portrait, "pet")
        w.portrait:SetTexCoord(0, 1, 0, 1)
    elseif pet and type(pet.displayID) == "number" and SetPortraitTextureFromCreatureDisplayID then
        SetPortraitTextureFromCreatureDisplayID(w.portrait, pet.displayID)
        w.portrait:SetTexCoord(0, 1, 0, 1)
    elseif pet and pet.icon then
        w.portrait:SetTexture(pet.icon)
        w.portrait:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    else
        F.skinTexture(w.portrait, "Bears")
        w.portrait:SetTexCoord(0, 1, 0.23, 0.82)
    end
end

local function build()
    local w = CreateFrame("Frame","ForeverPetModesTrainingGuide",UIParent)
    win = w
    w:Hide()
    w:SetFrameStrata("DIALOG")
    w:EnableMouse(true)
    w:SetMovable(true)
    w:SetClampedToScreen(true)
    w:RegisterForDrag("LeftButton")
    w:SetScript("OnDragStart",function(self) self:StartMoving() end)
    w:SetScript("OnDragStop",function(self) self:StopMovingOrSizing() end)
    w:SetPoint("CENTER")
    table.insert(UISpecialFrames,"ForeverPetModesTrainingGuide")
    local bg = w:CreateTexture(nil,"BACKGROUND")
    bg:SetAllPoints()
    F.skinTexture(bg,"Panel",20,13)
    local field = rect(w,{0.045,0.055,0.050,0.97},"BORDER")
    field:SetPoint("TOPLEFT",7,-7)
    field:SetPoint("BOTTOMRIGHT",-7,7)
    local portraitBg = rect(w,{0.08,0.09,0.08,1},"ARTWORK")
    region(portraitBg,14,12,46,46)
    w.portrait = w:CreateTexture(nil,"ARTWORK",nil,1)
    w.portrait:SetPoint("TOPLEFT",portraitBg,"TOPLEFT",2,-2)
    w.portrait:SetPoint("BOTTOMRIGHT",portraitBg,"BOTTOMRIGHT",-2,2)
    local portraitRim = w:CreateTexture(nil,"OVERLAY")
    portraitRim:SetAllPoints(portraitBg)
    F.skinTexture(portraitRim,"Edge",6,4)
    portraitRim:SetVertexColor(0.84,0.74,0.52)
    local heading = text(w,"GameFontNormalLarge",gold)
    heading:SetWordWrap(false)
    heading:SetText("Pet Training")
    w.heading = heading
    w.identity = text(w,nil,dim)
    w.identity:SetWordWrap(false)
    w.close = control(w,"×",function() w:Hide() end)
    w.close:SetSize(28,25)
    w.close:SetPoint("TOPRIGHT",-14,-15)
    w.petSelect = control(w,"Choose pet",function(self)
        if not MenuUtil then return end
        MenuUtil.CreateContextMenu(self,function(_,root)
            root:CreateButton("Current pet",function() w.petChoice="active" render() end)
            if G.getGoal() then root:CreateButton("Tracked pet",function() w.petChoice=nil render() end) end
            local pets={}
            for id,p in pairs(G.storage().pets) do pets[#pets+1]={id=id,pet=p} end
            table.sort(pets,function(a,b)
                if a.pet.name==b.pet.name then return a.id<b.id end
                return a.pet.name<b.pet.name
            end)
            for _,choice in ipairs(pets) do
                local p,id=choice.pet,choice.id
                root:CreateButton(p.name.." · "..(p.family or "?").." · Lv. "..(p.level or "?").."  #"..id,
                    function() w.petChoice=id render() end)
            end
        end)
    end)
    w.petSelect:SetPoint("RIGHT",w.close,"LEFT",-6,0)
    w.petSelect:SetSize(91,25)
    attachTip(w.petSelect,"Choose pet","Inspect the active pet, tracked pet, or a previously seen pet.")
    w.rule = line(w,14,66,540,1)
    w.paneRule = rect(w,{0.56,0.46,0.30,0.42},"BORDER")
    w.library = CreateFrame("Frame",nil,w)
    w.detailPane = CreateFrame("Frame",nil,w)
    w.search = CreateFrame("EditBox",nil,w.library)
    w.search.fill = rect(w.search,{0.075,0.085,0.08,1})
    w.search.fill:SetAllPoints()
    w.search.edge = w.search:CreateTexture(nil,"BORDER")
    w.search.edge:SetAllPoints()
    F.skinTexture(w.search.edge,"Edge",6,4)
    w.search.edge:SetVertexColor(0.62,0.56,0.44)
    w.search:SetAutoFocus(false)
    w.search:SetMaxLetters(80)
    w.search:SetFontObject("GameFontHighlightSmall")
    w.search:SetTextInsets(8,22,0,0)
    w.search:SetScript("OnEditFocusGained",function(self) self.edge:SetVertexColor(unpack(gold)) end)
    w.search:SetScript("OnEditFocusLost",function(self) self.edge:SetVertexColor(0.62,0.56,0.44) end)
    w.placeholder = text(w.search,nil,dim)
    w.placeholder:SetPoint("LEFT",8,0)
    w.placeholder:SetText("Search skills, beasts or zones")
    w.clearSearch = CreateFrame("Button",nil,w.search)
    w.clearSearch:SetSize(18,18)
    w.clearSearch:SetPoint("RIGHT",-3,0)
    w.clearSearch.label = text(w.clearSearch,nil,dim)
    w.clearSearch.label:SetAllPoints()
    w.clearSearch.label:SetJustifyH("CENTER")
    w.clearSearch.label:SetText("×")
    w.clearSearch:SetScript("OnEnter",function(self) self.label:SetTextColor(unpack(ivory)) end)
    w.clearSearch:SetScript("OnLeave",function(self) self.label:SetTextColor(unpack(dim)) end)
    w.clearSearch:SetScript("OnClick",function()
        w.search:SetText("")
        w.list:SetVerticalScroll(0)
        render()
    end)
    w.clearSearch:Hide()
    w.search:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    w.search:SetScript("OnEnterPressed",function(self)
        self:ClearFocus()
        for _,row in ipairs(w.list.rows) do
            if row:IsShown() and row.item.skill==w.skill then row.choose() return end
        end
    end)
    w.search:SetScript("OnTextChanged",function() w.list:SetVerticalScroll(0) render() end)
    w.search:SetScript("OnArrowPressed",function(_,key)
        if key~="UP" and key~="DOWN" then return end
        local rows=w.list.rows
        for i,row in ipairs(rows) do
            if row:IsShown() and row.item.skill==w.skill then
                local nextRow=rows[key=="UP" and i-1 or i+1]
                if nextRow and nextRow:IsShown() then
                    local item=nextRow.item
                    w.skill,w.rank,w.source,w.sourceRank=item.skill,item.rank,item.source,item.rank
                    render()
                    local offset=(key=="UP" and i-2 or i)*43
                    local current=w.list:GetVerticalScroll() or 0
                    local viewH=w.list:GetHeight()
                    if offset<current then w.list:SetVerticalScroll(offset)
                    elseif viewH and offset+43>current+viewH then w.list:SetVerticalScroll(offset+43-viewH) end
                end
                return
            end
        end
    end)
    w.mine = control(w.library,"My pet",function() w.all,w.autoAll=false,false w.list:SetVerticalScroll(0) render() end)
    w.every = control(w.library,"All skills",function() w.all,w.autoAll=true,false w.list:SetVerticalScroll(0) render() end)
    w.list = scroller(w.library)
    w.empty = text(w.library,nil,dim)
    w.empty:SetText("No matching skills. Try another search or choose All skills.")
    local pane = w.detailPane
    w.back = control(pane,"‹  Skills",function() w.detail=false render() end)
    w.skillIcon = pane:CreateTexture(nil,"ARTWORK")
    w.skillIcon:SetTexCoord(0.07,0.93,0.07,0.93)
    w.skillName = text(pane,"GameFontNormalLarge",ivory)
    w.skillName:SetWordWrap(false)
    w.skillMeta = text(pane,nil,dim)
    w.skillMeta:SetWordWrap(false)
    w.ranks = {}
    w.card = CreateFrame("Frame",nil,pane)
    local cardFill = rect(w.card,{0.098,0.12,0.10,1})
    cardFill:SetAllPoints()
    w.accent = rect(w.card,green,"ARTWORK")
    w.accent:SetPoint("TOPLEFT") w.accent:SetPoint("BOTTOMLEFT") w.accent:SetWidth(2)
    w.step = text(w.card,"GameFontHighlight",green)
    w.step:SetWordWrap(false)
    w.cost = text(w.card,nil,ivory)
    w.cost:SetWordWrap(false)
    w.effect = text(w.card,nil,dim)
    w.effect:SetJustifyV("TOP")
    w.families = text(w.card,nil,dim)
    w.families:SetWordWrap(false)
    w.where = text(pane,"GameFontNormal",gold)
    w.where:SetWordWrap(false)
    w.sources = scroller(pane)
    w.noSource = text(pane,nil,dim)
    local function showMap(waypoint)
        if not w.source or InCombatLockdown() then return end
        G.mapLocation(w.source,waypoint)
        if WorldMapFrame and WorldMapFrame:IsShown() then
            returnFromMap = not waypoint
            w:Hide()
        end
    end
    w.map = control(pane,"Show on map",function() showMap(false) end)
    w.pin = control(pane,"Set waypoint",function() showMap(true) end)
    w.track = control(pane,"Track rank",function()
        local pet = selectedPet(w)
        if not pet or not w.rank then return end
        G.track(pet,w.rank)
        w.petChoice=nil
        render()
    end)
    attachTip(w.map,"Show on map","Open the World Map showing this trainer's spot or beast's hunting area without changing your waypoint.")
    attachTip(w.pin,"Set waypoint","Place a map pin at this teacher and close the guide.")
    attachTip(w.track,"Track rank","Keep this pet and rank pinned through taming and stable swaps.")
    w.goal = control(w,"",function()
        local g = G.getGoal()
        if g then
            w.petChoice=nil
            w.search:SetText("")
            local skill=F.trainingCatalog.skills[g.key]
            local pet=G.goalPet()
            w.all=not pet or not G.compatible(skill,pet.family)
            w.autoAll=false
            choose(skill,skill.ranks[g.rank])
        end
    end)
    w.goal.label:SetJustifyH("LEFT")
    w.goal.label:SetWordWrap(true)
    attachTip(w.goal,"Tracked training goal","Jump directly to the tracked skill and rank.")
    w.goal:Hide()
end

local function populateSkills(w,pet,width)
    local query = (w.search:GetText() or ""):lower():match("^%s*(.-)%s*$")
    w.placeholder:SetShown(query=="")
    w.clearSearch:SetShown(query~="")
    local rows = {}
    for _,skill in ipairs(G.skills) do
        if w.all or not pet or G.compatible(skill,pet.family) then
            local rank,score,hint,source=G.searchRank(skill,query,pet)
            if rank then rows[#rows+1]={skill=skill,rank=rank,score=score,hint=hint,source=source} end
        end
    end
    table.sort(rows,function(a,b)
        if not w.all and a.score~=b.score then return a.score<b.score end
        return G.name(a.skill)<G.name(b.skill)
    end)
    local found=false
    for _,row in ipairs(rows) do if w.skill==row.skill then found=true break end end
    if not found or query~=w.lastQuery then
        w.lastQuery=query
        w.source=rows[1] and rows[1].source
        w.sourceRank=rows[1] and rows[1].rank
        w.skill=rows[1] and rows[1].skill
        w.rank=rows[1] and rows[1].rank
    end
    w.empty:SetShown(#rows==0)
    for i,item in ipairs(rows) do
        local row=listRow(w.list,i,width,43)
        region(row.icon,8,7,28,28)
        row.icon:SetTexture(item.rank.spell and C_Spell.GetSpellTexture(item.rank.spell) or 134400)
        if not row.petRank then
            row.petRank=text(row,nil,gold)
            row.petRank:SetJustifyH("RIGHT")
        end
        local rankOnPet=pet and pet.ranks[item.skill.key]
        region(row.petRank,width-53,3,46,18)
        row.petRank:SetText(rankOnPet and ("Rank "..rankOnPet) or "")
        region(row.title,43,3,width-(rankOnPet and 99 or 50),18)
        region(row.note,43,22,width-50,15)
        row.title:SetText(G.name(item.skill))
        local state = G.advice(item.rank, pet, pet ~= nil and pet == G.pet)
        local future = pet and pet.level and item.rank.level > pet.level
        local actionable = state == "ready" or state == "practice" or state == "beast" or state == "trainer"
            or state == "starting" or state == "points" or state == "slots" or state == "hunterLevel"
            or state == "prereq" or state == "return"
        local note = item.hint
        if actionable and not future and not note:lower():find("rank ", 1, true) then
            note = "Rank " .. item.rank.number .. " · " .. note
        end
        row.note:SetText(note)
        local noteColor = (future and state ~= "practice" and state ~= "trained") and dim
            or (state == "ready" or state == "practice") and green
            or (state == "beast" or state == "trainer" or state == "starting") and gold
            or (state == "points" or state == "slots" or state == "hunterLevel" or state == "prereq" or state == "return") and amber
            or dim
        row.note:SetTextColor(unpack(noteColor))
        local selected=item.skill==w.skill
        row.fill:SetColorTexture(selected and 0.14 or 0.08,selected and 0.21 or 0.095,selected and 0.15 or 0.09,1)
        row.bar:SetShown(selected)
        if selected then row.bar:SetColorTexture(unpack(noteColor == dim and gold or noteColor)) end
        row.item=item
        row.choose=function() choose(item.skill,item.rank,item.source) end
    end
    finishRows(w.list,#rows,43,width)
end

local function populateSources(w,rank,width,h,narrow,alreadyLearned)
    local sources=G.sources(rank)
    local old=w.sourceRank==rank and w.source or nil
    w.sourceRank=rank
    w.source=old or sources[1]
    local hunterLevel = UnitLevel and UnitLevel("player")
    if issecretvalue(hunterLevel) then hunterLevel = nil end
    local bodyWidth = width - 10
    local singleLine = not narrow and bodyWidth >= 380
    local rowH = singleLine and 26 or 34
    for i,source in ipairs(sources) do
        local row=listRow(w.sources,i,bodyWidth,rowH)
        local selected=w.source==source
        row.fill:SetColorTexture(selected and 0.18 or 0.08,selected and 0.18 or 0.095,selected and 0.13 or 0.09,1)
        row.bar:SetShown(selected)
        if selected then row.bar:SetColorTexture(unpack(alreadyLearned and dim or gold)) end
        row.icon:Hide()
        row.title:SetText(source.name)
        local level=source.min and ("Lv. "..source.min..(source.max and source.max~=source.min and "–"..source.max or "").."  ·  ") or ""
        local tameNote = ""
        local tooHigh = false
        if not rank.skill.trainer then
            if not source.min then
                tameNote = "  ·  Level unconfirmed"
                tooHigh = true
            elseif hunterLevel and source.min > hunterLevel then
                tameNote = "  ·  Too high (Lv. " .. source.min .. "+)"
                tooHigh = true
            elseif hunterLevel and source.max and source.max > hunterLevel then
                tameNote = "  ·  Tameable Lv. " .. source.min .. (hunterLevel > source.min and ("–" .. hunterLevel) or "")
            end
        end
        row.title:SetTextColor(unpack(tooHigh and dim or ivory))
        row.note:SetText(level..source.zone..(source.class and "  ·  "..source.class or "")..(source.instance and "  ·  Instance" or "")..tameNote)
        if singleLine then
            local leftW = math.min(188, math.floor(bodyWidth * 0.38))
            region(row.title,8,4,leftW,18)
            region(row.note,leftW+12,4,bodyWidth-leftW-18,18)
            row.note:SetJustifyH("RIGHT")
        else
            region(row.title,8,2,bodyWidth-16,16)
            region(row.note,8,17,bodyWidth-16,14)
            row.note:SetJustifyH("LEFT")
        end
        row.choose=function() w.source=source render() end
    end
    finishRows(w.sources,#sources,rowH,bodyWidth)
    w.noSource:SetShown(#sources==0)
    w.noSource:SetText(rank.skill.key=="growl" and rank.number<=2 and "Check the Beast Training spell in your spellbook." or "No confirmed teacher for this rank.")
    w.sources:SetAlpha(alreadyLearned and 0.68 or 1)
    w.where:SetTextColor(unpack(alreadyLearned and dim or gold))
    local loc=w.source
    local canMap = loc and loc.map and not InCombatLockdown()
    w.map:SetEnabled(not not canMap)
    w.pin:SetEnabled(not not (canMap and (loc.packed or loc.x) and C_Map and C_Map.SetUserWaypoint and UiMapPoint
        and (not C_Map.CanSetUserWaypointOnMap or C_Map.CanSetUserWaypointOnMap(loc.map))))
    local headingPrefix = rank.skill.trainer and "Pet trainers" or "Teaching beasts"
    if alreadyLearned then
        w.map.label:SetText(loc and loc.map and not loc.x and not loc.packed and "Show zone" or "Show on map")
        w.where:SetText(headingPrefix .. "  ·  Already learned by hunter")
    elseif loc and loc.map and not loc.x and not loc.packed then
        w.map.label:SetText("Show zone")
        w.where:SetText(headingPrefix .. "  ·  Exact spawn unknown")
    elseif loc and not loc.map and loc.instance then
        w.map.label:SetText("Show on map")
        w.where:SetText("Teaching beasts  ·  Inside instance (map unavailable)")
    else
        w.map.label:SetText("Show on map")
        w.where:SetText(headingPrefix)
    end
end

local function detail(w,pet,width,height,narrow)
    local skill,r=w.skill,w.rank
    local y = narrow and 28 or 0
    region(w.back,0,0,72,narrow and 24 or 26)
    w.back:SetShown(narrow)
    local iconSize = narrow and 36 or 38
    region(w.skillIcon,0,y,iconSize,iconSize)
    w.skillIcon:SetTexture(r.spell and C_Spell.GetSpellTexture(r.spell) or 134400)
    region(w.skillName,iconSize+10,y,width-iconSize-10,22)
    w.skillName:SetText(G.name(skill))
    region(w.skillMeta,iconSize+10,y+22,width-iconSize-10,15)
    local have=pet and pet.ranks[skill.key]
    local known=G.knowledge(r)
    w.skillMeta:SetText((have and "Pet rank "..have or "Pet rank "..(pet and pet.complete and "—" or "unknown"))..
        "   ·   "..(known==true and "Hunter knows rank "..r.number or known==false and "Hunter has yet to learn rank "..r.number or "Hunter knowledge unknown"))
    y=y+(narrow and 40 or 48)
    local size=math.min(37,math.floor((width-(#skill.ranks-1)*3)/#skill.ranks))
    local rankHeight = narrow and 22 or 24
    for i,rank in ipairs(skill.ranks) do
        local b=w.ranks[i]
        if not b then
            b=control(w.detailPane,"",function(self) choose(w.skill,self.rank) end)
            b.pip=rect(b,green,"ARTWORK")
            b.pip:SetPoint("BOTTOMLEFT",2,1)
            b.pip:SetPoint("BOTTOMRIGHT",-2,1)
            b.pip:SetHeight(2)
            b.pip:Hide()
            w.ranks[i]=b
        end
        region(b,(i-1)*(size+3),y,size,rankHeight)
        b.label:SetText(i) b.rank=rank
        active(b,rank==r)
        if rank == r then
            b.pip:SetColorTexture(unpack(green))
            b.pip:Show()
        elseif have and i <= have then
            b.fill:SetColorTexture(0.11,0.17,0.12,1)
            b.label:SetTextColor(0.62,0.86,0.62)
            b.pip:SetColorTexture(0.45,0.72,0.45,0.85)
            b.pip:Show()
        elseif G.knowledge(rank) == true then
            b.label:SetTextColor(unpack(gold))
            b.pip:SetColorTexture(unpack(gold))
            b.pip:Show()
        elseif pet and pet.level and rank.level > pet.level then
            b.label:SetTextColor(0.52,0.53,0.49)
            b.pip:Hide()
        else
            b.label:SetTextColor(unpack(ivory))
            b.pip:Hide()
        end
        attachTip(b,function() return "Rank "..i.."  ·  Pet Lv. "..rank.level end,function()
            local _,hint = G.advice(rank,pet,pet and pet==G.pet)
            return hint
        end)
        b:Show()
    end
    for i=#skill.ranks+1,#w.ranks do w.ranks[i]:Hide() end
    y=y+(narrow and 27 or 33)
    local state,hint=G.advice(r,pet,pet and pet==G.pet)
    local accentColor = (state=="ready" or state=="practice") and green
        or (state=="beast" or state=="trainer" or state=="starting") and gold
        or (state=="trained" or state=="unknown" or state=="browse") and dim
        or amber
    w.accent:SetColorTexture(unpack(accentColor))
    region(w.step,11,6,width-20,17)
    w.step:SetText(hint)
    w.step:SetTextColor(unpack(accentColor))
    region(w.cost,11,25,width-20,16)
    local formattedPrice = known ~= true and formatCoins(r.price) or nil
    local price = formattedPrice and ("   ·   "..formattedPrice) or ""
    local cost=G.cost(r,pet)
    local costText=cost.." TP"
    if have and have<r.number then
        costText=math.max(0,cost-G.cost(skill.ranks[have],pet)).." TP to upgrade"
    end
    w.cost:SetText("Rank "..r.number.."   ·   Pet Lv. "..r.level.."   ·   "..costText..price)
    local effect=r.spell and C_Spell.GetSpellDescription and C_Spell.GetSpellDescription(r.spell)
    local family=#skill.families==0 and "All hunter pet families" or table.concat(skill.families,", ")
    local hasEffect = effect and effect ~= ""
    w.effect:SetText(hasEffect and effect or (skill.unconfirmed and "Family eligibility unconfirmed." or family))
    w.effect:SetWidth(width-21)
    local measuredEffect = math.ceil((w.effect.GetStringHeight and w.effect:GetStringHeight()) or 14)
    local effectHeight = math.max(15, math.min(38, measuredEffect))
    region(w.effect,11,44,width-21,effectHeight)
    local familyTop = 44 + effectHeight + (hasEffect and 4 or 0)
    region(w.families,11,familyTop,width-21,14)
    w.families:SetShown(hasEffect)
    if hasEffect then w.families:SetText("Families: "..(skill.unconfirmed and "Unconfirmed" or family)) end
    local cardHeight = math.max(72, math.min(104, hasEffect and (familyTop + 20) or (44 + effectHeight + 8)))
    region(w.card,0,y,width,cardHeight)
    w.card:SetScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_TOP") GameTooltip:SetText(G.name(skill))
        if hasEffect then GameTooltip:AddLine(effect,1,1,1,true) end
        GameTooltip:AddLine(skill.unconfirmed and "Family eligibility unconfirmed" or family,0.9,0.8,0.6,true)
        GameTooltip:Show()
    end)
    w.card:SetMouseMotionEnabled(true) w.card:SetScript("OnLeave",function() GameTooltip:Hide() end)
    y=y+cardHeight+(narrow and 7 or 9)
    region(w.where,0,y,width,16)
    y=y+(narrow and 19 or 21)
    region(w.sources,0,y,width-10,math.max(35,height-y-34))
    region(w.noSource,8,y+2,width-16,42)
    region(w.map,0,height-26,103,25)
    region(w.pin,108,height-26,100,25)
    region(w.track,width-109,height-26,109,25)
    local g=G.getGoal()
    local tracked=g and g.key==skill.key and g.rank==r.number and pet and (g.pet and g.pet==pet.id or g.sessionID and g.sessionID==pet.sessionID)
    w.track.label:SetText(tracked and "Stop tracking" or "Track rank")
    w.track:SetEnabled(not not (tracked or (pet and (pet.id or pet.sessionID) and G.compatible(skill,pet.family))))
    active(w.track,tracked)
    populateSources(w,r,width,height,narrow,known==true)
end

render=function()
    local w=win
    if not w or not w:IsShown() then return end
    local screenW,screenH=UIParent:GetWidth(),UIParent:GetHeight()
    if not screenW or not screenH then return end
    local narrow=screenW<740
    local width=narrow and math.max(376,math.min(500,screenW-24)) or math.min(830,screenW-32)
    local height=math.max(452,math.min(574,screenH-48))
    w:SetScale(math.min(1,(screenW-12)/width,(screenH-12)/height))
    w:SetSize(width,height)
    local pet=selectedPet(w)
    paintHeaderPortrait(w, pet)
    local progress=G.goalText()
    local lastSeen=""
    if pet and pet~=G.pet then
        lastSeen="  ·  Last seen"..(pet.seen and date and (" "..date("%b %d",pet.seen)) or "")
    end
    region(w.heading,69,12,math.max(80,width-216),22)
    region(w.identity,69,42,width-83,18)
    local idParts
    if pet then
        idParts = {pet.name}
        if pet.family and pet.family ~= pet.name then idParts[#idParts+1] = pet.family end
        if not pet.family then idParts[#idParts+1] = "Unknown family" end
        idParts[#idParts+1] = "Lv. "..(pet.level or "?")
        if lastSeen ~= "" then idParts[#idParts+1] = lastSeen:sub(6) end
        if pet.points then idParts[#idParts+1] = pet.points.." TP" end
    end
    w.identity:SetText(idParts and table.concat(idParts, "  ·  ") or "No pet summoned")
    w.rule:SetWidth(width-28)
    w.goal:SetShown(progress~=nil)
    if progress then
        region(w.goal,15,height-46,width-30,33)
        local goal=G.getGoal()
        w.goal.label:SetText("Tracked  ·  "..G.name(F.trainingCatalog.skills[goal.key]).." "..goal.rank.."    |cffe4ce9e"..progress.."|r")
    end
    local paneHeight=height-77-(progress and 55 or 15)
    local libWidth=narrow and width-32 or math.floor(width*0.34)
    local detailX=narrow and 16 or libWidth+31
    local detailWidth=width-detailX-16
    region(w.library,16,77,libWidth,paneHeight)
    w.paneRule:SetShown(not narrow and w.skill ~= nil)
    if not narrow and w.skill then region(w.paneRule,libWidth+23,77,1,paneHeight) end
    region(w.detailPane,detailX,77,detailWidth,paneHeight)
    region(w.search,0,0,libWidth,26)
    region(w.mine,0,34,math.floor(libWidth/2)-2,25)
    region(w.every,math.floor(libWidth/2)+2,34,math.floor(libWidth/2)-2,25)
    active(w.mine,not w.all) active(w.every,w.all)
    region(w.list,0,68,libWidth-10,paneHeight-68)
    region(w.empty,8,80,libWidth-16,44)
    populateSkills(w,pet,libWidth-10)
    if not w.skill then w.detail=false end
    w.library:SetShown(not narrow or not w.detail)
    w.detailPane:SetShown(w.skill~=nil and (not narrow or w.detail))
    if w.detailPane:IsShown() then detail(w,pet,detailWidth,paneHeight,narrow) end
end

function F.returnFromTrainingMap()
    if returnFromMap then
        returnFromMap=false
        if not InCombatLockdown() then F.openTrainingGuide() end
    end
end

F.refreshTrainingGuide=render
function F.openTrainingGuide()
    if InCombatLockdown() or select(2,UnitClass("player"))~="HUNTER" then return end
    returnFromMap=false
    G.refresh()
    if not win then build() end
    if not G.goalPet() then
        win.all, win.autoAll = true, true
    elseif win.autoAll then
        win.all, win.autoAll = false, false
    end
    win:Show()
    win:Raise()
    render()
end
