local addonName, F = ...
local appearance = {
    { "width", "Button width", 40, 220 }, { "height", "Button height", 20, 80 },
    { "scale", "Panel scale", 0.5, 2 }, { "spacing", "Button spacing", 0, 32 },
    { "border", "Border thickness", 0, 6 }, { "opacity", "Background opacity", 0, 1 },
    { "inactive", "Inactive color (hex)", "color" },
    { "vertical", "Vertical layout", "toggle" }, { "icons", "Use profile icons", "toggle" },
    { "title", "Show panel title", "toggle" }, { "commandIcons", "Icon-only pet commands", "toggle" },
}
local behavior = {
    { "locked", "Lock position", "toggle" }, { "hideNoPet", "Hide without a pet or care action", "toggle" },
    { "hideCombat", "Hide in combat", "toggle" }, { "instance", "Show main panel in", { "any", "inside", "outside" } },
    { "sound", "Confirmation sound", "toggle" },
    { "huntersOnly", "Hunters only", "toggle" },
    { "showMinimap", "Show minimap button", "toggle" },
    { "panelToggleClick", "Toggle main panel with", { "Left-click", "Right-click" } },
    { "showRecall", "Pet command buttons", "toggle" },
    { "showHappiness", "Pet badge and happiness", "toggle" },
    { "showPetNumbers", "Show health and XP numbers", "toggle" },
    { "indicatorMode", "Ability indicators", { "All abilities", "Pinned abilities" } },
    { "trainingHints", "Beast training tooltips", { "Useful upgrades", "All teachable ranks", "Off" } },
    { "showCare", "Pet care buttons", "toggle" },
    { "skillDisplay", "Skill display", { "Icon and name", "Icon only", "Name only" } },
    { "showHawks", "Show hawk tracker", "toggle" },
    { "panelHidden", "Show main panel", "toggle" },
    { "showIdleHawks", "Show empty hawk tracker", "toggle" },
}
local profileChoices = {}
local readinessFields = {
    { "solo", "Solo outdoors", profileChoices },
    { "dungeon", "Dungeons", profileChoices },
    { "raid", "Raids", profileChoices },
}
local profileFields = {
    { "label", "Button label", "label" }, { "stance", "Pet stance", { "Defensive", "Passive", "Aggressive", "Assist" } },
    { "color", "Active color (hex)", "color" }, { "icon", "Icon file ID", 1, 2147483647 },
    { "rules", "Autocast rules", "rules" },
    { "favorite", "Keybinding favorite", { "None", "1", "2", "3", "4" } },
}
local sections = {
    {name="General", fields={"panelHidden", "showHawks", "showMinimap", "panelToggleClick", "huntersOnly",
        "hideNoPet", "hideCombat", "instance"}},
    {name="Appearance", fields={"locked", "title", "vertical", "icons", "commandIcons", "scale", "width", "height",
        "spacing", "border", "opacity", "inactive"}},
    {name="Pet controls", fields={"showRecall", "showCare", "showHappiness", "showPetNumbers", "sound", "skillDisplay", "trainingHints", "indicatorMode"}},
    {name="Pet Readiness", fields={"solo", "dungeon", "raid"}},
    {name="Hawk tracker", fields={"showHawks", "showIdleHawks"}},
}
local fieldsByKey, sectionFields = {}, {}
for _, group in ipairs({appearance, behavior, readinessFields}) do
    for _, field in ipairs(group) do fieldsByKey[field[1]] = field end
end
for _, section in ipairs(sections) do
    local fields = {}
    for _, key in ipairs(section.fields) do fields[#fields + 1] = assert(fieldsByKey[key]) end
    sectionFields[section.name] = fields
end
local window, page, draft, advanced
local tabs, picks, pinButtons = {}, {}, {}
local render, selectPage, saveChanges
local rows = {}

local function decode(field, raw)
    local kind = field[3]
    if kind == "toggle" or type(kind) == "table" then return raw end
    if kind == "rules" then return F.parseRules(raw) end
    if kind == "color" and raw:match("^%x%x%x%x%x%x$") then return raw:upper() end
    if kind == "label" and #raw <= 40 and raw:match("%S") and not raw:find("[%c|]") then return raw end
    if type(kind) == "number" then
        local n = tonumber(raw)
        if n and n >= kind and n <= field[4] and (field[1] ~= "icon" or n == math.floor(n)) then return n end
        return nil, "Enter a number from " .. kind .. " to " .. field[4] .. "."
    end
    return nil, kind == "color" and "Enter six hex digits, such as 237440." or "Enter a label of 1 to 40 bytes."
end

local function validSaved(field, value)
    local kind = field[3]
    if kind == "toggle" then return type(value) == "boolean" end
    if type(kind) == "table" then
        for _, choice in ipairs(kind) do if value == choice then return true end end
        return false
    end
    if kind == "rules" then
        if type(value) ~= "table" then return false end
        local seen = {}
        for i, rule in pairs(value) do
            if type(i) ~= "number" or i < 1 or i > #value or i ~= math.floor(i)
                or type(rule) ~= "table" or type(rule.id) ~= "number" or rule.id < 1
                or rule.id > 2147483647 or rule.id ~= math.floor(rule.id) or seen[rule.id]
                or type(rule.on) ~= "boolean" or (rule.optional~=nil and type(rule.optional)~="boolean") then return false end
            seen[rule.id] = true
        end
        for i = 1, #value do if value[i] == nil then return false end end
        return true
    end
    if type(kind) == "number" and type(value) ~= "number" then return false end
    if type(kind) == "string" and type(value) ~= "string" then return false end
    return decode(field, tostring(value)) ~= nil
end

local function repair(target, fields, defaults)
    for _, field in ipairs(fields) do
        local key = field[1]
        if not validSaved(field, target[key]) then target[key] = F.copy(defaults[key]) end
    end
end

function F.ensureProfileIDs(db)
    local nextID = math.max(1, F.db and F.db.nextProfileID or 1, db.nextProfileID or 1)
    if nextID ~= math.floor(nextID) or nextID > 2147483647 then nextID = 1 end
    local seen = {}
    for _, p in ipairs(db.profiles) do
        local id = p.bindingID
        if type(id) == "number" and id >= 1 and id < 2147483647 and id == math.floor(id) and not seen[id] then
            seen[id], nextID = true, math.max(nextID, id + 1)
        else p.bindingID = nil end
    end
    for _, p in ipairs(db.profiles) do
        if not p.bindingID then
            p.bindingID, nextID = nextID, nextID + 1
        end
    end
    db.nextProfileID = nextID
    F.readiness.configure(db)
end

function F.loadSettings(saved)
    local db = F.mergeSettings(saved)
    if type(saved) == "table" and saved.skinVersion == nil and saved.opacity == 0.78 then
        db.opacity = F.defaults.opacity
    end
    for _, axis in ipairs({"x", "y"}) do
        local value = db.hawkPosition[axis]
        if type(value) ~= "number" or not (value >= 0 and value <= 1) then
            db.hawkPosition = {}
            break
        end
    end
    for _, key in ipairs({"columnWidth", "minPanelHeight"}) do
        if not (db[key] >= 0 and db[key] < 100000) then db[key] = 0 end
    end
    if type(saved) == "table" and saved.showMinimap == nil and saved.minimapAction == "Off" then
        db.showMinimap = false
    end
    if math.abs(db.minimapAngle) < math.huge then db.minimapAngle = db.minimapAngle % 360
    else db.minimapAngle = F.defaults.minimapAngle end
    repair(db, appearance, F.defaults)
    repair(db, behavior, F.defaults)
    if type(saved)=="table" and saved.commandIcons==nil then db.commandIcons=db.icons end
    for id, pinned in pairs(db.pinnedAbilities) do
        if type(id) ~= "number" or id < 1 or id > 2147483647 or id ~= math.floor(id) or pinned ~= true then
            db.pinnedAbilities[id] = nil
        end
    end
    local anchor = { CENTER=true, TOP=true, TOPLEFT=true, TOPRIGHT=true, BOTTOM=true,
        BOTTOMLEFT=true, BOTTOMRIGHT=true, LEFT=true, RIGHT=true }
    local p = db.position
    if not anchor[p.point] or not anchor[p.relative] or type(p.x) ~= "number" or type(p.y) ~= "number"
        or not (math.abs(p.x) < 100000 and math.abs(p.y) < 100000) then
        db.position = F.copy(F.defaults.position)
    end
    local favorites = {}
    local legacyLabels = type(saved) == "table" and saved.profileLabelVersion == nil
    for i = 1, math.max(#db.profiles, #F.defaults.profiles) do
        local defaults = F.defaults.profiles[i] or F.defaults.profiles[1]
        if type(db.profiles[i]) ~= "table" then db.profiles[i] = F.copy(defaults) end
        local profile = db.profiles[i]
        if legacyLabels and F.defaults.profiles[i] and profile.label == defaults.label .. " Mode" then
            profile.label = defaults.label
        end
        if i > #F.defaults.profiles and not validSaved(profileFields[6], profile.favorite) then profile.favorite = "None" end
        repair(profile, profileFields, defaults)
        if favorites[profile.favorite] then profile.favorite = "None" end
        favorites[profile.favorite] = true
    end
    F.ensureProfileIDs(db)
    return db
end

local function rect(parent, color, layer, sublevel)
    local t = parent:CreateTexture(nil, layer or "BACKGROUND", nil, sublevel or 0)
    t:SetColorTexture(unpack(color))
    return t
end

local function textAt(parent, font, x, y)
    local t = parent:CreateFontString(nil, "OVERLAY", font)
    t:SetPoint("TOPLEFT", x, -y)
    t:SetJustifyH("LEFT")
    return t
end

local function setButtonStyle(b, active)
    if not b.fill then return end
    if active then
        b.fill:SetColorTexture(0.16, 0.25, 0.18, 1)
        if b.edge then b.edge:SetVertexColor(0.93, 0.76, 0.45) end
        if b.caption then b.caption:SetTextColor(0.68, 0.88, 0.66) end
    else
        b.fill:SetColorTexture(0.14, 0.15, 0.13, 1)
        if b.edge then b.edge:SetVertexColor(0.74, 0.70, 0.58) end
        if b.caption then b.caption:SetTextColor(0.95, 0.91, 0.82) end
    end
end

local function button(parent, width, name, callback, primary)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(width, 23)
    b.fill = rect(b, {0.14, 0.15, 0.13, 1})
    b.fill:SetAllPoints()
    local edge = b:CreateTexture(nil, "BORDER")
    edge:SetAllPoints()
    F.skinTexture(edge, "Edge", 6, 4)
    b.edge = edge
    local hover = b:CreateTexture(nil, "HIGHLIGHT")
    hover:SetAllPoints()
    hover:SetColorTexture(1, 0.91, 0.72, 0.12)
    local press = b:CreateTexture(nil, "OVERLAY")
    press:SetColorTexture(0, 0, 0, 0.22)
    press:SetAllPoints()
    b:SetPushedTexture(press)
    local caption = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    caption:SetPoint("LEFT", 6, 0)
    caption:SetPoint("RIGHT", -6, 0)
    caption:SetJustifyH("CENTER")
    caption:SetWordWrap(false)
    b.caption = caption
    if b.SetFontString then b:SetFontString(caption) end
    b:SetText(name)
    caption:SetText(name)
    setButtonStyle(b, primary)
    b:SetScript("OnDisable", function(self) if not self.keepFullAlpha then self:SetAlpha(0.45) end end)
    b:SetScript("OnEnable", function(self) self:SetAlpha(1) end)
    b:SetScript("OnClick", callback)
    return b
end

local function updateScrollThumb(list, offset)
    if not list then return end
    local viewH = list.GetHeight and list:GetHeight() or 0
    if not viewH or viewH <= 0 then viewH = list.viewHeight or 0 end
    local totalH = list.body and list.body.GetHeight and list.body:GetHeight() or list.totalHeight or 0
    local maxScroll = math.max(0, totalH - viewH)
    local show = maxScroll > 0 and viewH > 0
    list.track:SetShown(show)
    list.thumb:SetShown(show)
    list.scrollBar:SetShown(show)
    if not show then return end
    local thumbH = math.max(18, math.floor(viewH * viewH / totalH))
    local travel = math.max(0, viewH - thumbH)
    local scrollOffset = offset ~= nil and offset or (list:GetVerticalScroll() or 0)
    local y = math.floor(travel * (math.min(maxScroll, math.max(0, scrollOffset)) / maxScroll))
    list.thumb:ClearAllPoints()
    list.thumb:SetSize(5, thumbH)
    list.thumb:SetPoint("TOP", list.track, "TOP", 0, -y)
end

local function makeScroller(parent, viewHeight)
    local f = CreateFrame("ScrollFrame", nil, parent)
    f.viewHeight = viewHeight
    local bar = CreateFrame("Frame", nil, f)
    bar:SetWidth(11)
    bar:SetPoint("TOPLEFT", f, "TOPRIGHT", 1, 0)
    bar:SetPoint("BOTTOMLEFT", f, "BOTTOMRIGHT", 1, 0)
    bar:EnableMouse(true)
    local track = rect(bar, {0.08, 0.09, 0.085, 0.85}, "BORDER")
    track:SetWidth(5)
    track:SetPoint("TOP", bar, "TOP", 0, 0)
    track:SetPoint("BOTTOM", bar, "BOTTOM", 0, 0)
    local thumb = rect(bar, {0.72, 0.60, 0.36, 0.90}, "ARTWORK")
    bar:Hide()
    track:Hide()
    thumb:Hide()
    f.scrollBar, f.track, f.thumb = bar, track, thumb
    local function scrubToCursor()
        local viewH = f.GetHeight and f:GetHeight() or 0
        if not viewH or viewH <= 0 then viewH = f.viewHeight or 0 end
        local totalH = f.body and f.body.GetHeight and f.body:GetHeight() or f.totalHeight or 0
        local maxScroll = math.max(0, totalH - viewH)
        local top = bar.GetTop and bar:GetTop()
        local _, cy = GetCursorPosition()
        local scale = bar.GetEffectiveScale and bar:GetEffectiveScale() or 1
        if not top or not cy or maxScroll <= 0 or viewH <= 0 then return end
        local thumbH = math.max(18, math.floor(viewH * viewH / totalH))
        local travel = math.max(1, viewH - thumbH)
        local localY = math.max(0, math.min(travel, top - (cy / scale) - thumbH * 0.5))
        local nextOffset = maxScroll * (localY / travel)
        f:SetVerticalScroll(nextOffset)
        updateScrollThumb(f, nextOffset)
    end
    bar:SetScript("OnMouseDown", function(self)
        scrubToCursor()
        self:SetScript("OnUpdate", scrubToCursor)
    end)
    bar:SetScript("OnMouseUp", function(self) self:SetScript("OnUpdate", nil) end)
    bar:SetScript("OnHide", function(self) self:SetScript("OnUpdate", nil) end)
    f:EnableMouseWheel(true)
    f:SetScript("OnMouseWheel", function(self, delta)
        local viewH = self.GetHeight and self:GetHeight() or 0
        if not viewH or viewH <= 0 then viewH = self.viewHeight or 0 end
        local totalH = self.body and self.body.GetHeight and self.body:GetHeight() or self.totalHeight or 0
        local maxScroll = math.max(0, totalH - viewH)
        local current = self:GetVerticalScroll() or 0
        local nextOffset = math.max(0, math.min(maxScroll, current - delta * 29))
        self:SetVerticalScroll(nextOffset)
        updateScrollThumb(self, nextOffset)
    end)
    f:SetScript("OnVerticalScroll", function(self, offset)
        updateScrollThumb(self, offset or 0)
    end)
    return f
end

local locationNames = {any="Everywhere", inside="Instances only", outside="Open world only"}
local dependencies = {panelToggleClick="showMinimap", showIdleHawks="showHawks", showPetNumbers="showHappiness"}

local function updateMoveButton()
    local _, class = UnitClass("player")
    window.moveHawks:SetEnabled(draft.showHawks and class == "HUNTER")
end

local function updateRow(row)
    if row.choices == "toggle" then
        local checked = row.value
        if row.key == "panelHidden" then checked = not checked end
        row.check:SetChecked(checked)
    end
    local dependency = dependencies[row.key]
    local enabled = not dependency or draft[dependency]
    row.choice:SetEnabled(enabled)
    row.check:SetEnabled(enabled)
    row.title:SetAlpha(enabled and 1 or 0.48)
end

local rendering, colorOwner
local colorField = {"color", "Color", "color"}

local function updatePreview()
    if rendering or not window or not window.preview or type(page) ~= "number" then return end
    local profile = draft.profiles[page]
    local proposed = F.copy(profile)
    if advanced then
        proposed.color = decode(profileFields[3],rows[1].input:GetText()) or profile.color
        proposed.rules = F.parseRules(rows[3].input:GetText()) or profile.rules
    else
        proposed.label = decode(profileFields[1],rows[1].input:GetText()) or profile.label
        proposed.stance = rows[2].value
    end
    local r,g,b = F.rgb(proposed.color)
    window.preview.fill:SetColorTexture(r,g,b,1)
    window.preview:SetText(proposed.label)
    local summary = {proposed.stance}
    local live = F.readPet()
    for _,rule in ipairs(proposed.rules) do
        local spell = F.resolve(live,rule.id)
        local name = spell and spell.name or F.abilityName(rule.id) or ("Spell "..rule.id)
        summary[#summary+1] = name..(rule.on and " ON" or " OFF")..(rule.optional and " if present" or "")
    end
    if #summary == 1 then summary[2]="Autocasts unchanged" end
    window.previewSummary:SetText(table.concat(summary,"  ·  "))
    local overlap = {}
    for i,other in ipairs(draft.profiles) do
        if i ~= page and F.profilesOverlap(proposed,other) then overlap[#overlap+1]=other.label end
    end
    window.overlap:SetText(#overlap>0 and "Can also match "..table.concat(overlap,", ") or "")
end

local function pickColor(owner, initial, apply)
    local picker = ColorPickerFrame
    if not picker or not picker.SetupColorPickerAndShow then
        window.message:SetText("Enter six hex digits in the color field. Profile colors are in Advanced.")
        return
    end
    local r,g,b=F.rgb(initial)
    local request={}
    colorOwner=request
    local function set(hex)
        if colorOwner==request and window:IsShown() and owner:IsVisible() then
            apply(hex)
            updatePreview()
        end
    end
    local function byte(channel) return math.floor(channel*255+0.5) end
    picker:SetupColorPickerAndShow({
        r=r,g=g,b=b,hasOpacity=false,
        swatchFunc=function()
            local red,green,blue=picker:GetColorRGB()
            set(string.format("%02X%02X%02X",byte(red),byte(green),byte(blue)))
        end,
        cancelFunc=function() set(initial) end,
    })
end

local function showTip(owner, title, message)
    GameTooltip:SetOwner(owner,"ANCHOR_NONE")
    GameTooltip:SetText(title)
    GameTooltip:AddLine(message,0.90,0.85,0.71,true)
    F.showTooltip(window)
end

local function hideTip() GameTooltip:Hide() end

local function rowAt(i)
    if rows[i] then return rows[i] end
    local row = { title = textAt(window.body, "GameFontHighlight", 4, 0) }
    row.title:SetWidth(202)
    row.title:SetWordWrap(false)
    row.input = CreateFrame("EditBox", nil, window.body)
    row.input:SetSize(208, 22)
    row.input:SetFontObject("GameFontHighlightSmall")
    row.input:SetTextInsets(6, 6, 0, 0)
    row.input.fill = rect(row.input, {0.075, 0.085, 0.08, 1})
    row.input.fill:SetAllPoints()
    row.input.edge = row.input:CreateTexture(nil, "BORDER")
    row.input.edge:SetAllPoints()
    F.skinTexture(row.input.edge, "Edge", 6, 4)
    row.input.edge:SetVertexColor(0.62, 0.56, 0.44)
    row.input:SetScript("OnEditFocusGained", function(self) self.edge:SetVertexColor(0.93, 0.76, 0.45) end)
    row.input:SetScript("OnEditFocusLost", function(self) self.edge:SetVertexColor(0.62, 0.56, 0.44) end)
    row.input:SetAutoFocus(false)
    row.swatch = button(window.body,32,"",function()
        local original=decode(colorField,row.input:GetText()) or row.value
        pickColor(row.swatch,original,function(hex)
            row.input:SetText(hex)
            row.swatch.fill:SetColorTexture(F.rgb(hex))
        end)
    end)
    row.input.swatch = row.swatch
    row.swatch:SetPoint("LEFT",row.input,"RIGHT",5,0)
    row.swatch:SetScript("OnEnter",function(self) showTip(self,"Pick a color","Select a color or type a hex value.") end)
    row.swatch:SetScript("OnLeave",hideTip)
    row.input:SetScript("OnTextChanged",function(self)
        if row.choices=="color" then
            local hex=decode(colorField,self:GetText())
            if hex then row.swatch.fill:SetColorTexture(F.rgb(hex)) end
        end
        updatePreview()
    end)
    row.input:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    row.input:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    row.check = CreateFrame("CheckButton", nil, window.body, "UICheckButtonTemplate")
    row.check:SetSize(25, 25)
    row.check:SetHitRectInsets(-204, 0, 0, 0)
    row.check:SetScript("OnClick", function()
        row.value = not row.value
        draft[row.key] = row.value
        for _, other in ipairs(rows) do
            if other.title:IsShown() then updateRow(other) end
        end
        if page == "Hawk tracker" then updateMoveButton() end
    end)
    row.choice = CreateFrame("DropdownButton", nil, window.body, "WowStyle1DropdownTemplate")
    row.choice:SetSize(210, 23)
    rows[i] = row
    return row
end

local function setupChoices(row)
    row.choice:SetupMenu(function(_, menu)
        if row.choices == profileChoices then
            local function selected(id) return row.value == id end
            local function choose(id) row.value = id end
            menu:CreateRadio("Off", selected, choose, 0)
            local counts = { Off = 1 }
            for _, p in ipairs(draft.profiles) do counts[p.label] = (counts[p.label] or 0) + 1 end
            for i, p in ipairs(draft.profiles) do
                local name = counts[p.label] > 1 and (p.label .. " (" .. i .. ")") or p.label
                menu:CreateRadio(name, selected, choose, p.bindingID)
            end
            return
        end
        for _, option in ipairs(row.choices) do
            local label = row.key == "instance" and locationNames[option] or option
            menu:CreateRadio(label, function(value) return row.value == value end, function(value)
                row.value = value
                if row.key == "stance" then updatePreview() end
                if row.key == "indicatorMode" then
                    draft.indicatorMode = value
                    F.refreshPicker(F.readPet())
                end
            end, option)
        end
    end)
end

local function currentPage()
    if page == "Pet Readiness" then return readinessFields, draft.readiness end
    if sectionFields[page] then return sectionFields[page], draft end
    local fields = advanced and {profileFields[3], profileFields[4], profileFields[5], profileFields[6]}
        or {profileFields[1], profileFields[2]}
    return fields, draft.profiles[page]
end

local function capture()
    local fields, target = currentPage()
    for i, field in ipairs(fields) do
        local row = rows[i]
        local raw = row.value
        if row.input:IsShown() then raw = row.input:GetText() end
        local value, problem = decode(field, raw)
        if value == nil then
            window.message:SetText(field[2] .. ": " .. problem)
            row.input:SetFocus()
            return false
        end
        if field[1] == "favorite" and value ~= "None" and target.favorite ~= value then
            for _, other in ipairs(draft.profiles) do
                if other.favorite == value then other.favorite = "None" end
            end
        end
        target[field[1]] = value
    end
    return true
end

local choices = { "Leave alone", "Turn on", "Turn off" }

local function pickAt(i)
    if picks[i] then return picks[i] end
    local pick = CreateFrame("Frame", nil, window.body)
    pick:SetSize(425, 28)
    pick:SetPoint("TOPLEFT", 3, -170 - (i - 1) * 30)
    pick.icon = pick:CreateTexture(nil, "ARTWORK")
    pick.icon:SetSize(21, 21)
    pick.icon:SetPoint("LEFT")
    pick.name = textAt(pick, "GameFontHighlightSmall", 26, 6)
    pick.name:SetWidth(96)
    pick.name:SetWordWrap(false)
    pick.buttons = {}
    for k, caption in ipairs(choices) do
        local b = button(pick, k==1 and 83 or 62, caption, function()
            local profile = draft.profiles[page]
            local enabled
            if k ~= 1 then enabled = k == 2 end
            F.setAbility(profile, pick.ability, enabled)
            F.refreshPicker(F.readPet())
        end)
        b:SetPoint("LEFT", k==1 and 124 or 210+(k-2)*65, 0)
        pick.buttons[k] = b
    end
    pick.optional = button(pick,82,"If present",function()
        local profile=draft.profiles[page]
        local rules=pick.ability.rules[profile]
        if not rules or not rules[1] then return end
        F.setAbility(profile,pick.ability,rules[1].on,not rules[1].optional)
        F.refreshPicker(F.readPet())
    end)
    pick.optional:SetPoint("LEFT",340,0)
    pick.optional:SetScript("OnEnter",function(self)
        showTip(self,"If present","Skip this rule when the ability is missing from the pet bar. Required rules block the switch instead.")
    end)
    pick.optional:SetScript("OnLeave",hideTip)
    pick:SetScript("OnEnter",function(self) showTip(self,self.ability.name,
        self.ability.spell and "Choose an autocast setting for this profile." or "Missing from this pet bar.") end)
    pick:SetMouseMotionEnabled(true)
    pick:SetScript("OnLeave",hideTip)
    picks[i] = pick
    return pick
end

local function refreshPins(state)
    local fields = currentPage()
    local y = #fields * 29 + 4
    local abilities = draft.indicatorMode == "Pinned abilities" and F.abilityRows(state, draft.profiles, draft.pinnedAbilities) or {}
    for i, row in ipairs(abilities) do
        local b = pinButtons[i]
        if not b then
            b = button(window.body, 243, "", function(self)
                local ability = self.ability
                if ability.pins then
                    for _, id in ipairs(ability.pins) do draft.pinnedAbilities[id] = nil end
                else
                    draft.pinnedAbilities[ability.id] = true
                end
                refreshPins(F.readPet())
            end)
            pinButtons[i] = b
        end
        b.ability = row
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", 177, -y)
        b:SetText(row.name .. (row.growl and " (always shown)" or row.pins and " (pinned)" or " (pin)"))
        b.keepFullAlpha = true
        setButtonStyle(b, row.pins ~= nil or row.growl)
        b:SetEnabled(not row.growl)
        b:Show()
        y = y + 26
    end
    for i = #abilities + 1, #pinButtons do pinButtons[i]:Hide() end
    window.body:SetHeight(y + 6)
    updateScrollThumb(window.scroll)
end

function F.refreshPicker(state)
    if not window or not window:IsShown() or advanced then return end
    if page == "Pet controls" then refreshPins(state) return end
    if sectionFields[page] then return end
    local profile = draft.profiles[page]
    local stance = rows[2]
    local available = {}
    for _, option in ipairs(profileFields[2][3]) do
        if not next(state.slots) or state.slots[option] or option == stance.value then
            table.insert(available, option)
        end
    end
    if table.concat(available, "/") ~= table.concat(stance.choices, "/") then
        stance.choices = available
        stance.choice:GenerateMenu()
    end
    local abilities = F.abilityRows(state, {profile})
    window.pickerHeading:SetText(#abilities > 0 and "Ability autocast" or "Place a pet ability on the pet bar to configure autocast.")
    for i, ability in ipairs(abilities) do
        local pick = pickAt(i)
        pick.ability = ability
        pick.name:SetText(ability.name)
        pick.name:SetTextColor(1, ability.spell and 1 or 0.78, ability.spell and 1 or 0.4)
        pick.icon:SetTexture(ability.spell and ability.spell.icon or C_Spell.GetSpellTexture(ability.id) or 134400)
        local rules = ability.rules[profile]
        local selected = 1
        if rules then
            selected = rules[1].on and 2 or 3
            for _, rule in ipairs(rules) do
                if rule.on ~= rules[1].on then selected = 0 end
            end
        end
        for index, b in ipairs(pick.buttons) do
            b.keepFullAlpha = true
            setButtonStyle(b, index == selected)
            b:SetEnabled(index ~= selected)
            b:SetText(index == selected and ("|cffffd274" .. choices[index] .. "|r") or choices[index])
        end
        local optional = rules and rules[1].optional
        pick.optional:SetEnabled(selected>1)
        setButtonStyle(pick.optional,optional)
        pick.optional:SetText(optional and "Optional" or "If present")
        pick:Show()
    end
    for i = #abilities + 1, #picks do picks[i]:Hide() end
    window.body:SetHeight(176 + #abilities * 30)
    updatePreview()
    updateScrollThumb(window.scroll)
end

-- Reserve one sidebar row for the Profiles heading and one for New profile.
local navRow, profileHeaderRows = 27, 2

local function showTabs()
    local count = #sections + #draft.profiles
    for i = 1, count do
        local tab = tabs[i]
        if not tab then
            tab = CreateFrame("Button", nil, window.navBody)
            tab:SetSize(134, 25)
            local caption = textAt(tab, "GameFontHighlight", 10, 6)
            caption:SetWidth(116)
            caption:SetWordWrap(false)
            tab.caption = caption
            tab:SetFontString(caption)
            tab.selected = rect(tab, {0.16, 0.25, 0.18, 0.92}, "BACKGROUND")
            tab.selected:SetAllPoints()
            tab.bar = rect(tab, {0.93, 0.76, 0.45, 1}, "ARTWORK")
            tab.bar:SetPoint("TOPLEFT")
            tab.bar:SetPoint("BOTTOMLEFT")
            tab.bar:SetWidth(2)
            local hover = tab:CreateTexture(nil, "HIGHLIGHT")
            hover:SetAllPoints()
            hover:SetColorTexture(1, 0.91, 0.72, 0.10)
            tab:SetScript("OnClick", function() selectPage(tab.page, false) end)
            tabs[i] = tab
        end
        local section = sections[i]
        local target = section and section.name or i - #sections
        local label = section and section.name or draft.profiles[target].label
        local active = target == page
        tab.page = target
        tab:SetText(label)
        tab.selected:SetShown(active)
        tab.bar:SetShown(active)
        tab.caption:SetTextColor(active and 0.68 or 0.95, active and 0.88 or 0.91, active and 0.66 or 0.82)
        tab:SetEnabled(not active or advanced)
        tab:ClearAllPoints()
        local row = i - 1 + (section and 0 or profileHeaderRows)
        tab:SetPoint("TOPLEFT", 0, -row * navRow)
        tab:Show()
    end
    for i = count + 1, #tabs do tabs[i]:Hide() end
    window.navBody:SetHeight((count + profileHeaderRows) * navRow)
    if type(page) == "number" then
        local bottom = (#sections + page + profileHeaderRows) * navRow
        local height = window.nav:GetHeight()
        if height and height > 0 then
            local offset = window.nav:GetVerticalScroll()
            if bottom - navRow < offset then window.nav:SetVerticalScroll(bottom - navRow)
            elseif bottom > offset + height then window.nav:SetVerticalScroll(bottom - height) end
        end
    end
    updateScrollThumb(window.nav)
end

render = function()
    rendering,colorOwner = true,nil
    local fields, target = currentPage()
    window.message:SetText("")
    showTabs()
    local profile = type(page) == "number"
    window.heading:SetText(profile and draft.profiles[page].label or page)
    window.training:SetShown(page == "Pet controls")
    window.training:SetEnabled(select(2, UnitClass("player")) == "HUNTER")
    window.advanced:SetShown(profile)
    window.advanced:SetText(advanced and "Back to profile" or "Advanced")
    window.scroll:SetVerticalScroll(0)
    for _, row in ipairs(rows) do
        row.title:Hide()
        row.choice:Hide()
        row.check:Hide()
        row.input:ClearFocus()
        row.input:Hide()
        row.swatch:Hide()
    end
    for _, pick in ipairs(picks) do pick:Hide() end
    for _, b in ipairs(pinButtons) do b:Hide() end
    window.duplicate:SetShown(profile and not advanced)
    window.remove:SetShown(profile and page > 2 and not advanced)
    local state = F.readPet()
    for i, field in ipairs(fields) do
        local row = rowAt(i)
        local key, kind = field[1], field[3]
        local y = 2 + (i - 1) * 29
        if page == "General" then y = y + (i <= 4 and 24 or 56) end
        row.title:SetPoint("TOPLEFT", 4, -y - 4)
        row.check:SetPoint("TOPLEFT", 210, -y + 2)
        row.choice:SetPoint("TOPLEFT", 209, -y)
        row.input:SetPoint("TOPLEFT", 210, -y)
        row.input:SetWidth(kind=="color" and 171 or 208)
        row.swatch:SetShown(kind=="color")
        if kind=="color" then row.swatch.fill:SetColorTexture(F.rgb(target[key])) end
        row.title:SetText(field[2])
        row.title:Show()
        row.key, row.value, row.choices = key, target[key], kind
        updateRow(row)
        row.check:SetShown(kind == "toggle")
        row.choice:SetShown(type(kind) == "table")
        row.input:SetShown(kind ~= "toggle" and type(kind) ~= "table")
        if type(kind) == "table" then
            setupChoices(row)
        elseif kind ~= "toggle" then
            row.input:SetText(key == "rules" and F.rulesText(row.value) or tostring(row.value))
            row.input:SetCursorPosition(0)
        end
    end
    local general = page == "General"
    window.surfaceHeading:SetShown(general)
    window.visibilityHeading:SetShown(general)
    window.body:SetHeight(#fields * 29 + 6 + (general and 56 or 0))
    window.pickerHeading:SetShown(profile and not advanced)
    window.preview:SetShown(profile)
    window.previewSummary:SetShown(profile)
    window.overlap:SetShown(profile)
    window.ruleHint:SetShown(profile and advanced)
    if profile then
        window.preview:ClearAllPoints()
        window.preview:SetPoint("TOPLEFT",304,advanced and -126 or -62)
        window.previewSummary:SetPoint("TOPLEFT",4,advanced and -157 or -92)
        window.overlap:SetPoint("TOPLEFT",4,advanced and -189 or -124)
        if advanced then window.body:SetHeight(224) end
    end
    rendering=false
    if profile and advanced then updatePreview() end
    window.readinessHint:SetShown(page == "Pet Readiness")
    if page == "Pet Readiness" then window.body:SetHeight(208) end
    local hawks = page == "Hawk tracker"
    window.hawkHint:SetShown(hawks)
    window.moveHawks:SetShown(hawks)
    updateMoveButton()
    if hawks then window.body:SetHeight(152) end
    updateScrollThumb(window.scroll)
    F.refreshPicker(state)
end

selectPage = function(nextPage, showAdvanced)
    if not capture() then return end
    page, advanced = nextPage, showAdvanced
    render()
end

saveChanges = function()
    if not capture() then return end
    if draft.width ~= F.db.width then draft.columnWidth = 0 end
    local state = F.readPet()
    for i, profile in ipairs(draft.profiles) do
        if F.rulesText(profile.rules) ~= F.rulesText(F.db.profiles[i] and F.db.profiles[i].rules or {}) then
            local _, problem, kind = F.macro(profile, state)
            if kind == "rules" then
                page, advanced = i, false
                render()
                window.message:SetText(problem)
                return
            end
        end
    end
    if not F.applySettings(draft) then
        window.message:SetText("Save your edits after combat.")
        return false
    end
    window:Hide()
    return true
end

local function addProfile(source)
    if not capture() then return end
    local profile
    if source then
        profile = F.copy(source)
    else
        local defaults = F.defaults.profiles[1]
        profile = {stance=defaults.stance, color=defaults.color, icon=defaults.icon, rules={}}
    end
    local names = {}
    for _, p in ipairs(draft.profiles) do names[p.label] = true end
    local n = 1
    while names["Custom " .. n] do n = n + 1 end
    profile.label = "Custom " .. n
    profile.favorite = "None"
    profile.bindingID = nil
    table.insert(draft.profiles, profile)
    F.ensureProfileIDs(draft)
    page, advanced = #draft.profiles, false
    render()
    rows[1].input:SetFocus()
    rows[1].input:HighlightText()
end

local function build()
    window = CreateFrame("Frame", "ForeverPetModesSettings", UIParent)
    window:SetSize(650, 470)
    window:SetClampedToScreen(true)
    window:SetPoint("CENTER")
    window:SetFrameStrata("DIALOG")
    window:EnableMouse(true)
    window:SetMovable(true)
    window:RegisterForDrag("LeftButton")
    window:SetScript("OnDragStart", function(self) self:StartMoving() end)
    window:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
    local bg = window:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    F.skinTexture(bg, "Panel", 20, 13)
    local field = rect(window, {0.045, 0.055, 0.050, 0.97}, "BORDER")
    -- Keep the fill inside the engraved corners of the panel texture.
    local inset = 13
    field:SetPoint("TOPLEFT", inset, -inset)
    field:SetPoint("BOTTOMRIGHT", -inset, inset)
    local title = textAt(window, "GameFontNormalLarge", 18, 13)
    title:SetTextColor(0.93, 0.76, 0.45)
    title:SetText("Forever Pet Modes")
    local version = C_AddOns.GetAddOnMetadata(addonName, "Version")
    if version and version ~= "" then
        local label = window:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        label:SetPoint("LEFT", title, "RIGHT", 8, 0)
        label:SetTextColor(0.73, 0.74, 0.68)
        label:SetText("v" .. version)
    end
    local close = button(window, 26, "×", function() window:Hide() end)
    close:SetPoint("TOPRIGHT", -14, -12)
    local topRule = rect(window, {0.56, 0.46, 0.30, 0.6}, "BORDER")
    topRule:SetPoint("TOPLEFT", 14, -44)
    topRule:SetSize(622, 1)
    window.nav = makeScroller(window, 352)
    window.nav:SetPoint("TOPLEFT", 16, -54)
    window.nav:SetPoint("BOTTOMRIGHT", window, "BOTTOMLEFT", 152, 64)
    window.navBody = CreateFrame("Frame", nil, window.nav)
    window.navBody:SetSize(134, 1)
    window.nav:SetScrollChild(window.navBody)
    window.nav.body = window.navBody
    local profilesHeading = textAt(window.navBody, "GameFontNormalSmall", 4, #sections * navRow + 9)
    profilesHeading:SetTextColor(0.93, 0.76, 0.45)
    profilesHeading:SetText("Profiles")
    button(window.navBody, 134, "New profile", function() addProfile() end)
        :SetPoint("TOPLEFT", 0, -(#sections + 1) * navRow)
    local divider = window:CreateTexture(nil, "ARTWORK")
    divider:SetColorTexture(0.56, 0.46, 0.30, 0.55)
    divider:SetPoint("TOPLEFT", 174, -52)
    divider:SetPoint("BOTTOMLEFT", 174, 60)
    divider:SetWidth(1)
    window.heading = textAt(window, "GameFontNormalLarge", 190, 54)
    window.heading:SetWidth(318)
    window.heading:SetTextColor(0.93, 0.76, 0.45)
    window.heading:SetWordWrap(false)
    window.training = button(window, 124, "Pet Training", function()
        if InCombatLockdown() then
            window.message:SetText("Open Pet Training after combat.")
            return
        end
        F.openTrainingGuide()
    end)
    window.training:SetPoint("TOPRIGHT", -24, -50)
    window.advanced = button(window, 112, "Advanced", function() selectPage(page, not advanced) end)
    window.advanced:SetPoint("TOPRIGHT", -24, -50)
    window.scroll = makeScroller(window, 316)
    window.scroll:SetPoint("TOPLEFT", 190, -86)
    window.scroll:SetPoint("BOTTOMRIGHT", -28, 68)
    window.body = CreateFrame("Frame", nil, window.scroll)
    window.body:SetSize(432, 1)
    window.scroll:SetScrollChild(window.body)
    window.scroll.body = window.body
    window.surfaceHeading = textAt(window.body, "GameFontNormal", 4, 3)
    window.surfaceHeading:SetTextColor(0.93, 0.76, 0.45)
    window.surfaceHeading:SetText("On screen")
    window.visibilityHeading = textAt(window.body, "GameFontNormal", 4, 151)
    window.visibilityHeading:SetTextColor(0.93, 0.76, 0.45)
    window.visibilityHeading:SetText("Visibility rules")
    window.readinessHint = textAt(window.body, "GameFontHighlightSmall", 4, 105)
    window.readinessHint:SetWidth(405)
    window.readinessHint:SetText("Choose a profile to check when you enter an area or summon a pet. Solo applies only outside groups and instances.\n\nHover the amber paw to see what differs. Click the profile to apply it, or right-click the paw to dismiss. Nothing changes automatically.")
    window.hawkHint = textAt(window.body, "GameFontHighlightSmall", 4, 69)
    window.hawkHint:SetWidth(405)
    window.hawkHint:SetText("The tracker can stay visible with the main panel hidden. Drag it outside combat to place it anywhere.")
    window.moveHawks = button(window.body, 168, "Save & move tracker", function()
        if saveChanges() then F.toggleHawkPlacement(true) end
    end)
    window.moveHawks:SetPoint("TOPLEFT", 4, -111)
    window.duplicate = button(window.body, 145, "Duplicate profile", function()
        addProfile(draft.profiles[page])
    end)
    window.duplicate:SetPoint("TOPLEFT", 4, -62)
    window.remove = button(window.body, 145, "Remove profile", function()
        if page <= 2 then return end
        table.remove(draft.profiles, page)
        F.ensureProfileIDs(draft)
        page = math.min(page, #draft.profiles)
        render()
    end)
    window.remove:SetPoint("TOPLEFT", 155, -62)
    window.preview = button(window.body,114,"",function(self)
        local profile=draft.profiles[page]
        local original=advanced and decode(profileFields[3],rows[1].input:GetText()) or profile.color
        pickColor(self,original,function(hex)
            if advanced then rows[1].input:SetText(hex)
            else profile.color=hex end
        end)
    end)
    window.preview.caption:SetTextColor(1,0.97,0.87)
    window.preview:SetScript("OnEnter",function(self)
        showTip(self,"Active profile preview",window.previewSummary:GetText().."\nClick to change the active color.")
    end)
    window.preview:SetScript("OnLeave",hideTip)
    window.previewSummary=textAt(window.body,"GameFontHighlightSmall",4,92)
    window.previewSummary:SetSize(415,30)
    window.previewSummary:SetJustifyV("TOP")
    window.overlap=textAt(window.body,"GameFontHighlightSmall",4,124)
    window.overlap:SetWidth(415)
    window.overlap:SetWordWrap(false)
    window.overlap:SetTextColor(1,0.78,0.44)
    window.ruleHint=textAt(window.body,"GameFontHighlightSmall",4,130)
    window.ruleHint:SetText("Add ? for optional rules, e.g. 16830=on?")
    window.pickerHeading = textAt(window.body, "GameFontNormal", 4, 147)
    window.pickerHeading:SetTextColor(0.93, 0.76, 0.45)
    local footerRule = rect(window, {0.56, 0.46, 0.30, 0.45}, "BORDER")
    footerRule:SetPoint("BOTTOMLEFT", 14, 45)
    footerRule:SetSize(622, 1)
    window.message = textAt(window, "GameFontHighlightSmall", 16, 407)
    window.message:SetWidth(443)
    window.message:SetTextColor(1, 0.80, 0.42)
    button(window, 128, "Reset to defaults", function()
        draft, page, advanced = F.loadSettings({}), "General", false
        render()
        window.message:SetText("Defaults are staged. Save to apply or Cancel to keep your settings.")
    end):SetPoint("BOTTOMLEFT", 15, 14)
    button(window, 72, "Cancel", function() window:Hide() end):SetPoint("BOTTOMRIGHT", -95, 14)
    button(window, 72, "Save", function() saveChanges() end, true):SetPoint("BOTTOMRIGHT", -15, 14)
    UISpecialFrames[#UISpecialFrames + 1] = "ForeverPetModesSettings"
end

function F.saveMinimapAngle(angle)
    F.db.minimapAngle = angle
    if window and window:IsShown() then draft.minimapAngle = angle end
end

function F.saveHawkPosition(position)
    F.db.hawkPosition = position
    if window and window:IsShown() then draft.hawkPosition = F.copy(position) end
end

function F.syncPanelGeometry()
    if window and window:IsShown() then
        draft.position = F.copy(F.db.position)
        draft.columnWidth, draft.minPanelHeight = F.db.columnWidth, F.db.minPanelHeight
    end
end

local function toggleVisibility(key)
    F.db[key] = not F.db[key]
    if not window or not window:IsShown() then return end
    draft[key] = F.db[key]
    for _, row in ipairs(rows) do
        if row.key == key and row.check:IsShown() then row.value = draft[key] end
        if row.title:IsShown() then updateRow(row) end
    end
    if page == "Hawk tracker" then updateMoveButton() end
end

function F.toggleHawks()
    if not F.panel or not F.panel.hawkTracker or not F.panel.hawkTracker.enabled then return end
    toggleVisibility("showHawks")
    F.refreshHawkVisibility()
end

function F.togglePanel()
    if InCombatLockdown() or not F.panel or not F.classVisible or not F.db.showMinimap then return end
    toggleVisibility("panelHidden")
    F.visibility()
end

function F.togglePetControls()
    if InCombatLockdown() or not F.classVisible or not F.panel then return end
    F.db.petControlsCollapsed = not F.db.petControlsCollapsed
    if window and window:IsShown() then draft.petControlsCollapsed = F.db.petControlsCollapsed end
    F.layout()
    F.refresh()
end

function F.openSettings()
    if not window then build()
    elseif window:IsShown() then window:Hide() return end
    colorOwner=nil
    page, advanced, draft = "General", false, F.copy(F.db)
    window.nav:SetVerticalScroll(0)
    window:Show()
    render()
end
