local _, F = ...
local summon = 1293241
local ranks = { [summon]=true, [1293248]=true, [1293525]=true, [1293526]=true,
    [1293527]=true, [1312637]=true, [1312639]=true }
local lifetime, capacity = 18, 2
local arrivalWindow = 4
local rescanUntil = 0
local birds = {}
local recentSlots = {}
local nativeSlots = {}
local combatStarted = false
local trace
local tracker, lastCast, hawkIcon, hawkName
local placing = false

local function readable(value)
    return not issecretvalue(value) and value
end

-- Keep the two most recently identified distinct slots on this hunter.
local function learnSlot(slot)
    local known = ForeverPetModesHawkSlots
    if not known then
        known = {}
        ForeverPetModesHawkSlots = known
    end
    if known[1] == slot or known[2] == slot then return end
    known[2], known[1] = known[1], slot
end

local function watchedSlots()
    local known = ForeverPetModesHawkSlots or {}
    local first = known[1] or 2
    local second = known[2] or (first == 2 and 3 or 2)
    return math.min(first, second), math.max(first, second)
end

function F.recordHawkFight()
    if not tracker or not tracker.enabled or not F.db.showHawks then
        F.say("Enable the hawk tracker on your Hunter first.")
        return
    end
    trace = {events={}, started=GetTime()}
    ForeverPetModesHawkReport = trace
    F.say("Recording hawk tracker activity for one fight. After combat, /reload to save the report.")
end

local function traceValue(value)
    if issecretvalue(value) then return "restricted" end
    return tostring(value)
end

local function recordEvent(text)
    local events = trace.events
    if #events >= 64 then table.remove(events, 1) end
    events[#events + 1] = string.format("%.1f %s", GetTime() - trace.started, text)
end

local function laneSource(bird)
    if not bird then return "-" end
    if bird.duration then return "native:" .. bird.slot end
    if bird.slot then return "bound:" .. bird.slot end
    return "cast"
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
    badge:SetBackdropColor(0.060, 0.055, 0.045, 0.96)
    badge:SetBackdropBorderColor(0.24, 0.19, 0.11)
    local rim = badge:CreateTexture(nil, "BORDER", nil, 2)
    rim:SetAllPoints()
    F.skinTexture(rim, "Edge", 6, 4)
    rim:SetAlpha(0.78)
    local finish = badge:CreateTexture(nil, "BORDER", nil, 1)
    finish:SetPoint("TOPLEFT", 1, -1)
    finish:SetPoint("BOTTOMRIGHT", -1, 1)
    F.surfaceGradient(finish, 0.09)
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
        GameTooltip:SetOwner(self, "ANCHOR_NONE")
        GameTooltip:SetText("Summoned hawks")
        GameTooltip:AddLine("Readable timers show the earliest expiry first. Restricted timers use slot order.", 0.84, 0.82, 0.76, true)
        GameTooltip:AddLine("Drag to move. Right-click to reattach.", 1, 1, 1)
        F.showTooltip(self.anchor ~= UIParent and F.panel or nil)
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
        track:SetSize(laneWidth, 3)
        track:SetPoint("BOTTOMLEFT", x, 5)
        track:SetColorTexture(0.19, 0.24, 0.21)
        local fill = badge:CreateTexture(nil, "OVERLAY")
        fill:SetHeight(3)
        fill:SetPoint("LEFT", track, "LEFT")
        local nativeBar = CreateFrame("StatusBar", nil, badge)
        nativeBar:SetAllPoints(track)
        nativeBar:EnableMouse(false)
        nativeBar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
        nativeBar:SetStatusBarColor(0.48, 0.78, 0.61)
        nativeBar:Hide()
        badge.lanes[i] = {label=label, fill=fill, nativeBar=nativeBar}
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
    if not parent then
        -- On a combat reload the secure pet panel is created after combat.
        if badge.anchor ~= UIParent then
            badge:ClearAllPoints()
            badge:SetPoint("CENTER", UIParent, "CENTER", 0, -135)
            badge.anchor = UIParent
            badge.savedX, badge.savedY = nil, nil
        end
        return
    end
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
    if bird and bird.duration then
        local duration = bird.duration
        lane.text = nil
        lane.fill:Hide()
        lane.nativeBar:SetTimerDuration(duration, Enum.StatusBarInterpolation.Immediate, Enum.StatusBarTimerDirection.RemainingTime)
        lane.nativeBar:SetAlphaFromBoolean(bird.present, 1, 0)
        lane.nativeBar:Show()
        lane.label:SetFormattedText("%.0fs", duration:GetRemainingDuration())
        lane.label:SetTextColor(0.94, 0.91, 0.83)
        lane.label:SetAlphaFromBoolean(bird.present, 1, 0)
        return
    end
    lane.nativeBar:Hide()
    local remaining = bird and bird.ends - now or 0
    -- A native-only timer uses %.0f. Preserve its rounding policy for this
    -- summon after combat without reading back any restricted widget value.
    local seconds = bird and bird.nativeRounding and tonumber(string.format("%.0f",remaining))
        or math.ceil(remaining)
    if bird then
        -- Slot timing can arrive a tick later than the cast. Hold that tick
        -- until the authoritative clock catches up, without shortening its life.
        seconds = math.min(seconds, bird.shownSeconds or seconds)
        bird.shownSeconds = seconds
    end
    local countdown = seconds == 0 and "<1s" or seconds .. "s"
    local text = bird and ((bird.estimated and "~" or "") .. countdown) or "—"
    if text ~= lane.text then
        lane.text = text
        lane.label:SetText(text)
        if not bird then lane.label:SetTextColor(0.68, 0.66, 0.58)
        elseif seconds <= 3 then lane.label:SetTextColor(1, 0.77, 0.42)
        else lane.label:SetTextColor(0.94, 0.91, 0.83) end
        if seconds <= 3 then lane.fill:SetColorTexture(0.93, 0.60, 0.24)
        else lane.fill:SetColorTexture(0.48, 0.78, 0.61) end
        lane.fill:SetShown(bird ~= nil)
    end
    if bird then
        local fraction = math.min(bird.shownFraction or 1, remaining / math.max(1, bird.ends - bird.start))
        bird.shownFraction = fraction
        lane.fill:SetWidth(math.max(1, math.floor(laneWidth * fraction + 0.5)))
        lane.label:SetAlphaFromBoolean(bird.present, 1, 0)
        lane.fill:SetAlphaFromBoolean(bird.present, 1, 0)
    else
        lane.label:SetAlpha(1)
    end
end

-- A restricted duration may still drive Blizzard's drawing APIs. Keep the
-- timer, count and badge consistent without reading back widget state.
local function paintPresence(badge, first, second)
    local present1, present2 = false, false
    if first then present1 = first.present end
    if second then present2 = second.present end
    if issecretvalue(present1) or issecretvalue(present2) then
        local alpha = C_CurveUtil.EvaluateColorValueFromBoolean
        local secondGone, secondAlive = alpha(present2, 0, 1), alpha(present2, 1, 0)
        badge.count:SetText("1/2")
        badge.count:SetAlphaFromBoolean(present1, secondGone, secondAlive)
        badge.doubleCount:SetAlphaFromBoolean(present1, secondAlive, 0)
        badge.zeroCount:SetAlphaFromBoolean(present1, 0, secondGone)
        if F.db.showIdleHawks or placing then badge:SetAlpha(1)
        else badge:SetAlphaFromBoolean(present1, 1, secondAlive) end
    else
        local count = (present1 and 1 or 0) + (present2 and 1 or 0)
        badge.count:SetText(count .. "/" .. capacity)
        badge.count:SetAlpha(1)
        badge.doubleCount:SetAlpha(0)
        badge.zeroCount:SetAlpha(0)
        badge:SetAlpha(1)
    end
end

local function earliest(a, b)
    return a.ends < b.ends
end

local function displayBirds()
    local first, second = birds[1], birds[2]
    if second then return first, second end
    local a, b = watchedSlots()
    if nativeSlots[a] and nativeSlots[b] then return nativeSlots[a], nativeSlots[b] end
    local native = nativeSlots[a] or nativeSlots[b]
    if first and not first.slot then return first end
    if first then return first, native end
    return native
end

local function render(now)
    for i = #birds, 1, -1 do
        if birds[i].ends <= now then table.remove(birds, i) end
    end
    table.sort(birds, earliest)
    -- At capacity the next cast can reuse either slot. Keep both bound
    -- records until the arrival identifies which hawk it replaces.
    while #birds > capacity do
        if birds[1].slot and birds[2].slot and not birds[3].slot and now - birds[3].start <= arrivalWindow then break end
        table.remove(birds, 1)
    end
    local badge = tracker.badge
    local enabled = tracker.enabled and F.db.showHawks
    if badge.dragging and (not canMove() or not enabled) then finishMove(badge) end
    local first, second = displayBirds()
    local visible = enabled and (first ~= nil or placing or F.db.showIdleHawks or badge.dragging) or false
    if trace then
        local state = table.concat(trace.slots or {}, " ") .. " lanes " .. laneSource(first) .. "," .. laneSource(second)
        if trace.lastState ~= state then recordEvent(state); trace.lastState = state end
        trace.stage = "position"
    end
    if visible then
        dock(badge)
        badge:EnableMouse(canMove())
        if trace then trace.stage = "countdowns" end
        paintLane(badge.lanes[1], first, now)
        paintLane(badge.lanes[2], second, now)
        if trace then trace.stage = "count" end
        paintPresence(badge, first, second)
    end
    badge:SetShown(visible)
    tracker:SetShown(visible or (enabled and (combatStarted or InCombatLockdown() or now < rescanUntil)) or false)
    if trace then trace.stage = nil end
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
        if not bird.slot and math.abs(bird.start - start) <= arrivalWindow then return bird, i end
    end
end

local function syncSlot(slot, now, changed)
    local fromNative = nativeSlots[slot] ~= nil
    nativeSlots[slot] = nil
    if trace then trace.stage = "read slot " .. slot end
    local present, name, start, duration, icon, _, id = GetTotemInfo(slot)
    if trace then
        trace.slots[slot] = traceValue(present) .. "/" .. traceValue(id)
    end
    local bound, index
    for i, bird in ipairs(birds) do
        if bird.slot == slot then bound, index = bird, i break end
    end
    local hawk = ranks[readable(id)] or (hawkIcon and readable(icon) == hawkIcon)
        or (hawkName and readable(name) == hawkName)
    local unknown = issecretvalue(id) or issecretvalue(icon) or issecretvalue(name) or issecretvalue(present)
    local otherSpell = type(readable(id)) == "number" and id > 0 and not hawk
    if (not issecretvalue(present) and not present) or otherSpell or (not hawk and not unknown) then
        if index then table.remove(birds, index) end
        recentSlots[slot] = nil
        return
    end
    if hawk then learnSlot(slot) end
    if hawk and type(readable(start)) == "number" and start > 0
        and type(readable(duration)) == "number" and duration > 0 then
        local left = readable(GetTotemTimeLeft(slot))
        local pending, pendingIndex = pendingCast(start)
        -- A replacement in the same slot gets its own display history.
        if bound and ((bound.slotStart and bound.slotStart ~= start)
            or (not bound.slotStart and start > bound.start + arrivalWindow)) then
            table.remove(birds, index)
            bound = nil
        end
        local bird = bound or pending or {nativeRounding=fromNative}
        if bound and pending then table.remove(birds, pendingIndex) end
        if not bound and not pending then birds[#birds + 1] = bird end
        bird.start, bird.ends = start, type(left) == "number" and now + left or start + duration
        bird.slot, bird.slotStart, bird.estimated, bird.present = slot, start, false, present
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
        elseif hawk and not bound and (changed or now < rescanUntil) then
            -- The slot identifies the bird even if the cast or its times are restricted.
            bound = {start=now, ends=now + lifetime, discovered=now}
            birds[#birds + 1] = bound
            recentSlots[slot] = nil
        end
    end
    if bound then bound.slot, bound.estimated, bound.present = slot, true, present end
    local a, b = watchedSlots()
    if not bound and (combatStarted or InCombatLockdown()) and (slot == a or slot == b) and unknown then
        -- Keep protected timing in native display widgets. No cast identity is needed.
        local timer = GetTotemDuration(slot)
        -- Before WoW supplies a timer, keep displaying any successful cast.
        if timer then
            nativeSlots[slot] = {slot=slot, duration=timer, present=present}
        end
    end
end

local function scanSlots(now, changedSlot)
    -- Give the notified slot first claim on a pending cast.
    local slots = GetNumTotemSlots()
    if trace then
        if trace.stage and not trace.interrupted then trace.interrupted = trace.stage end
        trace.slots = {}
        trace.slotCount = slots
    end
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
    nativeSlots = {}
    lastCast = nil
    rescanUntil = 0
end

local function onEvent(self, event, unit, castGUID, spellID)
    if trace then
        local detail = ""
        if event == "PLAYER_TOTEM_UPDATE" then detail = " slot " .. traceValue(unit)
        elseif event == "UNIT_SPELLCAST_SUCCEEDED" then detail = " spell " .. traceValue(spellID) end
        recordEvent(event .. detail)
    end
    if event == "PLAYER_REGEN_DISABLED" then
        combatStarted = true
        placing = false
        scanSlots(GetTime())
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
        local discovered
        for _, bird in ipairs(birds) do
            if bird.discovered and now - bird.discovered <= 1 then discovered = bird break end
        end
        if discovered then discovered.discovered = nil
        else birds[#birds + 1] = {start=now, ends=now + lifetime, estimated=true, present=true} end
        scanSlots(now)
    else
        if event == "PLAYER_REGEN_ENABLED" then combatStarted = false end
        if event == "PLAYER_ENTERING_WORLD" then reset() end
        local now = GetTime()
        if event == "PLAYER_TOTEM_UPDATE" then rescanUntil = now + arrivalWindow end
        scanSlots(now, event == "PLAYER_TOTEM_UPDATE" and readable(unit))
    end
    render(GetTime())
    if trace and event == "PLAYER_REGEN_ENABLED" then trace.finished = true; trace = nil end
end

function F.configureHawks(panel, enabled)
    if not enabled and not tracker then return end
    if not tracker then
        tracker = CreateFrame("Frame")
        tracker.badge = makeBadge()
        tracker:SetScript("OnEvent", onEvent)
        local elapsed = 0
        tracker:SetScript("OnUpdate", function(_, dt)
            elapsed = elapsed + dt
            local now = GetTime()
            local active = #birds > 0 or now <= rescanUntil or combatStarted or InCombatLockdown()
            local idleScan = F.db.showIdleHawks and not active and not placing
            if elapsed < (idleScan and 1 or 0.2) then return end
            elapsed = 0
            if active or F.db.showIdleHawks then scanSlots(now) end
            render(now)
        end)
    end
    if panel then panel.hawkTracker = tracker end
    if enabled ~= tracker.enabled then
        tracker.enabled = enabled
        reset()
        if enabled then
            combatStarted = InCombatLockdown() and true or false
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
