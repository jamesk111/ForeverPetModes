local addon, F = ...
local events = CreateFrame("Frame")
local queued, needsFull = false, false

function F.say(text)
    DEFAULT_CHAT_FRAME:AddMessage("|cffffd277Forever Pet Modes|r  " .. text)
end

function F.refresh()
    local state = F.readPet()
    if F.panel and F.classVisible then F.paint(state) end
    F.refreshPicker(state)
    return state
end

local function updateDisplay()
    local _, class = UnitClass("player")
    if InCombatLockdown() then
        if not F.panel and class == "HUNTER" then F.configureHawks(nil, true) end
        return
    end
    F.classVisible = not F.db.huntersOnly or class == "HUNTER"
    F.updateMinimap()
    if not F.classVisible then
        if F.panel then
            F.configureHawks(F.panel, false)
            F.visibility()
        end
        return
    end
    if not F.panel then F.createPanel() end
    F.configureHawks(F.panel, class == "HUNTER")
    F.layout()
    F.refresh()
end

function F.applySettings(db)
    if InCombatLockdown() then return false end
    F.ensureProfileIDs(db)
    F.releaseRemovedProfileKeys(F.db, db)
    F.clickSerial = (F.clickSerial or 0) + 1
    F.pending, F.failedProfile = nil, nil
    F.db, ForeverPetModesDB = db, db
    updateDisplay()
    return true
end

local vitals = { UNIT_HEALTH=true, UNIT_MAXHEALTH=true, UNIT_PET_EXPERIENCE=true,
    UNIT_POWER_UPDATE=true, UNIT_MAXPOWER=true }

local function refreshSoon(event)
    if not vitals[event] then needsFull = true end
    if queued then return end
    queued = true
    C_Timer.After(0, function()
        local full = needsFull
        queued, needsFull = false, false
        if not F.classVisible then return end
        local icon = F.panel.moodIcon
        if not full and icon.state and not icon.state.reason then
            local exists, dead = UnitExists("pet"), UnitIsDeadOrGhost("pet")
            if not issecretvalue(exists) and exists and not issecretvalue(dead) and dead == false then
                F.paintVitals(icon, true)
                return
            end
        end
        F.refresh()
    end)
end

local function command(message)
    if message:lower():match("^%s*training%s*$") then
        F.openTrainingGuide()
    elseif message:lower():match("^%s*status%s*$") then
        local s = F.refresh()
        local version, build, _, toc = GetBuildInfo()
        F.say(version .. "." .. build .. " / interface " .. toc)
        if s.reason then F.say(s.reason) return end
        F.say("Stance: " .. (s.stance or "unknown"))
        for _, a in ipairs(s.abilities) do
            F.say(a.name .. " (" .. a.id .. ") " .. (a.on and "ON" or "OFF"))
        end
        for _, p in ipairs(F.db.profiles) do
            local diff = F.differences(p, s)
            F.say(p.label .. ": " .. (#diff == 0 and "active" or table.concat(diff, " ")))
        end
    elseif message:lower():match("^%s*hawkdebug%s*$") then
        F.recordHawkFight()
    elseif message:lower():match("^%s*hawks%s*$") then
        F.toggleHawks()
    elseif message:lower():match("^%s*movehawks%s*$") and not InCombatLockdown() then
        F.toggleHawkPlacement()
    elseif InCombatLockdown() then
        F.say("Open settings after combat. /fpm status shows current pet information.")
    else
        F.openSettings()
    end
end

events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(self, event, unit)
    if event == "ADDON_LOADED" then
        if unit ~= addon then return end
        self:UnregisterEvent(event)
        F.db = F.loadSettings(ForeverPetModesDB)
        ForeverPetModesDB = F.db
        F.training.start()
        SLASH_FOREVERPETMODES1 = "/fpm"
        SlashCmdList.FOREVERPETMODES = command
        for _, name in ipairs({ "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED",
            "PLAYER_REGEN_DISABLED", "UI_SCALE_CHANGED", "DISPLAY_SIZE_CHANGED", "UPDATE_BINDINGS", "GAME_PAD_ACTIVE_CHANGED",
            "UNIT_PET", "UNIT_FLAGS", "UNIT_HEALTH", "UNIT_HAPPINESS", "UNIT_POWER_UPDATE", "UNIT_MAXPOWER",
            "UNIT_MAXHEALTH", "UNIT_LEVEL", "UNIT_NAME_UPDATE", "PET_BAR_UPDATE",
            "PET_UI_UPDATE", "PET_BAR_UPDATE_COOLDOWN", "PET_BAR_UPDATE_USABLE", "ZONE_CHANGED_NEW_AREA", "GROUP_ROSTER_UPDATE", "SPELLS_CHANGED",
            "UPDATE_VEHICLE_ACTIONBAR", "PLAYER_CONTROL_GAINED", "PLAYER_CONTROL_LOST", "MODIFIER_STATE_CHANGED" }) do
            if name:match("^UNIT_") and name ~= "UNIT_PET" then self:RegisterUnitEvent(name, "pet")
            else self:RegisterEvent(name) end
        end
        self:RegisterUnitEvent("UNIT_PET_EXPERIENCE", "player")
        self:RegisterEvent("PET_STABLE_UPDATE")
        self:RegisterEvent("PET_STABLE_CLOSED")
        self:RegisterUnitEvent("UNIT_PORTRAIT_UPDATE", "pet")
    elseif event == "PLAYER_LOGIN" or event == "PLAYER_REGEN_ENABLED" or event == "PLAYER_ENTERING_WORLD" then
        if event == "PLAYER_ENTERING_WORLD" then
            if F.panel then F.panel.moodIcon.portraitDirty = true end
            F.clickSerial = (F.clickSerial or 0) + 1
            F.pending, F.failedProfile = nil, nil
        end
        updateDisplay()
    elseif event == "UNIT_PET" and unit ~= "player" then
        return
    elseif F.panel and F.classVisible then
        if event == "UNIT_PET" or event == "UNIT_PORTRAIT_UPDATE" then F.panel.moodIcon.portraitDirty = true end
        if F.panel.callSpell and (event == "UNIT_PET" or event == "UNIT_NAME_UPDATE" or event == "UNIT_PORTRAIT_UPDATE"
            or event == "PET_STABLE_UPDATE" or event == "PET_STABLE_CLOSED") then F.refreshCallCard() end
        if (event == "UNIT_POWER_UPDATE" or event == "UNIT_MAXPOWER")
            and not F.panel.moodIcon.details:IsShown() then return end
        if event == "UI_SCALE_CHANGED" or event == "DISPLAY_SIZE_CHANGED" or event == "SPELLS_CHANGED" then F.layout() end
        if event == "UNIT_PET" then
            local exists = UnitExists("pet")
            if not issecretvalue(exists) and not exists then F.readiness.petRemoved() end
            if F.panel.foodPicker and not InCombatLockdown() then F.panel.foodPicker:Hide() end
            F.clickSerial = (F.clickSerial or 0) + 1
            F.pending, F.failedProfile = nil, nil
        end
        if event == "ZONE_CHANGED_NEW_AREA" then F.visibility() end
        refreshSoon(event)
    end
end)
