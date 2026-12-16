local _, F = ...

-- Every line has its own guard. A binding retained during lockdown is inert.
local guard = " [@pet,exists,nodead,nocombat,nomod] "

local function autocastLine(spell, on)
    if spell.name == "" or spell.name:find("[%c%[%];|/]") then return end
    return (on and "/petautocaston" or "/petautocastoff") .. guard .. spell.name
end

function F.macro(profile, state)
    if state.reason then return nil, state.reason end
    local slot = state.slots[profile.stance]
    if not slot then return nil, "Put " .. profile.stance .. " on the pet bar." end
    local name = "PetActionButton" .. slot
    local native = _G[name]
    local lines, needed = {}, {}
    if native and not native:IsForbidden() and native:IsObjectType("Button")
        and not native:HasAccessConstraints() and not native:HasAnyForbiddenAspects(Enum.ForbiddenAspect.ScriptedInput) then
        lines[1] = "/click" .. guard .. name
        if state.stance ~= profile.stance then needed[1] = lines[1] end
    elseif state.stance ~= profile.stance then
        return nil, "Select " .. profile.stance .. " on the native pet bar. Its stance button is unavailable for addon clicks."
    end
    local resolved = {}
    for _, rule in ipairs(profile.rules) do
        local spell = F.resolve(state, rule.id)
        if not spell then
            if not rule.optional then
                return nil, "Place " .. (F.abilityName(rule.id) or ("spell " .. rule.id)) .. " on the pet bar, or edit this profile."
            end
        else
            if resolved[spell.id] ~= nil and resolved[spell.id] ~= rule.on then
                return nil, "Two rules request different settings for " .. spell.name .. ".", "rules"
            end
            if resolved[spell.id] == nil then
                -- Only names returned by the live pet bar enter the macro.
                local line = autocastLine(spell, rule.on)
                if not line then
                    return nil, "Use the native pet bar for " .. spell.name .. ".", "rules"
                end
                lines[#lines + 1] = line
                if rule.on ~= spell.on then needed[#needed + 1] = line end
            end
            resolved[spell.id] = rule.on
        end
    end
    local text = table.concat(lines, "\n")
    if #text > 255 then text = table.concat(needed, "\n") end
    if text == "" then return nil end
    if #text > 255 then return nil, "This combination exceeds the click limit. Choose Leave alone for an ability.", "rules" end
    return text
end

-- A manual edit targets one live control and never writes a saved profile.
function F.prepareManualClick(button, getMacro, afterClick)
    button:RegisterForClicks("LeftButtonUp")
    button:SetAttribute("useOnKeyDown", false)
    button:SetScript("PreClick", function(self)
        if InCombatLockdown() then return end
        local state = F.readPet()
        local macro
        if F.classVisible and not state.reason and not IsModifierKeyDown() then macro = getMacro(state) end
        self:SetAttribute("type1", macro and "macro" or nil)
        self:SetAttribute("macrotext1", macro)
        if macro then
            F.clickSerial = (F.clickSerial or 0) + 1
            F.pending, F.failedProfile = nil, nil
        end
    end)
    button:SetScript("PostClick", function()
        if InCombatLockdown() then return end
        if afterClick then afterClick() end
        F.refresh()
    end)
end

function F.toggleAbilityMacro(state, row)
    local spell = row and row.spell and row.id and F.resolve(state, row.id)
    local line = spell and autocastLine(spell, not spell.on)
    if line and #line <= 255 then return line end
end

function F.bind(button, profile, state)
    if InCombatLockdown() then return end
    local text, reason = F.macro(profile, state)
    if button.boundText ~= text then
        button:SetAttribute("macrotext1", text)
        button:SetAttribute("type1", text and "macro" or nil)
        button.boundText = text
    end
    button.problem = reason
end

function F.prepareButton(button)
    button:RegisterForClicks("LeftButtonUp")
    button:SetAttribute("useOnKeyDown", false)
    button:SetScript("PreClick", function(self, mouse)
        if mouse == "RightButton" or InCombatLockdown() then return end
        if self.profile and F.classVisible then F.bind(self, self.profile, F.readPet())
        else
            self:SetAttribute("type1", nil)
            self.boundText = nil
        end
    end)
    button:SetScript("PostClick", function(self, mouse)
        if mouse == "RightButton" or not self.profile or not F.classVisible then return end
        F.clickSerial = (F.clickSerial or 0) + 1
        local serial, profile = F.clickSerial, self.profile
        F.pending, F.failedProfile = nil, nil
        local state = F.readPet()
        if InCombatLockdown() or IsModifierKeyDown() or self.problem then
            F.paint(state)
            return
        end

        -- Read delayed bar updates without replaying any pet action.
        F.pending = profile
        local delays = { 0.15, 0.35, 0.70, 1.0 }
        local function verify(index, snapshot)
            if serial ~= F.clickSerial then return end
            if #F.differences(profile, snapshot) == 0 then
                F.pending = nil
                if F.db.sound then PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON) end
            elseif delays[index] then
                C_Timer.After(delays[index], function() verify(index + 1, F.readPet()) end)
            else
                F.pending, F.failedProfile = nil, profile
            end
            F.paint(snapshot)
        end
        verify(1, state)
    end)
end
