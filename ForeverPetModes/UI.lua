local _, F = ...
local buttons, favorites, ordinary = {}, {}, {}
local metrics = F.panelMetrics

local function horizontalAnchor(point)
    if point:find("LEFT") or point:find("RIGHT") then return 0 end
    return 0.5
end

local function label(parent, font)
    return parent:CreateFontString(nil, "OVERLAY", font or "GameFontNormal")
end

-- Use the same font as the visible caption. The side gutters stay fixed as
-- selection and warning states change, so switching profiles never moves text.
local function profileTextLayout(panel, d, border)
    local insideHeight = math.max(1, math.floor(d.height - 2 * border))
    local minimum = math.min(10, insideHeight)
    local maximum = math.max(minimum, math.min(14, math.floor(d.height * 0.48), insideHeight))
    local mark = math.min(15, math.max(9, math.floor(d.height * 0.45)))
    local pad = math.max(3, border + 1)
    local left = pad + mark + 1
    local right = 3 + math.ceil(panel.warningMeasure:GetUnboundedStringWidth()) + 1
    local cell = 40
    if not d.icons then
        local measure = panel.profileMeasure
        measure:SetFontHeight(minimum)
        for _, profile in ipairs(d.profiles) do
            measure:SetText(profile.label)
            cell = math.max(cell, math.ceil(measure:GetUnboundedStringWidth()) + left + right + 2)
        end
    end
    return cell, left, right, mark, minimum, maximum
end

local function sharedProfileFontHeight(measure, profiles, available, minimum, maximum)
    local size = maximum
    measure:SetFontHeight(size)
    for _, profile in ipairs(profiles) do
        measure:SetText(profile.label)
        while size > minimum and math.ceil(measure:GetUnboundedStringWidth()) + 2 > available do
            size = size - 1
            measure:SetFontHeight(size)
        end
    end
    return size
end

local function showTarget(b, state)
    GameTooltip:SetOwner(b, "ANCHOR_NONE")
    GameTooltip:SetText(b.profile.label)
    if b.unavailable then GameTooltip:AddLine(b.unavailable, 1, 0.78, 0.38, true)
    else GameTooltip:AddLine("Click to apply", 1, 0.82, 0.4) end
    GameTooltip:AddLine("Stance: " .. b.profile.stance, 1, 1, 1)
    for _, rule in ipairs(b.profile.rules) do
        local spell = F.resolve(state, rule.id)
        local name = spell and spell.name or F.abilityName(rule.id) or ("Spell " .. rule.id)
        local condition = rule.optional and (spell and " (if present)" or " (absent, skipped)") or ""
        GameTooltip:AddLine(name .. " autocast: " .. (rule.on and "ON" or "OFF") .. condition, 1, 1, 1)
    end
    if not b.unavailable and F.failedProfile == b.profile then
        for _, difference in ipairs(F.differences(b.profile, state)) do
            GameTooltip:AddLine(difference, 1, 0.8, 0.5, true)
        end
    end
    F.bindingHint(b)
    F.showTooltip(F.panel)
end

local function actionButton(parent, template, name)
    local b = CreateFrame("Button", name, parent, template)
    b.edge = b:CreateTexture(nil, "BACKGROUND")
    b.edge:SetAllPoints()
    b.edge:SetColorTexture(0.44, 0.39, 0.30)
    b.fill = b:CreateTexture(nil, "BORDER")
    b.rim = b:CreateTexture(nil, "BORDER", nil, 3)
    b.rim:SetAllPoints()
    F.skinTexture(b.rim, "Edge", 6, 4)
    local light = b:CreateTexture(nil, "BORDER", nil, 1)
    light:SetAllPoints(b.fill)
    F.surfaceGradient(light, 0.12)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetPoint("CENTER")
    b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    b.text = label(b, "GameFontHighlightSmall")
    b.text:SetTextColor(1, 0.93, 0.77)
    b.text:SetPoint("CENTER")
    b.text:SetWordWrap(false)
    local hover = b:CreateTexture(nil, "HIGHLIGHT")
    hover:SetAllPoints()
    hover:SetColorTexture(1, 0.91, 0.72, 0.10)
    local press = b:CreateTexture(nil, "OVERLAY")
    press:SetColorTexture(0, 0, 0, 0.22)
    press:SetAllPoints()
    b:SetPushedTexture(press)
    return b
end

local function insetFill(button, border, left)
    button.rim:SetShown(border > 0)
    button.rim:ClearAllPoints()
    button.rim:SetPoint("TOPLEFT", left == 0 and -1 or 0, 0)
    button.rim:SetPoint("BOTTOMRIGHT")
    button.fill:ClearAllPoints()
    button.fill:SetPoint("TOPLEFT", left or border, -border)
    button.fill:SetPoint("BOTTOMRIGHT", -border, border)
end

local function newButton(parent, name)
    local b = actionButton(parent, "InsecureActionButtonTemplate", name)
    F.skinTexture(b.fill, "Face")
    b.mark = b:CreateTexture(nil, "OVERLAY")
    F.skinSymbol(b.mark, "check")
    b.mark:SetSize(17, 17)
    b.mark:SetPoint("LEFT", 5, 0)
    b.selection = b:CreateTexture(nil, "ARTWORK")
    b.selection:SetPoint("BOTTOMLEFT", b.fill, "BOTTOMLEFT")
    b.selection:SetPoint("BOTTOMRIGHT", b.fill, "BOTTOMRIGHT")
    b.selection:SetHeight(1)
    b.warning = label(b, "GameFontNormal")
    b.warning:SetPoint("TOPRIGHT", -3, -1)
    b.warning:SetText("|cffffc04d!|r")
    b:SetScript("OnEnter", function(self) showTarget(self, F.readPet()) end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    F.prepareButton(b)
    F.attachBindingMenu(b)
    return b
end

local function headerButton(panel, caption, hint, click)
    local b = actionButton(panel)
    b:SetSize(22, 20)
    insetFill(b, 1)
    b.fill:SetColorTexture(0.095, 0.10, 0.09)
    b.text:SetText(caption)
    b:SetScript("OnClick", function()
        if not InCombatLockdown() then click() end
    end)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_NONE")
        GameTooltip:SetText(hint())
        if InCombatLockdown() then GameTooltip:AddLine("Available after combat.", 1, 1, 1) end
        F.showTooltip(F.panel)
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return b
end

local function createStanceControl(panel)
    local button = CreateFrame("Button", nil, panel.footer)
    button:SetPoint("LEFT", panel.status, "LEFT", -4, 0)
    local fill = panel.footer:CreateTexture(nil, "BACKGROUND")
    fill:SetAllPoints(button)
    fill:SetColorTexture(0.08, 0.085, 0.075, 0.85)
    panel.stanceBg = fill
    local bezel = panel.footer:CreateTexture(nil, "BORDER")
    bezel:SetAllPoints(button)
    F.skinTexture(bezel, "Edge", 6, 4)
    bezel:SetVertexColor(0.53, 0.51, 0.47)
    panel.stanceBezel = bezel
    local arrow = button:CreateTexture(nil, "OVERLAY")
    arrow:SetAtlas("common-icon-forwardarrow")
    arrow:SetRotation(-math.pi / 2)
    arrow:SetSize(11, 11)
    arrow:SetPoint("RIGHT", -4, 0)
    local hover = button:CreateTexture(nil, "HIGHLIGHT")
    hover:SetAllPoints()
    hover:SetColorTexture(1, 0.91, 0.72, 0.12)
    button.hoverTexture = hover
    -- The full stance button is hidden on the strip. Only the anchor changes.
    local menu = CreateFrame("Frame", nil, panel)
    menu:SetFrameStrata("DIALOG")
    menu:SetClampedToScreen(true)
    menu:SetPoint("TOPLEFT", button, "BOTTOMLEFT", 0, -2)
    menu:SetWidth(128)
    local background = menu:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints()
    background:SetColorTexture(0.04, 0.045, 0.04, 1)
    local border = menu:CreateTexture(nil, "BORDER")
    border:SetAllPoints()
    F.skinTexture(border, "Edge", 6, 4)
    border:SetVertexColor(0.74, 0.70, 0.58)
    menu:Hide()
    menu.choices = {}
    for _, stance in ipairs({"Defensive", "Passive", "Assist", "Aggressive"}) do
        local option = actionButton(menu, "InsecureActionButtonTemplate")
        option.icon:ClearAllPoints()
        option.icon:SetSize(15, 15)
        option.icon:SetPoint("LEFT", 7, 0)
        option.icon:SetTexture(_G["PET_" .. stance:upper() .. "_TEXTURE"] or 132110)
        option.icon:Show()
        option.text:ClearAllPoints()
        option.text:SetPoint("LEFT", 27, 0)
        option.text:SetPoint("RIGHT", -6, 0)
        option.text:SetJustifyH("LEFT")
        option.text:SetText(stance)
        option:SetSize(124, 23)
        insetFill(option, 1)
        option.fill:SetColorTexture(0.12, 0.13, 0.11)
        option.stance = stance
        F.prepareManualClick(option, function(state)
            return F.macro({stance=stance, rules={}}, state)
        end, function() menu:Hide() end)
        table.insert(menu.choices, option)
    end
    menu:RegisterEvent("GLOBAL_MOUSE_DOWN")
    menu:RegisterEvent("PLAYER_REGEN_DISABLED")
    menu:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_REGEN_DISABLED" then menu:Hide() return end
        local overCompact = panel.compactStance and panel.compactStance:IsMouseOver()
        if menu:IsShown() and not InCombatLockdown() and not menu:IsMouseOver() and not button:IsMouseOver() and not overCompact then
            menu:Hide()
        end
    end)
    local function toggleStanceMenu(anchor)
        if InCombatLockdown() then return end
        if menu:IsShown() and menu.owner == anchor then menu:Hide() return end
        local state = F.readPet()
        local count = 0
        local menuWidth = anchor == button and math.max(128, panel.contentWidth or 128) or 132
        menu:SetWidth(menuWidth)
        menu:ClearAllPoints()
        menu:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2)
        for _, option in ipairs(menu.choices) do
            local available = not state.reason and state.slots[option.stance] ~= nil
            option:SetShown(available)
            if available then
                local macro = F.macro({stance=option.stance, rules={}}, state)
                option:SetEnabled(macro ~= nil and state.stance ~= option.stance)
                option:SetSize(menuWidth - 4, 23)
                option.icon:SetTexture(_G["PET_" .. option.stance:upper() .. "_TEXTURE"] or 132110)
                option:SetPoint("TOPLEFT", 2, -2 - count * 24)
                option.text:SetTextColor(1, state.stance == option.stance and 0.79 or 0.95, state.stance == option.stance and 0.45 or 0.9)
                count = count + 1
            end
        end
        menu.owner = anchor
        menu:SetHeight(4 + count * 24)
        menu:SetShown(count > 0)
        GameTooltip:Hide()
    end
    button:SetScript("OnEnter", function()
        GameTooltip:SetOwner(button, "ANCHOR_NONE")
        GameTooltip:SetText(InCombatLockdown() and "Change stance after combat" or "Choose pet stance")
        F.showTooltip(F.panel)
    end)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)
    button:SetScript("OnClick", function() toggleStanceMenu(button) end)
    panel.stanceControl, panel.stanceMenu, panel.toggleStanceMenu = button, menu, toggleStanceMenu
end

local function createCallCard()
    local b = actionButton(UIParent, "SecureActionButtonTemplate")
    b:SetClampedToScreen(true)
    b:Hide()
    b.binding = "CLICK ForeverPetModesPetCare:LeftButton"
    b:SetAttribute("useOnKeyDown", false)
    b.icon:ClearAllPoints()
    b.icon:SetSize(36, 36)
    b.icon:SetPoint("LEFT", 4, 0)
    b.icon:SetTexCoord(0, 1, 0, 1)
    b.text:ClearAllPoints()
    b.text:SetPoint("LEFT", b.icon, "RIGHT", 9, 0)
    b.text:SetPoint("RIGHT", -8, 0)
    b.text:SetJustifyH("LEFT")
    b.text:SetTextColor(1, 0.94, 0.76)
    b.fill:SetColorTexture(0.10, 0.13, 0.11)
    F.attachBindingMenu(b)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_NONE")
        GameTooltip:SetText(self.caption)
        if F.panel.reviveSpell then GameTooltip:AddLine("Shift-click to revive a missing pet.", 1, 1, 1) end
        F.bindingHint(self)
        F.showTooltip(self)
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return b
end

function F.refreshCallCard()
    local b = F.panel.callCard
    local info = C_StableInfo and C_StableInfo.GetStablePetInfo and C_StableInfo.GetStablePetInfo(1)
    local liveName = F.readPetIdentity()
    if issecretvalue(info) then info = nil end
    local name, displayID, iconID
    if info and not issecretvalue(info.name) and type(info.name) == "string"
        and (not liveName or info.name == liveName) then
        name = info.name
        if not issecretvalue(info.displayID) and type(info.displayID) == "number" and info.displayID > 0 then displayID = info.displayID end
        if not issecretvalue(info.icon) and type(info.icon) == "number" and info.icon > 0 then iconID = info.icon end
    end
    name = liveName or name
    local last = type(ForeverPetModesLastPet) == "table" and ForeverPetModesLastPet or {}
    if name and name ~= "" then
        if last.name ~= name then last = {} end
        last.name, last.displayID, last.iconID = name, displayID or last.displayID, iconID or last.iconID
        ForeverPetModesLastPet = last
    end
    b.caption = type(last.name) == "string" and ("Call " .. last.name) or "Call Pet"
    b.text:SetText(b.caption)
    if type(last.displayID) == "number" then
        b.livePortraitName = nil
        SetPortraitTextureFromCreatureDisplayID(b.icon, last.displayID)
    elseif liveName and SetPortraitTexture then
        SetPortraitTexture(b.icon, "pet")
        b.livePortraitName = liveName
    elseif not last.name or b.livePortraitName ~= last.name then
        b.icon:SetTexture(last.iconID or 132161)
    end
end

local function createResizeGrip(panel)
    local grip = CreateFrame("Button", nil, panel)
    grip:SetPoint("BOTTOMRIGHT")
    grip:SetSize(metrics.gripSize, metrics.gripSize)
    for _, length in ipairs({4, 8}) do
        local line = grip:CreateLine(nil, "ARTWORK")
        line:SetStartPoint("BOTTOMRIGHT", grip, -3 - length, 3)
        line:SetEndPoint("BOTTOMRIGHT", grip, -3, 3 + length)
        line:SetThickness(1)
        line:SetColorTexture(0.82, 0.76, 0.62, 1)
    end
    grip:SetAlpha(0.55)
    grip:RegisterForDrag("LeftButton")
    grip:RegisterForClicks("RightButtonUp")
    local drag
    local function stop()
        drag = nil
        grip:SetScript("OnUpdate", nil)
    end
    local function update()
        if not drag then return end
        if F.db.locked or InCombatLockdown() then stop() return end
        local x, y = GetCursorPosition()
        local dx = math.floor((x - drag.x) / drag.scale + 0.5)
        local dy = math.floor((drag.y - y) / drag.scale + 0.5)
        local column = math.max(panel.minColumnWidth, math.min(drag.column + dx, drag.maxColumn))
        local height = math.max(0, math.min(drag.height + dy, drag.maxHeight))
        -- A purely vertical drag keeps the automatic width, and vice versa.
        if dx == 0 then column = drag.savedColumn end
        if dy == 0 then height = drag.savedHeight end
        if column == F.db.columnWidth and height == F.db.minPanelHeight then return end
        F.db.columnWidth, F.db.minPanelHeight = column, height
        F.db.position = drag.anchor
        F.syncPanelGeometry()
        F.layout(true)
    end
    grip:SetScript("OnDragStart", function()
        if F.db.locked or InCombatLockdown() then return end
        if panel.foodPicker then panel.foodPicker:Hide() end
        GameTooltip:Hide()
        local x, y = GetCursorPosition()
        local scale = panel:GetEffectiveScale()
        local ratio = UIParent:GetEffectiveScale() / scale
        local left, top = panel:GetLeft(), panel:GetTop()
        drag = { x=x, y=y, scale=scale, column=panel.contentWidth, height=panel:GetHeight(),
            savedColumn=F.db.columnWidth, savedHeight=F.db.minPanelHeight,
            maxColumn=UIParent:GetRight() * ratio - left - (panel:GetWidth() - panel.contentWidth),
            maxHeight=top - UIParent:GetBottom() * ratio,
            anchor={point="TOPLEFT", relative="TOPLEFT", x=left - UIParent:GetLeft() * ratio,
                y=top - UIParent:GetTop() * ratio} }
        local elapsed = 0
        grip:SetScript("OnUpdate", function(_, dt)
            elapsed = elapsed + dt
            if elapsed >= 1 / 30 then
                elapsed = 0
                update()
            end
        end)
    end)
    grip:SetScript("OnDragStop", function()
        update()
        stop()
    end)
    grip:SetScript("OnHide", stop)
    grip:SetScript("OnClick", function(_, mouse)
        if mouse ~= "RightButton" or F.db.locked or InCombatLockdown() then return end
        F.db.columnWidth, F.db.minPanelHeight = 0, 0
        F.syncPanelGeometry()
        F.layout()
        F.refresh()
    end)
    grip:SetScript("OnEnter", function(self)
        self:SetAlpha(1)
        GameTooltip:SetOwner(self, "ANCHOR_NONE")
        GameTooltip:SetText("Resize panel")
        GameTooltip:AddLine(InCombatLockdown() and "Available after combat." or "Drag to resize. Right-click for automatic size.", 1, 1, 1)
        F.showTooltip(F.panel)
    end)
    grip:SetScript("OnLeave", function(self)
        self:SetAlpha(0.55)
        GameTooltip:Hide()
    end)
    return grip
end

-- The left half of Mantle.tga holds the seal and hanging cloth. Only
-- the cloth changes length. The right half is a single bear and gold corner.
local sealBottom, frameInset, cornerInset = 32, 3, 1
local margin, split = 4 / 512, 200 / 512
local bearLeft, bearRight = 0.5 + margin, 1 - margin
local function createMantle(panel)
    local function sprite(layer, u1, u2, v1, v2)
        local texture = panel:CreateTexture(nil, "BACKGROUND", nil, layer)
        F.skinTexture(texture, "Mantle")
        texture:SetTexCoord(u1, u2, v1, v2)
        return texture
    end
    -- Four clear pixels on each side isolate the two sprites when filtered.
    local seal = sprite(4, margin, 0.5 - margin, 0, split)
    seal:SetPoint("TOPLEFT", panel.bg, "TOPLEFT", -1, 4)
    seal:SetSize(53, sealBottom + 4)
    local banner = sprite(3, margin, 0.5 - margin, split, 1)
    banner:SetPoint("TOPLEFT", seal, "BOTTOMLEFT")
    banner:SetPoint("TOPRIGHT", seal, "BOTTOMRIGHT")
    local bear = sprite(2, bearLeft, bearRight, 0, 1)
    bear:SetPoint("BOTTOMLEFT", panel.bg, "BOTTOMLEFT", frameInset, cornerInset)
    -- Reuse the panel's transparent corner to tuck the cropped gold leaves
    -- under the bevel. Keep the other three corners outside the illustration.
    local mask = panel:CreateMaskTexture()
    F.skinTexture(mask, "Panel")
    mask:SetPoint("BOTTOMLEFT", panel.bg, "BOTTOMLEFT", frameInset, frameInset)
    bear:AddMaskTexture(mask)

    local rule = panel:CreateTexture(nil, "BACKGROUND", nil, 1)
    rule:SetColorTexture(1, 1, 1, 1)
    rule:SetGradient("HORIZONTAL", CreateColor(0.87, 0.67, 0.33, 0.67), CreateColor(0.63, 0.48, 0.29, 0))
    rule:SetHeight(1)
    rule:SetPoint("TOPLEFT", panel, "TOPLEFT", 28, -25)
    rule:SetPoint("TOPRIGHT", panel.settingsButton, "BOTTOMLEFT", -metrics.gap, 1)
    return { seal=seal, banner=banner, bear=bear, mask=mask, rule=rule }
end

-- Wait for the stance and skills to wrap before fitting the corner art.
function F.layoutMantle(panel, totalHeight, spareHeight)
    local art = panel.mantle
    local aspect = 714 / 770
    local gutter = panel.leftGutter - frameInset - cornerInset
    local below = spareHeight + metrics.gripSize - cornerInset - metrics.gap
    local maxWidth = gutter + panel.contentWidth - metrics.gap

    -- Frame the head in the lower half of the panel. At most 30% of the
    -- shoulder can tuck behind the left border before reaching the ear.
    local portrait = math.min(totalHeight / 2, gutter / (0.70 * aspect))
    local height = math.min(totalHeight - sealBottom - metrics.gap, maxWidth / aspect,
        math.max(gutter / aspect, portrait, below))
    local fullWidth = height * aspect
    -- Reveal the shoulder gradually once the entire face fits below the skills.
    local width = math.min(fullWidth, gutter + 1.5 * math.max(0, below - portrait))
    local hem = math.min(170, totalHeight - cornerInset - height * 0.57)
    if art.height == height and art.width == width and art.hem == hem then return end
    art.height, art.width, art.hem = height, width, hem
    local visible = (bearRight - bearLeft) * width / fullWidth
    art.bear:SetTexCoord(bearRight - visible, bearRight, 0, 1)
    art.bear:SetSize(width, height)
    art.mask:SetSize(math.max(256, width + 20), math.max(128, height + 20))
    art.banner:SetHeight(math.max(1, hem - sealBottom))
end

function F.createPanel()
    local panel = CreateFrame("Frame", nil, UIParent, "SecureHandlerStateTemplate")
    F.panel = panel
    panel.profileMeasure = label(panel, "GameFontHighlightSmall")
    panel.profileMeasure:SetWordWrap(false)
    panel.profileMeasure:Hide()
    panel.warningMeasure = label(panel, "GameFontNormal")
    panel.warningMeasure:SetText("!")
    panel.warningMeasure:Hide()
    panel:SetMovable(true)
    panel:SetClampedToScreen(true)
    panel:EnableMouse(true)
    panel:RegisterForDrag("LeftButton")
    panel.bg = panel:CreateTexture(nil, "BACKGROUND")
    F.skinTexture(panel.bg, "Panel", 20, 13)
    panel.compactBody = panel:CreateTexture(nil, "BACKGROUND")
    F.skinTexture(panel.compactBody, "Panel", 20, 13)
    panel.compactBody:Hide()
    panel.crest = panel:CreateTexture(nil, "ARTWORK")
    F.skinTexture(panel.crest, "Medallion")
    panel.title = label(panel, "GameFontNormalSmall")
    panel.title:SetWordWrap(false)
    panel.title:SetText("Pet Control")
    F.createIndicators(panel)
    createStanceControl(panel)
    panel.viewToggle = headerButton(panel, "−", function()
        return panel.compact and "Expand pet control panel" or "Switch to compact strip"
    end, F.togglePetControls)
    panel.settingsButton = headerButton(panel, "", function() return "Open settings" end, F.openSettings)
    F.skinTexture(panel.settingsButton.icon, "Gear")
    panel.settingsButton.icon:SetSize(17, 17)
    panel.columnRule = panel:CreateTexture(nil, "BORDER")
    panel.columnRule:SetColorTexture(0.54, 0.46, 0.29, 0.55)
    panel.columnRule:SetWidth(1)
    panel.compactRule1 = panel:CreateTexture(nil, "BORDER")
    panel.compactRule1:SetColorTexture(0.54, 0.46, 0.29, 0.45)
    panel.compactRule1:SetWidth(1)
    panel.compactRule1:Hide()
    panel.compactRule2 = panel:CreateTexture(nil, "BORDER")
    panel.compactRule2:SetColorTexture(0.54, 0.46, 0.29, 0.45)
    panel.compactRule2:SetWidth(1)
    panel.compactRule2:Hide()
    local stanceBadge = CreateFrame("Button", nil, panel)
    stanceBadge:SetSize(28, 24)
    stanceBadge:EnableMouse(true)
    stanceBadge:RegisterForClicks("LeftButtonUp")
    stanceBadge.fill = stanceBadge:CreateTexture(nil, "BACKGROUND")
    stanceBadge.fill:SetAllPoints()
    stanceBadge.fill:SetColorTexture(0.09, 0.10, 0.09, 0.95)
    stanceBadge.icon = stanceBadge:CreateTexture(nil, "ARTWORK")
    stanceBadge.icon:SetSize(16, 16)
    stanceBadge.icon:SetPoint("LEFT", 2, 0)
    local caret = stanceBadge:CreateTexture(nil, "ARTWORK")
    caret:SetAtlas("common-icon-forwardarrow")
    caret:SetRotation(-math.pi / 2)
    caret:SetSize(8, 8)
    caret:SetPoint("RIGHT", -2, 0)
    stanceBadge.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    stanceBadge.rim = stanceBadge:CreateTexture(nil, "OVERLAY")
    stanceBadge.rim:SetAllPoints()
    F.skinTexture(stanceBadge.rim, "Edge", 6, 4)
    stanceBadge.rim:SetVertexColor(0.74, 0.68, 0.52)
    local badgeHover = stanceBadge:CreateTexture(nil, "HIGHLIGHT")
    badgeHover:SetAllPoints()
    badgeHover:SetColorTexture(1, 0.91, 0.72, 0.14)
    stanceBadge:SetScript("OnClick", function(self)
        if panel.toggleStanceMenu then panel.toggleStanceMenu(self) end
    end)
    stanceBadge:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_NONE")
        GameTooltip:SetText("Stance: " .. (self.stance or "Unknown"))
        GameTooltip:AddLine(InCombatLockdown() and "Change stance after combat." or "Click to change stance.", 0.85, 0.82, 0.72)
        F.showTooltip(F.panel)
    end)
    stanceBadge:SetScript("OnLeave", function() GameTooltip:Hide() end)
    stanceBadge:Hide()
    panel.compactStance = stanceBadge
    panel.mantle = createMantle(panel)
    F.createPetControls(panel, actionButton)
    panel.resizeGrip = createResizeGrip(panel)
    panel.callCard = createCallCard()
    panel.callCard:SetPoint("TOPLEFT", panel, "TOPLEFT")
    panel.bg:SetPoint("TOPLEFT", panel, "TOPLEFT")
    local function startMoving()
        if not F.db.locked and not InCombatLockdown() then panel:StartMoving() end
    end
    local function stopMoving()
        if InCombatLockdown() or F.db.locked then return end
        panel:StopMovingOrSizing()
        local p, _, r, x, y = panel:GetPoint()
        F.db.position = { point = p, relative = r, x = x + panel.foldedWidth * horizontalAnchor(p), y = y }
        F.syncPanelGeometry()
    end
    panel:SetScript("OnDragStart", startMoving)
    panel:SetScript("OnDragStop", stopMoving)
    local strip = CreateFrame("Frame", nil, panel)
    strip:SetPoint("TOPLEFT", panel, "TOPLEFT")
    panel.title:SetTextColor(0.94, 0.83, 0.61)
    strip:EnableMouse(true)
    strip:RegisterForDrag("LeftButton")
    strip:SetScript("OnDragStart", startMoving)
    strip:SetScript("OnDragStop", stopMoving)
    strip.mark = strip:CreateTexture(nil, "ARTWORK")
    strip.mark:SetSize(26, 2)
    strip.mark:SetPoint("BOTTOM", 0, 3)
    strip.mark:SetColorTexture(0.56, 0.52, 0.43, 0.65)
    strip:SetScript("OnEnter", function(self)
        self.mark:SetColorTexture(0.90, 0.83, 0.68)
        if panel.compact then
            panel.crest:SetVertexColor(1, 0.96, 0.82)
            GameTooltip:SetOwner(self, "ANCHOR_NONE")
            GameTooltip:SetText("Pet Control")
            GameTooltip:AddLine("Drag to move panel.", 1, 1, 1)
            F.showTooltip(F.panel)
        end
    end)
    strip:SetScript("OnLeave", function(self)
        self.mark:SetColorTexture(0.56, 0.52, 0.43, 0.65)
        panel.crest:SetVertexColor(1, 1, 1)
        if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    panel.dragStrip = strip
    F.readiness.create(panel, startMoving, stopMoving)
end

function F.layout(resizing)
    if InCombatLockdown() then return end
    local d, panel = F.db, F.panel
    if not resizing and panel.foodPicker then panel.foodPicker:Hide() end
    panel:SetScale(d.scale)
    local card = panel.callCard
    local border = PixelUtil.GetNearestPixelSize(d.border, panel:GetEffectiveScale(), d.border > 0 and 1 or 0)
    local n, pad, gap = #d.profiles, metrics.padding, metrics.gap
    panel.compact = d.petControlsCollapsed
    panel.stanceMenu:Hide()
    local fullCols = d.vertical and 1 or math.min(n, 4)
    local cols = panel.compact and math.min(n, 4) or fullCols
    local rows = math.ceil(n / cols)
    local minCell, leftInset, rightInset, markSize, minFont, maxFont = profileTextLayout(panel, d, border)
    local preferredCell = math.max(d.width, minCell)
    local barWidth = fullCols * preferredCell + (fullCols - 1) * d.spacing
    if not resizing then
        panel.hasCare = F.prepareCare(panel, d.showCare)
        card:SetScale(d.scale)
        card:SetSize(math.max(172, d.width + 66), 44)
        insetFill(card, border)
        card:SetAttribute("*type1", panel.callSpell and "macro" or nil)
    end
    local hasCare = panel.hasCare
    if panel.callSpell and not resizing then
        local revive = panel.reviveSpell and ("[mod:shift,@pet,noexists] " .. panel.reviveSpell .. "; ") or ""
        card:SetAttribute("*macrotext1", "/cast " .. revive .. "[@pet,noexists] " .. panel.callSpell)
        F.refreshCallCard()
    end
    local expanded = not panel.compact
    panel.minColumnWidth = math.max(110, fullCols * minCell + (fullCols - 1) * d.spacing)
    local leftWidth = d.columnWidth > 0 and math.max(panel.minColumnWidth, d.columnWidth) or math.max(150, barWidth)
    local buttonWidth = d.columnWidth > 0 and (leftWidth - (cols - 1) * d.spacing) / cols or preferredCell
    local badgeWidth = metrics.moodSize + gap + metrics.petNameWidth
    if d.showPetNumbers then badgeWidth = metrics.moodSize + 2 * gap + 72 + metrics.meterNumberWidth end
    local commandWidth = 3 * (d.commandIcons and d.height or 64) + 2 * gap
    local rightWidth = math.max(d.showRecall and commandWidth or 0, d.showHappiness and badgeWidth or 0, hasCare and 92 or 0)
    -- In two-column mode the trim shares six units of the divider's space.
    local fullRail = rightWidth > 0 and 44 or 38
    local rail = expanded and fullRail or 24
    local fullWidth = 2 * pad + fullRail + leftWidth
    if rightWidth > 0 then fullWidth = fullWidth + 2 * gap + metrics.dividerWidth + rightWidth end
    local rightX = pad + rail + leftWidth + 2 * gap + metrics.dividerWidth
    local width, top, rowHeight = fullWidth, d.title and 30 or 24, d.height
    panel.compactSkillsWidth = d.skillDisplay == "Name only" and 172 or 118
    panel.moodIcon.packed = false
    if panel.compact then
        local state = F.readPet()
        local rowsNow = state.reason and {} or F.indicatorRows(state)
        local hasStance = not state.reason and state.stance ~= nil
        local bucket = math.min(2, #rowsNow)
        local groupGap = 5
        panel.compactSkillBucket = bucket
        panel.compactHasStance = hasStance
        if bucket == 0 then panel.compactSkillsWidth = 0
        elseif bucket == 1 then panel.compactSkillsWidth = d.skillDisplay == "Name only" and 148 or 60
        else panel.compactSkillsWidth = d.skillDisplay == "Name only" and 172 or 118 end
        rowHeight = math.min(32, d.height)
        local maxCompactWidth = d.icons and (rowHeight + 12) or 80
        buttonWidth = math.max(minCell, math.min(preferredCell, maxCompactWidth))
        -- Fit to the expanded panel first. At extreme scales wrap before
        -- shrinking the whole frame, and never discard a bound profile.
        local screen = UIParent.GetWidth and UIParent:GetWidth()
        local limit = screen and math.max(1, screen - 12) / d.scale or math.huge
        local budget = math.min(fullWidth, limit)
        local fixed = 2 * pad + rail + groupGap + (hasStance and 28 + gap or 0)
            + panel.compactSkillsWidth + ((hasStance or bucket > 0) and groupGap or gap) + 24
        local function cellRoom()
            local badge = d.showHappiness and badgeWidth + groupGap or 0
            return math.floor((budget - fixed - badge - (cols - 1) * d.spacing) / cols)
        end
        if d.showHappiness and cellRoom() < minCell then
            panel.moodIcon.packed = true
            badgeWidth = metrics.moodSize + gap + 94
        end
        if cellRoom() < minCell and bucket == 2 then
            local single = d.skillDisplay == "Name only" and 96 or 60
            fixed = fixed - panel.compactSkillsWidth + single
            panel.compactSkillsWidth = single
        end
        while cols > 1 and cellRoom() < minCell and (budget == limit or cols > 2) do
            cols = cols - 1
        end
        rows = math.ceil(n / cols)
        buttonWidth = math.max(minCell, math.min(buttonWidth, cellRoom()))
        local profilesWidth = cols * buttonWidth + (cols - 1) * d.spacing
        local badgeSpace = d.showHappiness and (badgeWidth + groupGap) or 0
        -- Give the seal spare room only after fitting all clickable content.
        local spare = math.max(0, math.floor(budget - fixed - badgeSpace - profilesWidth))
        rail = math.min(60 - pad, rail + spare)
        panel.compactRule1X = pad + rail + profilesWidth + math.floor(groupGap/2)
        rightX = pad + rail + profilesWidth + groupGap
        panel.compactBadgeX = rightX
        if d.showHappiness and (hasStance or bucket > 0) then
            panel.compactRule2X = rightX + badgeWidth + math.floor(groupGap/2)
        else
            panel.compactRule2X = nil
        end
        panel.compactStanceX = rightX + badgeSpace
        panel.compactSkillsX = panel.compactStanceX + (hasStance and (28 + gap) or 0)
        local trailingGap = (hasStance or bucket > 0) and groupGap or gap
        width = panel.compactSkillsX + panel.compactSkillsWidth + trailingGap + 24 + pad
        if width > limit then panel:SetScale(d.scale * limit / width) end
        panel.compactRowHeight = math.max(rows * rowHeight + (rows - 1) * d.spacing,
            d.showHappiness and metrics.moodSize or 0, metrics.chipHeight, 26)
        top = pad
    end
    local captionHeight
    if not d.icons then
        captionHeight = sharedProfileFontHeight(panel.profileMeasure, d.profiles, buttonWidth - leftInset - rightInset, minFont, maxFont)
    end
    panel.columnRule:SetShown(expanded and rightWidth > 0)
    if expanded then
        local ruleX = rightX - gap - metrics.dividerWidth / 2
        panel.columnRule:SetPoint("TOPLEFT", ruleX, -top)
        panel.columnRule:SetPoint("BOTTOMLEFT", ruleX, pad)
        panel.compactRule1:Hide()
        panel.compactRule2:Hide()
        panel.compactStance:Hide()
    end
    panel.foldedWidth = fullWidth - width
    local art = panel.mantle
    panel.leftGutter = pad + rail
    art.seal:SetShown(expanded)
    art.banner:SetShown(expanded)
    art.bear:SetShown(expanded)
    art.rule:SetShown(expanded and d.title)
    art.seal:SetAlpha(d.opacity)
    art.banner:SetAlpha(d.opacity)
    art.bear:SetAlpha(d.opacity * 0.84)
    art.rule:SetAlpha(d.opacity)
    local headerY = math.max(6, math.floor((top - 20) / 2) + 1)
    panel.title:SetWidth(math.max(1, width - 130))
    panel.title:SetFontHeight(13)
    panel.title:ClearAllPoints()
    panel.title:SetPoint("LEFT", panel, "TOPLEFT", pad + rail, -(headerY + 10))
    panel.title:SetJustifyH("LEFT")
    panel.viewToggle:SetSize(panel.compact and 24 or 22, panel.compact and 26 or 20)
    panel.viewToggle:ClearAllPoints()
    panel.viewToggle:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -pad, panel.compact and -(pad + math.floor((panel.compactRowHeight - 26) / 2)) or -headerY)
    panel.viewToggle.text:SetText(panel.compact and "+" or "−")
    panel.settingsButton:ClearAllPoints()
    panel.settingsButton:SetPoint("RIGHT", panel.viewToggle, "LEFT", -gap, 0)
    panel.settingsButton:SetShown(expanded)
    panel.dragStrip:ClearAllPoints()
    panel.dragStrip:SetPoint("TOPLEFT", panel, "TOPLEFT")
    if expanded then
        panel.dragStrip:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -(pad + 44 + 2 * gap), 0)
        panel.dragStrip:SetHeight(top)
        F.readiness.layout(panel)
    else
        panel.dragStrip:SetSize(rail + pad, panel.compactRowHeight + 2 * pad)
    end
    panel.dragStrip:SetShown(not d.locked)
    panel.dragStrip.mark:SetShown(expanded and not d.title)
    panel.buttonHeight = top + rows * rowHeight + (rows - 1) * d.spacing + gap
    panel.moodIcon:ClearAllPoints()
    panel.moodIcon:SetPoint("TOPLEFT", rightX, -top)
    F.sizePetBadge(panel.moodIcon, expanded and math.max(badgeWidth, rightWidth) or badgeWidth)
    local nextRow = top + (d.showHappiness and metrics.moodSize + gap or 0)
    F.layoutPetCommands(panel, d, expanded, rightX, nextRow, rightWidth, border, insetFill)
    if d.showRecall then nextRow = nextRow + d.height + gap end
    F.layoutCare(panel, expanded and hasCare, rightX, nextRow, rightWidth, border, insetFill)
    panel.petColumnBottom = hasCare and nextRow + metrics.careHeight or nextRow - gap
    panel:SetWidth(width)
    panel.resizeGrip:SetShown(expanded and not d.locked)
    panel.contentWidth = leftWidth
    panel.footer:ClearAllPoints()
    panel.status:SetShown(expanded)
    panel.stanceControl:SetShown(expanded)
    panel.stanceBezel:SetShown(expanded)
    if panel.stanceBg then panel.stanceBg:SetShown(expanded) end
    panel.statusInset = nil
    if expanded then
        panel.footer:SetPoint("TOPLEFT", pad + rail, -panel.buttonHeight)
        panel.footer:SetWidth(leftWidth)
    else
        panel.footer:SetPoint("TOPLEFT", panel.compactSkillsX, -pad)
        panel.footer:SetSize(panel.compactSkillsWidth, panel.compactRowHeight)
        panel.abilities:ClearAllPoints()
        panel.abilities:SetPoint("TOPLEFT")
    end
    -- The texture can follow live chip reflow even while the outer frame is locked.
    panel.bg:ClearAllPoints()
    panel.bg:SetPoint("TOPLEFT")
    panel.bg:SetWidth(width)
    panel.bg:SetPoint("BOTTOMLEFT", panel.footer, "BOTTOMLEFT",
        expanded and -(pad + rail) or -panel.compactSkillsX, expanded and -metrics.gripSize or -pad)
    panel.measuredHeight = nil
    panel:ClearAllPoints()
    -- Keep the saved screen edge, or the profile column for a center anchor.
    local x = d.position.x - panel.foldedWidth * horizontalAnchor(d.position.point)
    panel:SetPoint(d.position.point, UIParent, d.position.relative, x, d.position.y)
    -- Keep the full bounds for dragging, live footer reflow and hawk docking.
    -- The compact rails start under the seal and end at the usual right edge.
    panel.bg:SetAlpha(expanded and d.opacity or 0)
    panel.compactBody:SetShown(panel.compact)
    panel.crest:SetShown(panel.compact)
    if panel.compact then
        local center = (panel.leftGutter - 2) / 2
        local inset = 5
        panel.compactBody:SetAlpha(d.opacity)
        panel.compactBody:ClearAllPoints()
        panel.compactBody:SetPoint("BOTTOMRIGHT", panel.bg, "BOTTOMRIGHT", 0, inset)
        panel.compactBody:SetPoint("TOPLEFT", panel.bg, "TOPLEFT", center, -inset)
        panel.crest:SetAlpha(d.opacity)
        panel.crest:ClearAllPoints()
        panel.crest:SetPoint("CENTER", panel.bg, "LEFT", center, 0)
    end
    panel.title:SetShown(expanded and d.title)
    local used = {}
    for i, profile in ipairs(d.profiles) do
        local slot = tonumber(profile.favorite)
        if slot and used[favorites[slot]] then slot = nil end
        local pool, index = slot and favorites or ordinary, slot or profile.bindingID
        local name = (slot and "ForeverPetModesFavorite" or "ForeverPetModesProfile") .. index
        local b = pool[index] or newButton(panel, name)
        b.binding = "CLICK " .. name .. ":LeftButton"
        b.personalBinding = nil
        pool[index], used[b] = b, true
        buttons[i] = b
        b.profile = profile
        b:SetAlpha(1)
        b:EnableMouse(true)
        b:ClearAllPoints()
        local column = (i - 1) % cols
        local x = column * (buttonWidth + d.spacing)
        local y = math.floor((i - 1) / cols) * (rowHeight + d.spacing)
        if panel.compact and rows == 1 then y = math.floor((panel.compactRowHeight - rowHeight) / 2) end
        -- At compact spacing, adjacent profiles share one seam and the entire strip is clickable.
        local joined = d.spacing <= gap
        local joinLeft = joined and column > 0
        local joinRight = joined and column < cols - 1 and i < n
        b.compactTopOffset = panel.compact and rows == 1
        b.compactLeftX = pad + rail + x
        b.compactRowHeight = rowHeight
        b:SetPoint("TOPLEFT", pad + rail + x, -top - y)
        local actualWidth = buttonWidth + (joinRight and d.spacing or 0)
        b:SetSize(actualWidth, rowHeight)
        insetFill(b, border, joinLeft and 0 or border)
        b.mark:SetSize(markSize, markSize)
        b.mark:SetPoint("LEFT", leftInset - markSize - 1, 0)
        if not d.icons then
            b.text:SetText(profile.label)
            local joinShift = joinRight and -(d.spacing / 2) or 0
            b.text:SetPoint("CENTER", (leftInset - rightInset) / 2 + joinShift, 0)
            b.text:SetWidth(actualWidth - leftInset - rightInset)
            b.text:SetFontHeight(captionHeight)
        end
        b.text:SetShown(not d.icons)
        b.icon:SetTexture(profile.icon)
        b.icon:ClearAllPoints()
        local size = markSize
        if d.icons then
            size = math.min(buttonWidth, rowHeight) - 2 * d.border - 4
            b.icon:SetPoint("CENTER")
        else
            b.icon:SetPoint("LEFT", leftInset - markSize - 1, 0)
        end
        b.icon:SetSize(size, size)
        b.icon:SetShown(d.icons)
        b:Show()
        -- Keep this profile's own shortcut usable if it later becomes a favorite.
        if slot then
            local personalName = "ForeverPetModesProfile" .. profile.bindingID
            local personal = "CLICK " .. personalName .. ":LeftButton"
            if GetBindingKey(personal) then
                local alias = ordinary[profile.bindingID] or newButton(panel, personalName)
                ordinary[profile.bindingID], used[alias] = alias, true
                alias.profile, alias.binding, b.personalBinding = profile, personal, personal
                alias:ClearAllPoints()
                alias:SetAllPoints(b)
                alias:SetAlpha(0)
                alias:EnableMouse(false)
                alias:Show()
            end
        end
    end
    for _, pool in ipairs({favorites, ordinary}) do
        for _, b in pairs(pool) do
            if not used[b] and b.profile then
                b:Hide()
                b:SetAttribute("type1", nil)
                b:SetAttribute("macrotext1", nil)
                b.profile, b.boundText = nil, nil
            end
        end
    end
    for i = #buttons, n + 1, -1 do buttons[i] = nil end
    if resizing then
        F.layoutStatus(panel, panel.moodIcon.state, panel.statusMatches)
        return
    end
    F.visibility()
    if GameTooltip:IsOwned(panel.viewToggle) then panel.viewToggle:GetScript("OnEnter")(panel.viewToggle) end
end

function F.visibility()
    if InCombatLockdown() then return end
    local d, inside = F.db, IsInInstance()
    for _, button in ipairs(F.panel.commands) do
        button:SetAttribute("*type1", F.classVisible and "macro" or nil)
    end
    local conditions = {}
    local cardCondition = "hide"
    if not F.classVisible or d.panelHidden
        or (d.instance == "inside" and not inside) or (d.instance == "outside" and inside) then
        conditions[1] = "hide"
    else
        if d.hideCombat then conditions[#conditions + 1] = "[combat] hide" end
        if F.panel.callSpell then
            cardCondition = (d.hideCombat and "[combat] hide; " or "") .. "[@pet,noexists] show; hide"
            conditions[#conditions + 1] = "[@pet,noexists] hide"
        elseif d.hideNoPet and not F.panel.absentPetCare then conditions[#conditions + 1] = "[nopet] hide" end
        conditions[#conditions + 1] = "show"
    end
    local driver = table.concat(conditions, "; ")
    if F.cardDriver ~= cardCondition then
        RegisterStateDriver(F.panel.callCard, "visibility", cardCondition)
        F.cardDriver = cardCondition
    end
    if F.driver ~= driver then
        RegisterStateDriver(F.panel, "visibility", driver)
        F.driver = driver
    end
end

function F.recenterCompactProfiles(rowH)
    for _, b in ipairs(buttons) do
        if b and b:IsShown() and b.compactTopOffset and b.compactRowHeight then
            local y = math.floor((rowH - b.compactRowHeight) / 2)
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT", b.compactLeftX, -metrics.padding - y)
        end
    end
end

function F.paint(state)
    F.paintPetCommands(F.panel, state)
    local matches = {}
    for i, profile in ipairs(F.db.profiles) do
        local b = buttons[i]
        local active = F.matchesProfile(profile, state)
        if active and F.failedProfile == profile then F.failedProfile = nil end
        matches[profile] = active
        F.bind(b, profile, state)
        b.unavailable = InCombatLockdown() and "Available after combat." or
            (IsModifierKeyDown() and "Release the modifier key to apply this profile." or b.problem)
        local r, g, blue = F.rgb(active and profile.color or F.db.inactive)
        if active then
            b.fill:SetVertexColor(math.min(1, 0.06 + 1.22*r), math.min(1, 0.06 + 1.22*g), math.min(1, 0.04 + 1.22*blue))
            b.rim:SetVertexColor(1, 0.96, 0.77)
            b.selection:SetColorTexture(0.46 + 0.54 * r, 0.52 + 0.48 * g, 0.43 + 0.57 * blue)
            b.text:SetTextColor(1, 0.99, 0.93)
        else
            b.rim:SetVertexColor(0.74, 0.72, 0.65)
            b.fill:SetVertexColor(r, g, blue)
            b.text:SetTextColor(0.93, 0.88, 0.78)
        end
        b.edge:SetColorTexture(0.13, 0.105, 0.068)
        b.selection:SetShown(active)
        b.mark:SetShown(active)
        b.icon:SetShown(F.db.icons)
        local locked = InCombatLockdown() or IsModifierKeyDown()
        b.fill:SetAlpha(locked and 0.68 or 1)
        b.warning:SetShown(not locked and (b.problem ~= nil or F.failedProfile == profile))
        if GameTooltip:IsOwned(b) then showTarget(b, state) end
    end
    F.readiness.paint(F.panel, state, buttons)
    F.paintIndicators(F.panel, state, matches)
    F.refreshMinimapTooltip(state)
end
