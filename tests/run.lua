-- Run from the repository root with Lua 5.1. These fixtures do not execute WoW macros.
local F, count = {}, 0
local slots, exists, dead, combat, bar, inside, secret = {}, true, false, false, true, false, {}
local frames, callbacks, chat = {}, {}, {}
local playerClass, cursorX, cursorY, mapShape = "HUNTER", 0, 0, "ROUND"
local strict = { SetAttribute=true, SetSize=true, SetPoint=true, ClearAllPoints=true, SetScale=true,
    StartMoving=true, StopMovingOrSizing=true, Show=true, Hide=true }
local methods = {}
function CreateColor(r, g, b, a) return {r=r, g=g, b=b, a=a} end
local uiScale, unitsPerPixel = 1, 1
function methods:SetScale(scale) assert(not (combat and self.protected)) self.scale = scale end
function methods:GetFrameLevel() return self.frameLevel or 1 end
function methods:SetFrameLevel(level) self.frameLevel = level end
function methods:GetEffectiveScale() return (self.scale or 1) * uiScale end
PixelUtil = { GetNearestPixelSize=function(size, scale, minimum)
    return math.max(minimum, math.floor(size * scale / unitsPerPixel + 0.5)) * unitsPerPixel / scale
end }
local function widget(kind, parent, template)
    local w = { kind=kind, template=template, parent=parent, scripts={}, attributes={}, shown=true }
    return setmetatable(w, { __index=function(_, name)
        if methods[name] then return methods[name] end
        if not name:match("^%u") then return nil end
        return function(self)
            if combat and self.protected and strict[name] then error("lockdown: " .. name) end
        end
    end })
end
function CreateFrame(kind, name, parent, template)
    local w = widget(kind, parent, template)
    w.globalName = name
    w.protected = template == "InsecureActionButtonTemplate" or template == "SecureHandlerStateTemplate"
        or (template and template:find("SecureActionButtonTemplate", 1, true) ~= nil)
    assert(not (combat and w.protected))
    frames[#frames+1] = w
    return w
end
function methods:CreateMaskTexture() return widget("MaskTexture", self) end
function methods:AddMaskTexture(mask) self.mask = mask end
function methods:SetPoint(...) self.lastPoint = {...} end
function methods:SetSize(w, h)
    assert(not (combat and self.protected))
    self.layoutWidth, self.layoutHeight = w, h
end
function methods:HookScript(name, callback) self.scripts[name] = callback end
function methods:CreateTexture(name, layer, template, sublevel)
    local texture = widget("Texture", self)
    texture.layer, texture.sublevel = layer, sublevel or 0
    return texture
end
function methods:SetTexCoord(...) self.texCoords = {...} end
function methods:SetTexture(path) self.texturePath = path end
function methods:SetHitRectInsets(...) self.hitInsets = {...} end
function methods:CreateLine() return widget("Line", self) end
function methods:GetStatusBarTexture() return widget("Texture", self) end
function methods:SetAtlas(atlas) self.atlas = atlas end
function methods:SetRotation(angle) self.rotation = angle end
function methods:SetHighlightTexture(tex) self.highlightTexture = tex end
function methods:CreateFontString()
    local font = widget("FontString", self)
    self.fonts = self.fonts or {}
    table.insert(self.fonts, font)
    return font
end
function methods:SetText(v) self.textValue = v end
function methods:SetTimerDuration(duration, _, direction)
    assert(direction == Enum.StatusBarTimerDirection.RemainingTime)
    self.nativeSlot = duration.slot
end
function methods:SetFormattedText(format, value, maximum)
    if format == "%d / %d" then
        self.nativeNumbers = {value, maximum}
        if not issecretvalue(value) and not issecretvalue(maximum) then
            self.textValue = string.format(format, value, maximum)
        end
        return
    end
    assert(format == "%.0fs" and issecretvalue(value))
end
function methods:SetAlpha(value) self.alpha = value end
-- Stand in for the native renderer. Addon Lua sees only opaque tokens.
local secretOn, secretOff = {}, {}
local function nativeSelect(value, yes, no)
    if value == secretOn then return yes end
    if value == secretOff then return no end
    return value and yes or no
end
function methods:SetAlphaFromBoolean(value, yes, no) self.alpha = nativeSelect(value, yes, no) end
C_CurveUtil = {EvaluateColorValueFromBoolean=nativeSelect}
function methods:SetHeight(v) self.layoutHeight = v end
function methods:SetValue(v) self.value = v end
function methods:SetMinMaxValues(lo, hi) self.minimum, self.maximum = lo, hi end
function methods:SetWidth(v) self.layoutWidth = v end
function methods:GetText() return self.textValue end
function methods:SetChecked(value) self.checked = value end
function methods:GenerateMenu()
    self.options = {}
    self.menu(self, {CreateRadio=function(_, label, selected, select, value)
        self.options[label] = {value=value, selected=selected, select=select}
    end})
end
function methods:SetupMenu(generator)
    self.menu = generator
    self:GenerateMenu()
end
function methods:GetStringHeight() return 12 end
function methods:GetUnboundedStringWidth() return #(self.textValue:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) * 6 end
function methods:SetEnabled(on) self.enabled = on end
GameTooltip = widget("Tooltip")
function methods:Show() assert(not (combat and self.protected)) self.shown = true end
function methods:Hide() assert(not (combat and self.protected)) self.shown = false end
function methods:SetShown(v) self.shown = v end
function methods:IsShown() return self.shown end
function methods:IsVisible() return self.shown and (not self.parent or not self.parent.IsVisible or self.parent:IsVisible()) end
function methods:SetScript(k, f) self.scripts[k] = f end
function methods:SetAttribute(k, v) assert(not combat) self.attributes[k] = v end
function methods:GetParent() return self.parent end
function methods:GetScript(kind) return self.scripts[kind] end
function methods:GetPoint() return "BOTTOMLEFT", UIParent, "BOTTOMLEFT", 120, 140 end
function RegisterStateDriver(w, _, cond) assert(not combat) w.condition = cond end
function UnitClass() return "Localized class name", playerClass end
function GetCursorPosition() return cursorX, cursorY end
local hawkTime, summons = 100, {}
function GetTime() return hawkTime end
function GetNumTotemSlots() return 4 end
function GetTotemInfo(slot) return unpack(summons[slot] or {false}, 1, 7) end
function GetTotemTimeLeft(slot) return summons[slot][3] + summons[slot][4] - hawkTime end
function GetTotemDuration(slot)
    return {slot=slot, GetRemainingDuration=function() return secret end}
end
function GetMinimapShape() return mapShape end
Minimap = widget("Minimap")
function Minimap:GetCenter() return 300, 200 end
function Minimap:GetWidth() return 160 end
function Minimap:GetHeight() return 160 end
function Minimap:GetEffectiveScale() return 2 end
function Minimap:GetFrameLevel() return 4 end
function UnitExists() return exists end
function UnitName() return "Ash" end
function UnitLevel() return 32 end
function UnitCreatureFamily() return "Cat" end
function UnitHealth() return 334 end
function UnitHealthMax() return 500 end
function UnitHealthPercent() return 0.668 end
function UnitPowerType() return 2, "FOCUS" end
function UnitPower() return 65 end
function UnitPowerMax() return 100 end
FOCUS = "Focus"
function UnitIsDeadOrGhost() return dead end
function PetHasActionBar() return bar end
function GetBindingKey() return nil end
C_SpellBook = {IsSpellKnown=function() return false end, FindSpellBookSlotForSpell=function() return nil end}
function GetPetActionInfo(i) return unpack(slots[i] or {}, 1, 7) end
function InCombatLockdown() return combat end
function IsInInstance() return inside end
function IsModifierKeyDown() return false end
function issecretvalue(v) return v == secret or v == secretOn or v == secretOff end
local metadataVersion = "0.0.0-test"
C_AddOns = { GetAddOnMetadata = function(name, field)
    assert(name == "ForeverPetModes" and field == "Version")
    return metadataVersion
end }
function GetBuildInfo() return "1.60.1", "71037", "", 16001 end
C_Spell = { GetSpellTexture=function() return 134400 end, GetSpellName=function(id) if id == 2649 then return "Knurren" elseif id == 17253 then return "Bite" end end }
C_Timer = { After=function(_, fn) callbacks[#callbacks+1] = fn end }
DEFAULT_CHAT_FRAME = { AddMessage=function(_, msg) chat[#chat+1] = msg end }
UIParent, SlashCmdList, UISpecialFrames, NUM_PET_ACTION_SLOTS = {}, {}, {}, 10
Enum = { ForbiddenAspect = { ScriptedInput = 1 }, StatusBarInterpolation={Immediate=0},
    StatusBarTimerDirection={RemainingTime=1} }
function UIParent:GetWidth() return 1200 end
function UIParent:GetHeight() return 800 end
function UIParent:GetEffectiveScale() return uiScale end
local nativeButton = { IsForbidden = function() return false end, IsObjectType = function() return true end,
    HasAccessConstraints = function() return false end, HasAnyForbiddenAspects = function() return false end }
for slot = 1, 10 do _G["PetActionButton" .. slot] = nativeButton end
local function flush()
    local pending = callbacks
    callbacks = {}
    for _, fn in ipairs(pending) do fn() end
end
local function test(name, fn)
    fn()
    count = count + 1
    print("ok " .. count .. " - " .. name)
end
for line in io.lines("ForeverPetModes/ForeverPetModes.toc") do
    local file = line:match("^([%w]+%.lua)")
    if file then assert(loadfile("ForeverPetModes/" .. file))("ForeverPetModes", F) end
end
local eventFrame = frames[1]
local function event(name, unit) eventFrame.scripts.OnEvent(eventFrame, name, unit) end
slots[5] = { "PET_MODE_DEFENSIVE", nil, true, true }
slots[10] = { "PET_MODE_PASSIVE", nil, true, false }
slots[4] = { "Knurren", nil, false, false, true, true, 14916 }
local solo, dungeon, soloButton, dungeonButton
test("a non-Hunter with a live pet starts with both addon surfaces hidden", function()
    playerClass = "WARLOCK"
    event("ADDON_LOADED", "ForeverPetModes")
    event("PLAYER_LOGIN")
    assert(F.db.huntersOnly and F.db.showMinimap and not F.panel and not F.minimapButton)
    event("UNIT_PET", "player")
    assert(#callbacks == 0 and SlashCmdList.FOREVERPETMODES)
    playerClass = "HUNTER"
end)
test("login builds profiles and matches a localized higher rank", function()
    event("PLAYER_LOGIN")
    assert(F.minimapButton:IsVisible())
    solo, dungeon = unpack(F.db.profiles)
    for _, w in ipairs(frames) do
        if w.profile == solo then soloButton = w end
        if w.profile == dungeon then dungeonButton = w end
    end
    assert(soloButton.mark.shown and not dungeonButton.mark.shown)
    assert(soloButton.selection.shown and not dungeonButton.selection.shown)
    local macro = soloButton.attributes.macrotext1
    assert(macro == "/click [@pet,exists,nodead,nocombat,nomod] PetActionButton5\n/petautocaston [@pet,exists,nodead,nocombat,nomod] Knurren")
    assert(dungeonButton.attributes.macrotext1:find("/petautocastoff", 1, true))
end)
test("manual partial and complete changes repaint on coalesced events", function()
    slots[4][6] = false
    event("PET_BAR_UPDATE")
    event("PET_UI_UPDATE")
    assert(#callbacks == 1)
    flush()
    assert(not soloButton.mark.shown and not dungeonButton.mark.shown)
    assert(not soloButton.selection.shown and not dungeonButton.selection.shown)
    slots[5][4], slots[10][4] = false, true
    event("PET_BAR_UPDATE")
    flush()
    assert(dungeonButton.mark.shown and not soloButton.mark.shown)
end)
test("Forever Defensive shares the DefensiveAssist token and remains distinct from Assist", function()
    local original = slots[5]
    slots[5] = nil
    slots[8] = { "PET_MODE_ASSIST", "PET_ASSIST_TEXTURE", true, false }
    slots[9] = { "PET_MODE_DEFENSIVEASSIST", "PET_DEFENSIVEASSIST_TEXTURE", true, false }
    soloButton.scripts.PreClick(soloButton)
    local text = soloButton.attributes.macrotext1
    assert(text and text:find("PetActionButton9", 1, true), "Solo must bind the live Defensive slot")
    assert(text:find("/petautocaston", 1, true) and text:find("Knurren", 1, true))
    slots[9][4], slots[10][4], slots[4][6] = true, false, true
    assert(#F.differences(solo, F.readPet()) == 0)
    slots[8][4], slots[9][4] = true, false
    assert(F.readPet().stance == "Assist" and #F.differences(solo, F.readPet()) > 0)
    slots[8], slots[9], slots[5], slots[10][4], slots[4][6] = nil, nil, original, true, false
    F.refresh()
end)
test("a rejected switch leaves only actual state on the panel", function()
    soloButton.scripts.PostClick(soloButton)
    assert(not dungeonButton.mark.shown and not soloButton.mark.shown)
    for i = 1, 4 do flush() end
    assert(F.failedProfile == solo and not F.panel.status:GetText():find("Solo", 1, true))
    assert(F.panel.status:GetText():gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") == "Stance: Passive")
    assert(dungeonButton.mark.shown and not soloButton.mark.shown and #chat == 0)
    flush()
end)
test("Dungeon to Solo clears stale color and tracks late Growl with no extra event", function()
    soloButton.scripts.PostClick(soloButton)
    slots[5][4], slots[10][4] = 1, 0
    flush()
    assert(not soloButton.mark.shown and not dungeonButton.mark.shown)
    assert(F.panel.status:GetText():gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") == "Stance: Defensive")
    assert(F.panel.chips[1].text:GetText() == "Knurren" and F.panel.chips[1].value:GetText() == "OFF")
    slots[4][6] = 1
    flush()
    assert(soloButton.mark.shown and not dungeonButton.mark.shown)
    assert(F.panel.chips[1].text:GetText() == "Knurren" and F.panel.chips[1].value:GetText() == "ON")
    assert(#chat == 0)
    flush()
    slots[5][4], slots[10][4], slots[4][6] = false, true, false
    F.refresh()
end)
test("new clicks supersede old confirmations and tooltips describe click targets", function()
    soloButton.scripts.PostClick(soloButton)
    dungeonButton.scripts.PostClick(dungeonButton)
    flush()
    assert(not F.pending and dungeonButton.mark.shown and not soloButton.mark.shown)
    GameTooltip = widget("Tooltip")
    local lines = {}
    function GameTooltip:AddLine(line) lines[#lines + 1] = line end
    soloButton.scripts.OnEnter(soloButton)
    local tooltip = table.concat(lines, " ")
    assert(tooltip:find("Click to apply", 1, true) and tooltip:find("Knurren autocast: ON", 1, true))
    assert(not tooltip:find("Right-click") and #chat == 0)
end)
test("live panel lists other autocasts and marks missing Growl unavailable", function()
    local growl = slots[4]
    slots[4] = { "Bite", nil, 0, false, 1, false, 17253 }
    F.refresh()
    assert(F.panel.chips[1].text:GetText() == "Knurren" and F.panel.chips[1].value:GetText() == "Unavailable")
    assert(F.panel.chips[2].text:GetText() == "Bite" and F.panel.chips[2].value:GetText() == "OFF")
    assert(not soloButton.mark.shown and not dungeonButton.mark.shown)
    slots[4] = growl
    F.refresh()
end)
test("bar reordering resolves again immediately before the physical click", function()
    slots[2], slots[5] = slots[5], nil
    soloButton.scripts.PreClick(soloButton)
    assert(soloButton.attributes.macrotext1:find("PetActionButton2", 1, true))
end)
test("summon, dismissal, death, resurrection and pet swaps", function()
    exists = false
    event("UNIT_PET", "player")
    flush()
    assert(not dungeonButton.mark.shown and not dungeonButton.attributes.type1 and dungeonButton.warning.shown)
    exists, dead = true, true
    assert(F.readPet().reason:find("Revive"))
    dead, bar = false, false
    assert(F.readPet().reason)
    bar = true
    assert(#F.differences(dungeon, F.readPet()) == 0)
    local old = slots[4]
    slots[4] = nil
    F.refresh()
    assert(not dungeonButton.attributes.type1 and not dungeonButton.mark.shown)
    slots[4] = old
end)
test("restricted and ambiguous reads clear match and binding", function()
    slots[4][6] = secret
    F.refresh()
    assert(not dungeonButton.mark.shown and dungeonButton.attributes.type1 == nil)
    slots[4][6], slots[2][4] = false, true
    assert(F.readPet().reason)
    slots[2][4] = false
end)
test("combat defers frame changes and emits manual fallback", function()
    combat = true
    event("PLAYER_REGEN_DISABLED")
    flush()
    soloButton.scripts.PreClick(soloButton)
    soloButton.scripts.PostClick(soloButton)
    assert(not F.panel.status:GetText():find("combat", 1, true) and #chat == 0)
    assert(not dungeonButton.warning.shown and dungeonButton.mark.shown and dungeonButton.unavailable)
    assert(not F.applySettings(F.copy(F.db)))
    combat = false
    event("PLAYER_REGEN_ENABLED")
end)
test("profile rules handle ignore, duplicates, conflicts and macro length", function()
    assert(#F.parseRules("") == 0)
    assert(not F.parseRules("2649=off,2649=on"))
    assert(not F.parseRules("1=maybe"))
    assert(not F.parseRules("4=on,"))
    assert(F.rulesText(F.parseRules(" 2649=on, 123=off ")) == "2649=on, 123=off")
    local p = F.copy(solo)
    p.rules = F.parseRules("2649=on,14916=off")
    assert(not F.macro(p, F.readPet()))
    local s = F.readPet()
    s.abilities[1].name = string.rep("x", 240)
    p.rules = F.parseRules("14916=on")
    assert(not F.macro(p, s))
    s.abilities[1].name = "Growl\n/cast Other"
    assert(not F.macro(p, s))
end)
test("settings persist position, empty rule lists and extra profiles", function()
    F.panel.scripts.OnDragStop(F.panel)
    local d = F.copy(F.db)
    d.profiles[3] = F.copy(solo)
    d.profiles[3].rules = {}
    d.vertical, d.hideCombat, d.hideNoPet, d.instance = true, true, true, "inside"
    assert(F.applySettings(d))
    assert(F.panel.condition == "hide")
    inside = true
    event("ZONE_CHANGED_NEW_AREA")
    flush()
    assert(F.panel.condition == "[combat] hide; [nopet] hide; show")
    local restored = F.loadSettings(ForeverPetModesDB)
    assert(#restored.profiles == 3 and #restored.profiles[3].rules == 0)
    assert(restored.position.x == 120 and restored.vertical)
end)
local function settingsButton(caption)
    for _, frame in ipairs(frames) do
        if frame.kind == "Button" and frame.shown and frame.textValue == caption then return frame end
    end
    error("Missing button " .. caption)
end
local function press(caption)
    local b = settingsButton(caption)
    b.scripts.OnClick(b)
end
local function fieldControl(label, kind)
    for _, frame in ipairs(frames) do
        if frame.kind == kind and frame:IsVisible() and frame.parent.fonts then
            for _, title in ipairs(frame.parent.fonts) do
                if title:IsShown() and title:GetText() == label then
                    local offset = kind == "CheckButton" and 6 or 4
                    if frame.lastPoint[3] == title.lastPoint[3] + offset then return frame end
                end
            end
        end
    end
    error("Missing settings control " .. label)
end

local function choose(field, option)
    local dropdown = fieldControl(field, "DropdownButton")
    assert(dropdown.enabled ~= false)
    local item = assert(dropdown.options[option], "Missing option " .. option)
    item.select(item.value)
end

test("settings window applies edits, cancels and stages reset", function()
    SlashCmdList.FOREVERPETMODES("")
    press("Appearance")
    local save, cancel, reset, width
    for _, w in ipairs(frames) do
        if w.textValue == "Save" then save = w end
        if w.textValue == "Cancel" then cancel = w end
        if w.textValue == "Reset to defaults" then reset = w end
        if w.kind == "EditBox" and w.textValue == "100" then width = w end
    end
    width:SetText("900")
    save.scripts.OnClick()
    assert(save.parent.shown and F.db.width == 100)
    width:SetText("118")
    save.scripts.OnClick()
    assert(F.db.width == 118 and not save.parent.shown)
    F.openSettings()
    reset.scripts.OnClick()
    cancel.scripts.OnClick()
    assert(F.db.width == 118)
    F.openSettings()
    reset.scripts.OnClick()
    save.scripts.OnClick()
    assert(F.db.width == 100 and #F.db.profiles == 2)
end)
test("Growl stays first, chips share a row, and hover identifies unmanaged Bite", function()
    slots[1] = { "Bite", 132127, false, false, true, true, 17253 }
    F.refresh()
    local first, second = F.panel.chips[1], F.panel.chips[2]
    assert(first.ability.name == "Knurren" and second.ability.name == "Bite")
    assert(second.x > first.x and second.y == first.y)
    local lines = {}
    function GameTooltip:AddLine(line) lines[#lines+1] = line end
    second.scripts.OnEnter(second)
    assert(table.concat(lines, " "):find("Dungeon (active): Leave alone", 1, true))
end)
test("settings header displays the installed addon metadata version", function()
    for _, frame in ipairs(frames) do
        if frame.advanced and frame.scroll then
            for _, label in ipairs(frame.fonts) do
                if label:GetText() == "v" .. metadataVersion then return end
            end
        end
    end
    error("installed version missing from settings header")
end)
test("named tabs, icon picker, rank preservation, cancel and advanced settings", function()
    F.openSettings()
    local function find(caption)
        for _, w in ipairs(frames) do
            if w.textValue == caption and w.shown then return w end
        end
        error("could not find " .. caption)
    end
    local soloTab = find("Solo")
    soloTab.scripts.OnClick()
    local function pickFor(name)
        for _, w in ipairs(frames) do
            if w.ability and w.buttons and w.ability.name == name and w.shown then return w end
        end
    end
    local growl, bite = pickFor("Knurren"), pickFor("Bite")
    assert(growl.buttons[2].enabled == false and bite.buttons[1].enabled == false)
    bite.buttons[3].scripts.OnClick()
    growl.buttons[3].scripts.OnClick()
    assert(growl.buttons[3].enabled == false)
    find("Advanced").scripts.OnClick()
    assert(not bite.shown)
    find("Save").scripts.OnClick()
    local rules = F.db.profiles[1].rules
    assert(#rules == 2 and F.rulesText(rules):find("2649=off", 1, true))
    assert(F.rulesText(rules):find("17253=off", 1, true))
    F.openSettings()
    soloTab.scripts.OnClick()
    growl.buttons[1].scripts.OnClick()
    find("Cancel").scripts.OnClick()
    assert(#F.db.profiles[1].rules == 2)
    F.openSettings()
    soloTab.scripts.OnClick()
    slots[1] = nil
    F.refresh()
    assert(pickFor("Bite") and not pickFor("Bite").ability.spell)
    pickFor("Bite").buttons[1].scripts.OnClick()
    find("Save").scripts.OnClick()
    assert(F.rulesText(F.db.profiles[1].rules) == "2649=off")
end)
test("preflight clears a lost skill binding and restores it when the pet returns", function()
    local p = F.db.profiles[1]
    local b
    for _, w in ipairs(frames) do if w.profile == p then b = w end end
    local growl = slots[4]
    slots[4] = nil
    b.scripts.PreClick(b)
    assert(b.attributes.type1 == nil and b.problem:find("Knurren", 1, true))
    F.refresh()
    assert(b.warning.shown)
    slots[4] = growl
    event("UNIT_PET", "player")
    flush()
    assert(not b.warning.shown and b.attributes.type1 == "macro")
end)
test("an inaccessible native stance button cannot partially apply a mismatched profile", function()
    local s = F.readPet()
    local p = F.copy(F.defaults.profiles[1])
    local name = "PetActionButton" .. s.slots.Defensive
    _G[name] = nil
    local text, why = F.macro(p, s)
    assert(not text and why:find("native pet bar", 1, true))
    s.stance = "Defensive"
    text = assert(F.macro(p, s))
    assert(not text:find("/click", 1, true) and text:find("/petautocaston", 1, true))
    _G[name] = nativeButton
end)
test("a partial switch exposes a specific hover warning until the pet matches", function()
    local p = F.db.profiles[2]
    local b
    for _, w in ipairs(frames) do if w.profile == p then b = w end end
    slots[4][6] = true
    b.scripts.PostClick(b)
    for i = 1, 4 do flush() end
    assert(b.warning.shown and not b.mark.shown)
    local lines = {}
    function GameTooltip:AddLine(line) lines[#lines+1] = line end
    b.scripts.OnEnter(b)
    assert(table.concat(lines, " "):find("Knurren is ON (needs OFF)", 1, true))
    slots[4][6] = false
    F.refresh()
    assert(not b.warning.shown and b.mark.shown and #chat == 0)
end)
test("large profiles keep their guards and omit satisfied commands to fit", function()
    local s = F.readPet()
    local p = { stance="Defensive", rules={} }
    for i = 1, 6 do
        table.insert(s.abilities, { id=i, name="Ability " .. i, on=i ~= 6 })
        table.insert(p.rules, { id=i, on=true })
    end
    local text = assert(F.macro(p,s))
    assert(#text <= 255 and text:find("nocombat", 1, true) and text:find("Ability 6", 1, true))
    assert(not text:find("Ability 1", 1, true))
end)
test("Hunter filter applies to existing panels and the launcher stays available without a pet", function()
    local d = F.copy(F.db)
    d.showMinimap, d.hideNoPet = true, true
    assert(F.applySettings(d))
    assert(F.minimapButton.shown and F.panel.condition:find("nopet", 1, true))
    exists = false
    event("UNIT_PET", "player")
    flush()
    assert(F.minimapButton.shown)
    playerClass, exists = "WARLOCK", true
    event("PLAYER_ENTERING_WORLD")
    assert(not F.classVisible and not F.minimapButton.shown and F.panel.condition == "hide")
    d = F.copy(F.db)
    d.huntersOnly = false
    assert(F.applySettings(d) and F.classVisible and F.minimapButton.shown and F.panel.condition ~= "hide")
    playerClass = "HUNTER"
end)
test("minimap click opens settings, drag persists on save, and combat clicks stay quiet", function()
    local b = F.minimapButton
    local window
    for _, f in ipairs(frames) do if f.advanced and f.scroll then window = f end end
    assert(window and not window.shown)
    b.scripts.OnMouseDown(b)
    b.scripts.OnClick(b, "RightButton")
    assert(window.shown and not F.db.panelHidden)
    b.scripts.OnMouseDown(b)
    cursorX, cursorY = 600, 620
    b.scripts.OnDragStart(b)
    assert(b.scripts.OnUpdate)
    b.scripts.OnDragStop(b)
    b.scripts.OnClick(b, "LeftButton")
    assert(window.shown and not F.db.panelHidden and not b.scripts.OnUpdate and math.abs(F.db.minimapAngle - 90) < 0.001)
    local save
    for _, f in ipairs(frames) do if f.textValue == "Save" then save = f end end
    save.scripts.OnClick(save)
    assert(not window.shown and math.abs(F.loadSettings(ForeverPetModesDB).minimapAngle - 90) < 0.001)
    assert(math.abs(b.lastPoint[5] - 83) < 0.001)
    combat = true
    b.scripts.OnMouseDown(b)
    b.scripts.OnClick(b, "LeftButton")
    b.scripts.OnClick(b, "RightButton")
    assert(not window.shown and not F.db.panelHidden and #chat == 0)
    combat = false
    mapShape = "SQUARE"
    F.db.minimapAngle = 45
    Minimap.scripts.OnSizeChanged()
    assert(math.abs(b.lastPoint[4] - 83) < 0.001 and math.abs(b.lastPoint[5] - 83) < 0.001)
    mapShape = "ROUND"
end)
test("upgrades preserve minimap visibility and default to left-click for the panel", function()
    local old = F.loadSettings({ width=122 })
    assert(old.width == 122 and old.huntersOnly and old.showMinimap and old.panelToggleClick == "Left-click")
    for _, saved in ipairs({{showMinimap=true}, {minimapAction="Open settings"}, {minimapAction="Show/hide panel"}}) do
        local upgraded = F.loadSettings(saved)
        assert(upgraded.showMinimap and upgraded.panelToggleClick == "Left-click")
    end
    assert(not F.loadSettings({minimapAction="Off"}).showMinimap)
    assert(not F.loadSettings({showMinimap=false}).showMinimap)
    assert(F.loadSettings({panelToggleClick="invalid"}).panelToggleClick == "Left-click")
end)
test("the Panel page swaps the two mouse buttons and saves the choice", function()
    F.openSettings()
    local save
    for _, f in ipairs(frames) do if f.textValue == "Save" then save = f end end
    local only = fieldControl("Hunters only", "CheckButton")
    local bubble = fieldControl("Show minimap button", "CheckButton")
    assert(not only.checked and bubble.checked)
    only.scripts.OnClick(only)
    choose("Toggle main panel with", "Right-click")
    save.scripts.OnClick(save)
    assert(F.db.huntersOnly and F.loadSettings(ForeverPetModesDB).panelToggleClick == "Right-click")
    local b = F.minimapButton
    b.scripts.OnMouseDown(b)
    b.scripts.OnClick(b, "RightButton")
    assert(F.db.panelHidden and not save.parent:IsShown())
    b.scripts.OnClick(b, "LeftButton")
    assert(F.db.panelHidden and save.parent:IsShown())
    bubble.scripts.OnClick(bubble)
    save.scripts.OnClick(save)
    assert(not F.db.showMinimap and F.db.panelHidden and not b.shown)
    F.openSettings()
    local hide = fieldControl("Show main panel", "CheckButton")
    assert(not hide.checked)
    hide.scripts.OnClick(hide)
    save.scripts.OnClick(save)
    assert(not F.db.panelHidden and F.panel.condition ~= "hide")
    assert(F.loadSettings({minimapAngle=math.huge}).minimapAngle == F.defaults.minimapAngle)
end)
test("manual hiding persists and showing restores the configured visibility rules", function()
    local d = F.copy(F.db)
    d.showMinimap, d.panelToggleClick, d.hideNoPet, d.hideCombat = true, "Left-click", true, true
    d.instance = "any"
    assert(F.applySettings(d))
    local b = F.minimapButton
    local function click(key)
        b.scripts.OnMouseDown(b)
        b.scripts.OnClick(b, key)
    end
    local rules = F.panel.condition
    assert(rules:find("nopet", 1, true) and rules:find("combat", 1, true))
    click("RightButton")
    click("LeftButton")
    local save
    for _, f in ipairs(frames) do if f.textValue == "Save" then save = f end end
    assert(save.parent:IsShown() and F.db.panelHidden and b.shown and F.panel.condition == "hide")
    save.scripts.OnClick(save)
    assert(F.applySettings(F.loadSettings(ForeverPetModesDB)))
    event("PLAYER_ENTERING_WORLD")
    combat = true
    click("LeftButton")
    combat = false
    event("PLAYER_REGEN_ENABLED")
    assert(F.db.panelHidden and F.panel.condition == "hide")
    click("LeftButton")
    assert(not F.db.panelHidden and F.panel.condition == rules)
    b.scripts.OnMouseDown(b)
    b.scripts.OnDragStart(b)
    b.scripts.OnDragStop(b)
    b.scripts.OnClick(b, "LeftButton")
    assert(not F.db.panelHidden)
    click("LeftButton")
    d = F.copy(F.db)
    d.showMinimap = false
    assert(F.applySettings(d) and F.db.panelHidden and F.panel.condition == "hide" and not b.shown)
end)
test("a collector can capture standalone launchers without a refresh stealing their anchors", function()
    F.db.showMinimap = true
    F.updateMinimap()
    local button, bin = F.minimapButton, {}
    button.parent = bin
    button:SetPoint("LEFT", bin, "LEFT", 3, 0)
    local anchor = button.lastPoint
    F.updateMinimap()
    Minimap.scripts.OnSizeChanged()
    assert(button.lastPoint == anchor)
    button.parent = Minimap
end)
test("broker discovery, bin ownership, visibility and settings click use one launcher", function()
    local bin, registrations, shows, hides, clicks = {}, 0, 0, 0, 0
    local broker, icons, icon = {}, {}, nil
    function broker:NewDataObject(name, obj)
        assert(name == "ForeverPetModes" and obj.type == "launcher")
        return obj
    end
    function icons:Register(name, obj, db)
        registrations = registrations + 1
        icon = widget("Button", Minimap)
        icon.object, icon.db = obj, db
        icon:SetScript("OnDragStart", function(self) self.dragged = true end)
    end
    function icons:GetMinimapButton() return icon end
    function icons:Show()
        assert(not icon.db.hide)
        shows = shows + 1
        icon:Show()
        -- The collector hooks Show, gathers the registered button and takes its anchor.
        icon.parent = bin
        icon:SetPoint("TOPLEFT", bin, "TOPLEFT", 4, -4)
    end
    function icons:Hide() assert(icon.db.hide) hides = hides + 1 icon:Hide() end
    LibStub = function(name) return name == "LibDBIcon-1.0" and icons or broker end
    local toggles = 0
    local f = { db={ showMinimap=true, panelToggleClick="Left-click", minimapAngle=72 }, classVisible=true,
        togglePanel=function() toggles=toggles+1 end,
        openSettings=function() clicks=clicks+1 end, saveMinimapAngle=function(angle) assert(angle == 168) end }
    assert(loadfile("ForeverPetModes/Minimap.lua"))("ForeverPetModes", f)
    f.updateMinimap()
    assert(registrations == 1 and shows == 1 and icon == f.minimapButton and icon.parent == bin)
    local anchor = icon.lastPoint
    local brokerTip = widget("Tooltip")
    local petReason = "Summon a pet."
    f.readPet = function() return {reason=petReason} end
    function brokerTip:IsOwned(owner) return owner == icon end
    function brokerTip:AddLine(line) self.lines[#self.lines+1] = line end
    function brokerTip:SetText() self.lines = {} end
    icon.object.OnTooltipShow(brokerTip)
    assert(brokerTip.lines[1] == petReason)
    petReason = "Revive your pet."
    f.refreshMinimapTooltip(f.readPet())
    assert(brokerTip.lines[1] == petReason)
    icon.scripts.OnDragStart(icon)
    assert(not icon.dragged)
    f.db.minimapAngle = 180
    f.updateMinimap()
    assert(shows == 1 and icon.lastPoint == anchor)
    icon.object.OnClick(icon, "LeftButton")
    combat = true
    icon.object.OnClick(icon, "LeftButton")
    combat = false
    assert(toggles == 1 and clicks == 0)
    icon.object.OnClick(icon, "RightButton")
    f.db.panelToggleClick = "Right-click"
    icon.object.OnClick(icon, "LeftButton")
    assert(toggles == 1 and clicks == 2)
    icon.object.OnClick(icon, "RightButton")
    assert(toggles == 2 and clicks == 2)
    f.classVisible = false
    f.updateMinimap()
    f.updateMinimap()
    assert(not icon.shown and hides == 1)
    f.classVisible = true
    f.updateMinimap()
    assert(icon.shown and shows == 2 and registrations == 1)
    icon.parent = Minimap
    icon.scripts.OnDragStart(icon)
    assert(icon.dragged)
    icon.db.minimapPos = 168
    icon.scripts.OnDragStop(icon)
    LibStub = nil
end)
test("corrupt fields recover without dropping adjacent valid edits", function()
    local d = F.loadSettings({ width=-1, height=54, inactive="zzzzzz", position={},
        profiles={ { rules="old", color=false, label="Keep me" }, false } })
    assert(d.width == 100 and d.height == 54 and d.position.point == "CENTER")
    assert(d.profiles[1].label == "Keep me" and d.profiles[1].rules[1].id == 2649)
    assert(d.profiles[2].stance == "Passive")
end)
test("custom profiles duplicate independently, rename, cancel removal and save removal", function()
    assert(F.applySettings(F.loadSettings({})))
    F.openSettings()
    press("Solo")
    press("Duplicate profile")
    local copyLabel
    for _, w in ipairs(frames) do
        if w.kind == "EditBox" and w.shown and w.textValue == "Custom 1" then copyLabel = w end
    end
    assert(copyLabel and #F.db.profiles == 2)
    copyLabel:SetText("Farming")
    press("Save")
    assert(F.db.profiles[3].label == "Farming" and F.db.profiles[3].rules ~= F.db.profiles[1].rules)
    assert(F.loadSettings(ForeverPetModesDB).profiles[3].label == "Farming")
    for _, action in ipairs({"Cancel", "Save"}) do
        F.openSettings()
        press("Farming")
        press("Remove profile")
        press(action)
        assert(#F.db.profiles == (action == "Cancel" and 3 or 2))
    end
end)
test("pinned ability selection persists, follows trained ranks and can be cleared without that pet", function()
    slots[1] = { "Bite", 132127, false, false, true, true, 17253 }
    F.openSettings()
    press("Pet controls")
    choose("Ability indicators", "Pinned abilities")
    assert(not settingsButton("Knurren (always shown)").enabled)
    press("Bite (pin)")
    press("Save")
    local saved = F.loadSettings(ForeverPetModesDB)
    assert(saved.indicatorMode == "Pinned abilities" and saved.pinnedAbilities[17253])
    slots[1][7] = 17254
    slots[3] = { "Claw", 123, false, false, true, false, 111 }
    local rows = F.indicatorRows(F.readPet())
    assert(#rows == 2 and rows[1].growl and rows[2].id == 17254)
    slots[1] = nil
    F.openSettings()
    press("Pet controls")
    press("Bite (pinned)")
    press("Save")
    assert(#F.indicatorRows(F.readPet()) == 1 and next(F.db.pinnedAbilities) == nil)
    local repaired = F.loadSettings({pinnedAbilities={bad=true, [17253]=true, [10]=false}})
    assert(repaired.pinnedAbilities[17253] and not repaired.pinnedAbilities.bad and repaired.pinnedAbilities[10] == nil)
end)
test("happiness follows the pet and omits unavailable or restricted values", function()
    local value, hunterPet = 1, true
    C_PetInfo = { GetPetHappiness=function() return value end }
    HasPetUI = function() return true, hunterPet end
    local atlases = {"UI-PetMad", "UI-PetNeutral", "UI-PetHappiness"}
    local icon = F.panel.moodIcon
    for n, label in ipairs({"Unhappy", "Content", "Happy"}) do
        value = n
        event("UNIT_HAPPINESS", "pet")
        flush()
        assert(icon.shown and icon.texture.atlas == atlases[n])
        assert(not F.panel.status:GetText():find(label, 1, true))
        icon.scripts.OnEnter(icon)
        assert(icon.details.title:GetText() == "Ash" and icon.details.bond.mood:GetText():find(atlases[n] .. ":14:14|a " .. label, 1, true))
    end
    F.db.showHappiness = false
    F.refresh()
    assert(not icon.shown and not icon.details:IsShown())
    F.db.showHappiness = true
    value = secret
    assert(F.refresh().happiness == nil and icon.shown and icon.info.shown and not icon.texture.shown)
    value, hunterPet = 2, false
    assert(F.readPet().happiness == nil)
    hunterPet = true
    exists = false
    assert(F.readPet().happiness == nil)
    exists = true
end)
test("minimap hover reads live matches, pins, custom state and missing pets with the panel hidden", function()
    local d = F.copy(F.db)
    d.showMinimap, d.panelHidden = true, true
    assert(F.applySettings(d))
    assert(F.panel.condition == "hide")
    local lines = {}
    function GameTooltip:AddLine(line) lines[#lines+1] = line end
    function GameTooltip:IsOwned(w) return w == F.minimapButton end
    local s = F.readPet()
    local growl = F.resolve(s, 2649)
    assert(growl)
    local p = F.db.profiles[1]
    p.stance, p.rules = s.stance, { {id=2649, on=growl.on} }
    F.minimapButton.scripts.OnEnter(F.minimapButton)
    assert(table.concat(lines, " "):find(p.label, 1, true))
    assert(table.concat(lines, " "):find("|A:UI-PetNeutral:16:16|a Happiness: Content", 1, true))
    assert(not table.concat(lines, " "):find("Claw", 1, true))
    lines = {}
    for _, profile in ipairs(F.db.profiles) do profile.stance = "Aggressive" end
    F.refresh()
    assert(table.concat(lines, " "):find("Custom", 1, true))
    exists, lines = false, {}
    F.refresh()
    assert(lines[1] == "Summon a pet.")
    exists = true
    GameTooltip.IsOwned = nil
end)
test("recall is an independent opt-in hardware action with a fixed living-pet guard", function()
    local d = F.copy(F.db)
    d.showRecall, d.panelHidden = true, false
    assert(F.applySettings(d))
    local b = F.panel.commands[2]
    assert(b.shown and b.protected and b.attributes["*type1"] == "macro")
    assert(b.attributes["*macrotext1"] == "/petfollow [@pet,exists,nodead]")
    assert(not b.scripts.PreClick and not b.scripts.PostClick and not b.scripts.OnClick)
    combat = true
    F.refresh()
    assert(b.attributes["*macrotext1"] == "/petfollow [@pet,exists,nodead]")
    combat = false
    d.showRecall = false
    assert(F.applySettings(d) and not b.shown)
end)
test("the pet badge leads the command column and the profile footer stays in place", function()
    local d = F.copy(F.db)
    d.showHappiness = true
    for _, vertical in ipairs({false, true}) do
        for _, icons in ipairs({false, true}) do
            d.vertical, d.commandIcons, d.showRecall = vertical, icons, false
            assert(F.applySettings(d))
            local footerY = F.panel.footer.lastPoint[3]
            d.showRecall = true
            assert(F.applySettings(d))
            local recall = F.panel.commands[2]
            assert(recall.shown and recall.layoutHeight == d.height)
            assert(F.panel.footer.lastPoint[3] == footerY and recall.text.shown == not icons)
            for _, button in ipairs(frames) do
                if button.profile and button.shown then
                    assert(button.lastPoint[2] + button.layoutWidth < recall.lastPoint[2])
                    if button.profile == d.profiles[1] then assert(button.lastPoint[3] == F.panel.moodIcon.lastPoint[3]) end
                end
            end
            assert(recall.lastPoint[2] + recall.layoutWidth <= F.panel.layoutWidth - F.panelMetrics.padding)
            assert(F.panel.moodIcon.lastPoint[2] + F.panel.moodIcon.layoutWidth <= F.panel.layoutWidth - F.panelMetrics.padding)
        end
    end
    assert(F.panel.moodIcon.lastPoint[1] == "TOPLEFT")
    assert(F.panel.status.lastPoint[2] == 4)
    d.showHappiness = false
    assert(F.applySettings(d) and F.panel.status.lastPoint[2] == 4)
end)
test("Follow and profiles use the configured border thickness", function()
    local d = F.copy(F.db)
    d.showRecall, d.height = true, 20
    for _, border in ipairs({0, 2, 6}) do
        d.border = border
        assert(F.applySettings(d))
        for _, button in ipairs(frames) do
            if button.shown and (button.profile or button == F.panel.commands[2]) then
                local corner = button.fill.lastPoint
                assert(corner[1] == "BOTTOMRIGHT" and corner[2] == -border and corner[3] == border)
            end
        end
        assert(F.panel.commands[2].icon.layoutHeight <= d.height - 2 * border)
    end
end)
test("border insets use whole screen pixels after zoom, UI scale and resolution changes", function()
    local d = F.copy(F.db)
    d.scale, d.border, d.showRecall = 1.2, 2, true
    uiScale, unitsPerPixel = 0.8, 0.75
    assert(F.applySettings(d))
    local function check(expectedPixels)
        for _, b in ipairs(frames) do
            if b.shown and (b.profile or b == F.panel.commands[2]) then
                local corner = b.fill.lastPoint
                local pixelsPerUnit = d.scale * uiScale / unitsPerPixel
                assert(math.abs(-corner[2] * pixelsPerUnit - expectedPixels) < 0.00001)
                assert(corner[3] == -corner[2])
            end
        end
    end
    check(3)
    uiScale = 0.7
    event("UI_SCALE_CHANGED")
    check(2)
    unitsPerPixel = 0.55
    event("DISPLAY_SIZE_CHANGED")
    check(3)
    d.border = 0
    assert(F.applySettings(d))
    check(0)
    uiScale, unitsPerPixel = 1, 1
end)
test("the header switches to the compact strip and restores the full panel", function()
    local d = F.loadSettings({})
    d.showHappiness, d.showRecall = true, true
    assert(F.applySettings(d))
    local p = F.panel
    local width, height = p.layoutWidth, p.layoutHeight
    local left = p.lastPoint[4] - width / 2
    assert(p.settingsButton.shown and p.mantle.bear.shown and p.stanceControl.shown)
    assert(p.moodIcon.lastPoint[2] == p.commands[1].lastPoint[2])
    F.openSettings()
    p.viewToggle.scripts.OnClick()
    assert(p.compact and p.layoutHeight < height and p.layoutWidth / p.layoutHeight > 4)
    assert(p.lastPoint[4] - p.layoutWidth / 2 == left)
    assert(p.moodIcon.shown and p.chips[1].shown and not p.chips[1].text.shown)
    assert(not p.commands[2].shown and not p.status.shown and not p.stanceControl.shown)
    assert(not p.mantle.bear.shown and not p.settingsButton.shown and not p.resizeGrip.shown)
    assert(p.compactSkillsX >= p.moodIcon.lastPoint[2] + p.moodIcon.layoutWidth)
    assert(p.compactSkillsX + p.compactSkillsWidth < p.layoutWidth - p.viewToggle.layoutWidth)
    press("Save")
    assert(F.applySettings(F.loadSettings(ForeverPetModesDB)) and F.db.petControlsCollapsed)
    combat = true
    p.viewToggle.scripts.OnClick()
    assert(p.compact)
    combat = false
    p.viewToggle.scripts.OnClick()
    assert(not p.compact and p.layoutWidth == width and p.layoutHeight == height)
    assert(p.moodIcon.shown and p.commands[2].shown and p.stanceControl.shown and p.chips[1].text.shown)
end)
test("the compact paw gutter stays usable separately from the expand button", function()
    local p = F.panel
    for _, locked in ipairs({false, true}) do
        local d = F.loadSettings({})
        d.title, d.locked, d.petControlsCollapsed = false, locked, true
        assert(F.applySettings(d))
        assert(p.dragStrip.shown == not locked and p.dragStrip.layoutWidth >= 20)
        assert(p.viewToggle.shown and p.viewToggle.lastPoint[1] == "TOPRIGHT" and not p.title.shown)
        assert(p.crest.lastPoint[2] == p.bg and p.crest.layoutWidth <= p.dragStrip.layoutWidth)
        assert(p.crest.layoutWidth == p.crest.layoutHeight and p.crest.layoutWidth > 19)
    end
end)
test("the compact gold rails start under the paw and leave the full drag and hawk anchors intact", function()
    local p, original = F.panel, F.indicatorRows
    F.indicatorRows = function() return {{name="Growl", rules={}}, {name="Claw", rules={}}} end
    local d = F.loadSettings({width=95, petControlsCollapsed=true, showIdleHawks=true, opacity=0.75})
    assert(F.applySettings(d))
    local body, seal = p.compactBody, p.crest
    assert(body.shown and p.bg.alpha == 0 and body.alpha == d.opacity and seal.alpha == d.opacity)
    assert(body.lastPoint[2] == p.bg and body.lastPoint[4] == seal.lastPoint[4])
    local inset = -body.lastPoint[5]
    assert(inset > 0 and inset < F.panelMetrics.padding)
    assert(seal.layoutHeight > p.layoutHeight - 2 * inset)
    assert(p.dragStrip.layoutHeight == p.layoutHeight and p.dragStrip.layoutWidth == p.leftGutter)
    assert(p.hawkTracker.badge.lastPoint[2] == p.bg)
    F.togglePetControls()
    assert(not body.shown and not seal.shown and p.bg.alpha == d.opacity)
    d.petControlsCollapsed, d.opacity = true, 0
    assert(F.applySettings(d))
    assert(p.bg.alpha == 0 and body.alpha == 0 and seal.alpha == 0 and p.dragStrip.shown)
    F.indicatorRows = original
    assert(F.applySettings(F.loadSettings({})))
end)
test("custom pet card shows live identity, vitals, loyalty, diet and every autocast", function()
    local d = F.loadSettings({})
    d.indicatorMode = "Pinned abilities"
    assert(F.applySettings(d))
    local icon = F.panel.moodIcon
    local card = icon.details
    local oldFood, oldLoyalty = C_PetInfo.GetPetFoodTypes, C_PetInfo.GetPetLoyalty
    C_PetInfo.GetPetLoyalty = function() return "Faithful" end
    C_PetInfo.GetPetFoodTypes = function() return {"Meat", "Fish"} end
    local previousTooltip = GameTooltip:GetText()
    icon.scripts.OnEnter(icon)
    assert(card.kind == "Frame" and card:GetParent() == UIParent and card.lastPoint[2] == F.panel)
    assert(card:IsShown() and card.title:GetText() == "Ash" and card.identity:GetText() == "Level 32  ·  Cat")
    assert(card.summary:GetText():find(icon.state.stance, 1, true))
    assert(-card.title.lastPoint[3] > card.crest.layoutHeight and card.meterTop > -card.summary.lastPoint[3] + 12)
    assert(card.crest.layoutWidth == card.crest.layoutHeight and card.crest.lastPoint[1] == "TOP")
    assert(card.crest.mask and card.crest.texCoords[2] < 0.5 and card.crest.texCoords[4] < 200 / 512)
    local left, right = card.leftBranch, card.rightBranch
    assert(left.lastPoint[2] + left.layoutWidth == right.lastPoint[2])
    assert(right.lastPoint[2] + right.layoutWidth == card.layoutWidth - left.lastPoint[2])
    assert(right.texCoords[1] == 1 and right.texCoords[2] == 0)
    assert(card.health.amount:GetText() == "334 / 500" and card.health.bar.value == 334)
    assert(card.power.name:GetText() == "Focus" and card.power.amount:GetText() == "65 / 100")
    assert(card.bond.loyalty:GetText() == "Faithful" and card.diet:GetText() == "Meat, Fish")
    assert(card.autocast:IsShown() and card.footer:IsShown())
    local found
    for _,row in ipairs(card.abilities) do
        if row.shown and row.name:GetText()=="Claw" then found = row.value:GetText() end
    end
    assert(found == "OFF" and GameTooltip:GetText() == previousTooltip)
    local getHealth, getPower = UnitHealth, UnitPower
    UnitHealth, UnitPower = function() return secret end, function() return secret end
    C_PetInfo.GetPetFoodTypes = function() return secret end
    C_PetInfo.GetPetLoyalty = function() return secret end
    icon.scripts.OnEnter(icon)
    assert(card.health.shown and card.health.amount.nativeNumbers[1] == secret and not card.power.shown)
    UnitHealth = function() return nil end
    icon.scripts.OnEnter(icon)
    assert(not card.health.shown)
    assert(not card.bond.loyalty.shown and not card.diet.shown and not card.dietHeading.shown)
    UnitHealth, UnitPower = getHealth, getPower
    exists = false
    F.refresh()
    icon.scripts.OnEnter(icon)
    assert(icon.info.shown and card.summary:GetText() == "Summon a pet." and card.title:GetText() == "Pet details")
    assert(not card.autocast.shown and not card.bond.shown and not card.identity.shown)
    for _,row in ipairs(card.abilities) do assert(not row.shown) end
    icon.scripts.OnLeave(icon)
    assert(not card:IsShown())
    exists = true
    C_PetInfo.GetPetFoodTypes, C_PetInfo.GetPetLoyalty = oldFood, oldLoyalty
end)
test("hover card reuses its rows and refreshes vitals without rescanning skills or the portrait", function()
    local icon = F.panel.moodIcon
    local card = icon.details
    local oldXP, oldPortrait, oldFood, oldOverlay = GetPetExperience, SetPortraitTexture, C_PetInfo.GetPetFoodTypes, F.training.lessonText
    local oldHealth, oldMax, oldPercent = UnitHealth, UnitHealthMax, UnitHealthPercent
    local xp, portraits, foodReads = 8128, 0, 0
    SetPortraitTexture = function(tex, unit)
        if tex == card.portrait then assert(unit == "pet") portraits = portraits + 1 end
    end
    GetPetExperience = function() return xp, 16775 end
    C_PetInfo.GetPetFoodTypes = function() foodReads = foodReads + 1 return {"Meat","Fish"} end
    for _, compact in ipairs({false,true}) do
        local d = F.loadSettings({})
        d.petControlsCollapsed, d.showPetNumbers = compact, false
        assert(F.applySettings(d))
        flush()
        F.training.lessonText = "Practice Claw 4"
        icon.scripts.OnEnter(icon)
        assert(card.lesson.shown and card.lesson:GetText() == "Practice Claw 4")
        assert(card.xp.shown and card.xp.bar.value == xp and card.xp.bar.maximum == 16775)
        local beforePortrait, beforeFood, beforeFrames = portraits, foodReads, #frames
        local row, beforeHeight = card.abilities[1], card.layoutHeight
        xp = xp + 50
        event("UNIT_PET_EXPERIENCE", "player")
        event("UNIT_POWER_UPDATE", "pet")
        flush()
        assert(card.xp.bar.value == xp and card.abilities[1] == row and #frames == beforeFrames)
        assert(portraits == beforePortrait and foodReads == beforeFood)
        local originalMeasure = card.health.amount.GetUnboundedStringWidth
        card.health.amount.GetUnboundedStringWidth = function() error("Measured protected text") end
        UnitHealth, UnitHealthMax, UnitHealthPercent = function() return secret end, function() return secret end, function() return secret end
        combat = true
        event("PLAYER_REGEN_DISABLED")
        flush()
        assert(card.health.amount.nativeNumbers[2] == secret and card.health.bar.value == secret)
        assert(not card.lesson.shown and card.hint:GetText():find("after combat"))
        UnitHealth, UnitHealthMax, UnitHealthPercent = oldHealth, oldMax, oldPercent
        card.health.amount.GetUnboundedStringWidth = originalMeasure
        combat = false
        local saved = xp
        xp = secret
        event("UNIT_PET_EXPERIENCE", "player")
        flush()
        assert(not card.xp.shown and card.layoutHeight < beforeHeight)
        icon.scripts.OnHide(icon)
        assert(not card.shown)
        xp = saved
    end
    GetPetExperience, SetPortraitTexture, C_PetInfo.GetPetFoodTypes, F.training.lessonText = oldXP, oldPortrait, oldFood, oldOverlay
    assert(F.applySettings(F.loadSettings({})))
end)
test("the pet card fits short and wrapped skill names, absent pins, and long diets without overlap", function()
    local icon = F.panel.moodIcon
    local card = icon.details
    local originalSlots, originalDiet, originalLoyalty = slots, C_PetInfo.GetPetFoodTypes, C_PetInfo.GetPetLoyalty
    local oldHeight = card.diet.GetStringHeight
    card.diet.GetStringHeight = function() return 41 end
    C_PetInfo.GetPetFoodTypes = function() return {"Meat", "Fish", secret, "Cheese", "Bread", "Fungus", "Fruit"} end
    C_PetInfo.GetPetLoyalty = function() return "Best Friend" end
    slots = {{"Growl",1,false,false,true,true,2649},{"Claw",2,false,false,true,false,16827},
        {"Demoralizing Screech",3,false,false,true,true,42},{"PET_MODE_DEFENSIVE",nil,true,true}}
    local d = F.loadSettings({})
    d.pinnedAbilities = {[17253]=true}
    assert(F.applySettings(d))
    icon.scripts.OnEnter(icon)
    local function top(row) return -row.lastPoint[3] end
    local function bottom(row) return top(row) + row.layoutHeight end
    assert(card.summary:GetText():find("Solo") and card.summary:GetText():find("Defensive"))
    assert(card.bond.divider.shown and card.bond.loyalty:GetText() == "Best Friend")
    local a, b, c, e = unpack(card.abilities)
    assert(b.name:GetText()=="Bite" and b.value:GetText()=="Unavailable" and c.value:GetText()=="OFF")
    assert(e.layoutWidth == card.autocast.layoutWidth and top(e) >= bottom(c))
    assert(top(card.dietHeading) >= bottom(e))
    assert(card.diet:GetText()=="Meat, Fish, Cheese, Bread, Fungus, Fruit")
    assert(top(card.footer) >= top(card.diet) + 41 and bottom(card.footer) < card.layoutHeight)
    d.pinnedAbilities = {}
    slots[3] = nil
    assert(F.applySettings(d))
    assert(a.shown and b.shown and not c.shown and not e.shown)
    assert(a.layoutWidth == b.layoutWidth and top(a)==top(b) and a.lastPoint[2]+a.layoutWidth<b.lastPoint[2])
    assert(a.value:GetText()=="ON" and b.value:GetText()=="OFF")
    playerClass = "WARLOCK"
    icon.scripts.OnEnter(icon)
    assert(not card.footer.shown)
    playerClass = "HUNTER"
    icon.scripts.OnLeave(icon)
    slots, C_PetInfo.GetPetFoodTypes, C_PetInfo.GetPetLoyalty = originalSlots, originalDiet, originalLoyalty
    card.diet.GetStringHeight = oldHeight
    assert(F.applySettings(F.loadSettings({})))
end)
test("pet card chooses a free side and shrinks only on constrained screens", function()
    local p = F.panel
    local icon, card = p.moodIcon, p.moodIcon.details
    local getW, getH, getScale = UIParent.GetWidth, UIParent.GetHeight, p.GetEffectiveScale
    local getL, getR, getTop, getBottom = p.GetLeft, p.GetRight, p.GetTop, p.GetBottom
    local w,h,x,y,scale = 1200,800,10,600,1
    UIParent.GetWidth,UIParent.GetHeight = function() return w end,function() return h end
    p.GetEffectiveScale = function() return scale end
    p.GetLeft,p.GetRight = function() return x end,function() return x+440 end
    p.GetTop,p.GetBottom = function() return y end,function() return y-140 end
    local function check(point)
        icon.scripts.OnEnter(icon)
        assert(card.lastPoint[1]==point and card.lastPoint[2]==p and card.scale==1)
    end
    check("TOPLEFT")
    x,scale = 420,1.35
    check("TOPRIGHT")
    w,x,scale,y = 560,60,1,200
    check("BOTTOM")
    y = 790
    check("TOP")
    w,h = 230,180
    icon.scripts.OnEnter(icon)
    assert(card.scale*card.layoutWidth<=w and card.scale*card.layoutHeight<=h)
    icon.scripts.OnLeave(icon)
    UIParent.GetWidth,UIParent.GetHeight,p.GetEffectiveScale = getW,getH,getScale
    p.GetLeft,p.GetRight,p.GetTop,p.GetBottom = getL,getR,getTop,getBottom
end)
test("pet badge fits both lines inside the face height and refreshes identity without hover", function()
    local d = F.loadSettings({})
    assert(F.applySettings(d))
    local badge = F.panel.moodIcon
    local face = badge.texture
    local name, level = badge.petName, badge.petLevel
    assert(name.lastPoint[2] == face.layoutWidth + F.panelMetrics.gap)
    assert(name.lastPoint[2] == level.lastPoint[2] and name.lastPoint[3] == 0)
    assert(-level.lastPoint[3] == name.layoutHeight)
    assert(name.layoutHeight + level.layoutHeight == face.layoutHeight and badge.layoutHeight == face.layoutHeight)
    assert(name.lastPoint[2] + name.layoutWidth + F.panelMetrics.gap + badge.health.layoutWidth == badge.layoutWidth)
    assert(badge.health.lastPoint[2] == name and badge.xp.lastPoint[2] == level)
    assert(name.layoutWidth == level.layoutWidth and badge.health.layoutWidth >= 98)
    assert(badge.health.layoutHeight == 14 and badge.health.layoutHeight <= level.layoutHeight)
    local newName, newLevel = "Bear", 29
    local oldName, oldLevel = UnitName, UnitLevel
    UnitName = function() return newName end
    UnitLevel = function() return newLevel end
    event("UNIT_NAME_UPDATE", "pet")
    flush()
    assert(name:GetText() == "Bear" and level:GetText() == "Lv. 29")
    newLevel = 30
    event("UNIT_LEVEL", "pet")
    flush()
    assert(level:GetText() == "Lv. 30")
    newName, newLevel = secret, -1
    F.refresh()
    assert(name:GetText() == "" and level:GetText() == "")
    UnitName, UnitLevel = oldName, oldLevel
    exists = false
    F.refresh()
    assert(name:GetText() == "" and level:GetText() == "")
    exists = true
end)
test("Follow mirrors the native slot binding through rebinds, moves and missing slots", function()
    local binds = { BONUSACTIONBUTTON2="CTRL-2", BONUSACTIONBUTTON7="SHIFT-F" }
    GetBindingKey = function(command) return binds[command] end
    GetBindingText = function(key, short)
        if key == "CTRL-2" then return short and "c-2" or "Ctrl+2" end
        assert(key == "SHIFT-F")
        return short and "s-F" or "Shift+F"
    end
    local old2, old7 = slots[2], slots[7]
    slots[2] = {"PET_ACTION_FOLLOW", "PET_FOLLOW_TEXTURE", true}
    local d = F.copy(F.db)
    d.showRecall = true
    assert(F.applySettings(d))
    local b = F.panel.commands[2]
    assert(b.text:GetText() == "Follow" and b.hotkey:GetText() == "c-2")
    b.scripts.OnEnter(b)
    assert(GameTooltip:GetText() == "Follow (Ctrl+2)")
    binds.BONUSACTIONBUTTON2 = nil
    event("UPDATE_BINDINGS")
    flush()
    assert(b.hotkey:GetText() == "" and not b.bindingText)
    slots[2], slots[7] = old2, {"PET_COMMAND_FOLLOW", "PET_FOLLOW_TEXTURE", true}
    event("PET_BAR_UPDATE")
    flush()
    assert(b.hotkey:GetText() == "s-F" and b.bindingText == "Shift+F")
    slots[7][2] = secret
    F.refresh()
    assert(b.hotkey:GetText() == "")
    slots[7] = old7
    F.refresh()
    assert(b.hotkey:GetText() == "" and b.attributes["*macrotext1"] == "/petfollow [@pet,exists,nodead]")
end)
test("the three secure command buttons follow native bindings and allow explicit addon shortcuts", function()
    local d = F.loadSettings({})
    assert(F.applySettings(d))
    local old1, old7 = slots[1], slots[7]
    slots[1] = {"PET_ACTION_ATTACK", "PET_ATTACK_TEXTURE", true}
    slots[7] = {"PET_ACTION_WAIT", "PET_WAIT_TEXTURE", true}
    local keys = {BONUSACTIONBUTTON1="CTRL-1", BONUSACTIONBUTTON7="CTRL-7", ["CLICK ForeverPetModesFollow:LeftButton"]="F6"}
    GetBindingKey = function(command) return keys[command] end
    GetBindingText = function(key) return key end
    F.refresh()
    local attack, follow, stay = unpack(F.panel.commands)
    assert(attack.globalName == "ForeverPetModesAttack" and stay.globalName == "ForeverPetModesStay")
    assert(attack.hotkey:GetText() == "CTRL-1" and stay.hotkey:GetText() == "CTRL-7" and follow.hotkey:GetText() == "F6")
    assert(attack.attributes["*macrotext1"] == "/petattack [@target,harm,nodead,pet]")
    assert(stay.attributes["*macrotext1"] == "/petstay [@pet,exists,nodead]")
    assert(attack.lastPoint[2] < follow.lastPoint[2] and follow.lastPoint[2] < stay.lastPoint[2])
    slots[1], slots[7] = old1, old7
end)
test("the badge health bar updates on pet health events and clears for unreadable health", function()
    local bar = F.panel.moodIcon.health
    local original = UnitHealthPercent
    UnitHealthPercent = function() return 0.38 end
    event("UNIT_HEALTH", "pet")
    flush()
    assert(bar.shown and bar.minimum == 0 and bar.maximum == 1 and bar.value == 0.38)
    UnitHealthPercent = function() return secret end
    F.refresh()
    assert(bar.shown and bar.value == secret)
    exists = false
    F.refresh()
    assert(not bar.shown)
    exists = true
    UnitHealthPercent = original
end)
test("learned care spells use secure contextual visibility and refresh when trained", function()
    local names = {[883]="Call Pet", [982]="Revive Pet", [136]="Mend Pet", [6991]="Feed Pet"}
    local learned = {[883]=true, [982]=true, [6991]=true}
    local original = C_Spell.GetSpellName
    C_Spell.GetSpellName = function(id) return names[id] or original(id) end
    C_SpellBook.IsSpellKnown = function(id) return learned[id] end
    event("SPELLS_CHANGED")
    local primary, feed, revive = unpack(F.panel.care)
    assert(F.panel.careRow.shown and primary.careMacro == "/cast [@pet,exists,dead] Revive Pet; [nopet] Call Pet")
    assert(revive.condition == "[nopet] show; hide")
    assert(primary.petcare == "[@pet,exists,dead] Revive; [nopet] Call; Pet care")
    assert(not feed.attributes["*type1"] and feed.scripts.PostClick == F.toggleFoodPicker)
    assert(feed.condition == "[@pet,exists,nodead,nocombat] show; hide")
    C_SpellBook.FindSpellBookSlotForSpell = function(spell) if spell == names[136] then return 12 end end
    event("SPELLS_CHANGED")
    assert(primary.careMacro == "/cast [@pet,exists,dead] Revive Pet; [@pet,exists,nodead] Mend Pet; [nopet] Call Pet")
    for _, caption in ipairs({"Mend", "Revive", "Call"}) do
        primary.scripts.OnAttributeChanged(primary, "state-petcare", caption)
        assert(primary.text:GetText() == caption)
    end
    combat = true
    event("SPELLS_CHANGED")
    combat = false
    local d = F.copy(F.db)
    d.showCare = false
    assert(F.applySettings(d) and not F.panel.careRow.shown and not feed.attributes["*type1"])
    C_Spell.GetSpellName = original
    C_SpellBook.IsSpellKnown = function() return false end
    C_SpellBook.FindSpellBookSlotForSpell = function() end
end)
test("favorite keybindings migrate, reassign and release their old actions", function()
    local d = F.loadSettings({profiles={{label="Solo"}, {label="Dungeon"}, {label="Raid"}}})
    assert(d.profiles[1].favorite == "1" and d.profiles[2].favorite == "2" and d.profiles[3].favorite == "None")
    assert(F.applySettings(d))
    F.openSettings()
    press("Raid")
    press("Advanced")
    choose("Keybinding favorite", "1")
    press("Save")
    assert(F.db.profiles[3].favorite == "1" and F.db.profiles[1].favorite == "None")
    local button
    for _, b in ipairs(frames) do if b.globalName == "ForeverPetModesFavorite1" then button = b end end
    assert(button and button.profile == F.db.profiles[3])
    button.scripts.PreClick(button)
    assert(button.attributes.macrotext1 and button.attributes.macrotext1:find("nocombat,nomod",1,true))
    F.openSettings()
    press("Raid")
    press("Remove profile")
    press("Save")
    assert(not button.profile and not button.shown and not button.attributes.type1)
    button.scripts.PreClick(button)
    button.scripts.PostClick(button)
    assert(not button.attributes.type1)
end)
test("compact profile rows share clickable seams and preserve explicit wider gaps", function()
    local d = F.loadSettings({})
    d.width, d.title = 75, false
    for i = 3, 6 do
        d.profiles[i] = F.copy(d.profiles[1])
        d.profiles[i].favorite = "None"
    end
    for _, spacing in ipairs({0, 4, 12}) do
        d.spacing = spacing
        assert(F.applySettings(d))
        local profileButtons = {}
        for _, b in ipairs(frames) do
            if b.shown and b.profile then profileButtons[b.profile] = b end
        end
        for i, profile in ipairs(d.profiles) do
            local b = profileButtons[profile]
            if i == 4 or i == 6 then
                assert(b.layoutWidth == d.width)
            else
                local nextButton = profileButtons[d.profiles[i + 1]]
                local gutter = nextButton.lastPoint[2] - b.lastPoint[2] - b.layoutWidth
                assert(gutter == (spacing <= F.panelMetrics.gap and 0 or spacing))
            end
        end
    end
end)
test("the compact player layout aligns identity, commands and care as rows are toggled", function()
    local m, p = F.panelMetrics, F.panel
    local d = F.loadSettings({})
    d.width, d.height, d.title, d.showCare = 75, 32, false, true
    local original = C_Spell.GetSpellName
    C_Spell.GetSpellName = function(id) return id == 136 and "Mend Pet" or original(id) end
    C_SpellBook.IsSpellKnown = function(id) return id == 136 end
    for _, badge in ipairs({true, false}) do
        for _, commands in ipairs({true, false}) do
            d.showHappiness, d.showRecall = badge, commands
            assert(F.applySettings(d))
            local top = p.dragStrip.layoutHeight
            if badge then
                assert(-p.moodIcon.lastPoint[3] == top)
                top = top + m.moodSize + m.gap
            end
            if commands then
                local attack = p.commands[1]
                assert(-attack.lastPoint[3] == top and attack.lastPoint[2] == p.careRow.lastPoint[2])
                assert(-attack.text.lastPoint[3] >= -attack.hotkey.lastPoint[3] + attack.hotkey.layoutHeight)
                top = top + d.height + m.gap
            end
            assert(p.careRow.shown and -p.careRow.lastPoint[3] == top)
            assert(p.petColumnBottom == top + p.careRow.layoutHeight)
            assert(p.careRow.layoutHeight >= 24 and p.layoutHeight >= p.petColumnBottom + m.padding)
        end
    end
    C_Spell.GetSpellName = original
    C_SpellBook.IsSpellKnown = function() return false end
end)
test("compact mode removes commands and care and honors badge visibility in every combination", function()
    local d = F.loadSettings({})
    local original, known = C_Spell.GetSpellName, C_SpellBook.IsSpellKnown
    C_Spell.GetSpellName = function(id) return id == 883 and "Call Pet" or original(id) end
    C_SpellBook.IsSpellKnown = function(id) return id == 883 end
    d.hideNoPet = true
    for _, care in ipairs({true, false}) do
        for _, commands in ipairs({true, false}) do
            for _, badge in ipairs({true, false}) do
                d.showCare, d.showRecall, d.showHappiness = care, commands, badge
                d.petControlsCollapsed = false
                assert(F.applySettings(d))
                local p = F.panel
                local height, width, footer = p.layoutHeight, p.layoutWidth, p.footer.layoutHeight
                assert((p.condition:find("[nopet] hide", 1, true) == nil) == care)
                d.petControlsCollapsed = true
                assert(F.applySettings(d))
                assert(p.layoutHeight < height and not p.careRow.shown and not p.commands[2].shown)
                assert(p.moodIcon.shown == badge and p.viewToggle.shown)
            end
        end
    end
    C_Spell.GetSpellName, C_SpellBook.IsSpellKnown = original, known
end)
test("context menus bind and unbind native, profile and shared care shortcuts", function()
    local d = F.loadSettings({})
    local original, known = C_Spell.GetSpellName, C_SpellBook.IsSpellKnown
    C_Spell.GetSpellName = function(id) return id == 136 and "Mend Pet" or original(id) end
    C_SpellBook.IsSpellKnown = function(id) return id == 136 end
    assert(F.applySettings(d))
    local owner = {["CTRL-2"]="BONUSACTIONBUTTON2", F8="OPENALLBAGS"}
    local saves, items = 0, {}
    GetBindingKey = function(action)
        local keys = {}
        for key, command in pairs(owner) do if command == action then keys[#keys+1] = key end end
        return unpack(keys)
    end
    GetBindingAction = function(key) return owner[key] or "" end
    GetBindingText = function(key) return key end
    SetBinding = function(key, action) assert(not combat) owner[key] = action return true end
    GetCurrentBindingSet = function() return 2 end
    SaveBindings = function(set) assert(set == 2) saves = saves + 1 end
    GetConvertedKeyOrButton = function(key) return key end
    IsKeyPressIgnoredForBinding = function(key) return key == "LSHIFT" end
    CreateKeyChordStringUsingMetaKeyState = function(key) return key end
    MenuUtil = {CreateContextMenu=function(button, populate)
        items = {}
        local menu = {CreateTitle=function(_, title) items[title]=true end}
        function menu:CreateButton(label, fn)
            local item = widget("Button")
            item.click = fn
            items[label] = item
            return item
        end
        populate(button, menu)
    end}
    local follow = F.panel.commands[2]
    local old = slots[2]
    slots[2] = {"PET_ACTION_FOLLOW", "PET_FOLLOW_TEXTURE", true}
    local function menu(button) button.scripts.OnMouseUp(button, "RightButton") end
    menu(follow)
    assert(items["Changes WoW pet bar slot 2"])
    items["Unbind CTRL-2"].click()
    assert(not owner["CTRL-2"] and saves == 1)
    menu(follow)
    items["Bind a key…"].click()
    local frame
    for _, f in ipairs(frames) do if f.prompt and f.replace then frame = f end end
    frame.scripts.OnKeyDown(frame, "F8")
    assert(frame.replace.shown and owner.F8 == "OPENALLBAGS")
    frame.replace.scripts.OnClick()
    assert(owner.F8 == "BONUSACTIONBUTTON2" and saves == 2)
    menu(follow)
    slots[2] = old
    items["Unbind F8"].click()
    assert(owner.F8 == "BONUSACTIONBUTTON2")
    local p = F.panel.care[1]
    menu(p)
    items["Bind a key…"].click()
    frame.scripts.OnKeyDown(frame, "F9")
    assert(owner.F9 == "CLICK ForeverPetModesPetCare:LeftButton")
    local profile
    for _, f in ipairs(frames) do if f.profile == d.profiles[1] then profile = f end end
    local serial = F.clickSerial
    profile.scripts.PreClick(profile, "RightButton")
    profile.scripts.PostClick(profile, "RightButton")
    assert(F.clickSerial == serial)
    menu(profile)
    items["Bind a key…"].click()
    frame.scripts.OnKeyDown(frame, "ESCAPE")
    assert(not frame.shown and saves == 3)
    menu(profile)
    items["Bind a key…"].click()
    frame.scripts.OnKeyDown(frame, "F10")
    assert(owner.F10 == profile.binding)
    menu(profile)
    combat = true
    items["Unbind F10"].click()
    combat = false
    assert(owner.F10 == profile.binding)
    d = F.copy(F.db)
    d.profiles[3] = F.copy(d.profiles[1])
    d.profiles[3].bindingID, d.profiles[3].favorite = nil, "None"
    assert(F.applySettings(d))
    local personal = "CLICK ForeverPetModesProfile" .. d.profiles[3].bindingID .. ":LeftButton"
    owner.F11 = personal
    d = F.copy(F.db)
    d.profiles[3].favorite = "3"
    assert(F.applySettings(d))
    local alias
    for _, b in ipairs(frames) do if b.binding == personal and b.profile == d.profiles[3] then alias = b end end
    assert(alias and alias.shown)
    d = F.copy(F.db)
    table.remove(d.profiles, 3)
    assert(F.applySettings(d) and not owner.F11 and not alias.profile and owner.F10 == profile.binding)
    C_Spell.GetSpellName, C_SpellBook.IsSpellKnown = original, known
end)
test("custom profile binding names survive reordering, reload and deletion of a neighbor", function()
    local d = F.loadSettings({profiles={{}, {}, {label="Raid"}, {label="Travel"}}})
    assert(F.applySettings(d))
    local travel = d.profiles[4].bindingID
    assert(travel ~= d.profiles[3].bindingID)
    table.remove(d.profiles, 3)
    d = F.loadSettings(d)
    assert(F.applySettings(d) and d.profiles[3].bindingID == travel)
    for _, f in ipairs(frames) do
        if f.profile == d.profiles[3] then
            assert(f.binding == "CLICK ForeverPetModesProfile" .. travel .. ":LeftButton")
            return
        end
    end
    error("custom profile button missing")
end)
test("pet XP fills below health, updates on player pet XP events and hides when unavailable", function()
    assert(F.applySettings(F.loadSettings({})))
    local badge = F.panel.moodIcon
    local current, required = 0, 600
    GetPetExperience = function() return current, required end
    event("UNIT_PET_EXPERIENCE", "player")
    flush()
    assert(badge.xp.shown and badge.xp.maximum == 600 and badge.xp.value == 0)
    assert(badge.xp.layoutWidth == badge.health.layoutWidth and badge.xp.lastPoint[2] == badge.petLevel)
    current = 250
    event("UNIT_PET_EXPERIENCE", "player")
    flush()
    assert(badge.xp.value == 250)
    required = 0
    F.refresh()
    assert(not badge.xp.shown and badge.health.shown)
    required = secret
    F.refresh()
    assert(not badge.xp.shown)
    GetPetExperience = nil
end)
test("the summon card replaces the full panel for an absent pet and respects every visibility filter", function()
    local d = F.loadSettings({})
    local original, known = C_Spell.GetSpellName, C_SpellBook.IsSpellKnown
    C_Spell.GetSpellName = function(id) return ({[883]="Call Pet", [982]="Revive Pet"})[id] or original(id) end
    C_SpellBook.IsSpellKnown = function() return true end
    d.hideNoPet, d.petControlsCollapsed = true, true
    assert(F.applySettings(d))
    local p, card = F.panel, F.panel.callCard
    -- The pet-existence condition keeps a present dead pet on the normal Revive panel.
    assert(p.condition == "[@pet,noexists] hide; show" and card.condition == "[@pet,noexists] show; hide")
    assert(card.layoutWidth < p.layoutWidth and card.layoutHeight == 44)
    assert(card.binding == p.care[1].binding and card.scripts.OnMouseUp)
    assert(card.attributes["*macrotext1"] == "/cast [mod:shift,@pet,noexists] Revive Pet; [@pet,noexists] Call Pet")
    d.hideCombat = true
    assert(F.applySettings(d) and card.condition == "[combat] hide; [@pet,noexists] show; hide")
    d.showMinimap, d.panelHidden = true, true
    assert(F.applySettings(d) and p.condition == "hide" and card.condition == "hide")
    d.panelHidden, d.instance = false, "inside"
    inside = false
    assert(F.applySettings(d) and card.condition == "hide")
    d.instance, d.showCare = "any", false
    assert(F.applySettings(d) and card.condition == "hide" and not card.attributes["*type1"])
    C_Spell.GetSpellName, C_SpellBook.IsSpellKnown = original, known
end)
test("summon card uses the current stable portrait and remembers this character's pet across dismissal", function()
    local card = F.panel.callCard
    local stable = {name="Bear", displayID=42, icon=10}
    local previousName = UnitName
    exists = false
    C_StableInfo = { GetStablePetInfo=function(slot) assert(slot == 1) return stable end }
    SetPortraitTextureFromCreatureDisplayID = function(texture, id) texture.portraitID = id end
    F.refreshCallCard()
    assert(card.text:GetText() == "Call Bear" and card.icon.portraitID == 42)
    stable = nil
    F.refreshCallCard()
    assert(card.text:GetText() == "Call Bear" and ForeverPetModesLastPet.displayID == 42)
    exists = true
    UnitName = function() return "Moss" end
    stable = {name="Bear", displayID=42}
    F.refreshCallCard()
    assert(card.text:GetText() == "Call Moss" and not ForeverPetModesLastPet.displayID)
    exists, stable, ForeverPetModesLastPet = false, nil, nil
    F.refreshCallCard()
    assert(card.text:GetText() == "Call Pet")
    UnitName, exists, C_StableInfo = previousName, true, nil
end)
test("spare height separates expanded status groups and yields to wrapping", function()
    local originalName, known, indicatorRows = C_Spell.GetSpellName, C_SpellBook.IsSpellKnown, F.indicatorRows
    C_Spell.GetSpellName = function(id) return id == 136 and "Mend Pet" or originalName(id) end
    C_SpellBook.IsSpellKnown = function(id) return id == 136 end
    local rows = {{name="Growl", spell={on=true}, rules={}}, {name="Claw", spell={on=true}, rules={}}}
    F.indicatorRows = function() return rows end
    local d = F.loadSettings({})
    d.title, d.width, d.height = false, 75, 32
    assert(F.applySettings(d))
    local p, m = F.panel, F.panelMetrics
    local height, inset = p.layoutHeight, p.statusInset
    assert(inset > 0 and p.status.lastPoint[3] == -inset)
    assert(p.abilities.lastPoint[2] == p.status and p.abilities.lastPoint[5] == -(m.gap + inset))
    assert(p.chips[1].parent == p.abilities and p.chips[1].y == p.chips[2].y)
    assert(height == p.petColumnBottom + m.gripSize)
    for i = 3, 8 do rows[i] = {name="Long ability name " .. i, spell={on=true}, rules={}} end
    F.refresh()
    assert(p.statusInset == 0 and p.layoutHeight > height)
    assert(p.chips[4].y == p.chips[3].y and p.chips[3].y - p.chips[1].y == m.gap + m.chipHeight)
    rows = {}
    F.refresh()
    assert(not p.chips[1].shown and p.layoutHeight == height)
    C_Spell.GetSpellName, C_SpellBook.IsSpellKnown, F.indicatorRows = originalName, known, indicatorRows
end)
test("Feed opens bag choices beneath the panel and targets only the selected edible stack", function()
    local d = F.loadSettings({})
    local spellName, known = C_Spell.GetSpellName, C_SpellBook.IsSpellKnown
    C_Spell.GetSpellName = function(id) return id == 6991 and "Feed Pet" or spellName(id) end
    C_SpellBook.IsSpellKnown = function(id) return id == 6991 end
    F.applySettings(d)
    local bag = {
        {itemID=100, stackCount=2, iconFileID=900},
        {itemID=101, stackCount=3, iconFileID=901},
        {itemID=100, stackCount=5, iconFileID=900},
        {itemID=102, stackCount=4, isLocked=true},
        {itemID=103, stackCount=1, iconFileID=903},
    }
    C_Container = {
        GetContainerNumSlots=function(id) return id == 0 and #bag or 0 end,
        GetContainerItemInfo=function(id, slot) return id == 0 and bag[slot] or nil end
    }
    C_PetInfo.CanPetEatItem = function(id) return id ~= 101 end
    GetCursorInfo = function() end
    SpellIsTargeting = function() return false end
    local p = F.panel
    function p:GetWidth() return self.layoutWidth end
    local feed = p.care[2]
    feed.scripts.PostClick(feed, "RightButton")
    assert(not p.foodPicker)
    feed.scripts.PostClick(feed, "LeftButton")
    local tray = p.foodPicker
    assert(tray.shown and tray.parent == feed and tray.lastPoint[2] == p and tray.lastPoint[3] == "BOTTOMLEFT")
    local first, second = unpack(tray.choices)
    assert(#tray.choices == 2 and first.food.id == 100 and first.count:GetText() == 7 and second.food.id == 103)
    assert(not feed.attributes["*type1"] and not first.attributes["*type1"])
    ForeverPetModesFavoriteFood=nil
    first.scripts.OnMouseDown(first)
    first.scripts.PreClick(first,"RightButton")
    assert(not first.attributes["*type1"] and ForeverPetModesFavoriteFood==100)
    first.scripts.PostClick(first,"RightButton")
    assert(first.star:IsShown() and not second.star:IsShown() and tray:IsShown())
    second.scripts.OnMouseDown(second)
    second.scripts.PreClick(second,"RightButton")
    second.scripts.PostClick(second,"RightButton")
    assert(not first.star:IsShown() and second.star:IsShown() and ForeverPetModesFavoriteFood==103)
    bag[1].itemID = 101
    first.scripts.PreClick(first)
    assert(not first.attributes["*type1"])
    first.scripts.PostClick(first)
    assert(tray.shown and first.food.slot == 3 and first.count:GetText() == 5)
    first.scripts.OnMouseDown(first)
    bag[3].itemID = 104
    tray.scripts.OnEvent(tray)
    flush()
    first.scripts.PreClick(first)
    assert(first.food.id == 104 and not first.attributes["*type1"] and second.star:IsShown())
    first.scripts.PreClick(first,"RightButton")
    assert(ForeverPetModesFavoriteFood==103)
    first.scripts.PostClick(first)
    combat = true
    first.scripts.PreClick(first)
    assert(not first.attributes["*type1"])
    combat = false
    second.scripts.PreClick(second)
    assert(second.attributes["*type1"] == "spell" and second.attributes["*spell1"] == 6991)
    assert(second.attributes["*target-bag1"] == 0 and second.attributes["*target-slot1"] == 5)
    second.scripts.PostClick(second)
    assert(not tray.shown and not second.attributes["*target-slot1"] and not second.attributes["*type1"])
    bag = {}
    feed.scripts.PostClick(feed, "LeftButton")
    assert(tray.message.shown and tray.message:GetText():find("No suitable food", 1, true))
    for i = 1, 45 do bag[i] = {itemID=i+200, stackCount=1, iconFileID=i} end
    tray.scripts.OnEvent(tray)
    flush()
    assert(tray.next.shown and tray.next.enabled)
    tray.next.scripts.OnClick()
    assert(tray.page == 2 and first.food.id > 201 and tray.prev.enabled)
    dead = true
    tray.scripts.OnEvent(tray)
    flush()
    assert(not tray.shown)
    dead = false
    C_Spell.GetSpellName, C_SpellBook.IsSpellKnown = spellName, known
end)
test("stance artwork and long skill names retain a distinct readable state", function()
    local p, rows = F.panel, F.indicatorRows
    PET_DEFENSIVE_TEXTURE = "Interface\\Icons\\Ability_Defend"
    F.indicatorRows = function() return {{name=string.rep("Growl", 30), id=2649, spell={on=false, icon=132270}, rules={}}} end
    F.paintIndicators(p, {stance="Defensive"}, {})
    local chip = p.chips[1]
    assert(p.status:GetText():find(PET_DEFENSIVE_TEXTURE, 1, true))
    assert(chip.layoutWidth <= p.contentWidth and chip.text.layoutWidth < chip.layoutWidth)
    assert(chip.value:GetText() == "OFF" and chip.value.lastPoint[1] == "RIGHT")
    F.indicatorRows, PET_DEFENSIVE_TEXTURE = rows, nil
end)
test("skills form equal columns and preserve name or icon and state in each display mode", function()
    local original = F.indicatorRows
    local rows = {}
    for i, name in ipairs({"Growl", "Claw", "Dash", "Prowl", "Long ability name"}) do
        rows[i] = {name=name, id=i, spell={on=i % 2 == 1}, rules={}}
    end
    F.indicatorRows = function() return rows end
    local d = F.loadSettings({})
    local p, gap = F.panel, F.panelMetrics.gap
    local function check(mode, buttonWidth, columns)
        d.skillDisplay, d.width = mode, buttonWidth
        assert(F.applySettings(d))
        local width = p.chips[1].layoutWidth
        for i, row in ipairs(rows) do
            local chip = p.chips[i]
            assert(chip.layoutWidth == width and chip.x + width <= p.contentWidth + 0.001)
            assert(chip.x == ((i - 1) % columns) * (width + gap))
            assert(chip.y == math.floor((i - 1) / columns) * (F.panelMetrics.chipHeight + gap))
            assert(chip.text.shown == (mode ~= "Icon only") and chip.icon.shown == (mode ~= "Name only"))
            assert(chip.value:GetText() == (row.spell.on and "ON" or "OFF"))
        end
    end
    check("Icon and name", 75, 2)
    check("Icon and name", 150, 4)
    check("Icon only", 75, 3)
    check("Name only", 100, 3)
    rows[2].spell = nil
    F.refresh()
    assert(p.chips[2].value:GetText() == "Unavailable" and p.chips[1].width == p.chips[2].width)
    F.indicatorRows = original
end)
test("skill display choices save, cancel and default to both for old or invalid settings", function()
    for _, invalid in ipairs({false, "", "Neither"}) do
        assert(F.loadSettings({skillDisplay=invalid}).skillDisplay == "Icon and name")
    end
    assert(F.applySettings(F.loadSettings({})))
    F.openSettings()
    press("Pet controls")
    choose("Skill display", "Icon only")
    press("Save")
    assert(F.loadSettings(ForeverPetModesDB).skillDisplay == "Icon only")
    F.openSettings()
    press("Pet controls")
    choose("Skill display", "Name only")
    press("Cancel")
    assert(F.db.skillDisplay == "Icon only")
    F.openSettings()
    press("Pet controls")
    choose("Skill display", "Name only")
    press("Save")
    assert(F.loadSettings(ForeverPetModesDB).skillDisplay == "Name only")
end)
-- Compare the displayed portion of the atlas against its actual source aspect.
local function checkBearProportions(art)
    local u1, u2, v1, v2 = unpack(art.texCoords)
    local fraction = (u2 - u1) / (248 / 512)
    assert(math.abs(u2 - 508 / 512) < 0.0001 and v1 == 0 and v2 == 1)
    assert(fraction >= 0.6999 and fraction <= 1.0001)
    assert(math.abs(art.layoutWidth / art.layoutHeight - fraction * 714 / 770) < 0.001)
    return fraction
end
test("resize grip preserves the top left, reflows skills and saves size across folding and reload", function()
    local d = F.loadSettings({})
    d.width, d.height, d.title, d.scale = 75, 32, false, 1.25
    local original = F.indicatorRows
    F.indicatorRows = function() return {{name="Growl", rules={}}, {name="Claw", rules={}}, {name="Bite", rules={}}} end
    assert(F.applySettings(d))
    local p, grip = F.panel, F.panel.resizeGrip
    function p:GetLeft() return 125 end
    function p:GetTop() return 540 end
    function p:GetWidth() return self.layoutWidth end
    function p:GetHeight() return self.layoutHeight end
    function UIParent:GetEffectiveScale() return 1 end
    function UIParent:GetLeft() return 0 end
    function UIParent:GetRight() return 1200 end
    function UIParent:GetTop() return 800 end
    function UIParent:GetBottom() return 0 end
    local w, h, col = p.layoutWidth, p.layoutHeight, p.contentWidth
    local normalArt = p.mantle.bear.layoutHeight
    assert(p.chips[2].y > 0 and grip.shown)
    cursorX, cursorY = 500, 500
    grip.scripts.OnDragStart(grip)
    cursorX, cursorY = 750, 425
    grip.scripts.OnUpdate(grip, 0.05)
    assert(p.layoutWidth == w + 200 and p.layoutHeight == h + 60)
    local resizedArt = p.mantle.bear.layoutHeight
    assert(resizedArt > normalArt)
    checkBearProportions(p.mantle.bear)
    assert(p.chips[2].y == 0 and p.contentWidth == col + 200)
    assert(d.position.point == "TOPLEFT" and d.position.relative == "TOPLEFT")
    assert(d.position.x == 125 and d.position.y == -100)
    grip.scripts.OnDragStop(grip)
    assert(not grip.scripts.OnUpdate)
    F.togglePetControls()
    assert(p.layoutHeight < h + 60 and not p.resizeGrip.shown and not p.mantle.bear.shown)
    assert(F.applySettings(F.loadSettings(ForeverPetModesDB)))
    assert(F.db.columnWidth == col + 200 and F.db.minPanelHeight == h + 60)
    F.togglePetControls()
    assert(p.layoutHeight == h + 60 and p.contentWidth == col + 200)
    assert(p.mantle.bear.shown and p.mantle.bear.layoutHeight == resizedArt)
    grip.scripts.OnClick(grip, "RightButton")
    assert(p.contentWidth == col and p.layoutHeight == h and p.mantle.bear.layoutHeight == normalArt)
    grip.scripts.OnDragStart(grip)
    combat = true
    grip.scripts.OnUpdate(grip, 0.05)
    grip.scripts.OnDragStart(grip)
    assert(not grip.scripts.OnUpdate and F.db.columnWidth == 0)
    combat = false
    F.indicatorRows = original
end)
test("the banner joins the corner at normal height and keeps the seal round during drags", function()
    local p, d = F.panel, F.loadSettings({minPanelHeight=144})
    assert(F.applySettings(d))
    local a = p.mantle
    assert(a.banner.shown and a.seal.shown and a.bear.shown and a.rule.shown and not p.crest.shown)
    assert(a.banner.lastPoint[2] == a.seal and a.banner.lastPoint[3] == "BOTTOMRIGHT")
    local width, height, cloth = a.seal.layoutWidth, a.seal.layoutHeight, a.banner.layoutHeight
    local function checkJoin()
        local hem = height - a.seal.lastPoint[5] + a.banner.layoutHeight
        local base = p.layoutHeight - a.bear.lastPoint[5]
        assert(hem > base - a.bear.layoutHeight and hem < base)
        assert(a.seal.layoutHeight == height and a.seal.layoutWidth == width)
    end
    checkJoin()
    d.minPanelHeight = 180
    F.layout(true)
    checkJoin()
    assert(a.banner.layoutHeight > cloth)
    F.togglePetControls()
    assert(p.crest.shown and not a.seal.shown and not a.banner.shown and not a.bear.shown and not a.rule.shown)
    F.togglePetControls()
    checkJoin()
    d.title, d.opacity = false, 0
    assert(F.applySettings(d))
    assert(not a.rule.shown and a.banner.alpha == 0 and a.seal.alpha == 0 and a.bear.alpha == 0)
    assert(F.applySettings(F.loadSettings({})))
end)
test("the banner layers over the enlarged bear and resizing reveals its full shoulder", function()
    local p = F.panel
    local d = F.loadSettings({minPanelHeight=144, columnWidth=195})
    assert(F.applySettings(d))
    local art, banner = p.mantle.bear, p.mantle.banner
    assert(art.layer == banner.layer and art.sublevel < banner.sublevel)
    assert(art.mask == p.mantle.mask and art.mask.lastPoint[2] == p.bg)
    assert(art.mask.lastPoint[5] > art.lastPoint[5])
    assert(art.layoutHeight == 72 and checkBearProportions(art) < 0.8)
    assert(p.layoutWidth == 505 and p.contentWidth == 195)
    assert(p.moodIcon.lastPoint[2] == 270)
    local fraction = checkBearProportions(art)
    for h = 144, 420 do
        d.minPanelHeight = h
        F.layout(true)
        local shown = checkBearProportions(art)
        if art.lastPoint[4] + art.layoutWidth > p.footer.lastPoint[2] then
            local bottom = p.buttonHeight + 2 * p.statusInset + p.status:GetStringHeight()
            if p.abilities.layoutHeight > 1 then bottom = bottom + F.panelMetrics.gap + p.abilities.layoutHeight end
            assert(p.layoutHeight - art.lastPoint[5] - art.layoutHeight >= bottom)
        end
        assert(art.mask.layoutWidth >= art.layoutWidth + 20 and art.mask.layoutHeight >= art.layoutHeight + 20)
        assert(math.abs(shown - fraction) < 0.03)
        fraction = shown
    end
    assert(math.abs(fraction - 1) < 0.001)
    d.minPanelHeight = 144
    F.layout(true)
    assert(art.layoutHeight == 72 and checkBearProportions(art) < 0.8)
    assert(F.applySettings(F.loadSettings({})))
end)
test("bear engraving scales to the available space without stretching or displacing controls", function()
    local p, original = F.panel, F.indicatorRows
    F.indicatorRows = function() return {{name="Growl", rules={}}, {name="Claw", rules={}}} end
    local d = F.loadSettings({columnWidth=523})
    assert(F.applySettings(d))
    local art, x = p.mantle.bear, p.footer.lastPoint[2]
    local width, previous = p.layoutWidth, art.layoutHeight
    for _,height in ipairs({180, 210, 270, 368}) do
        d.minPanelHeight = height
        F.layout(true)
        assert(p.layoutWidth == width and p.layoutHeight == height and p.footer.lastPoint[2] == x)
        assert(art.layoutHeight > previous)
        checkBearProportions(art)
        assert(art.lastPoint[2] == p.bg and art.lastPoint[4] == 3 and art.lastPoint[5] == 1)
        assert(height - art.lastPoint[5] - art.layoutHeight >= 26)
        previous = art.layoutHeight
    end
    local skillsBottom = p.buttonHeight + p.status:GetStringHeight() + 2 * p.statusInset
        + F.panelMetrics.gap + p.abilities.layoutHeight
    assert(art.layoutHeight > 220 and p.layoutHeight - art.lastPoint[5] - art.layoutHeight >= skillsBottom)
    d.columnWidth = 650
    F.layout(true)
    assert(p.layoutWidth > width and art.layoutHeight == previous)
    d.columnWidth, d.minPanelHeight = 150, 800
    F.layout(true)
    assert(art.lastPoint[4] + art.layoutWidth < x + p.contentWidth)
    assert(art.lastPoint[5] == 1 and math.abs(art.layoutWidth / art.layoutHeight - 714 / 770) < 0.001)
    F.indicatorRows = original
    assert(F.applySettings(F.loadSettings({})))
end)
test("bear engraving follows live skill reflow while combat locks the outer frame", function()
    local p, original, rows = F.panel, F.indicatorRows, {}
    F.indicatorRows = function() return rows end
    assert(F.applySettings(F.loadSettings({columnWidth=150, minPanelHeight=205})))
    local height, artHeight = p.layoutHeight, p.mantle.bear.layoutHeight
    for i = 1, 8 do rows[i] = {name="Skill " .. i, rules={}} end
    combat = true
    F.layoutStatus(p, p.moodIcon.state, p.statusMatches)
    assert(p.layoutHeight == height and p.buttonHeight + p.footer.layoutHeight > height)
    assert(p.mantle.bear.lastPoint[2] == p.bg and p.mantle.bear.layoutHeight < artHeight)
    assert(p.mantle.bear.lastPoint[4] + p.mantle.bear.layoutWidth <= p.footer.lastPoint[2])
    combat = false
    F.refresh()
    assert(p.layoutHeight > height)
    rows = {}
    F.refresh()
    assert(p.layoutHeight == height and p.mantle.bear.layoutHeight == artHeight)
    F.indicatorRows = original
    assert(F.applySettings(F.loadSettings({})))
end)
test("the movement gutter spans the top and stays clear of buttons with either title setting", function()
    local d, p = F.loadSettings({}), F.panel
    local started
    function p:StartMoving() started = true end
    for _, title in ipairs({false, true}) do
        d.title = title
        F.applySettings(d)
        local strip = p.dragStrip
        assert(strip.shown and strip.layoutHeight >= 20 and strip.mark.shown == not title)
        assert(strip.lastPoint[1] == "TOPRIGHT" and strip.layoutHeight <= -p.moodIcon.lastPoint[3])
        started = false
        strip.scripts.OnDragStart(strip)
        strip.scripts.OnDragStop(strip)
        assert(started and d.position.point == "BOTTOMLEFT")
    end
    d.locked, started = true, false
    F.applySettings(d)
    p.dragStrip.scripts.OnDragStart(p.dragStrip)
    p.resizeGrip.scripts.OnDragStart(p.resizeGrip)
    assert(not started and not p.resizeGrip.scripts.OnUpdate and not p.resizeGrip.shown and not p.dragStrip.shown)
end)
local function badgeText(badge)
    local times = {}
    for _, lane in ipairs(badge.lanes) do
        if lane.fill.shown then times[#times + 1] = lane.label:GetText() end
    end
    return badge.count:GetText() .. "  " .. table.concat(times, " · ")
end
test("hawk badge reconciles actual summons, cast order, death and reloading in either layout", function()
    local d = F.loadSettings({})
    assert(F.applySettings(d))
    local p, t = F.panel, F.panel.hawkTracker
    local badge = t.badge
    local function notify(event, ...) t.scripts.OnEvent(t, event, ...) end
    local function text() return badgeText(badge) end
    local width, height = p.layoutWidth, p.layoutHeight
    assert(not badge.shown and badge.parent == UIParent)
    hawkTime = 100
    notify("UNIT_SPELLCAST_SUCCEEDED", "player", "cast1", 1293241)
    assert(text() == "1/2  ~18s")
    assert(badge.lastPoint[2] == p.bg and badge.lastPoint[3] == "BOTTOMLEFT")
    assert(badge.lanes[2].label:GetText() == "—" and not badge.lanes[2].fill.shown)
    summons[3] = {true, "Faucon", 100.5, 18, 123, 1, 1293241}
    hawkTime = 101
    notify("PLAYER_TOTEM_UPDATE", 3)
    assert(text() == "1/2  18s")
    hawkTime = 107
    summons[2] = {true, "Faucon", 107, 18, 123, 1, 1293525}
    notify("PLAYER_TOTEM_UPDATE", 2)
    notify("UNIT_SPELLCAST_SUCCEEDED", "player", "cast2", 1293525)
    assert(text() == "2/2  12s · 18s")
    assert(badge.lanes[1].label.layoutWidth == badge.lanes[2].label.layoutWidth)
    assert(badge.lanes[1].fill.layoutWidth < badge.lanes[2].fill.layoutWidth)
    assert(p.layoutWidth == width and p.layoutHeight == height)
    d.petControlsCollapsed = true
    assert(F.applySettings(d) and p.compact and text() == "2/2  12s · 18s")
    summons[3] = {true, "Unrelated summon", 107, 20, 789, 1, 456}
    notify("PLAYER_TOTEM_UPDATE", 3)
    assert(text() == "1/2  18s")
    notify("PLAYER_ENTERING_WORLD")
    assert(text() == "1/2  18s")
    summons = {}
    notify("PLAYER_TOTEM_UPDATE", 2)
    assert(not badge.shown)
    hawkTime = hawkTime + 5
    t.scripts.OnUpdate(t, 5)
    assert(not t.shown)
end)
test("restricted hawk timers expire independently and only successful player hawk casts count", function()
    local t = F.panel.hawkTracker
    local function cast(id, unit) t.scripts.OnEvent(t, "UNIT_SPELLCAST_SUCCEEDED", unit or "player", secret, id) end
    local function text() return badgeText(t.badge) end
    combat = true
    summons[1] = {secret, secret, secret, secret, secret, secret, secret}
    hawkTime = 200
    cast(1293241, "party1")
    cast(1293241, secret)
    cast(secret)
    cast(3044)
    assert(not t.shown)
    cast(1293241)
    cast(1293241)
    assert(text() == "1/2  ~18s")
    hawkTime = 206
    cast(1293526)
    hawkTime = 212
    cast(1293527)
    assert(text() == "2/2  ~12s · ~18s")
    hawkTime = 224
    t.scripts.OnUpdate(t, 1)
    assert(text() == "1/2  ~6s")
    hawkTime = 230
    t.scripts.OnUpdate(t, 1)
    assert(t.shown and not t.badge.shown)
    cast(1293241)
    cast(2641)
    assert(not t.badge.shown)
    cast(1293241)
    t.scripts.OnEvent(t, "PLAYER_DEAD")
    assert(not t.badge.shown)
    combat, summons = false, {}
    cast(1293241)
    local d = F.copy(F.db)
    d.showHawks = false
    assert(F.applySettings(d) and not t.shown)
    playerClass, d.showHawks, d.huntersOnly = "WARLOCK", true, false
    assert(F.applySettings(d) and not t.enabled)
    playerClass = "HUNTER"
end)
test("hawk tab follows Feed and moves above the panel at the bottom of the screen", function()
    local p = F.panel
    assert(F.applySettings(F.loadSettings({})))
    local t, tray = p.hawkTracker, assert(p.foodPicker)
    local badge = t.badge
    local width, height = p.layoutWidth, p.layoutHeight
    local bottom, visible = 100, false
    local oldVisible, oldBottom = tray.IsVisible, tray.GetBottom
    tray.IsVisible = function() return visible end
    tray.GetBottom = function() return bottom end
    t.scripts.OnEvent(t, "UNIT_SPELLCAST_SUCCEEDED", "player", "cast3", 1293241)
    assert(badge.lastPoint[2] == p.bg)
    visible = true
    t.scripts.OnUpdate(t, 0.2)
    assert(badge.lastPoint[2] == tray and badge.lastPoint[5] < 0)
    bottom = 1
    t.scripts.OnUpdate(t, 0.2)
    assert(badge.lastPoint[2] == p and badge.lastPoint[3] == "TOPLEFT" and badge.lastPoint[5] > 0)
    visible = false
    t.scripts.OnUpdate(t, 0.2)
    assert(badge.lastPoint[2] == p.bg and p.layoutWidth == width and p.layoutHeight == height)
    p:Hide()
    p.callCard:Show()
    t.scripts.OnUpdate(t, 0.2)
    assert(badge.lastPoint[2] == p.callCard and badge:IsVisible())
    p:Show()
    tray.IsVisible, tray.GetBottom = oldVisible, oldBottom
end)
test("dragging a hawk tab saves its own scaled screen position and right-click restores docking", function()
    local p, d = F.panel, F.loadSettings({})
    assert(F.applySettings(d))
    local t = p.hawkTracker
    t.scripts.OnEvent(t, "PLAYER_DEAD")
    local badge = t.badge
    function UIParent:GetWidth() return 1200 end
    function UIParent:GetHeight() return 800 end
    function badge:GetEffectiveScale() return 0.5 end
    function badge:GetCenter() return 900, 600 end
    local pPoint, pWidth, pHeight = p.lastPoint, p.layoutWidth, p.layoutHeight
    SlashCmdList.FOREVERPETMODES("movehawks")
    assert(badge.shown and badge.count:GetText() == "0/2")
    badge.scripts.OnDragStart(badge)
    assert(badge.dragging)
    local before = badge.lastPoint
    t.scripts.OnUpdate(t, 0.2)
    assert(before == badge.lastPoint)
    badge.scripts.OnDragStop(badge)
    assert(not badge.dragging and F.db.hawkPosition.x == 0.375 and F.db.hawkPosition.y == 0.375)
    assert(p.lastPoint == pPoint and p.layoutWidth == pWidth and p.layoutHeight == pHeight)
    t.scripts.OnUpdate(t, 0.2)
    assert(not badge.shown)
    local restored = F.loadSettings(ForeverPetModesDB)
    restored.petControlsCollapsed = true
    assert(F.applySettings(restored))
    hawkTime = hawkTime + 6
    t.scripts.OnEvent(t, "UNIT_SPELLCAST_SUCCEEDED", "player", "cast4", 1293241)
    assert(badge.lastPoint[2] == UIParent and badge.lastPoint[4] == 900 and badge.lastPoint[5] == 600)
    combat = true
    badge.scripts.OnDragStart(badge)
    badge.scripts.OnClick(badge, "RightButton")
    assert(not badge.dragging and F.db.hawkPosition.x == 0.375)
    combat = false
    F.openSettings()
    badge.scripts.OnClick(badge, "RightButton")
    press("Save")
    assert(not F.loadSettings(ForeverPetModesDB).hawkPosition.x)
    assert(badge.lastPoint[2] == p.bg)
    assert(not F.loadSettings({hawkPosition={x=0.3, y=2}}).hawkPosition.x)
    t.scripts.OnEvent(t, "PLAYER_DEAD")
    F.db.locked = true
    badge.scripts.OnDragStart(badge)
    assert(not badge.dragging)
    SlashCmdList.FOREVERPETMODES("movehawks")
    badge.scripts.OnDragStart(badge)
    assert(badge.dragging)
    combat = true
    t.scripts.OnEvent(t, "PLAYER_REGEN_DISABLED")
    combat = false
    assert(not badge.dragging and not badge.shown)
end)
test("hawk visibility is independent in all four combinations and survives a reload", function()
    local p, t = F.panel, F.panel.hawkTracker
    local d = F.loadSettings({panelHidden=true, showIdleHawks=true, showMinimap=false})
    assert(F.applySettings(d) and not F.db.showMinimap and p.condition == "hide")
    local badge = t.badge
    p:Hide()
    p.callCard:Hide()
    assert(badge:IsVisible() and badgeText(badge) == "0/2  ")
    SlashCmdList.FOREVERPETMODES("movehawks")
    assert(badge:IsVisible())
    SlashCmdList.FOREVERPETMODES("hawks")
    assert(not badge:IsVisible() and p.condition == "hide")
    assert(F.applySettings(F.loadSettings(ForeverPetModesDB)) and not badge:IsVisible())
    F.openSettings()
    SlashCmdList.FOREVERPETMODES("hawks")
    press("Save")
    assert(F.db.showHawks and badge:IsVisible() and p.condition == "hide")
    d = F.copy(F.db)
    d.panelHidden, d.showMinimap = false, true
    assert(F.applySettings(d) and p.condition ~= "hide")
    p:Show()
    assert(p:IsVisible() and badge:IsVisible())
    SlashCmdList.FOREVERPETMODES("hawks")
    assert(p:IsVisible() and not badge:IsVisible())
    d = F.copy(F.db)
    d.showIdleHawks = false
    assert(F.applySettings(d))
    hawkTime = 300
    t.scripts.OnEvent(t, "UNIT_SPELLCAST_SUCCEEDED", "player", "cast5", 1293241)
    assert(not badge:IsVisible())
    F.togglePanel()
    p:Hide()
    combat = true
    SlashCmdList.FOREVERPETMODES("hawks")
    assert(p.condition == "hide" and badge:IsVisible() and badgeText(badge) == "1/2  ~18s")
    t.scripts.OnEvent(t, "PLAYER_DEAD")
    assert(not badge:IsVisible())
    combat = false
end)

test("a hawk killed early clears just its own restricted timer, count and bar", function()
    assert(F.applySettings(F.loadSettings({})))
    local t = F.panel.hawkTracker
    local badge = t.badge
    local function event(name, ...) t.scripts.OnEvent(t, name, ...) end
    local function cast() event("UNIT_SPELLCAST_SUCCEEDED", "player", secret, 1293241) end
    local function spawn(slot)
        summons[slot] = {secretOn, secret, secret, secret, secret, secret, secret}
        event("PLAYER_TOTEM_UPDATE", slot)
    end
    combat, hawkTime = true, 400
    cast()
    hawkTime = 403
    spawn(3)
    hawkTime = 407
    spawn(2)
    cast()
    assert(badge.alpha == 1 and badge.doubleCount.alpha == 1 and badge.count.alpha == 0)
    for _, lane in ipairs(badge.lanes) do assert(lane.label.alpha == 1 and lane.fill.alpha == 1) end
    summons[3][1] = secretOff
    event("PLAYER_TOTEM_UPDATE", 3)
    assert(badge.alpha == 1 and badge.count.alpha == 1 and badge.count:GetText() == "1/2")
    assert(badge.doubleCount.alpha == 0 and badge.lanes[1].label.alpha == 0 and badge.lanes[1].fill.alpha == 0)
    assert(badge.lanes[2].fill.alpha == 1 and badge.lanes[2].label:GetText() == "~18s")
    hawkTime = 410
    summons[2][1] = secretOff
    t.scripts.OnUpdate(t, 0.2) -- No second notification.
    assert(badge.alpha == 0 and badge.lanes[2].label.alpha == 0)
    hawkTime = 414
    spawn(3) -- A new cast reuses the dead bird's slot in combat.
    cast()
    assert(badge.alpha == 1 and badge.count.alpha == 1 and badge.doubleCount.alpha == 0)
    assert(badge.lanes[2].label:GetText() == "~18s" and badge.lanes[2].label.alpha == 1)
    hawkTime = 420
    cast()
    spawn(2)
    assert(badge.doubleCount.alpha == 1)
    summons[2][1] = secretOff -- This time the younger hawk dies first.
    event("PLAYER_TOTEM_UPDATE", 2)
    hawkTime = 426
    cast()
    assert(badge.lanes[1].label:GetText() == "~6s" and badge.lanes[1].label.alpha == 1)
    hawkTime = 427
    spawn(2)
    assert(badge.doubleCount.alpha == 1 and badge.lanes[1].label:GetText() == "~5s")
    summons[2][1], summons[3][1] = false, false
    event("PLAYER_TOTEM_UPDATE", 3)
    assert(not badge:IsVisible())
    combat, summons = false, {}
end)
test("General and Hawk tracker share one draft and dependent controls follow it", function()
    assert(F.applySettings(F.loadSettings({showMinimap=false})))
    F.openSettings()
    local panel = fieldControl("Show main panel", "CheckButton")
    assert(panel.checked and fieldControl("Show hawk tracker", "CheckButton").checked)
    local mouse = fieldControl("Toggle main panel with", "DropdownButton")
    assert(not mouse.enabled)
    local bubble = fieldControl("Show minimap button", "CheckButton")
    bubble.scripts.OnClick(bubble)
    assert(mouse.enabled)
    panel.scripts.OnClick(panel)
    local hawks = fieldControl("Show hawk tracker", "CheckButton")
    hawks.scripts.OnClick(hawks)
    press("Hawk tracker")
    hawks = fieldControl("Show hawk tracker", "CheckButton")
    assert(not hawks.checked and not fieldControl("Show empty hawk tracker", "CheckButton").enabled)
    assert(not settingsButton("Save & move tracker").enabled)
    press("General")
    assert(not fieldControl("Show main panel", "CheckButton").checked)
    press("Cancel")
    assert(F.db.showHawks and not F.db.panelHidden and not F.db.showMinimap)
    F.openSettings()
    press("Hawk tracker")
    combat = true
    press("Save & move tracker")
    assert(settingsButton("Save").parent:IsShown() and not F.panel.hawkTracker.badge:IsVisible())
    combat = false
    press("Save & move tracker")
    assert(not settingsButton("Save").parent:IsShown() and F.panel.hawkTracker.badge:IsVisible())
    F.toggleHawkPlacement()
end)
test("invalid appearance input keeps the editor on the field and preserves other pages", function()
    F.openSettings()
    choose("Show main panel in", "Open world only")
    press("Appearance")
    local width = fieldControl("Button width", "EditBox")
    width:SetText("900")
    press("Pet controls")
    assert(width:IsVisible() and settingsButton("Save").parent.heading:GetText() == "Appearance")
    width:SetText("110")
    press("Pet controls")
    choose("Skill display", "Name only")
    press("Save")
    assert(F.db.width == 110 and F.db.instance == "outside" and F.db.skillDisplay == "Name only")
end)
test("reset stages the visible minimap default and applies it only on Save", function()
    assert(F.applySettings(F.loadSettings({showMinimap=false})))
    local launcher = F.minimapButton
    F.openSettings()
    press("Reset to defaults")
    assert(fieldControl("Show minimap button", "CheckButton").checked and not launcher:IsVisible())
    press("Cancel")
    assert(not F.db.showMinimap and not launcher:IsVisible())
    F.openSettings()
    press("Reset to defaults")
    press("Save")
    assert(F.db.showMinimap and launcher:IsVisible())
    assert(F.applySettings(F.loadSettings(ForeverPetModesDB)) and launcher:IsVisible())
    F.openSettings()
    press("Reset to defaults")
    press("Save")
    assert(F.minimapButton == launcher and launcher:IsVisible())
end)
test("New profile opens from General and Save creates an independent profile", function()
    assert(F.applySettings(F.loadSettings({})))
    F.openSettings()
    press("New profile")
    local name = fieldControl("Button label", "EditBox")
    assert(name:GetText() == "Custom 1" and #F.db.profiles == 2)
    press("New profile")
    assert(name:GetText() == "Custom 2")
    press("Cancel")
    assert(#F.db.profiles == 2)
    F.openSettings()
    press("Appearance")
    local width = fieldControl("Button width", "EditBox")
    width:SetText("900")
    press("New profile")
    assert(width:IsVisible())
    width:SetText("110")
    press("Solo")
    press("Advanced")
    press("New profile")
    assert(name:IsVisible() and name:GetText() == "Custom 1")
    name:SetText("Travel")
    press("Save")
    local p = F.loadSettings(ForeverPetModesDB).profiles[3]
    assert(F.db.width == 110 and p.label == "Travel" and p.stance == "Defensive")
    assert(#p.rules == 0 and p.favorite == "None" and p.bindingID ~= F.db.profiles[1].bindingID)
    assert(#F.db.profiles[1].rules == 1 and F.db.profiles[1].favorite == "1")
end)
test("only the original built-in labels are shortened on upgrade", function()
    local fresh = F.loadSettings(nil)
    assert(fresh.profiles[1].label == "Solo" and fresh.profiles[2].label == "Dungeon")
    local saved = {profiles={{label="Solo Mode", bindingID=17}, {label="Dungeon Mode"}, {label="Solo Mode"}}}
    local db = F.loadSettings(saved)
    assert(db.profiles[1].label == "Solo" and db.profiles[1].bindingID == 17)
    assert(db.profiles[2].label == "Dungeon" and db.profiles[3].label == "Solo Mode")
    saved.profiles[1].label = "Questing Mode"
    assert(F.loadSettings(saved).profiles[1].label == "Questing Mode")
    db.profiles[2].label = "Dungeon Mode"
    assert(F.loadSettings(db).profiles[2].label == "Dungeon Mode")
end)
test("the first hawk is discovered after an early slot notification without another cast", function()
    for _, idle in ipairs({false, true}) do
        assert(F.applySettings(F.loadSettings({showIdleHawks=idle})))
        local t = F.panel.hawkTracker
        local function notify(...) t.scripts.OnEvent(t, ...) end
        summons, hawkTime = {}, 500
        notify("PLAYER_DEAD")
        combat = true
        notify("UNIT_SPELLCAST_SUCCEEDED", "player", secret, secret)
        notify("PLAYER_TOTEM_UPDATE", 3)
        assert(t:IsShown() and t.badge:IsShown() == idle)
        hawkTime = 500.4
        summons[3] = {true, "Faucon", 500, 18, 123, 1, 1293241}
        t.scripts.OnUpdate(t, 0.4)
        assert(t.badge:IsShown() and badgeText(t.badge) == "1/2  18s")
        hawkTime = 501
        summons[3] = nil
        notify("PLAYER_TOTEM_UPDATE", 3)
        hawkTime = 510
        t.scripts.OnUpdate(t, 9)
        assert(t:IsShown() and t.badge:IsShown() == idle)
        combat = false
        notify("PLAYER_REGEN_ENABLED")
        assert(t:IsShown() == idle)
    end
end)
test("an identified first hawk starts even when only its timing or cast is restricted", function()
    assert(F.applySettings(F.loadSettings({})))
    local t = F.panel.hawkTracker
    hawkTime, combat = 600, true
    t.scripts.OnEvent(t, "PLAYER_DEAD")
    summons[2] = {true, "Faucon", secret, secret, 123, 1, 1293525}
    t.scripts.OnEvent(t, "PLAYER_TOTEM_UPDATE", 2)
    assert(badgeText(t.badge) == "1/2  ~18s")
    t.scripts.OnEvent(t, "UNIT_SPELLCAST_SUCCEEDED", "player", secret, 1293525)
    assert(badgeText(t.badge) == "1/2  ~18s")
    hawkTime = 606
    t.scripts.OnEvent(t, "UNIT_SPELLCAST_SUCCEEDED", "player", secret, 1293525)
    assert(badgeText(t.badge) == "2/2  ~12s · ~18s")
    summons[2] = nil
    t.scripts.OnEvent(t, "PLAYER_TOTEM_UPDATE", 2)
    assert(badgeText(t.badge) == "1/2  ~18s")
    combat = false
end)
test("the visible idle badge recovers a readable first hawk without any usable notification", function()
    summons, hawkTime = {}, 700
    assert(F.applySettings(F.loadSettings({showIdleHawks=true})))
    local t = F.panel.hawkTracker
    t.scripts.OnEvent(t, "PLAYER_DEAD")
    summons[1] = {true, "Faucon", 700, 18, 123, 1, 1293241}
    hawkTime = 701
    t.scripts.OnUpdate(t, 1)
    assert(badgeText(t.badge) == "1/2  17s")
    summons = {}
end)
test("two restricted hawks display native timers during the fight with no readable cast", function()
    ForeverPetModesHawkSlots = nil
    assert(F.applySettings(F.loadSettings({showIdleHawks=false})))
    local t = F.panel.hawkTracker
    local badge = t.badge
    combat, hawkTime, summons = true, 800, {}
    t.scripts.OnEvent(t, "PLAYER_REGEN_DISABLED")
    assert(t:IsShown() and not badge:IsShown())
    for slot = 2, 3 do
        summons[slot] = {secretOn, secret, secret, secret, secret, secret, secret}
        t.scripts.OnEvent(t, "UNIT_SPELLCAST_SUCCEEDED", "player", secret, secret)
        hawkTime = hawkTime + 1
        t.scripts.OnUpdate(t, 0.2)
        assert(badge:IsVisible() and badge.alpha == 1 and badge.lanes[slot - 1].nativeBar.nativeSlot == slot)
    end
    assert(badge.doubleCount.alpha == 1 and badge.count.alpha == 0)
    summons[2][1] = secretOff
    t.scripts.OnEvent(t, "PLAYER_TOTEM_UPDATE", 2)
    assert(badge.count.alpha == 1 and badge.doubleCount.alpha == 0)
    assert(badge.lanes[1].nativeBar.alpha == 0 and badge.lanes[2].nativeBar.alpha == 1)
    summons[2] = {secret, secret, secret, secret, secret, secret, 999}
    t.scripts.OnEvent(t, "PLAYER_TOTEM_UPDATE", 2)
    assert(badge.lanes[1].nativeBar.nativeSlot == 3 and not badge.lanes[2].nativeBar:IsShown())
    combat, summons = false, {}
    t.scripts.OnEvent(t, "PLAYER_REGEN_ENABLED")
    assert(not badge:IsVisible())
end)
test("a native-only hawk keeps native rounding when combat ends", function()
    local t=F.panel.hawkTracker
    local function fire(...) t.scripts.OnEvent(t,...) end
    combat,hawkTime,summons=true,840,{}
    fire("PLAYER_ENTERING_WORLD")
    fire("PLAYER_REGEN_DISABLED")
    summons[2]={secretOn,secret,secret,secret,secret,secret,secret}
    fire("PLAYER_TOTEM_UPDATE",2)
    assert(t.badge.lanes[1].nativeBar:IsShown())
    combat,hawkTime=false,840.1
    summons[2]={true,"Hawk",827.2,18,123,1,1293241}
    fire("PLAYER_REGEN_ENABLED")
    assert(t.badge.lanes[1].label:GetText()=="5s")
    hawkTime=845
    t.scripts.OnUpdate(t,4.9)
    assert(t.badge.lanes[1].label:GetText()=="<1s")
    summons[2]={true,"Hawk",845,18,123,1,1293241}
    fire("PLAYER_TOTEM_UPDATE",2)
    assert(t.badge.lanes[1].label:GetText()=="18s")
    summons={}
    fire("PLAYER_ENTERING_WORLD")
end)
test("an auto-hidden tracker wakes on combat entry and uses this hunter's observed slots", function()
    ForeverPetModesHawkSlots = nil
    assert(F.applySettings(F.loadSettings({showIdleHawks=false})))
    local tracker = F.panel.hawkTracker
    local function event(...) tracker.scripts.OnEvent(tracker, ...) end
    hawkTime = 900
    summons = {[1]={true,"Guardian",900,18,12,1,1293248}, [4]={true,"Guardian",900,18,12,1,1312639}}
    event("PLAYER_ENTERING_WORLD")
    assert(badgeText(tracker.badge) == "2/2  18s · 18s")
    summons = {}
    event("PLAYER_ENTERING_WORLD")
    assert(not tracker:IsShown())
    SlashCmdList.FOREVERPETMODES("hawkdebug")
    event("PLAYER_REGEN_DISABLED") -- Lockdown has not switched yet.
    assert(tracker:IsShown() and not tracker.badge:IsShown())
    combat = true
    for _, slot in ipairs({1, 4}) do
        summons[slot] = {secretOn, secret, secret, secret, secret, secret, secret}
        hawkTime = hawkTime + 1
        tracker.scripts.OnUpdate(tracker, 1)
    end
    assert(tracker.badge.lanes[1].nativeBar.nativeSlot == 1 and tracker.badge.lanes[2].nativeBar.nativeSlot == 4)
    assert(tracker.badge.doubleCount.alpha == 1)
    combat, summons = false, {}
    event("PLAYER_REGEN_ENABLED")
    local report = ForeverPetModesHawkReport
    assert(report.finished and not report.interrupted)
    assert(table.concat(report.events, "\n"):find("native:1,native:4", 1, true))
    local size = #report.events
    event("PLAYER_ENTERING_WORLD")
    assert(#report.events == size)
end)
test("a combat reload can show hawks before the secure pet panel exists", function()
    local instance = {db=F.loadSettings({}), surfaceGradient=F.surfaceGradient, skinTexture=F.skinTexture}
    assert(loadfile("ForeverPetModes/Hawks.lua"))("ForeverPetModes", instance)
    combat, hawkTime = true, 950
    summons[1] = {true, "Guardian", 949, 18, 12, 1, 1312637}
    instance.configureHawks(nil, true)
    combat = false
    instance.panel = F.panel
    local original = F.panel.hawkTracker
    instance.configureHawks(instance.panel, true)
    local badge = instance.panel.hawkTracker.badge
    assert(badgeText(badge) == "1/2  17s" and badge.lastPoint[2] == F.panel.bg)
    F.panel.hawkTracker, summons = original, {}
end)
test("missing native durations keep the first and second cast timers running in combat", function()
    ForeverPetModesHawkSlots = {3, 2}
    assert(F.applySettings(F.loadSettings({showIdleHawks=true})))
    local t = F.panel.hawkTracker
    local function event(...) t.scripts.OnEvent(t, ...) end
    local duration = GetTotemDuration
    GetTotemDuration = function() return nil end
    summons, hawkTime = {}, 1000
    event("PLAYER_ENTERING_WORLD")
    SlashCmdList.FOREVERPETMODES("hawkdebug")
    event("UNIT_SPELLCAST_SUCCEEDED", "player", secret, 1293241)
    combat = true
    for slot = 1, GetNumTotemSlots() do
        summons[slot] = {secretOff, secret, secret, secret, secret, secret, secret}
    end
    event("PLAYER_REGEN_DISABLED")
    assert(badgeText(t.badge) == "1/2  ~18s")
    hawkTime = 1000.1
    summons[2][1] = secretOn
    event("PLAYER_TOTEM_UPDATE", 2)
    assert(t.badge.count.alpha == 1 and t.badge.lanes[1].label:GetText() == "~18s")
    hawkTime = 1006.5
    event("UNIT_SPELLCAST_SUCCEEDED", "player", secret, 1293241)
    assert(t.badge.doubleCount.alpha == 1)
    hawkTime = 1007.5
    summons[3][1] = secretOn
    event("PLAYER_TOTEM_UPDATE", 3)
    assert(t.badge.doubleCount.alpha == 1)
    assert(t.badge.lanes[1].label:GetText() == "~11s" and t.badge.lanes[2].label:GetText() == "~17s")
    combat, summons, GetTotemDuration = false, {}, duration
    event("PLAYER_REGEN_ENABLED")
    assert(ForeverPetModesHawkReport.finished and not ForeverPetModesHawkReport.interrupted)
end)
test("combat exit preserves each hawk's countdown while adopting WoW's expiry", function()
    assert(F.applySettings(F.loadSettings({showIdleHawks=true})))
    local t = F.panel.hawkTracker
    local function event(...) t.scripts.OnEvent(t, ...) end
    hawkTime, summons = 1100, {}
    event("PLAYER_ENTERING_WORLD")
    combat = true
    event("UNIT_SPELLCAST_SUCCEEDED", "player", secret, 1293241)
    hawkTime = 1101
    summons[2] = {secretOn, secret, secret, secret, secret, secret, secret}
    event("PLAYER_TOTEM_UPDATE", 2)
    hawkTime = 1106
    event("UNIT_SPELLCAST_SUCCEEDED", "player", secret, 1293241)
    hawkTime = 1107
    summons[3] = {secretOn, secret, secret, secret, secret, secret, secret}
    event("PLAYER_TOTEM_UPDATE", 3)
    hawkTime = 1110
    t.scripts.OnUpdate(t, 0.2)
    local lanes = t.badge.lanes
    assert(lanes[1].label:GetText() == "~8s" and lanes[2].label:GetText() == "~14s")
    local width1, width2 = lanes[1].fill.layoutWidth, lanes[2].fill.layoutWidth
    combat = false
    summons[2] = {true,"Hawk",1101,18,123,1,1293248}
    summons[3] = {true,"Hawk",1107,18,123,1,1312637}
    event("PLAYER_REGEN_ENABLED")
    assert(badgeText(t.badge) == "2/2  8s · 14s")
    assert(lanes[1].fill.layoutWidth <= width1 and lanes[2].fill.layoutWidth <= width2)
    hawkTime = 1112
    t.scripts.OnUpdate(t, 2)
    assert(badgeText(t.badge) == "2/2  7s · 13s")
    hawkTime = 1118.5
    t.scripts.OnUpdate(t, 6.5)
    assert(badgeText(t.badge) == "2/2  1s · 7s")
    hawkTime = 1119
    summons[2] = {true,"Hawk",1119,18,123,1,1293248}
    event("PLAYER_TOTEM_UPDATE", 2)
    assert(badgeText(t.badge) == "2/2  6s · 18s")
    summons = {}
    event("PLAYER_ENTERING_WORLD")
end)
test("the pet portrait refreshes on swaps and leaves restricted and missing pets a fallback", function()
    assert(F.applySettings(F.loadSettings({})))
    local badge, portraits = F.panel.moodIcon, 0
    local original = SetPortraitTexture
    SetPortraitTexture = function(texture, unit)
        if texture == badge.portrait then
            assert(unit == "pet")
            portraits = portraits + 1
        end
    end
    event("UNIT_PORTRAIT_UPDATE", "pet")
    flush()
    assert(portraits == 1 and badge.portrait.shown and badge.texture.layoutWidth < badge.layoutHeight)
    F.refresh()
    assert(portraits == 1)
    event("UNIT_PET", "player")
    flush()
    assert(portraits == 2)
    exists = secret
    F.refresh()
    assert(not badge.portrait.shown and badge.texture.layoutWidth == badge.layoutHeight)
    exists = false
    F.refresh()
    assert(not badge.portrait.shown and badge.info.shown)
    SetPortraitTexture, exists = original, true
end)
test("compact commands give long shortcuts priority and keep their full click targets", function()
    local d = F.loadSettings({})
    d.width, d.height, d.columnWidth = 75, 32, 159
    assert(F.applySettings(d))
    local p, attack = F.panel, F.panel.commands[1]
    local width, height = attack.layoutWidth, attack.layoutHeight
    F.paintPetCommands(p, {commandKeys={attack="F6"}})
    assert(attack.glyph.shown and attack.text.shown and attack.hotkey:GetText() ~= "")
    assert(attack.keycap.shown and attack.capRim.shown and attack.keycap.layoutWidth <= width)
    F.paintPetCommands(p, {commandKeys={attack="CTRL-SHIFT-ALT-F12"}})
    assert(not attack.glyph.shown and attack.hotkey:GetText() ~= "")
    assert(attack.layoutWidth == width and attack.layoutHeight == height)
    F.paintPetCommands(p, {commandKeys={}})
    assert(attack.hotkey:GetText() == "" and not attack.keycap.shown and not attack.capRim.shown)
    attack.hotkey.GetText = function() return nil end
    F.layout()
    assert(not attack.keycap.shown and not attack.capRim.shown)
    attack.hotkey.GetText = nil
    d.icons = true
    assert(F.applySettings(d) and attack.text.shown and soloButton.icon.shown)
    assert(F.loadSettings({icons=true}).commandIcons)
    d.commandIcons = true
    assert(F.applySettings(d) and not attack.glyph.shown and attack.icon.shown and not attack.text.shown)
    d.commandIcons, d.height = false, 20
    assert(F.applySettings(d) and not attack.glyph.shown and attack.text.shown)
end)
test("the gilt skin upgrades only the previous standard opacity once", function()
    assert(F.loadSettings({}).opacity == 0.95)
    local upgraded = F.loadSettings({opacity=0.78})
    assert(upgraded.opacity == 0.95)
    upgraded.opacity = 0.78
    assert(F.loadSettings(upgraded).opacity == 0.78)
    assert(F.loadSettings({opacity=0.4}).opacity == 0.4)
    assert(F.loadSettings({opacity=0}).opacity == 0)
end)
test("pet meter values follow health and XP, support native combat display and save the player's choice", function()
    assert(F.applySettings(F.loadSettings({})))
    local badge = F.panel.moodIcon
    local oldXP, oldHealth = GetPetExperience, UnitHealth
    GetPetExperience = function() return 0, 14650 end
    F.refresh()
    assert(badge.health.amount:GetText() == "334 / 500" and badge.xp.amount:GetText() == "0 / 14650")
    assert(badge.health.amount.shown and badge.xp.amount.shown)
    UnitHealth = function() return secret end
    F.refresh()
    assert(badge.health.amount.nativeNumbers[1] == secret and badge.health.amount.shown)
    UnitHealth = oldHealth
    F.openSettings()
    press("Pet controls")
    local toggle = fieldControl("Show health and XP numbers", "CheckButton")
    assert(toggle.checked)
    toggle.scripts.OnClick(toggle)
    press("Save")
    assert(not F.loadSettings(ForeverPetModesDB).showPetNumbers)
    assert(badge.health.shown and badge.xp.shown and not badge.health.amount.shown and not badge.xp.amount.shown)
    assert(badge.health.layoutHeight == 7 and badge.xp.layoutHeight == 5)
    GetPetExperience = oldXP
end)
test("profile captions share a fitting font size and keep room for both indicators across resizes", function()
    local d = F.loadSettings({})
    d.width, d.height, d.columnWidth = 75, 32, 159
    assert(F.applySettings(d))
    local probe, caption = F.panel.profileMeasure, dungeonButton.text
    local function setHeight(self, h) self.fontHeight = h end
    local function measure(self)
        local em = 0
        for c in self:GetText():gmatch(".") do
            em = em + (c == "W" and 0.95 or c == "i" and 0.24 or 0.67)
        end
        return math.ceil(self.fontHeight * em)
    end
    local fonts = {probe, caption, soloButton.text}
    for _, font in ipairs(fonts) do
        font.SetFontHeight, font.GetUnboundedStringWidth = setHeight, measure
    end
    local function check()
        F.layout(true)
        assert(soloButton.text.fontHeight == caption.fontHeight)
        assert(soloButton.text:GetUnboundedStringWidth() + 2 <= soloButton.text.layoutWidth)
        assert(caption:GetText() == d.profiles[2].label)
        assert(caption:GetUnboundedStringWidth() + 2 <= caption.layoutWidth)
        local center = dungeonButton.layoutWidth / 2 + caption.lastPoint[2]
        assert(center - caption.layoutWidth / 2 > dungeonButton.mark.lastPoint[2] + dungeonButton.mark.layoutWidth)
        assert(center + caption.layoutWidth / 2 < dungeonButton.layoutWidth - 3 - F.panel.warningMeasure:GetUnboundedStringWidth())
    end
    d.columnWidth = 110
    check()
    local compact = caption.fontHeight
    d.columnWidth = 240
    check()
    assert(caption.fontHeight == 14 and caption.fontHeight > compact)
    d.profiles[2].label, d.columnWidth = string.rep("W", 40), 110
    check()
    assert(caption.fontHeight == 10 and F.panel.contentWidth > d.columnWidth)
    d.profiles[2].label, d.columnWidth = "Dungeon", 240
    check()
    assert(caption.fontHeight == 14)
    d.columnWidth = 110
    d.icons = true
    F.layout(true)
    assert(not caption:IsShown() and F.panel.contentWidth == 110)
    for _, font in ipairs(fonts) do
        font.SetFontHeight, font.GetUnboundedStringWidth = nil, nil
    end
end)
test("direct autocast rechecks the live spell, leaves stance and profiles alone and clears stale actions", function()
    local d = F.loadSettings({})
    assert(F.applySettings(d))
    local savedSlots = slots
    slots = {
        [4]={"Knurren", nil, false, false, true, true, 14916},
        [5]={"PET_MODE_DEFENSIVE", nil, true, true},
        [9]={"PET_MODE_PASSIVE", nil, true, false},
    }
    F.refresh()
    local p = F.panel
    local button = p.chips[1].action
    local function prepare() button.scripts.PreClick(button) return button.attributes.macrotext1 end
    assert(prepare() == "/petautocastoff [@pet,exists,nodead,nocombat,nomod] Knurren")
    slots[4][6] = false
    button.scripts.PostClick(button)
    assert(not soloButton.mark.shown and not dungeonButton.mark.shown and p.chips[1].value:GetText() == "OFF")
    assert(d.profiles[1].rules[1].on and not d.profiles[2].rules[1].on)
    assert(prepare() == "/petautocaston [@pet,exists,nodead,nocombat,nomod] Knurren")
    combat = true
    assert(prepare():find("nocombat", 1, true))
    combat = false
    slots[4] = nil
    assert(not prepare() and not button.attributes.type1)
    slots[4] = {"Bad/Name", nil, false, false, true, false, 14916}
    assert(not prepare())
    slots[4][1] = string.rep("W", 255)
    assert(not prepare())
    slots, dead = savedSlots, true
    assert(not prepare())
    dead = false
    F.refresh()
end)
test("the stance picker targets only a present native stance and rechecks its slot at click time", function()
    local d, savedSlots = F.loadSettings({}), slots
    slots = {
        [4]={"Knurren", nil, false, false, true, true, 14916},
        [5]={"PET_MODE_DEFENSIVE", nil, true, true},
        [9]={"PET_MODE_PASSIVE", nil, true, false},
    }
    assert(F.applySettings(d))
    local p = F.panel
    p.stanceControl.scripts.OnClick()
    local menu = p.stanceMenu
    local defensive, passive, assist = unpack(menu.choices)
    assert(menu.shown and not defensive.enabled and passive.enabled and not assist.shown)
    slots[8], slots[9] = slots[9], nil
    passive.scripts.PreClick(passive)
    assert(passive.attributes.macrotext1 == "/click [@pet,exists,nodead,nocombat,nomod] PetActionButton8")
    slots[5][4], slots[8][4] = false, true
    passive.scripts.PostClick(passive)
    assert(not menu.shown and p.status:GetText():find("Passive", 1, true))
    assert(p.chips[1].value:GetText() == "ON" and d.profiles[1].stance == "Defensive")
    slots[8] = nil
    passive.scripts.PreClick(passive)
    assert(not passive.attributes.type1)
    combat = true
    p.stanceControl.scripts.OnClick()
    assert(not menu.shown)
    combat, slots = false, savedSlots
    F.refresh()
end)
test("stance menu hides on combat entry and the bear stays inside minimal panels", function()
    local d, savedSlots = F.loadSettings({showRecall=false, showCare=false, showHappiness=false}), slots
    slots = {[5]={"PET_MODE_DEFENSIVE", nil, true, true}, [10]={"PET_MODE_PASSIVE", nil, true, false}}
    assert(F.applySettings(d))
    local p = F.panel
    assert(p.stanceControl.hoverTexture)
    assert(p.mantle.bear.layoutHeight <= p.layoutHeight - 10)
    p.stanceControl.scripts.OnClick()
    assert(p.stanceMenu:IsShown())
    p.stanceMenu.scripts.OnEvent(p.stanceMenu, "PLAYER_REGEN_DISABLED")
    assert(not p.stanceMenu:IsShown())
    slots = savedSlots
    assert(F.applySettings(F.loadSettings({})))
end)
test("compact strip adapts width to skill count, keeps wrapped controls centered, and dims unavailable highlights", function()
    local d, savedSlots = F.loadSettings({petControlsCollapsed=true, height=22}), slots
    d.profiles[1].rules, d.profiles[2].rules = {}, {}
    slots = {[5]={"PET_MODE_DEFENSIVE", nil, true, true}}
    assert(F.applySettings(d))
    local p = F.panel
    local left = p.lastPoint[4] - p.layoutWidth / 2
    assert(p.crest.lastPoint[2] == p.bg and p.crest.lastPoint[3] == "LEFT" and p.crest.lastPoint[5] == 0)
    assert(p.compactSkillsWidth == 0)
    slots[4] = {"Knurren", nil, false, false, true, true, 14916}
    F.refresh()
    assert(p.compactSkillsWidth == 60 and p.lastPoint[4] - p.layoutWidth / 2 == left)
    slots[1] = {"Bite", 132127, false, false, true, true, 17253}
    slots[2] = {"Claw", 132140, false, false, true, false, 16827}
    slots[3] = {"Dash", 132120, false, false, true, false, 23099}
    slots[6] = {"Cower", 132118, false, false, true, false, 1742}
    F.refresh()
    assert(p.compactSkillsWidth == 118 and p.lastPoint[4] - p.layoutWidth / 2 == left)
    assert(p.dragStrip.layoutHeight == p.layoutHeight)
    assert(p.crest.lastPoint[2] == p.bg and p.crest.lastPoint[3] == "LEFT" and p.crest.lastPoint[5] == 0)
    d = F.loadSettings({indicatorMode="Pinned abilities", pinnedAbilities={[17253]=true}})
    slots = {[4]={"Knurren", nil, false, false, true, true, 14916}, [5]={"PET_MODE_DEFENSIVE", nil, true, true}}
    assert(F.applySettings(d))
    assert(p.chips[1].action.highlight.alpha == 1 and p.chips[2].action.highlight.alpha == 0)
    slots = savedSlots
    assert(F.applySettings(F.loadSettings({})))
end)
test("settings couple badge numbers to pet badge and guard Pet Training outside combat for Hunters", function()
    assert(F.applySettings(F.loadSettings({})))
    F.openSettings()
    press("Pet controls")
    local badge = fieldControl("Pet badge and happiness", "CheckButton")
    local numbers = fieldControl("Show health and XP numbers", "CheckButton")
    assert(badge.checked and numbers.enabled)
    badge.scripts.OnClick(badge)
    assert(not numbers.enabled)
    local train = settingsButton("Pet Training")
    assert(train.enabled)
    combat = true
    train.scripts.OnClick(train)
    assert(train.parent.message:GetText():find("combat", 1, true))
    combat = false
    playerClass = "WARRIOR"
    press("General")
    press("Pet controls")
    assert(not train.enabled)
    playerClass = "HUNTER"
    press("Cancel")
end)
test("panel and compact strip polish: meter widths, clean text profiles, header clearance, and compact grouping", function()
    assert(F.panelMetrics.meterNumberWidth == 110)
    local d = F.loadSettings({icons=false, petControlsCollapsed=false})
    assert(F.applySettings(d))
    local p = F.panel
    assert(-p.viewToggle.lastPoint[5] >= 6)
    assert(not soloButton.icon.shown and not dungeonButton.icon.shown)
    assert(not p.compactRule1.shown and not p.compactRule2.shown and not p.compactStance.shown)
    d.icons = true
    assert(F.applySettings(d))
    assert(soloButton.icon.shown and dungeonButton.icon.shown)
    d.icons, d.petControlsCollapsed = false, true
    assert(F.applySettings(d))
    assert(p.viewToggle.layoutHeight == 26)
    assert(p.compactRule1.shown and p.compactRule2.shown and p.compactStance.shown)
    local oldXP = GetPetExperience
    GetPetExperience = function() return 142000, 172000 end
    F.refresh()
    assert(p.moodIcon.xp.amount:GetText() == "142.0k / 172.0k")
    GetPetExperience = oldXP
    assert(F.applySettings(F.loadSettings({})))
end)
test("reskinned settings, hotkey clearance, compact stance menu, and max-level HP bar polish", function()
    local d = F.loadSettings({})
    assert(F.applySettings(d))
    local p = F.panel
    local attack, stay = p.commands[1], p.commands[3]
    F.paintPetCommands(p, {commandKeys={attack="F6"}})
    assert(attack.text.lastPoint[3] < -12 and -stay.text.lastPoint[3] < -attack.text.lastPoint[3])
    local savedSlots, savedXP = slots, GetPetExperience
    slots = {[5]={"PET_MODE_DEFENSIVE", nil, true, true}, [10]={"PET_MODE_PASSIVE", nil, true, false}}
    d.petControlsCollapsed = true
    assert(F.applySettings(d))
    assert(p.compactStance.kind == "Button" and p.compactStance:IsShown())
    p:Show()
    p.compactStance.scripts.OnClick(p.compactStance)
    assert(p.stanceMenu:IsVisible() and p.stanceMenu.layoutWidth >= 128)
    local passive = p.stanceMenu.choices[2]
    assert(passive:IsVisible() and passive.enabled)
    passive.scripts.PreClick(passive)
    assert(passive.attributes.macrotext1:find("PetActionButton10"))
    passive.scripts.PostClick(passive)
    assert(not p.stanceMenu:IsVisible())
    GetPetExperience = function() return 0, 0 end
    F.refresh()
    assert(not p.moodIcon.xp:IsShown() and p.moodIcon.health:IsShown() and p.moodIcon.health.lastPoint[5] < 0)
    GetPetExperience, slots = savedXP, savedSlots
    assert(F.applySettings(F.loadSettings({})))
    F.openSettings()
    local w
    for _, f in ipairs(frames) do if f.globalName == "ForeverPetModesSettings" then w = f end end
    assert(w and w.nav and w.nav.scrollBar and not w.nav.scrollBar:IsShown())
    assert(w.scroll and w.scroll.scrollBar and not w.scroll.scrollBar:IsShown())
    press("Cancel")
    assert(not w:IsShown())
end)
test("compact stays in sync with native changes, including unreadable combat data", function()
    local saved, p = slots, F.panel
    slots = {[5]={"PET_MODE_DEFENSIVE",nil,true,true}, [10]={"PET_MODE_PASSIVE",nil,true,false},
        [4]={"Knurren",nil,false,false,true,true,14916}, [6]={"Claw",nil,false,false,true,true,16830}}
    local d = F.loadSettings({})
    assert(F.applySettings(d))
    local full = p.layoutWidth
    F.togglePetControls()
    assert(p.layoutWidth <= full and p.compactStance.layoutWidth >= 24)
    assert(p.compactStance.stance == "Defensive")
    combat = true
    slots[5][4], slots[10][4], slots[4][6] = false, true, false
    event("PET_BAR_UPDATE")
    flush()
    assert(p.compactStance.stance == "Passive" and dungeonButton.mark.shown and not dungeonButton.warning.shown)
    slots[10][4] = secret
    F.refresh()
    assert(not p.compactStance.stance and not dungeonButton.mark.shown)
    combat = false
    slots[10][4] = true
    local oldWidth = UIParent.GetWidth
    UIParent.GetWidth = function() return 680 end
    d.scale = 2
    for i=3,4 do
        d.profiles[i]=F.copy(d.profiles[1])
        d.profiles[i].label="Long custom profile "..i
        d.profiles[i].favorite="None"
    end
    assert(F.applySettings(d))
    assert(p.layoutWidth * p.scale <= 680 and p.viewToggle.shown)
    slots, UIParent.GetWidth = saved, oldWidth
    assert(F.applySettings(F.loadSettings({})))
end)
test("isolated vitals skip binding preparation and still detect death", function()
    local bind, calls = F.bind, 0
    F.bind = function(...) calls = calls + 1 return bind(...) end
    event("UNIT_HEALTH","pet")
    flush()
    assert(calls == 0)
    dead = true
    event("UNIT_HEALTH","pet")
    flush()
    assert(calls > 0 and not soloButton.mark.shown)
    F.bind, dead = bind, false
    F.refresh()
end)
test("optional skills skip only missing spells and still require core Growl", function()
    local profile=F.copy(F.defaults.profiles[1])
    profile.rules=assert(F.parseRules("2649=on, 16830=off?"))
    local pet={stance="Defensive",slots={Defensive=5},abilities={{name="Knurren",id=2649,on=true}}}
    assert(F.rulesText(profile.rules)=="2649=on, 16830=off?")
    assert(F.matchesProfile(profile,pet) and F.macro(profile,pet))
    pet.abilities[2]={name="Claw",id=16830,on=true}
    assert(not F.matchesProfile(profile,pet) and F.macro(profile,pet):find("Claw"))
    pet.abilities[1]=pet.abilities[2]
    assert(not F.matchesProfile(profile,pet) and not F.macro(profile,pet))
    assert(not F.parseRules("2649=on??"))
    assert(F.profilesOverlap(profile,{stance="Defensive",rules={}}))
    assert(not F.profilesOverlap(profile,{stance="Defensive",rules={{id=2649,on=false}}}))
end)
test("color previews and optional settings are drafts until Save", function()
    local old, original = ColorPickerFrame, slots
    slots={[5]={"PET_MODE_DEFENSIVE",nil,true,true},[4]={"Knurren",nil,false,false,true,true,14916},
        [6]={"Claw",nil,false,false,true,true,16830}}
    local picker
    ColorPickerFrame={SetupColorPickerAndShow=function(_,opts) picker=opts end,
        GetColorRGB=function() return 1,0.5,0 end}
    assert(F.applySettings(F.loadSettings({})))
    F.openSettings()
    press("Solo")
    local pick,w
    for _,f in ipairs(frames) do
        if f.ability and f.buttons and f:IsVisible() and f.ability.name=="Claw" then pick=f end
        if f.globalName=="ForeverPetModesSettings" then w=f end
    end
    pick.buttons[2].scripts.OnClick()
    pick.optional.scripts.OnClick()
    assert(w.previewSummary:GetText():find("Claw") and w.previewSummary:GetText():find("if present"))
    press("Advanced")
    local color=fieldControl("Active color (hex)","EditBox")
    color.swatch.scripts.OnClick()
    picker.swatchFunc()
    assert(color:GetText()=="FF8000" and F.db.profiles[1].color=="237440")
    picker.cancelFunc()
    assert(color:GetText()=="237440")
    color.swatch.scripts.OnClick()
    picker.swatchFunc()
    press("Save")
    assert(F.db.profiles[1].rules[2].optional and F.db.profiles[1].color=="FF8000")
    F.openSettings()
    press("New profile")
    assert(w.overlap:GetText():find("Solo"))
    press("Cancel")
    assert(#F.db.profiles==2)
    ColorPickerFrame,slots=old,original
    assert(F.applySettings(F.loadSettings({})))
end)
test("compact geometry contains the badge, stance, skills and expand control at high scale", function()
    local p=F.panel
    combat,dead,exists,bar=false,false,true,true
    local oldWidth,oldSlots=UIParent.GetWidth,slots
    local function check(width, scale, n, mode, badge, count)
        UIParent.GetWidth = function() return width end
        local d = F.loadSettings({petControlsCollapsed=true, scale=scale, skillDisplay=mode, showHappiness=badge})
        for i=3,n do
            d.profiles[i]={label="Custom "..i,icon=1,rules={},color="123456",stance="Defensive",favorite="None"}
        end
        slots = {[5]={"PET_MODE_DEFENSIVE",nil,true,true},[10]={"PET_MODE_PASSIVE",nil,true,false}}
        if count==0 then d.profiles[1].rules,d.profiles[2].rules={},{} end
        for k=1,count do
            slots[k]={k==1 and "Knurren" or "Skill "..k,132110,false,false,true,true,k==1 and 14916 or 16000+k}
        end
        assert(F.applySettings(d))
        assert(p.layoutWidth*p.scale <= width)
        local diameter = p.crest.layoutWidth
        assert(diameter == p.crest.layoutHeight and diameter >= 27 and diameter <= p.layoutHeight)
        local center = p.crest.lastPoint[4]
        assert(center == p.compactBody.lastPoint[4] and p.crest.lastPoint[5] == 0)
        assert(center - diameter / 2 >= 0 and center + diameter / 2 <= p.dragStrip.layoutWidth - 2)
        local paw = p.readiness
        local ringX = center + paw.glow.lastPoint[4]
        assert(ringX == center + diameter / 32)
        assert(math.abs(paw.glow.layoutWidth * 40 / 128 - diameter * 56 / 128) < 0.001)
        local badgeRight = ringX + paw.badge.lastPoint[4] + paw.badge.layoutWidth / 2
        local hitRight = center + diameter / 2 - paw.hitInsets[2]
        assert(badgeRight <= hitRight and hitRight <= p.dragStrip.layoutWidth)
        local endX = p.layoutWidth - p.viewToggle.layoutWidth - F.panelMetrics.padding
        assert(p.compactSkillsX + p.compactSkillsWidth < endX)
        local stance = p.compactStance
        assert(stance.lastPoint[2] + stance.layoutWidth <= p.compactSkillsX)
        if badge then assert(p.moodIcon.lastPoint[2] + p.moodIcon.layoutWidth <= stance.lastPoint[2]) end
        for k=1,count do
            local chip = p.chips[k]
            assert(chip.shown and chip.x + chip.layoutWidth <= p.compactSkillsWidth)
            assert(chip.y + chip.layoutHeight <= p.layoutHeight - 2*F.panelMetrics.padding)
        end
    end
    for _,width in ipairs({600,820,1200,1920}) do
        for _,scale in ipairs({0.7,1,1.5,2}) do
            for _,n in ipairs({2,3,4,7}) do
                for _,mode in ipairs({"Name only","Icon only","Icon and name"}) do
                    for _,count in ipairs({0,1,2,4}) do
                        check(width,scale,n,mode,true,count)
                        check(width,scale,n,mode,false,count)
                    end
                end
            end
        end
    end
    UIParent.GetWidth,slots=oldWidth,oldSlots
    assert(F.applySettings(F.loadSettings({})))
end)
do
    local oldSlots, oldInside, oldHasPetUI = slots, inside, HasPetUI
    local oldInstance, oldGroup, oldInfo, oldGUID = IsInInstance, IsInGroup, GetInstanceInfo, UnitGUID
    local p, paw = F.panel, F.panel.readiness
    local kind, instance, grouped, pet, hunter = "party", 125, true, "Pet-A", true
    function IsInInstance() return inside, kind end
    function IsInGroup() return grouped end
    function GetInstanceInfo() return nil, nil, nil, nil, nil, nil, nil, instance end
    function UnitGUID(unit) if unit == "pet" then return pet end end
    function HasPetUI() return true, hunter end
    local function setBar(passive, growl)
        slots = {
            [4]={"Knurren", nil, false, false, true, growl, 14916},
            [5]={"PET_MODE_DEFENSIVE", nil, true, not passive},
            [10]={"PET_MODE_PASSIVE", nil, true, passive},
        }
    end
    local function update(name, unit)
        event(name, unit)
        flush()
    end
    local function visible(expected)
        assert(paw:IsShown() == expected and (paw.notice ~= nil) == expected)
        assert(paw.glow:IsShown() == expected and paw.badge:IsVisible() == expected)
        if not expected then assert(not paw.card:IsShown()) end
    end
    local function fresh()
        instance, inside, kind, grouped, pet, hunter = 125, true, "party", true, "Pet-A", true
        exists, dead, bar = true, false, true
        setBar(false, true)
        assert(F.applySettings(F.loadSettings({})))
        visible(true)
    end

    test("readiness halo follows the seal and leaves the profile buttons above the glow", function()
        fresh()
        local glow, badge = paw.glow, paw.badge
        assert(glow.parent == p and glow.layer == "OVERLAY" and badge.parent == paw)
        assert(glow.texturePath == [[Interface\AddOns\ForeverPetModes\Media\Readiness]])
        assert(badge.texturePath == glow.texturePath and badge.layoutWidth >= 14)
        assert(glow.texCoords[1] == 0 and glow.texCoords[2] == 0.5)
        assert(badge.texCoords[1] == 0.5 and badge.texCoords[2] == 1)
        assert(glow.lastPoint[2] == paw and glow.lastPoint[4] == 0 and glow.layoutWidth == 48)
        F.togglePetControls()
        assert(glow.lastPoint[4] > 0 and glow.layoutWidth == glow.layoutHeight)
        F.togglePetControls()
        assert(glow.lastPoint[4] == 0 and glow.layoutWidth == 48)
        paw.scripts.OnClick(paw, "RightButton")
        visible(false)
    end)

    test("readiness uses the live rank and the same accessible paw in both layouts", function()
        local messages = #chat
        fresh()
        assert(paw.lastPoint[2] == p.mantle.seal and paw.layoutWidth == 30)
        assert(paw.frameLevel > p.dragStrip:GetFrameLevel() and not paw.protected)
        assert(paw.notice.profile == F.db.profiles[2] and paw.notice.context == "Dungeon")
        local changes = paw.notice.changes
        assert(#changes == 2 and changes[1].current == "Defensive" and changes[1].target == "Passive")
        assert(changes[2].name == "Knurren" and changes[2].current == "ON" and changes[2].target == "OFF")
        paw.scripts.OnEnter()
        assert(paw.card:IsShown() and paw.card.action:GetText():find("Dungeon"))
        assert(paw.card.lastPoint[1] == "BOTTOMLEFT" and paw.card.lastPoint[2] == p)
        assert(paw.card.changes[2].name:GetText() == "Knurren")
        setBar(true, true)
        update("PET_BAR_UPDATE")
        assert(paw.card:IsShown() and paw.card.changes[1].name:GetText() == "Knurren")
        assert(not paw.card.changes[2].name:IsShown() and #paw.notice.changes == 1)
        paw.scripts.OnLeave()
        assert(not paw.card:IsShown())
        local d = F.copy(F.db)
        d.locked, d.showHappiness, d.title = true, false, false
        assert(F.applySettings(d))
        F.togglePetControls()
        visible(true)
        assert(p.compact and not p.dragStrip:IsShown() and paw.lastPoint[2] == p.crest)
        assert(paw.layoutWidth == p.crest.layoutWidth and paw.layoutHeight == p.crest.layoutHeight)
        local position = F.db.position
        paw.scripts.OnDragStart()
        paw.scripts.OnDragStop()
        assert(position == F.db.position)
        paw.scripts.OnEnter()
        assert(paw.card:IsShown() and not paw.attributes.type1 and #chat == messages)
        setBar(true, false)
        update("PET_BAR_UPDATE")
        visible(false)
        F.togglePetControls()
        setBar(false, true)
        update("PET_BAR_UPDATE")
        visible(true)
    end)

    test("readiness dismissal follows this pet and visit across layout, zone and combat refreshes", function()
        fresh()
        paw.scripts.OnEnter()
        paw.scripts.OnClick(paw, "RightButton")
        visible(false)
        F.togglePetControls()
        update("UNIT_PET", "party1")
        update("UNIT_PET", "player")
        update("ZONE_CHANGED_NEW_AREA")
        update("PLAYER_ENTERING_WORLD")
        update("GROUP_ROSTER_UPDATE")
        combat = true
        update("PLAYER_REGEN_DISABLED")
        combat = false
        update("PLAYER_REGEN_ENABLED")
        visible(false)
        pet = "Pet-B"
        update("UNIT_PET", "player")
        visible(true)
        paw.scripts.OnClick(paw, "RightButton")
        exists = false
        update("UNIT_PET", "player")
        visible(false)
        exists = true
        update("UNIT_PET", "player")
        visible(true)
        paw.scripts.OnClick(paw, "RightButton")
        instance = 126
        update("PLAYER_ENTERING_WORLD")
        visible(true)
        paw.scripts.OnClick(paw, "RightButton")
        kind = "raid"
        update("PLAYER_ENTERING_WORLD")
        visible(true)
        assert(paw.notice.context == "Raid")
        inside, kind = false, "none"
        setBar(true, false)
        update("PLAYER_ENTERING_WORLD")
        visible(false)
        grouped = false
        update("GROUP_ROSTER_UPDATE")
        visible(true)
        assert(paw.notice.profile == F.db.profiles[1])
        paw.scripts.OnClick(paw, "RightButton")
        grouped = true
        update("GROUP_ROSTER_UPDATE")
        grouped = false
        update("GROUP_ROSTER_UPDATE")
        visible(true)
    end)

    test("readiness requires a known context, live Hunter, readable state and actionable button", function()
        fresh()
        paw.scripts.OnEnter()
        combat = true
        update("PLAYER_REGEN_DISABLED")
        visible(false)
        combat = false
        update("PLAYER_REGEN_ENABLED")
        visible(true)
        for _, value in ipairs({"arena", "pvp", "scenario", "none", secret}) do
            kind = value
            F.refresh()
            visible(false)
        end
        inside, kind, grouped = false, "none", secret
        F.refresh()
        visible(false)
        inside, kind, instance = true, "party", secret
        F.refresh()
        visible(false)
        instance, pet = 125, secret
        F.refresh()
        visible(false)
        pet, hunter = "Pet-A", false
        F.refresh()
        visible(false)
        hunter, dead = true, true
        F.refresh()
        visible(false)
        dead, bar = false, false
        F.refresh()
        visible(false)
        bar, slots[5][4] = true, false
        F.refresh()
        visible(false)
        setBar(false, secret)
        F.refresh()
        visible(false)
        setBar(false, nil)
        F.refresh()
        visible(false)
        slots[4] = nil
        F.refresh()
        visible(false)
        setBar(false, true)
        PetActionButton10 = nil
        F.refresh()
        visible(false)
        PetActionButton10 = nativeButton
        F.refresh()
        visible(true)
        local oldModifier = IsModifierKeyDown
        IsModifierKeyDown = function() return true end
        update("MODIFIER_STATE_CHANGED")
        visible(false)
        IsModifierKeyDown = oldModifier
        update("MODIFIER_STATE_CHANGED")
        visible(true)
    end)

    test("Solo readiness follows manual Dungeon switches until right-click dismissal", function()
        for _, compact in ipairs({false,true}) do
            fresh()
            inside,kind,grouped = false,"none",false
            assert(F.applySettings(F.loadSettings({petControlsCollapsed=compact})))
            visible(false)
            local function switch(button, passive)
                button.scripts.PreClick(button, "LeftButton")
                setBar(passive, not passive)
                button.scripts.PostClick(button, "LeftButton")
            end
            switch(dungeonButton, true)
            visible(true)
            assert(paw.notice.profile == F.db.profiles[1] and #paw.notice.changes == 2)
            switch(soloButton, false)
            visible(false)
            slots[4][6] = false
            update("PET_BAR_UPDATE")
            visible(true)
            paw.scripts.OnClick(paw, "RightButton")
            switch(soloButton, false)
            switch(dungeonButton, true)
            visible(false)
        end
    end)

    test("readiness follows manual stance and skill changes and keeps partial fixes visible", function()
        fresh()
        local chip = p.chips[1].action
        chip.scripts.PreClick(chip)
        slots[4][6] = false
        chip.scripts.PostClick(chip)
        visible(true)
        assert(#paw.notice.changes == 1 and paw.notice.changes[1].name == "Stance")
        chip.scripts.PreClick(chip)
        chip.scripts.PostClick(chip)
        visible(true)
        slots[4][6] = true
        update("PET_BAR_UPDATE")
        visible(true)
        fresh()
        soloButton.scripts.PostClick(soloButton, "LeftButton")
        visible(true)
        fresh()
        setBar(true, true)
        F.refresh()
        local defensive = p.stanceMenu.choices[1]
        defensive.scripts.PreClick(defensive)
        defensive.scripts.PostClick(defensive)
        visible(true)
        setBar(false, true)
        update("PET_BAR_UPDATE")
        visible(true)
        fresh()
        dungeonButton.scripts.PostClick(dungeonButton, "LeftButton")
        assert(F.pending)
        visible(false)
        for _ = 1, 4 do flush() end
        assert(F.failedProfile == F.db.profiles[2])
        visible(false)
        setBar(true, false)
        F.refresh()
        assert(not F.failedProfile)
        visible(false)
    end)

    test("readiness remembers explicit preferences and skips optional but never required missing rules", function()
        fresh()
        local d = F.copy(F.db)
        local custom = {label="Quiet", stance="Passive", icon=132110, color="123456", favorite="None",
            rules=assert(F.parseRules("2649=off, 14916=off, 17253=off?"))}
        table.insert(d.profiles, custom)
        F.ensureProfileIDs(d)
        d.readiness.dungeon = custom.bindingID
        assert(F.applySettings(d))
        visible(true)
        assert(#paw.notice.changes == 2 and paw.notice.profile == custom)
        slots[6] = {"Bite",nil,false,false,true,true,17253}
        F.refresh()
        assert(#paw.notice.changes == 3 and paw.notice.changes[3].name == "Bite")
        custom.rules[2].on = true
        F.refresh()
        visible(false)
        custom.rules[2].on = false
        custom.rules[3].optional, slots[6] = nil, nil
        F.refresh()
        visible(false)
        local restored = F.loadSettings({profiles={{label="Mine"}, {stance="Defensive"}}})
        assert(restored.readiness.solo == 0 and restored.readiness.raid == 0 and restored.readiness.dungeon == 0)
        restored = F.loadSettings({readiness={solo=0, dungeon=999999, raid="bad"}})
        assert(restored.readiness.solo == 0 and restored.readiness.dungeon == 0 and restored.readiness.raid == 0)
    end)

    test("readiness settings stage new profiles, cancel, rename, deletion and reset by stable ID", function()
        fresh()
        F.openSettings()
        press("Pet Readiness")
        choose("Dungeons", "Off")
        press("Cancel")
        visible(true)
        F.openSettings()
        press("New profile")
        fieldControl("Button label", "EditBox"):SetText("Scout")
        press("Pet Readiness")
        choose("Dungeons", "Scout")
        choose("Raids", "Off")
        press("Save")
        local id = F.db.profiles[3].bindingID
        assert(id and F.db.readiness.dungeon == id and F.db.readiness.raid == 0)
        visible(false)
        F.openSettings()
        press("Scout")
        fieldControl("Button label", "EditBox"):SetText("Watch")
        press("Save")
        assert(F.loadSettings(F.db).readiness.dungeon == id)
        F.openSettings()
        press("Watch")
        press("Remove profile")
        press("Save")
        assert(F.db.readiness.dungeon == 0 and F.db.readiness.raid == 0)
        visible(false)
        F.openSettings()
        press("Reset to defaults")
        press("Save")
        assert(F.db.readiness.solo == F.db.profiles[1].bindingID)
        assert(F.db.readiness.raid == F.db.profiles[2].bindingID)
        visible(true)
    end)

    slots, inside, HasPetUI = oldSlots, oldInside, oldHasPetUI
    IsInInstance, IsInGroup, GetInstanceInfo, UnitGUID = oldInstance, oldGroup, oldInfo, oldGUID
    assert(F.applySettings(F.loadSettings({})))
end
assert(loadfile("tests/tooltips.lua"))()(F,test,soloButton,secret)
assert(loadfile("tests/training.lua"))()(F,test,frames)
print(count .. " tests passed")
