local _, F = ...

local R = {}
F.readiness = R
local contexts = {solo = "Solo", dungeon = "Dungeon", raid = "Raid"}

-- The two built-in slots cannot be removed. Only opt in unchanged defaults
-- on upgrade. Never interpret a renamed or customized slot as a preference.
function R.configure(db)
    local available = {}
    for _, profile in ipairs(db.profiles) do available[profile.bindingID] = true end
    for context in pairs(contexts) do
        local id = db.readiness[context]
        if id == nil then
            local index = context == "solo" and 1 or 2
            local profile, original = db.profiles[index], F.defaults.profiles[index]
            if profile.label == original.label and profile.stance == original.stance
                and F.rulesText(profile.rules) == F.rulesText(original.rules) then
                id = profile.bindingID
            end
        end
        db.readiness[context] = available[id] and id or 0
    end
end

local function location()
    local inside, kind = IsInInstance()
    if issecretvalue(inside) or issecretvalue(kind) then return end
    if inside == true and (kind == "party" or kind == "raid") then
        local instance = select(8, GetInstanceInfo())
        if issecretvalue(instance) or type(instance) ~= "number" or instance <= 0 then return end
        return kind == "party" and "dungeon" or "raid", instance
    elseif inside == false and kind == "none" then
        local grouped = IsInGroup()
        if issecretvalue(grouped) then return end
        if grouped == false then return "solo" end
        if grouped == true then return "outsideGroup" end
    elseif inside == true and kind and kind ~= "none" then
        return "other"
    end
end

-- Only an explicit dismissal silences this pet, location and saved plan.
local visit
function R.petRemoved()
    visit = nil
end

local function currentVisit()
    local context, instance = location()
    if not context then return end
    local id = F.db.readiness[context]
    if not id or id == 0 then visit = nil return end
    local guid = UnitGUID("pet")
    if issecretvalue(guid) or type(guid) ~= "string" or guid == "" then return end
    for index, profile in ipairs(F.db.profiles) do
        if profile.bindingID == id then
            if not visit or visit.guid ~= guid or visit.context ~= context or visit.instance ~= instance
                or visit.id ~= id then
                visit = { guid=guid, context=context, instance=instance, id=id }
            end
            -- Settings are saved as a new draft, including appearance-only edits.
            if visit.profile ~= profile then
                local plan = profile.stance .. "/" .. F.rulesText(profile.rules)
                if visit.plan ~= plan then visit.dismissed = nil end
                visit.profile, visit.plan = profile, plan
            end
            return visit, profile, index
        end
    end
end

local function differences(profile, state)
    local changes, seen = {}, {}
    if state.stance ~= profile.stance then
        changes[1] = { name="Stance", current=state.stance, target=profile.stance }
    end
    for _, rule in ipairs(profile.rules) do
        local spell = F.resolve(state, rule.id)
        if spell and not seen[spell.id] then
            if not spell.autocastKnown then return end
            seen[spell.id] = true
            if spell.on ~= rule.on then
                changes[#changes + 1] = { name=spell.name, current=spell.on and "ON" or "OFF",
                    target=rule.on and "ON" or "OFF" }
            end
        end
    end
    return changes
end

local function check(state, buttons)
    if InCombatLockdown() or F.pending or state.reason or not state.stance then return end
    if select(2, UnitClass("player")) ~= "HUNTER" or not HasPetUI then return end
    local _, hunterPet = HasPetUI()
    if issecretvalue(hunterPet) or not hunterPet then return end
    local active, profile, index = currentVisit()
    if not active or active.dismissed then return end
    -- Use the actual prepared button. Missing required rules, conflicting
    -- ranks and unavailable native actions already block that click.
    local button = buttons[index]
    if button.problem or F.failedProfile == profile then return end
    local changes = differences(profile, state)
    if not changes then return end
    if #changes == 0 then return end
    if button.boundText and not IsModifierKeyDown() then
        return { visit=active, context=contexts[active.context], profile=profile, index=index, changes=changes }
    end
end

function R.paint(panel, state, buttons)
    local paw = panel.readiness
    paw.notice = check(state, buttons)
    paw.glow:SetShown(paw.notice ~= nil)
    if not paw.notice then
        paw.card:Hide()
        paw:Hide()
        return
    end
    paw:Show()
    if paw.card:IsShown() then F.showReadinessCard(paw.card, panel, paw.notice) end
end

function R.create(panel, startMoving, stopMoving)
    local paw = CreateFrame("Button", nil, panel)
    panel.readiness = paw
    paw:Hide()
    paw:SetFrameLevel(panel.dragStrip:GetFrameLevel() + 1)
    paw:RegisterForClicks("RightButtonUp")
    paw:RegisterForDrag("LeftButton")
    paw.card = F.createReadinessCard()
    -- The warm rim and the mark use normal alpha so they remain amber
    -- over bright gold, dark cloth and translucent panel backgrounds.
    -- Draw over the seal but beneath the adjacent profile buttons.
    paw.glow = panel:CreateTexture(nil, "OVERLAY")
    paw.glow:Hide()
    F.skinTexture(paw.glow, "Readiness")
    paw.glow:SetTexCoord(0, 0.5, 0, 1)
    paw.badge = paw:CreateTexture(nil, "OVERLAY")
    F.skinTexture(paw.badge, "Readiness")
    paw.badge:SetTexCoord(0.5, 1, 0, 1)
    paw:SetScript("OnEnter", function()
        if paw.notice and not InCombatLockdown() then F.showReadinessCard(paw.card, panel, paw.notice) end
    end)
    local function close() paw.card:Hide() end
    paw:SetScript("OnLeave", close)
    paw:SetScript("OnHide", close)
    paw:SetScript("OnDragStart", function() close() startMoving() end)
    paw:SetScript("OnDragStop", stopMoving)
    paw:SetScript("OnClick", function(_, mouse)
        if mouse ~= "RightButton" or InCombatLockdown() or not paw.notice then return end
        if currentVisit() == paw.notice.visit then paw.notice.visit.dismissed = true end
        F.refresh()
    end)
end

function R.layout(panel, diameter)
    local paw = panel.readiness
    paw:ClearAllPoints()
    local radius, centerX
    if panel.compact then
        paw:SetPoint("CENTER", panel.crest, "CENTER")
        -- Medallion's leaves put the circle four pixels right of center.
        radius, centerX = diameter * 56 / 128, diameter * 4 / 128
    else
        diameter, radius, centerX = 30, 15, 0
        paw:SetPoint("CENTER", panel.mantle.seal, "CENTER", -1, 0)
    end
    paw:SetSize(diameter, diameter)
    paw:SetHitRectInsets(0, panel.compact and -2 or -4, 0, -4)
    -- The hot line is at radius 40 in the 128px sprite.
    local size = radius * 128 / 40
    paw.glow:SetSize(size, size)
    paw.glow:SetPoint("CENTER", paw, "CENTER", centerX, 0)
    local badgeSize = math.max(14, math.floor(radius * 0.68 + 0.5))
    paw.badge:SetSize(badgeSize, badgeSize)
    paw.badge:SetPoint("CENTER", paw.glow, "CENTER", radius * 0.68, -radius * 0.76)
end
