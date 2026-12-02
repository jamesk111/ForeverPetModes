local _, F = ...
local summon = 1293241
local ranks = { [summon]=true, [1293525]=true, [1293526]=true, [1293527]=true }
local lifetime, capacity = 18, 2
local birds = {}
local recentSlots = {}
local tracker, lastCast, hawkIcon, hawkName
local placing = false

local function readable(value)
    return not issecretvalue(value) and value
end

local badgeHeight, badgeGap, laneWidth = 28, 3, 30

local function finishMove(badge)
    if not badge.dragging then return end
    badge:StopMovingOrSizing()
    badge.dragging = false
    badge:SetUserPlaced(false)
    badge.anchor = nil
    local x, y = badge:GetCenter()
    if x and y then
        local scale = badge:GetEffectiveScale() / UIParent:GetEffectiveScale()
        F.saveHawkPosition({
            x = (x * scale - UIParent:GetLeft()) / UIParent:GetWidth(),
            y = (y * scale - UIParent:GetBottom()) / UIParent:GetHeight(),
        })
    end
    placing = false
end

local function canMove()
    return not InCombatLockdown() and (placing or not F.db.locked)
end

local function makeBadge()
    local badge = CreateFrame("Button", nil, UIParent, "BackdropTemplate")
    badge:SetSize(126, badgeHeight)
    badge:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8", edgeFile="Interface\\Buttons\\WHITE8X8", edgeSize=1})
    badge:SetBackdropColor(0.075, 0.08, 0.07, 0.96)
    badge:SetBackdropBorderColor(0.36, 0.33, 0.26)
    badge:SetMovable(true)
    badge:SetClampedToScreen(true)
    badge:RegisterForDrag("LeftButton")
    badge:RegisterForClicks("RightButtonUp")
    badge:SetScript("OnDragStart", function(self)
        if not canMove() then return end
        GameTooltip:Hide()
        self.dragging = true
        self:StartMoving()
    end)
    badge:SetScript("OnDragStop", finishMove)
    badge:SetScript("OnHide", finishMove)
    badge:SetScript("OnClick", function(self, button)
        if button ~= "RightButton" or not canMove() then return end
        F.saveHawkPosition({})
        placing = false
        GameTooltip:Hide()
    end)
    badge:SetScript("OnEnter", function(self)
        if not canMove() then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText("Summoned hawks")
        GameTooltip:AddLine("Drag to move. Right-click to reattach.", 1, 1, 1)
        GameTooltip:Show()
    end)
    badge:SetScript("OnLeave", function(self)
        if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    local icon = badge:CreateTexture(nil, "ARTWORK")
    icon:SetSize(18, 18)
    icon:SetPoint("LEFT", 5, 0)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    badge.icon = icon
    badge.count = badge:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    badge.count:SetPoint("LEFT", icon, "RIGHT", 4, 0)
    badge.count:SetTextColor(0.94, 0.88, 0.72)
    badge.doubleCount = badge:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    badge.doubleCount:SetPoint("LEFT", badge.count, "LEFT")
    badge.doubleCount:SetTextColor(0.94, 0.88, 0.72)
    badge.doubleCount:SetText("2/2")
    badge.zeroCount = badge:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    badge.zeroCount:SetPoint("LEFT", badge.count, "LEFT")
    badge.zeroCount:SetTextColor(0.94, 0.88, 0.72)
    badge.zeroCount:SetText("0/2")
    local divider = badge:CreateTexture(nil, "ARTWORK")
    divider:SetSize(1, 16)
    divider:SetPoint("LEFT", 51, 0)
    divider:SetColorTexture(0.36, 0.33, 0.26, 0.8)
    badge.lanes = {}
    for i = 1, capacity do
        local x = 56 + (i - 1) * (laneWidth + 5)
        local label = badge:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        label:SetPoint("TOPLEFT", x, -4)
        label:SetWidth(laneWidth)
        label:SetWordWrap(false)
        local track = badge:CreateTexture(nil, "ARTWORK")
        track:SetSize(laneWidth, 2)
        track:SetPoint("BOTTOMLEFT", x, 5)
        track:SetColorTexture(0.24, 0.24, 0.20)
        local fill = badge:CreateTexture(nil, "OVERLAY")
        fill:SetHeight(2)
        fill:SetPoint("LEFT", track, "LEFT")
        badge.lanes[i] = {label=label, fill=fill}
    end
    badge:Hide()
    return badge
end

local function dock(badge)
    if badge.dragging then return end
    local pos = F.db.hawkPosition
    if pos.x then
        local scale = UIParent:GetEffectiveScale() / badge:GetEffectiveScale()
        local x, y = pos.x * UIParent:GetWidth() * scale, pos.y * UIParent:GetHeight() * scale
        if badge.anchor ~= UIParent or x ~= badge.savedX or y ~= badge.savedY then
            badge:ClearAllPoints()
            badge:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x, y)
            badge.anchor, badge.savedX, badge.savedY = UIParent, x, y
        end
        return
    end
    local parent = F.panel
    if not parent:IsVisible() and parent.callCard:IsVisible() then parent = parent.callCard end
    local anchor = parent.bg or parent
    if parent.foodPicker and parent.foodPicker:IsVisible() then anchor = parent.foodPicker end
    local bottom = anchor:GetBottom()
    local above = bottom and bottom < badgeHeight + badgeGap
    if above then anchor = parent end
    if badge.anchor == anchor and badge.above == above then return end
    badge:ClearAllPoints()
    if above then badge:SetPoint("BOTTOMLEFT", anchor, "TOPLEFT", 0, badgeGap)
    else badge:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -badgeGap) end
    badge.anchor, badge.above = anchor, above
end

local function paintLane(lane, bird, now)
    local remaining = bird and bird.ends - now or 0
    local seconds = math.ceil(remaining)
    local text = bird and ((bird.estimated and "~" or "") .. seconds .. "s") or "—"
    if text ~= lane.text then
        lane.text = text
        lane.label:SetText(text)
        if not bird then lane.label:SetTextColor(0.50, 0.50, 0.45)
        elseif seconds <= 3 then lane.label:SetTextColor(1, 0.77, 0.42)
        else lane.label:SetTextColor(0.94, 0.91, 0.83) end
        if seconds <= 3 then lane.fill:SetColorTexture(0.93, 0.60, 0.24)
        else lane.fill:SetColorTexture(0.47, 0.66, 0.52) end
        lane.fill:SetShown(bird ~= nil)
    end
    if bird then
        local fraction = math.min(1, remaining / math.max(1, bird.ends - bird.start))
        lane.fill:SetWidth(math.max(1, math.floor(laneWidth * fraction + 0.5)))
        lane.label:SetAlphaFromBoolean(bird.empty, 0, 1)
        lane.fill:SetAlphaFromBoolean(bird.empty, 0, 1)
    else
        lane.label:SetAlpha(1)
    end
end

-- A restricted duration may still drive Blizzard's drawing APIs. Keep the
-- timer, count and badge consistent without reading back widget state.
local function paintPresence(badge, first, second)
    local empty1, empty2 = not first, not second
    if first then empty1 = first.empty end
    if second then empty2 = second.empty end
    if issecretvalue(empty1) or issecretvalue(empty2) then
        local alpha = C_CurveUtil.EvaluateColorValueFromBoolean
        local secondGone, secondAlive = alpha(empty2, 1, 0), alpha(empty2, 0, 1)
        badge.count:SetText("1/2")
        badge.count:SetAlphaFromBoolean(empty1, secondAlive, secondGone)
        badge.doubleCount:SetAlphaFromBoolean(empty1, 0, secondAlive)
        badge.zeroCount:SetAlphaFromBoolean(empty1, secondGone, 0)
        if F.db.showIdleHawks or placing then badge:SetAlpha(1)
        else badge:SetAlphaFromBoolean(empty1, secondAlive, 1) end
    else
        badge.count:SetText(math.min(#birds, capacity) .. "/" .. capacity)
        badge.count:SetAlpha(1)
        badge.doubleCount:SetAlpha(0)
        badge.zeroCount:SetAlpha(0)
        badge:SetAlpha(1)
    end
end

local function earliest(a, b)
    return a.ends < b.ends
end

local function render(now)
    for i = #birds, 1, -1 do
        if birds[i].ends <= now then table.remove(birds, i) end
    end
    table.sort(birds, earliest)
    -- At capacity the next cast can reuse either slot. Keep both bound
    -- records until the arrival identifies which hawk it replaces.
    while #birds > capacity do
        if birds[1].slot and birds[2].slot and not birds[3].slot and now - birds[3].start <= 4 then break end
        table.remove(birds, 1)
    end
    local badge = tracker.badge
    local enabled = tracker.enabled and F.db.showHawks
    if badge.dragging and (not canMove() or not enabled) then finishMove(badge) end
    local visible = enabled and (#birds > 0 or placing or F.db.showIdleHawks or badge.dragging) or false
    if visible then
        dock(badge)
        badge:EnableMouse(canMove())
        for i, lane in ipairs(badge.lanes) do paintLane(lane, birds[i], now) end
        paintPresence(badge, birds[1], birds[2])
    end
    badge:SetShown(visible)
    tracker:SetShown(visible)
end

function F.refreshHawkVisibility()
    if not F.db.showHawks then placing = false end
    render(GetTime())
end

function F.toggleHawkPlacement(forceOpen)
    if InCombatLockdown() then return end
    if not tracker or not tracker.enabled or not F.db.showHawks then
        F.say("Enable Show hawk tracker in Hawk tracker settings on your Hunter.")
        return
    end
    placing = forceOpen or not placing
    render(GetTime())
end

-- A slot notification may precede or follow the matching cast. Match only
-- within the arrival window, shorter than the spell's six-second cooldown.
local function pendingCast(start)
    for i = #birds, 1, -1 do
        local bird = birds[i]
        if not bird.slot and math.abs(bird.start - start) <= 4 then return bird, i end
    end
end

local function syncSlot(slot, now, changed)
    local present, name, start, duration, icon, _, id = GetTotemInfo(slot)
    local bound, index
    for i, bird in ipairs(birds) do
        if bird.slot == slot then bound, index = bird, i break end
    end
    local hawk = ranks[readable(id)] or (hawkIcon and readable(icon) == hawkIcon)
        or (hawkName and readable(name) == hawkName)
    local unknown = issecretvalue(id) or issecretvalue(icon) or issecretvalue(name)
    if (not issecretvalue(present) and not present) or (not hawk and not unknown) then
        if index then table.remove(birds, index) end
        recentSlots[slot] = nil
        return
    end
    if hawk and type(readable(start)) == "number" and start > 0
        and type(readable(duration)) == "number" and duration > 0 then
        local left = readable(GetTotemTimeLeft(slot))
        local pending, pendingIndex = pendingCast(start)
        local bird = bound or pending or {}
        if bound and pending then table.remove(birds, pendingIndex) end
        if not bound and not pending then birds[#birds + 1] = bird end
        bird.start, bird.ends = start, type(left) == "number" and now + left or start + duration
        bird.slot, bird.estimated, bird.empty = slot, false, false
        recentSlots[slot] = nil
        return
    end

    local empty = GetTotemDuration(slot):IsZero()
    if not issecretvalue(empty) and empty then
        if index then table.remove(birds, index) end
        recentSlots[slot] = nil
        return
    end
    if changed then recentSlots[slot] = now end
    if (hawk and not bound) or (recentSlots[slot] and now - recentSlots[slot] <= 1) then
        local pending = pendingCast(now)
        if pending then
            if index then table.remove(birds, index) end
            bound = pending
            recentSlots[slot] = nil
        end
    end
    if bound then bound.slot, bound.estimated, bound.empty = slot, true, empty end
end

local function scanSlots(now, changedSlot)
    -- Give the notified slot first claim on a pending cast.
    local slots = GetNumTotemSlots()
    if type(changedSlot) == "number" and changedSlot >= 1 and changedSlot <= slots then
        syncSlot(changedSlot, now, true)
    end
    for slot = 1, slots do
        if slot ~= changedSlot then syncSlot(slot, now, false) end
    end
end

local function reset()
    birds = {}
    recentSlots = {}
    lastCast = nil
end

local function onEvent(self, event, unit, castGUID, spellID)
    if event == "PLAYER_REGEN_DISABLED" then
        placing = false
    elseif event == "PLAYER_DEAD" then
        reset()
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        if readable(unit) ~= "player" then return end
        if readable(spellID) == 2641 then -- A completed Dismiss Pet also dismisses hawks.
            reset()
            render(GetTime())
            return
        end
        if not ranks[readable(spellID)] then return end
        local now = GetTime()
        if lastCast and now - lastCast < 1 then return end
        lastCast = now
        birds[#birds + 1] = {start=now, ends=now + lifetime, estimated=true, empty=false}
        scanSlots(now)
    else
        if event == "PLAYER_ENTERING_WORLD" then reset() end
        scanSlots(GetTime(), event == "PLAYER_TOTEM_UPDATE" and readable(unit))
    end
    render(GetTime())
end

function F.configureHawks(panel, enabled)
    if not enabled and not tracker then return end
    if not tracker then
        tracker = CreateFrame("Frame")
        panel.hawkTracker = tracker
        tracker.badge = makeBadge()
        tracker:SetScript("OnEvent", onEvent)
        local elapsed = 0
        tracker:SetScript("OnUpdate", function(_, dt)
            elapsed = elapsed + dt
            if elapsed < 0.2 then return end
            elapsed = 0
            local now = GetTime()
            if #birds > 0 then scanSlots(now) end
            render(now)
        end)
    end
    if enabled ~= tracker.enabled then
        tracker.enabled = enabled
        reset()
        if enabled then
            hawkIcon = readable(C_Spell.GetSpellTexture(summon))
            hawkName = readable(C_Spell.GetSpellName(summon))
            tracker.badge.icon:SetTexture(hawkIcon)
            tracker:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
            for _, event in ipairs({"PLAYER_TOTEM_UPDATE", "PLAYER_DEAD", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED"}) do
                tracker:RegisterEvent(event)
            end
        else
            placing = false
            tracker:UnregisterAllEvents()
        end
    end
    if not F.db.showHawks then placing = false end
    tracker.badge:SetScale(F.db.scale)
    if enabled then scanSlots(GetTime()) end
    render(GetTime())
end
