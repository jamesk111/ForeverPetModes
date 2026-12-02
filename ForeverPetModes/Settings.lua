local addonName, F = ...
local appearance = {
    { "width", "Button width", 40, 220 }, { "height", "Button height", 20, 80 },
    { "scale", "Panel scale", 0.5, 2 }, { "spacing", "Button spacing", 0, 32 },
    { "border", "Border thickness", 0, 6 }, { "opacity", "Background opacity", 0, 1 },
    { "inactive", "Inactive color (hex)", "color" },
    { "vertical", "Vertical layout", "toggle" }, { "icons", "Use profile icons", "toggle" },
    { "title", "Show panel title", "toggle" },
}
local behavior = {
    { "locked", "Lock position", "toggle" }, { "hideNoPet", "Hide without a pet or care action", "toggle" },
    { "hideCombat", "Hide in combat", "toggle" }, { "instance", "Show main panel in", { "any", "inside", "outside" } },
    { "sound", "Confirmation sound", "toggle" },
    { "huntersOnly", "Hunters only", "toggle" },
    { "showMinimap", "Show minimap button", "toggle" },
    { "panelToggleClick", "Toggle main panel with", { "Left-click", "Right-click" } },
    { "showRecall", "Pet command buttons", "toggle" },
    { "showHappiness", "Pet happiness", "toggle" },
    { "indicatorMode", "Ability indicators", { "All abilities", "Pinned abilities" } },
    { "showCare", "Pet care buttons", "toggle" },
    { "skillDisplay", "Skill display", { "Icon and name", "Icon only", "Name only" } },
    { "showHawks", "Show hawk tracker", "toggle" },
    { "panelHidden", "Show main panel", "toggle" },
    { "showIdleHawks", "Show empty hawk tracker", "toggle" },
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
    {name="Appearance", fields={"locked", "title", "vertical", "icons", "scale", "width", "height",
        "spacing", "border", "opacity", "inactive"}},
    {name="Pet controls", fields={"showRecall", "showCare", "showHappiness", "sound", "skillDisplay", "indicatorMode"}},
    {name="Hawk tracker", fields={"showHawks", "showIdleHawks"}},
}
local fieldsByKey, sectionFields = {}, {}
for _, group in ipairs({appearance, behavior}) do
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
                or type(rule.on) ~= "boolean" then return false end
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
end

function F.loadSettings(saved)
    local db = F.mergeSettings(saved)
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

local function textAt(parent, font, x, y)
    local t = parent:CreateFontString(nil, "OVERLAY", font)
    t:SetPoint("TOPLEFT", x, -y)
    t:SetJustifyH("LEFT")
    return t
end

local function button(parent, width, name, callback)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetSize(width, 23)
    b:SetText(name)
    b:SetScript("OnClick", callback)
    return b
end

local locationNames = {any="Everywhere", inside="Instances only", outside="Open world only"}
local dependencies = {panelToggleClick="showMinimap", showIdleHawks="showHawks"}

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

local function rowAt(i)
    if rows[i] then return rows[i] end
    local row = { title = textAt(window.body, "GameFontHighlight", 4, 0) }
    row.title:SetWidth(202)
    row.title:SetWordWrap(false)
    row.input = CreateFrame("EditBox", nil, window.body, "InputBoxTemplate")
    row.input:SetSize(201, 21)
    row.input:SetAutoFocus(false)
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
        for _, option in ipairs(row.choices) do
            local label = row.key == "instance" and locationNames[option] or option
            menu:CreateRadio(label, function(value) return row.value == value end, function(value)
                row.value = value
                if row.key == "indicatorMode" then
                    draft.indicatorMode = value
                    F.refreshPicker(F.readPet())
                end
            end, option)
        end
    end)
end

local function currentPage()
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
    pick:SetPoint("TOPLEFT", 3, -122 - (i - 1) * 30)
    pick.icon = pick:CreateTexture(nil, "ARTWORK")
    pick.icon:SetSize(21, 21)
    pick.icon:SetPoint("LEFT")
    pick.name = textAt(pick, "GameFontHighlightSmall", 26, 6)
    pick.name:SetWidth(117)
    pick.name:SetWordWrap(false)
    pick.buttons = {}
    for k, caption in ipairs(choices) do
        local b = button(pick, 88, caption, function()
            local profile = draft.profiles[page]
            local enabled
            if k ~= 1 then enabled = k == 2 end
            F.setAbility(profile, pick.ability, enabled)
            F.refreshPicker(F.readPet())
        end)
        b:SetPoint("LEFT", 149 + (k - 1) * 91, 0)
        pick.buttons[k] = b
    end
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
        b:SetEnabled(not row.growl)
        b:Show()
        y = y + 26
    end
    for i = #abilities + 1, #pinButtons do pinButtons[i]:Hide() end
    window.body:SetHeight(y + 6)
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
            b:SetEnabled(index ~= selected)
            b:SetText(index == selected and ("|cffffd274" .. choices[index] .. "|r") or choices[index])
        end
        pick:Show()
    end
    for i = #abilities + 1, #picks do picks[i]:Hide() end
    window.body:SetHeight(128 + #abilities * 30)
end

-- Reserve one sidebar row for the Profiles heading and one for New profile.
local navRow, profileHeaderRows = 27, 2

local function showTabs()
    local count = #sections + #draft.profiles
    for i = 1, count do
        local tab = tabs[i]
        if not tab then
            tab = CreateFrame("Button", nil, window.navBody)
            tab:SetSize(132, 25)
            local caption = textAt(tab, "GameFontHighlight", 9, 6)
            caption:SetWidth(116)
            caption:SetWordWrap(false)
            tab:SetFontString(caption)
            tab.selected = tab:CreateTexture(nil, "BACKGROUND")
            tab.selected:SetAllPoints()
            tab.selected:SetColorTexture(0.31, 0.25, 0.14, 0.85)
            tab:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
            tab:SetScript("OnClick", function() selectPage(tab.page, false) end)
            tabs[i] = tab
        end
        local section = sections[i]
        local target = section and section.name or i - #sections
        local label = section and section.name or draft.profiles[target].label
        tab.page = target
        tab:SetText(label)
        tab.selected:SetShown(target == page)
        tab:SetEnabled(target ~= page or advanced)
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
end

render = function()
    local fields, target = currentPage()
    window.message:SetText("")
    showTabs()
    local profile = type(page) == "number"
    window.heading:SetText(profile and draft.profiles[page].label or page)
    window.advanced:SetShown(profile)
    window.advanced:SetText(advanced and "Back to profile" or "Advanced")
    window.scroll:SetVerticalScroll(0)
    for _, row in ipairs(rows) do
        row.title:Hide()
        row.choice:Hide()
        row.check:Hide()
        row.input:ClearFocus()
        row.input:Hide()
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
        row.input:SetPoint("TOPLEFT", 215, -y)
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
    local hawks = page == "Hawk tracker"
    window.hawkHint:SetShown(hawks)
    window.moveHawks:SetShown(hawks)
    updateMoveButton()
    if hawks then window.body:SetHeight(152) end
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
    page, advanced = #draft.profiles, false
    render()
    rows[1].input:SetFocus()
    rows[1].input:HighlightText()
end

local function build()
    window = CreateFrame("Frame", "ForeverPetModesSettings", UIParent, "BackdropTemplate")
    window:SetSize(650, 470)
    window:SetClampedToScreen(true)
    window:SetPoint("CENTER")
    window:SetFrameStrata("DIALOG")
    window:EnableMouse(true)
    window:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    window:SetBackdropColor(0.06, 0.055, 0.05, 0.98)
    window:SetBackdropBorderColor(0.55, 0.45, 0.28)
    local title = textAt(window, "GameFontNormalLarge", 18, 14)
    title:SetText("Forever Pet Modes")
    local version = C_AddOns.GetAddOnMetadata(addonName, "Version")
    if version and version ~= "" then
        local label = window:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        label:SetPoint("LEFT", title, "RIGHT", 8, 0)
        label:SetText("v" .. version)
    end
    window.nav = CreateFrame("ScrollFrame", nil, window, "UIPanelScrollFrameTemplate")
    window.nav:SetPoint("TOPLEFT", 16, -58)
    window.nav:SetPoint("BOTTOMRIGHT", window, "BOTTOMLEFT", 149, 73)
    window.navBody = CreateFrame("Frame", nil, window.nav)
    window.navBody:SetSize(133, 1)
    window.nav:SetScrollChild(window.navBody)
    textAt(window.navBody, "GameFontNormalSmall", 4, #sections * navRow + 9):SetText("Profiles")
    button(window.navBody, 132, "New profile", function() addProfile() end)
        :SetPoint("TOPLEFT", 0, -(#sections + 1) * navRow)
    local divider = window:CreateTexture(nil, "ARTWORK")
    divider:SetColorTexture(0.42, 0.35, 0.23, 0.7)
    divider:SetPoint("TOPLEFT", 181, -52)
    divider:SetPoint("BOTTOMLEFT", 181, 68)
    divider:SetWidth(1)
    window.heading = textAt(window, "GameFontNormalLarge", 196, 54)
    window.heading:SetWidth(312)
    window.heading:SetWordWrap(false)
    window.advanced = button(window, 112, "Advanced", function() selectPage(page, not advanced) end)
    window.advanced:SetPoint("TOPRIGHT", -24, -48)
    window.scroll = CreateFrame("ScrollFrame", nil, window, "UIPanelScrollFrameTemplate")
    window.scroll:SetPoint("TOPLEFT", 194, -89)
    window.scroll:SetPoint("BOTTOMRIGHT", -32, 73)
    window.body = CreateFrame("Frame", nil, window.scroll)
    window.body:SetSize(426, 1)
    window.scroll:SetScrollChild(window.body)
    window.surfaceHeading = textAt(window.body, "GameFontNormal", 4, 3)
    window.surfaceHeading:SetText("On screen")
    window.visibilityHeading = textAt(window.body, "GameFontNormal", 4, 151)
    window.visibilityHeading:SetText("Visibility rules")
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
        page = math.min(page, #draft.profiles)
        render()
    end)
    window.remove:SetPoint("TOPLEFT", 155, -62)
    window.pickerHeading = textAt(window.body, "GameFontNormal", 4, 98)
    window.message = textAt(window, "GameFontHighlightSmall", 16, 410)
    window.message:SetWidth(443)
    button(window, 128, "Reset to defaults", function()
        draft, page, advanced = F.copy(F.defaults), "General", false
        render()
        window.message:SetText("Defaults are staged. Save to apply or Cancel to keep your settings.")
    end):SetPoint("BOTTOMLEFT", 15, 13)
    button(window, 72, "Cancel", function() window:Hide() end):SetPoint("BOTTOMRIGHT", -95, 13)
    button(window, 72, "Save", function() saveChanges() end):SetPoint("BOTTOMRIGHT", -15, 13)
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
    page, advanced, draft = "General", false, F.copy(F.db)
    window.nav:SetVerticalScroll(0)
    window:Show()
    render()
end
