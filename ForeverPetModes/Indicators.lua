local _, F = ...
local metrics = F.panelMetrics

function F.profileSummary(state)
    local names = {}
    for _, profile in ipairs(F.db.profiles) do
        if F.matchesProfile(profile, state) then names[#names + 1] = profile.label end
    end
    local mode = #names > 0 and table.concat(names, ", ") or (state.stance and "Custom" or "Unknown")
    return mode .. "  ·  " .. (state.stance or "Unknown stance")
end

function F.addPetStatusLines(tip, state, rows)
    tip:AddLine(F.profileSummary(state), 1, 1, 1, true)
    if F.db.showHappiness and state.happiness then
        local mood = state.happiness
        tip:AddLine("|A:" .. mood.atlas .. ":16:16|a Happiness: " .. mood.label, 1, 1, 1)
    end
    for _, row in ipairs(rows) do
        local value = row.spell and (row.spell.on and "ON" or "OFF") or "Unavailable"
        tip:AddLine(row.name .. " " .. value, 1, 1, 1)
    end
end

local function showAbility(chip)
    local row = chip.ability
    GameTooltip:SetOwner(chip, "ANCHOR_NONE")
    GameTooltip:SetText(row.name)
    local value = "Unavailable on this pet bar"
    if row.spell then value = "Autocast " .. (row.spell.on and "ON" or "OFF") end
    GameTooltip:AddLine(value, 1, 1, 1)
    if row.spell then
        GameTooltip:AddLine(InCombatLockdown() and "Change autocast after combat." or "Click to toggle autocast.", 1, 0.82, 0.45)
    end
    for _, profile in ipairs(F.db.profiles) do
        local rules = row.rules[profile]
        local target = "Leave alone"
        if rules then
            target = rules[1].on and "Turn on" or "Turn off"
            if rules[1].optional then target = target .. " if present" end
        end
        for _, rule in ipairs(rules or {}) do
            if rule.on ~= rules[1].on then target = "Conflicting rules" end
        end
        local active = chip.matches[profile] and " (active)" or ""
        GameTooltip:AddLine(profile.label .. active .. ": " .. target, 0.92, 0.86, 0.71)
    end
    F.showTooltip(F.panel)
end

local function makeChip(footer)
    local chip = CreateFrame("Frame", nil, footer)
    chip:SetMouseMotionEnabled(true)
    chip.field = chip:CreateTexture(nil, "BACKGROUND")
    chip.field:SetAllPoints()
    chip.rim = chip:CreateTexture(nil, "BORDER")
    chip.rim:SetAllPoints()
    F.skinTexture(chip.rim, "Edge", 6, 4)
    chip.rim:SetDesaturated(true)
    chip.surface = chip:CreateTexture(nil, "BACKGROUND")
    chip.switch = chip:CreateTexture(nil, "ARTWORK")
    F.skinTexture(chip.switch, "Switch")
    chip.switch:SetSize(32, 15)
    chip.switch:SetPoint("RIGHT", -2, 0)
    chip.icon = chip:CreateTexture(nil, "ARTWORK")
    chip.icon:SetSize(16, 16)
    chip.icon:SetPoint("LEFT", 2, 0)
    chip.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    chip.value = chip:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    chip.value:SetPoint("RIGHT", -4, 0)
    chip.value:SetFontHeight(10)
    chip.surface:SetPoint("TOPLEFT", chip.value, "TOPLEFT", -3, 1)
    chip.surface:SetPoint("BOTTOMRIGHT", chip.value, "BOTTOMRIGHT", 3, -1)
    chip.text = chip:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    chip.text:SetPoint("LEFT", 19, 0)
    chip.text:SetWordWrap(false)
    chip.text:SetJustifyH("LEFT")
    chip:SetScript("OnEnter", showAbility)
    chip:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return chip
end

local function layoutSkills(panel, rows, matches)
    local mode = panel.compact and F.db.skillDisplay ~= "Name only" and "Icon only" or F.db.skillDisplay
    local showName, showIcon = mode ~= "Icon only", mode ~= "Name only"
    local labelStart = showIcon and 19 or 4
    local valueWidth = 18 -- Reserve room for OFF so toggling autocast keeps the grid stable.
    for i, row in ipairs(rows) do
        local chip = panel.chips[i] or makeChip(panel.abilities)
        panel.chips[i] = chip
        if not chip.action and not InCombatLockdown() then
            chip.action = CreateFrame("Button", nil, chip, "InsecureActionButtonTemplate")
            chip.action:SetAllPoints()
            F.prepareManualClick(chip.action, function(state) return F.toggleAbilityMacro(state, chip.ability) end)
            chip.action.highlight = chip.action:CreateTexture(nil, "HIGHLIGHT")
            chip.action.highlight:SetAllPoints()
            chip.action.highlight:SetColorTexture(1, 0.91, 0.72, 0.12)
            chip.action:SetScript("OnEnter", function() showAbility(chip) end)
            chip.action:SetScript("OnLeave", function() GameTooltip:Hide() end)
        end
        if chip.action and chip.action.highlight then
            chip.action.highlight:SetAlpha(row.spell and 1 or 0)
        end
        chip.ability, chip.matches = row, matches
        local value = row.spell and (row.spell.on and "ON" or "OFF") or (panel.compact and "—" or "Unavailable")
        chip.value:SetText(value)
        chip.text:SetText(row.name)
        chip.text:SetShown(showName)
        chip.icon:SetShown(showIcon)
        chip.icon:SetTexture(row.spell and row.spell.icon or (row.id and C_Spell.GetSpellTexture(row.id)) or 134400)
        chip.icon:SetDesaturated(value ~= "ON")
        if value == "ON" then
            chip.field:SetColorTexture(0.055, 0.13, 0.040, 0.94)
            chip.rim:SetVertexColor(0.42, 0.76, 0.31)
            chip.surface:SetColorTexture(0.15, 0.32, 0.23, 0.85)
            chip.value:SetTextColor(0.72, 0.97, 0.77)
        elseif value == "OFF" then
            chip.field:SetColorTexture(0.14, 0.095, 0.050, 0.94)
            chip.rim:SetVertexColor(0.76, 0.56, 0.32)
            chip.surface:SetColorTexture(0.30, 0.22, 0.14, 0.78)
            chip.value:SetTextColor(1, 0.78, 0.54)
        else
            chip.field:SetColorTexture(0.085, 0.08, 0.07, 0.94)
            chip.rim:SetVertexColor(0.50, 0.48, 0.45)
            chip.surface:SetColorTexture(0.16, 0.16, 0.16, 0.90)
            chip.value:SetTextColor(0.78, 0.78, 0.78)
        end
        chip.value:SetFontHeight(10)
        chip.valueWidth = math.ceil(chip.value:GetUnboundedStringWidth())
        valueWidth = math.max(valueWidth, chip.valueWidth)
    end
    for i = #rows + 1, #panel.chips do panel.chips[i]:Hide() end
    if #rows == 0 then return 0 end

    local minimum = labelStart + valueWidth + (showName and 36 or 4)
    local gap = metrics.gap
    local gridWidth = panel.compact and panel.compactSkillsWidth or panel.contentWidth
    local columns = math.max(1, math.min(#rows, math.floor((gridWidth + gap) / (minimum + gap))))
    local width = (gridWidth - (columns - 1) * gap) / columns
    -- Give short rows some breathing room without stretching a lone badge across several profiles.
    width = math.min(width, showName and 148 or math.max(60, minimum))
    for i = 1, #rows do
        local chip = panel.chips[i]
        local spell = chip.ability.spell
        local switch = spell ~= nil and width >= labelStart + 34 + (showName and 22 or 0)
        chip.switch:SetShown(switch)
        chip.surface:SetShown(not switch)
        local valueSpace = chip.valueWidth + 7
        if switch then
            local top = spell.on and 0 or 0.5
            chip.switch:SetTexCoord(0, 1, top, top + 0.5)
            chip.value:SetPoint("RIGHT", spell.on and -13 or -5, 0)
            chip.value:SetFontHeight(9)
            valueSpace = 37
        else
            chip.value:SetPoint("RIGHT", -4, 0)
            chip.value:SetFontHeight(10)
        end
        local x = ((i - 1) % columns) * (width + gap)
        local y = math.floor((i - 1) / columns) * (metrics.chipHeight + gap)
        if showName then
            if chip.labelStart ~= labelStart then
                chip.text:ClearAllPoints()
                chip.text:SetPoint("LEFT", labelStart, 0)
                chip.labelStart = labelStart
            end
            chip.text:SetWidth(math.max(1, width - labelStart - valueSpace))
        end
        if chip.x ~= x or chip.y ~= y or chip.width ~= width then
            chip:ClearAllPoints()
            chip:SetPoint("TOPLEFT", x, -y)
            chip:SetSize(width, metrics.chipHeight)
            chip.x, chip.y, chip.width = x, y, width
        end
        chip:Show()
        if GameTooltip:IsOwned(chip) or (chip.action and GameTooltip:IsOwned(chip.action)) then showAbility(chip) end
    end
    return math.ceil(#rows / columns) * (metrics.chipHeight + gap) - gap
end

local function badgeLabel(badge, top, fontHeight)
    local text = badge:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    text:SetPoint("TOPLEFT", metrics.moodSize + metrics.gap, -top)
    text:SetSize(metrics.petNameWidth, metrics.moodSize / 2)
    text:SetFontHeight(fontHeight)
    text:SetJustifyH("LEFT")
    text:SetJustifyV("MIDDLE")
    text:SetWordWrap(false)
    text:SetMaxLines(1)
    return text
end

function F.sizePetBadge(badge, width)
    local textWidth = width - metrics.moodSize - metrics.gap
    badge.petLevel:ClearAllPoints()
    badge.xp:ClearAllPoints()
    badge.xp.slim = badge.packed
    if badge.packed then
        badge:SetSize(width, metrics.moodSize)
        badge.petName:SetWidth(textWidth - 24)
        badge.petLevel:SetPoint("TOPRIGHT", 0, 0)
        badge.petLevel:SetWidth(24)
        badge.petLevel:SetJustifyH("RIGHT")
        badge.xp:SetPoint("BOTTOMRIGHT", 0, 0)
        badge.xp:SetSize(textWidth, 3)
        badge.health:SetSize(textWidth, F.db.showPetNumbers and 13 or 7)
        return
    end
    badge.petLevel:SetJustifyH("LEFT")
    badge.petLevel:SetPoint("TOPLEFT", metrics.moodSize + metrics.gap, -metrics.moodSize / 2)
    badge.xp:SetPoint("LEFT", badge.petLevel, "RIGHT", metrics.gap, 0)
    local numbers = F.db.showPetNumbers
    local identityWidth = math.min(84, math.floor(textWidth * 0.45))
    if numbers then identityWidth = math.min(identityWidth, textWidth - metrics.gap - metrics.meterNumberWidth) end
    local meterWidth = textWidth - identityWidth - metrics.gap
    badge.identityWidth = identityWidth
    badge:SetSize(width, metrics.moodSize)
    badge.petName:SetWidth(identityWidth)
    badge.petLevel:SetWidth(identityWidth)
    badge.health:SetSize(meterWidth, numbers and 14 or 7)
    badge.xp:SetSize(meterWidth, numbers and 14 or 5)
end

local function styleMeter(bar, label, r, g, b)
    bar:EnableMouse(false)
    bar:SetStatusBarTexture("Interface\\AddOns\\ForeverPetModes\\Media\\Face")
    bar:GetStatusBarTexture():SetDrawLayer("ARTWORK")
    bar:SetStatusBarColor(r, g, b)
    local bezel = bar:CreateTexture(nil, "BACKGROUND", nil, -1)
    bezel:SetPoint("TOPLEFT", -1, 1)
    bezel:SetPoint("BOTTOMRIGHT", 1, -1)
    bezel:SetColorTexture(0.49, 0.36, 0.16)
    local track = bar:CreateTexture(nil, "BACKGROUND")
    track:SetAllPoints()
    track:SetColorTexture(0.075, 0.07, 0.065)
    bar.caption = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    bar.caption:SetFontHeight(10)
    bar.caption:SetPoint("LEFT", 3, 0)
    bar.caption:SetText(label)
    bar.amount = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    bar.amount:SetFontHeight(10)
    bar.amount:SetPoint("LEFT", bar.caption, "RIGHT", 2, 0)
    bar.amount:SetPoint("RIGHT", -3, 0)
    bar.amount:SetJustifyH("RIGHT")
    bar.amount:SetWordWrap(false)
    for _, text in ipairs({bar.caption, bar.amount}) do
        text:SetShadowColor(0, 0, 0, 1)
        text:SetShadowOffset(1, -1)
    end
end

local function paintNumbers(bar, current, maximum)
    local available = F.db.showPetNumbers and (issecretvalue(current) or type(current) == "number")
        and (issecretvalue(maximum) or (type(maximum) == "number" and maximum > 0))
    bar.caption:SetShown(available and not bar.slim)
    bar.amount:SetShown(available and not bar.slim)
    if available then
        if not issecretvalue(current) and not issecretvalue(maximum) and maximum >= 100000 then
            bar.amount:SetText(string.format("%.1fk / %.1fk", current / 1000, maximum / 1000))
        else
            -- The font string renders WoW's values directly, including in combat.
            bar.amount:SetFormattedText("%d / %d", current, maximum)
        end
    end
end

function F.createIndicators(panel)
    panel.footer = CreateFrame("Frame", nil, panel)
    panel.abilities = CreateFrame("Frame", nil, panel.footer)
    panel.chips = {}
    panel.status = panel.footer:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    panel.status:SetJustifyH("LEFT")
    panel.status:SetJustifyV("MIDDLE")
    panel.status:SetFontHeight(13)
    panel.status:SetPoint("TOPLEFT", 0, 0)
    local icon = CreateFrame("Button", nil, panel)
    icon:RegisterForClicks("LeftButtonUp")
    local details = F.createPetCard()
    icon.details = details
    icon:SetScript("OnClick", function()
        details:Hide()
        F.openTrainingGuide()
    end)
    icon:SetMouseMotionEnabled(true)
    icon.portrait = icon:CreateTexture(nil, "ARTWORK")
    icon.portrait:SetPoint("LEFT")
    icon.book=icon:CreateTexture(nil,"OVERLAY",nil,2)
    icon.book:SetTexture("Interface\\Icons\\INV_Misc_Book_09")
    icon.book:SetSize(12,12)
    icon.book:SetPoint("TOPLEFT",icon.portrait,"TOPLEFT",-1,1)
    icon.book:Hide()
    icon.portrait:SetSize(metrics.moodSize, metrics.moodSize)
    icon.hover = icon:CreateTexture(nil, "HIGHLIGHT")
    icon.hover:SetAllPoints(icon.portrait)
    icon.hover:SetColorTexture(1, 0.91, 0.72, 0.14)
    local portraitRim = icon:CreateTexture(nil, "ARTWORK", nil, 1)
    portraitRim:SetAllPoints(icon.portrait)
    F.skinTexture(portraitRim, "Edge", 6, 4)
    icon.texture = icon:CreateTexture(nil, "OVERLAY")
    icon.info = icon:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    icon.info:SetPoint("CENTER", icon.texture, "CENTER")
    icon.info:SetText("i")
    icon.petName = badgeLabel(icon, 0, 13)
    icon.petName:SetTextColor(1, 0.96, 0.85)
    icon.petLevel = badgeLabel(icon, metrics.moodSize / 2, 12)
    icon.petLevel:SetTextColor(0.96, 0.79, 0.46)
    icon.health = CreateFrame("StatusBar", nil, icon)
    icon.health:SetPoint("LEFT", icon.petName, "RIGHT", metrics.gap, 0)
    styleMeter(icon.health, "HP", 0.50, 0.94, 0.21)
    icon.xp = CreateFrame("StatusBar", nil, icon)
    icon.xp:SetPoint("LEFT", icon.petLevel, "RIGHT", metrics.gap, 0)
    styleMeter(icon.xp, "XP", 0.71, 0.44, 0.94)
    icon.xp:Hide()
    icon:SetScript("OnEnter", function(self) F.showPetCard(self) end)
    local function hideTooltip()
        details:Hide()
    end
    icon:SetScript("OnLeave", hideTooltip)
    icon:SetScript("OnHide", hideTooltip)
    panel.moodIcon = icon
end

function F.paintVitals(icon, vitalsOnly)
    if not F.db.showHappiness then return end
    local exists = UnitExists("pet")
    local xp, needed
    if not issecretvalue(exists) and exists and GetPetExperience then xp, needed = GetPetExperience() end
    local hasXP = not issecretvalue(xp) and not issecretvalue(needed) and type(xp) == "number"
        and type(needed) == "number" and needed > 0
    icon.xp:SetShown(hasXP)
    if hasXP then
        icon.currentXP, icon.nextXP = xp, needed
        icon.xp:SetMinMaxValues(0, needed)
        icon.xp:SetValue(xp)
        paintNumbers(icon.xp, xp, needed)
    end
    if icon.health then
        icon.health:ClearAllPoints()
        if icon.packed then
            icon.health:SetPoint("TOPRIGHT", icon, "TOPRIGHT", 0, hasXP and -17 or -19)
        else
            icon.health:SetPoint("LEFT", icon.petName, "RIGHT", metrics.gap, hasXP and 0 or -math.floor(metrics.moodSize / 4))
            icon.health:SetHeight(F.db.showPetNumbers and 14 or 7)
        end
    end
    if issecretvalue(exists) or exists then
        icon.health:SetMinMaxValues(0, 1)
        icon.health:SetValue(UnitHealthPercent("pet", false))
        local current, maximum
        if F.db.showPetNumbers then current, maximum = UnitHealth("pet"), UnitHealthMax("pet") end
        paintNumbers(icon.health, current, maximum)
        icon.health:Show()
    else
        icon.health:Hide()
    end
    if icon.details:IsShown() then F.showPetCard(icon, vitalsOnly) end
end

function F.paintIndicators(panel, state, matches)
    panel.statusMatches = matches
    local icon = panel.moodIcon
    local mood = F.db.showHappiness and state.happiness or nil
    if mood and icon.mood ~= mood then icon.texture:SetAtlas(mood.atlas) end
    icon.mood = mood
    icon.state = state
    icon.book:SetShown(F.training.hasLesson == true and not InCombatLockdown() and not state.reason)
    if icon.hover then
        icon.hover:SetAlpha((select(2, UnitClass("player")) == "HUNTER" and not InCombatLockdown()) and 1 or 0)
    end
    icon.texture:SetShown(mood ~= nil)
    local showDetails = F.db.showHappiness
    icon:SetShown(showDetails)
    if not showDetails then icon.details:Hide() end
    if showDetails then
        local name, level = F.readPetIdentity()
        icon.petName:SetText(name or "")
        icon.petLevel:SetText(level and ((icon.packed and "" or "Lv. ") .. level) or "")
        -- WoW can render restricted health directly in a StatusBar.
        -- Only the tooltip needs readable numbers for formatting.
        local exists = UnitExists("pet")
        local hasPortrait = SetPortraitTexture ~= nil and not issecretvalue(exists) and exists == true
        if icon.hasPortrait ~= hasPortrait or icon.portraitDirty then
            if hasPortrait then SetPortraitTexture(icon.portrait, "pet") end
            icon.portrait:SetShown(hasPortrait)
            icon.texture:ClearAllPoints()
            local size = hasPortrait and 13 or metrics.moodSize
            icon.texture:SetSize(size, size)
            if hasPortrait then
                icon.texture:SetPoint("BOTTOMRIGHT", icon.portrait, "BOTTOMRIGHT", 1, -1)
            else
                icon.texture:SetPoint("CENTER", icon.portrait, "CENTER")
            end
            icon.hasPortrait, icon.portraitDirty = hasPortrait, false
        end
        icon.info:SetShown(not hasPortrait and mood == nil)
    end
    F.paintVitals(icon)
    F.layoutStatus(panel, state, matches)
end

function F.layoutStatus(panel, state, matches)
    panel.moodIcon.state, panel.statusMatches = state, matches
    local rows = state.reason and {} or F.indicatorRows(state)
    local hasStance = not state.reason and state.stance ~= nil
    if panel.compact and not InCombatLockdown() and (math.min(2, #rows) ~= panel.compactSkillBucket or hasStance ~= panel.compactHasStance) then
        F.layout(true)
        local _,level = F.readPetIdentity()
        local icon = panel.moodIcon
        icon.petLevel:SetText(level and ((icon.packed and "" or "Lv. ") .. level) or "")
        F.paintVitals(icon)
        return
    end
    local abilityHeight = layoutSkills(panel, rows, matches)
    if panel.compact then
        -- Keep readable status current even while the click layout is locked.
        local badge = panel.compactStance
        local stance = hasStance and state.stance or nil
        if badge.stance ~= stance or badge.iconKey == nil then
            badge.stance = stance
            badge.iconKey = stance and (_G["PET_" .. stance:upper() .. "_TEXTURE"] or 132110) or 134400
            badge.icon:SetTexture(badge.iconKey)
            badge.icon:SetDesaturated(not hasStance)
            if GameTooltip:IsOwned(badge) then badge:GetScript("OnEnter")(badge) end
        end
        panel.abilities:SetSize(panel.compactSkillsWidth, math.max(1, abilityHeight))
        local rowH = math.max(panel.compactRowHeight, abilityHeight)
        local inset = math.max(0, math.floor((rowH - abilityHeight) / 2))
        panel.abilities:SetPoint("TOPLEFT", panel.footer, "TOPLEFT", 0, -inset)
        local height = rowH + metrics.padding * 2
        panel.footer:SetHeight(rowH)
        if not InCombatLockdown() then
            panel.dragStrip:SetHeight(height)
            local diameter = math.min(panel.leftGutter - 2, height)
            panel.crest:SetSize(diameter, diameter)
            F.readiness.layout(panel, diameter)
            if F.recenterCompactProfiles then F.recenterCompactProfiles(rowH) end
            panel.viewToggle:ClearAllPoints()
            panel.viewToggle:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -metrics.padding, -(metrics.padding + math.floor((rowH - 26) / 2)))
            if panel.compactBadgeX then
                panel.moodIcon:ClearAllPoints()
                panel.moodIcon:SetPoint("TOPLEFT", panel.compactBadgeX, -(metrics.padding + math.floor((rowH - metrics.moodSize) / 2)))
            end
            local ruleH = math.max(16, rowH - 8)
            local ruleTop = -(metrics.padding + math.floor((rowH - ruleH) / 2))
            panel.compactRule1:SetShown(panel.compactRule1X ~= nil and (F.db.showHappiness or hasStance or #rows > 0))
            if panel.compactRule1:IsShown() then
                panel.compactRule1:ClearAllPoints()
                panel.compactRule1:SetHeight(ruleH)
                panel.compactRule1:SetPoint("TOPLEFT", panel.compactRule1X, ruleTop)
            end
            panel.compactRule2:SetShown(panel.compactRule2X ~= nil)
            if panel.compactRule2:IsShown() then
                panel.compactRule2:ClearAllPoints()
                panel.compactRule2:SetHeight(ruleH)
                panel.compactRule2:SetPoint("TOPLEFT", panel.compactRule2X, ruleTop)
            end
            if panel.compactStance then
                panel.compactStance:SetShown(hasStance)
                if hasStance then
                    panel.compactStance:ClearAllPoints()
                    panel.compactStance:SetPoint("TOPLEFT", panel.compactStanceX, -(metrics.padding + math.floor((rowH - 24) / 2)))
                end
            end
            if panel.measuredHeight ~= height then
                panel:SetHeight(height)
                panel.measuredHeight = height
            end
        end
        return
    end
    panel.status:SetWidth(panel.contentWidth - 18)
    local stance = state.stance or "Unknown"
    local art = _G["PET_" .. stance:upper() .. "_TEXTURE"]
    local prefix = art and ("|T" .. art .. ":15:15:0:0|t  ") or ""
    panel.status:SetText(state.reason or (prefix .. "|cffc6bcaaStance:|r |cffffefd4" .. stance .. "|r"))
    local canChoose = not state.reason and state.slots and next(state.slots) ~= nil
    panel.stanceControl:SetShown(canChoose)
    panel.stanceBezel:SetShown(canChoose)
    if panel.stanceBg then panel.stanceBg:SetShown(canChoose) end
    local textHeight = math.ceil(panel.status:GetStringHeight())
    local contentHeight = textHeight + (abilityHeight > 0 and metrics.gap + abilityHeight or 0)
    local height = math.max(contentHeight, panel.petColumnBottom - panel.buttonHeight,
        F.db.minPanelHeight - panel.buttonHeight - metrics.gripSize)
    -- Spend spare height on the two gaps before adding space below the last line.
    local inset = math.min(metrics.padding, math.floor((height - contentHeight) / 2))
    if panel.statusInset ~= inset then
        panel.status:ClearAllPoints()
        panel.status:SetPoint("TOPLEFT", 4, -inset)
        panel.abilities:ClearAllPoints()
        panel.abilities:SetPoint("TOPLEFT", panel.status, "BOTTOMLEFT", -4, -(metrics.gap + inset))
        panel.statusInset = inset
    end
    panel.abilities:SetSize(panel.contentWidth, math.max(1, abilityHeight))
    panel.stanceControl:SetSize(panel.contentWidth, textHeight + 4)
    panel.footer:SetHeight(height)
    local totalHeight = panel.buttonHeight + height + metrics.gripSize
    F.layoutMantle(panel, totalHeight, height - contentHeight - 2 * inset)
    if not InCombatLockdown() and panel.measuredHeight ~= height then
        panel:SetHeight(totalHeight)
        panel.measuredHeight = height
    end
end
