local _, F = ...
local WIDTH, PAD, GAP = 248, 13, 6
local HEADER_Y, PORTRAIT = 30, 46
local INNER = WIDTH - 2 * PAD
local gold, ivory, muted = {0.97,0.79,0.46}, {0.97,0.94,0.85}, {0.77,0.74,0.66}
local mint, amber, lavender = {0.61,0.90,0.65}, {1,0.75,0.43}, {0.83,0.71,1}

local function place(region, x, y, width, height)
    region:ClearAllPoints()
    region:SetPoint("TOPLEFT", x, -y)
    region:SetSize(width, height)
end

local function field(parent, r, g, b, a)
    local t = parent:CreateTexture(nil, "BACKGROUND", nil, 2)
    t:SetColorTexture(r, g, b, a)
    return t
end

local function label(parent, size, color, align)
    local text = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    text:SetFontHeight(size)
    text:SetTextColor(unpack(color))
    text:SetJustifyH(align or "LEFT")
    text:SetJustifyV("MIDDLE")
    text:SetShadowColor(0, 0, 0, 0.9)
    text:SetShadowOffset(1, -1)
    text:SetWordWrap(true)
    text:SetNonSpaceWrap(true)
    return text
end

-- Leave the height unconstrained so WoW measures the actual localized font.
local function block(text, value, x, y, width, minimum)
    text:SetShown(value ~= nil and value ~= "")
    if not text:IsShown() then return 0 end
    text:ClearAllPoints()
    text:SetPoint("TOPLEFT", x, -y)
    text:SetWidth(width)
    text:SetText(value)
    return math.max(minimum, math.ceil(text:GetStringHeight()) + 1)
end

local function section(card, title)
    local heading = CreateFrame("Frame", nil, card)
    heading.name = label(heading, 11, gold)
    heading.name:SetPoint("LEFT")
    heading.name:SetText(title)
    local rule = field(heading, 0.68, 0.51, 0.23, 0.48)
    rule:SetPoint("LEFT", heading.name, "RIGHT", 8, 0)
    rule:SetPoint("RIGHT")
    rule:SetHeight(1)
    return heading
end

local function meter(card, color, r, g, b)
    local row = CreateFrame("Frame", nil, card)
    row.name = label(row, 11, muted)
    row.amount = label(row, 11, color, "RIGHT")
    row.amount:SetPoint("TOPRIGHT")
    row.amount:SetWordWrap(false)
    local track = field(row, 0.17,0.16,0.14,1)
    row.bar = CreateFrame("StatusBar", nil, row)
    row.bar:EnableMouse(false)
    row.bar:SetStatusBarTexture("Interface\\AddOns\\ForeverPetModes\\Media\\Face")
    row.bar:SetStatusBarColor(r, g, b)
    row.bar:SetPoint("BOTTOMLEFT")
    row.bar:SetPoint("BOTTOMRIGHT")
    row.bar:SetHeight(4)
    track:SetAllPoints(row.bar)
    return row
end

local function paintMeter(row, y, name, current, maximum, nativeHealth)
    if nativeHealth then
        -- Same display-only path as the HUD. Never measure or compare protected text.
        row.amount:SetFormattedText("%d / %d", UnitHealth("pet"), UnitHealthMax("pet"))
        row.bar:SetMinMaxValues(0, 1)
        row.bar:SetValue(UnitHealthPercent("pet", false))
    elseif name and current and maximum and maximum > 0 then
        local formatNumber = BreakUpLargeNumbers or tostring
        row.amount:SetText(formatNumber(current) .. " / " .. formatNumber(maximum))
        row.bar:SetMinMaxValues(0, maximum)
        row.bar:SetValue(current)
    else
        row:Hide()
        return y
    end
    local width = nativeHealth and 70 or math.max(40, INNER - row.amount:GetUnboundedStringWidth() - GAP)
    local height = block(row.name, name, 0, 0, width, 13) + 6
    place(row, PAD, y, INNER, height)
    row:Show()
    return y + height + 4
end

local function vitals(card, icon, pet)
    local top = card.meterTop
    local y = paintMeter(card.health, top, "Health", pet.health, pet.maxHealth, pet.nativeHealth)
    y = paintMeter(card.power, y, pet.resource, pet.power, pet.maxPower)
    y = paintMeter(card.xp, y, "Experience", icon.xp:IsShown() and icon.currentXP, icon.nextXP)
    return y == top and top or y + 3
end

local function disposition(card, y, mood, loyalty)
    local band = card.bond
    band:SetShown(mood ~= nil or loyalty ~= nil)
    if not band:IsShown() then return y end
    local both = mood and loyalty
    local width = (both and INNER / 2 or INNER) - 12
    local icon = mood and ("|A:" .. mood.atlas .. ":14:14|a ") or ""
    local moodText = mood and (icon .. mood.label)
    local side = both and "RIGHT" or "CENTER"
    band.moodLabel:SetJustifyH(both and "LEFT" or "CENTER")
    band.mood:SetJustifyH(both and "LEFT" or "CENTER")
    band.loyaltyLabel:SetJustifyH(side)
    band.loyalty:SetJustifyH(side)
    block(band.moodLabel, mood and "Happiness", 6, 3, width, 12)
    block(band.loyaltyLabel, loyalty and "Loyalty", INNER-width-6, 3, width, 12)
    local a = block(band.mood, moodText, 6, 16, width, 15)
    local b = block(band.loyalty, loyalty, INNER-width-6, 16, width, 15)
    local height = 20 + math.max(a, b)
    place(band, PAD, y, INNER, height)
    band.divider:SetShown(not not both)
    return y + height + 8
end

local function makeAbility(card)
    local row = CreateFrame("Frame", nil, card)
    row.shade = field(row, 0,0,0,0)
    row.shade:SetAllPoints()
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetPoint("LEFT", 2, 0)
    row.icon:SetSize(17, 17)
    row.icon:SetTexCoord(0.08,0.92,0.08,0.92)
    row.name = label(row, 11, ivory)
    row.value = label(row, 10, ivory, "RIGHT")
    row.value:SetPoint("RIGHT", -5, 0)
    return row
end

local function autocasts(card, y, state)
    local rows = not state.reason and F.abilityRows(state, F.db.profiles, F.db.pinnedAbilities) or {}
    card.autocast:SetShown(#rows > 0)
    for i = #rows + 1, #card.abilities do card.abilities[i]:Hide() end
    if #rows == 0 then return y end
    place(card.autocast, PAD, y, INNER, 14)
    y = y + 18
    local half = (INNER - GAP) / 2
    for i, ability in ipairs(rows) do
        local row = card.abilities[i] or makeAbility(card)
        card.abilities[i] = row
        local spell = ability.spell
        local status = not spell and "Unavailable" or spell.on and "ON" or "OFF"
        row.icon:SetTexture(spell and spell.icon or C_Spell.GetSpellTexture(ability.id) or 134400)
        row.icon:SetDesaturated(status ~= "ON")
        row.value:SetText(status)
        row.value:SetTextColor(unpack(not spell and muted or spell.on and mint or amber))
        if not spell then row.shade:SetColorTexture(0.4,0.4,0.4,0.14)
        elseif spell.on then row.shade:SetColorTexture(0.20,0.46,0.25,0.22)
        else row.shade:SetColorTexture(0.52,0.30,0.10,0.20) end
        row.name:SetText(ability.name)
        row.reserved = 33 + math.ceil(row.value:GetUnboundedStringWidth())
        row.fitsHalf = row.reserved + row.name:GetUnboundedStringWidth() <= half
    end
    -- Pair only adjacent names that fit, and let an unpaired skill fill its line.
    local i = 1
    while i <= #rows do
        local first, second = card.abilities[i], card.abilities[i+1]
        local pair = i < #rows and first.fitsHalf and second.fitsHalf
        local width = pair and half or INNER
        local height = block(first.name, rows[i].name, 23, 4, width - first.reserved, 13) + 8
        if pair then
            height = math.max(height, block(second.name, rows[i+1].name, 23, 4, width - second.reserved, 13) + 8)
            place(second, PAD + half + GAP, y, width, height)
            second:Show()
        end
        place(first, PAD, y, width, height)
        first:Show()
        y = y + height + 3
        i = i + (pair and 2 or 1)
    end
    return y + 5
end

local function footer(card, y)
    local hunter = select(2, UnitClass("player")) == "HUNTER"
    card.footer:SetShown(hunter)
    if not hunter then return y end
    local combat = InCombatLockdown()
    local lesson = not combat and F.training.lessonText or nil
    local height = block(card.lesson, lesson, 22, 7, INNER - 22, 14)
    local hint = combat and "Training available after combat" or "Click portrait for training"
    height = height + block(card.hint, hint, 22, 7 + height, INNER - 22, 14)
    card.book:SetDesaturated(combat)
    place(card.footer, PAD, y, INNER, height + 8)
    return y + height + 10
end

-- Account for the user's panel scale without making the text on the card tiny.
local function anchor(card, panel, height, nearPaw)
    local screenW, screenH = UIParent:GetWidth(), UIParent:GetHeight()
    local ratio = panel:GetEffectiveScale() / UIParent:GetEffectiveScale()
    local scale = math.min(1, (screenW-12)/WIDTH, (screenH-12)/height)
    local left = (panel:GetLeft() or 0) * ratio
    local right = screenW - (panel:GetRight() or 0) * ratio
    local above = screenH - (panel:GetTop() or screenH) * ratio
    local below = (panel:GetBottom() or 0) * ratio
    local horizontal = (math.max(left, right) - GAP) / WIDTH
    local vertical = (math.max(above, below) - GAP) / height
    -- Prefer keeping the card clear of the panel. On tiny screens let the
    -- screen clamp take over instead of scaling the text into illegibility.
    scale = math.min(scale, math.max(0.8, horizontal, vertical))
    card:SetSize(WIDTH, height)
    card:SetScale(scale)
    -- Keep the usual portrait and paw alignments when there is room.
    -- On crowded screens also check the actual click target before clamping.
    local tracker = panel.hawkTracker and panel.hawkTracker.badge
    if (horizontal < scale and vertical < scale)
        or (panel.foodPicker and panel.foodPicker:IsVisible())
        or (panel.stanceMenu and panel.stanceMenu:IsVisible())
        or (tracker and tracker.anchor ~= UIParent and tracker:IsVisible()) then
        local owner = nearPaw and panel.readiness or panel.moodIcon
        local placed = F.positionTooltip(card, owner, panel, WIDTH, height)
        if placed ~= nil then return placed end
    end
    card:ClearAllPoints()
    if nearPaw and above >= height * scale + GAP then
        card:SetPoint("BOTTOMLEFT", panel, "TOPLEFT", 0, GAP)
    elseif nearPaw and below >= height * scale + GAP then
        card:SetPoint("TOPLEFT", panel, "BOTTOMLEFT", 0, -GAP)
    elseif horizontal >= scale or horizontal >= vertical then
        if left > right then card:SetPoint("TOPRIGHT", panel, "TOPLEFT", -GAP, 0)
        else card:SetPoint("TOPLEFT", panel, "TOPRIGHT", GAP, 0) end
    elseif above >= height * scale + GAP or above >= below then
        card:SetPoint("BOTTOM", panel, "TOP", 0, GAP)
    else
        card:SetPoint("TOP", panel, "BOTTOM", 0, -GAP)
    end
    return true
end

function F.showPetCard(icon, vitalsOnly)
    local card, state = icon.details, icon.state
    if not state or not F.db.showHappiness then card:Hide() return end
    if vitalsOnly and card.meterTop and card:IsShown() then
        local bottom = vitals(card, icon, F.readPetVitals())
        if bottom == card.meterBottom then return end
    end
    local pet = F.readPetDetails()
    local exists = UnitExists("pet")
    if not issecretvalue(exists) and exists and SetPortraitTexture then
        SetPortraitTexture(card.portrait, "pet")
        card.portrait:SetTexCoord(0, 1, 0, 1)
    else
        F.skinSymbol(card.portrait, "follow")
    end
    local identity = {}
    if pet.level then identity[#identity+1] = "Level " .. pet.level end
    if pet.family and pet.family ~= pet.name then identity[#identity+1] = pet.family end
    local inset = PORTRAIT + 9
    local x, width = PAD + inset, INNER - inset
    local y = HEADER_Y + block(card.title, pet.name or "Pet details", x, HEADER_Y, width, 19)
    y = y + block(card.identity, table.concat(identity, "  ·  "), x, y, width, 14)
    card.summary:SetTextColor(unpack(state.reason and amber or ivory))
    y = y + block(card.summary, state.reason or F.profileSummary(state), x, y, width, 14)
    card.meterTop = math.max(y, HEADER_Y + PORTRAIT) + 7
    card.meterBottom = vitals(card, icon, pet)
    y = disposition(card, card.meterBottom, state.happiness, pet.loyalty)
    y = autocasts(card, y, state)
    card.dietHeading:SetShown(pet.diet ~= nil)
    if pet.diet then
        place(card.dietHeading, PAD, y, INNER, 14)
        y = y + 17
    end
    y = y + block(card.diet, pet.diet, PAD, y, INNER, 14) + (pet.diet and 8 or 0)
    card:SetShown(anchor(card, icon:GetParent(), footer(card, y) + 9))
end

local function makeCard(name)
    local card = CreateFrame("Frame", name, UIParent)
    card:Hide()
    card:SetFrameStrata("TOOLTIP")
    card:SetClampedToScreen(true)
    card:EnableMouse(false)
    card:EnableMouseWheel(false)
    return card
end

function F.createReadinessCard()
    local card = makeCard("ForeverPetModesReadinessTooltip")
    local background = card:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints()
    F.skinTexture(background, "Panel", 20, 13)
    card.title = label(card, 14, gold)
    card.title:SetText("Pet Readiness")
    card.title:SetPoint("TOPLEFT", PAD, -PAD)
    card.context = label(card, 11, muted, "RIGHT")
    card.context:SetPoint("TOPRIGHT", -PAD, -PAD - 2)
    card.rule = field(card, 0.68, 0.51, 0.23, 0.55)
    place(card.rule, PAD, 35, INNER, 1)
    card.changes = {}
    card.action = label(card, 12, gold)
    card.dismiss = label(card, 10, muted)
    return card
end

function F.showReadinessCard(card, panel, notice)
    card.context:SetText(notice.context)
    local y = 43
    for i, change in ipairs(notice.changes) do
        local row = card.changes[i]
        if not row then
            row = { name=label(card, 11, ivory), value=label(card, 11, mint, "RIGHT") }
            card.changes[i] = row
        end
        local value = "|cffffc477" .. change.current .. "|r  |cffb0a38d›|r  " .. change.target
        row.value:SetText(value)
        local width = math.min(INNER - 60, math.ceil(row.value:GetUnboundedStringWidth()) + 3)
        local left = block(row.name, change.name, PAD, y, INNER - width - GAP, 15)
        local right = block(row.value, value, WIDTH - PAD - width, y, width, 15)
        y = y + math.max(left, right) + 3
    end
    for i = #notice.changes + 1, #card.changes do
        card.changes[i].name:Hide()
        card.changes[i].value:Hide()
    end
    y = y + 6
    local name = notice.profile.label
    for _, other in ipairs(F.db.profiles) do
        if other ~= notice.profile and other.label == name then
            name = name .. " (button " .. notice.index .. ")"
            break
        end
    end
    y = y + block(card.action, "Click " .. name .. " to apply.", PAD, y, INNER, 15) + 3
    y = y + block(card.dismiss, "Right-click the paw to dismiss for this visit.", PAD, y, INNER, 13)
    card:SetShown(anchor(card, panel, y + PAD, true))
end

function F.createPetCard()
    local card = makeCard("ForeverPetModesPetTooltip")
    local panel = card:CreateTexture(nil, "BACKGROUND")
    F.skinTexture(panel, "Panel", 20, 13)
    panel:SetPoint("TOPLEFT", 0, -11)
    panel:SetPoint("BOTTOMRIGHT")
    -- Both stems end beneath the paw. Mirror the tips toward the corners.
    local function branch(right)
        local leaf = card:CreateTexture(nil, "BORDER")
        F.skinTexture(leaf, "Laurel")
        if right then leaf:SetTexCoord(1, 0, 0, 1) end
        place(leaf, right and WIDTH / 2 or 5, 5, WIDTH / 2 - 5, 14)
        return leaf
    end
    card.leftBranch, card.rightBranch = branch(false), branch(true)
    card.crest = card:CreateTexture(nil, "ARTWORK")
    -- Isolate the round paw from the full panel's cloth and wing tips.
    F.skinTexture(card.crest, "Mantle")
    card.crest:SetTexCoord(55 / 512, 190 / 512, 18 / 512, 178 / 512)
    local mask = card:CreateMaskTexture()
    mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask")
    mask:SetAllPoints(card.crest)
    card.crest:AddMaskTexture(mask)
    card.crest:SetSize(28, 28)
    card.crest:SetPoint("TOP")
    local base = field(card, 0.06,0.07,0.06,1)
    place(base, PAD, HEADER_Y, PORTRAIT, PORTRAIT)
    card.portrait = card:CreateTexture(nil, "ARTWORK")
    place(card.portrait, PAD+2, HEADER_Y+2, PORTRAIT-4, PORTRAIT-4)
    local rim = card:CreateTexture(nil, "OVERLAY")
    F.skinTexture(rim, "Edge", 6, 4)
    rim:SetAllPoints(base)
    card.title = label(card, 16, gold)
    card.identity = label(card, 11, muted)
    card.summary = label(card, 11, ivory)
    card.health = meter(card, mint, 0.49,0.91,0.30)
    card.power = meter(card, gold, 0.98,0.73,0.31)
    card.xp = meter(card, lavender, 0.72,0.48,0.97)

    local band = CreateFrame("Frame", nil, card)
    card.bond = band
    field(band, 0.75,0.61,0.36,0.09):SetAllPoints()
    band.divider = field(band, 0.68,0.51,0.23,0.42)
    band.divider:SetPoint("TOP", 0, -5)
    band.divider:SetPoint("BOTTOM", 0, 5)
    band.divider:SetWidth(1)
    band.moodLabel, band.loyaltyLabel = label(band, 10, muted), label(band, 10, muted)
    band.mood, band.loyalty = label(band, 11, ivory), label(band, 11, ivory)
    card.autocast, card.abilities = section(card, "Autocast"), {}
    card.dietHeading, card.diet = section(card, "Diet"), label(card, 11, ivory)

    card.footer = CreateFrame("Frame", nil, card)
    local rule = field(card.footer, 0.68,0.51,0.23,0.48)
    rule:SetPoint("TOPLEFT")
    rule:SetPoint("TOPRIGHT")
    rule:SetHeight(1)
    card.book = card.footer:CreateTexture(nil, "ARTWORK")
    card.book:SetTexture("Interface\\Icons\\INV_Misc_Book_09")
    card.book:SetSize(16,16)
    card.book:SetPoint("LEFT", 0, -3)
    card.lesson, card.hint = label(card.footer, 11, mint), label(card.footer, 11, gold)
    return card
end
