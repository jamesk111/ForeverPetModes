local _, F = ...

-- Shared panel dimensions in UI units. Profile button spacing is user configurable.
F.panelMetrics = { padding = 9, gap = 4, dividerWidth = 14, moodSize = 36, petNameWidth = 102, chipHeight = 21, careHeight = 25 }
F.panelMetrics.gripSize = 16
F.panelMetrics.meterNumberWidth = 110
F.panelMetrics.moveGutter = 20

local artPath = "Interface\\AddOns\\ForeverPetModes\\Media\\"
function F.skinTexture(texture, name, x, y)
    texture:SetTexture(artPath .. name)
    if x then texture:SetTextureSliceMargins(x, y, x, y) end
end

local symbols = {attack=0, follow=1, stay=2, Mend=3, Feed=4, check=5}
function F.skinSymbol(texture, name)
    local cell = symbols[name]
    local column, row = cell % 4, math.floor(cell / 4)
    F.skinTexture(texture, "Symbols")
    texture:SetTexCoord(column / 4, (column + 1) / 4, row / 2, (row + 1) / 2)
end

-- A light top edge and shaded lower edge give clickable surfaces depth.
function F.surfaceGradient(texture, strength)
    texture:SetColorTexture(1, 1, 1)
    texture:SetGradient("VERTICAL", CreateColor(0, 0.02, 0.02, strength),
        CreateColor(0.81, 0.89, 0.76, strength))
end

F.defaults = {
    width = 100, height = 32, scale = 1, spacing = 4, border = 2,
    columnWidth = 0, minPanelHeight = 0,
    opacity = 0.95, skinVersion = 1, inactive = "343638", vertical = false, locked = false,
    title = true, icons = false, commandIcons = false, hideNoPet = false, hideCombat = false,
    huntersOnly = true, showMinimap = true, panelToggleClick = "Left-click", minimapAngle = 225, panelHidden = false,
    indicatorMode = "All abilities", skillDisplay = "Icon and name", pinnedAbilities = {}, showHappiness = true, showRecall = true, showCare = true,
    petControlsCollapsed = false, showHawks = true, showIdleHawks = false, hawkPosition = {}, nextProfileID = 1,
    showPetNumbers = true, trainingHints = "Useful upgrades", readiness = {},
    instance = "any", sound = false,
    position = { point = "CENTER", relative = "CENTER", x = 0, y = -135 },
    profileLabelVersion = 1,
    profiles = {
        { label = "Solo", stance = "Defensive", color = "237440", favorite = "1",
          icon = 132110, rules = { { id = 2649, on = true } } },
        { label = "Dungeon", stance = "Passive", color = "245FA1", favorite = "2",
          icon = 132311, rules = { { id = 2649, on = false } } },
    },
}

function F.copy(value)
    if type(value) ~= "table" then return value end
    local result = {}
    for key, item in pairs(value) do result[key] = F.copy(item) end
    return result
end

function F.mergeSettings(saved)
    local db = F.copy(F.defaults)
    if type(saved) == "table" then
        for key, default in pairs(F.defaults) do
            if type(saved[key]) == type(default) then db[key] = F.copy(saved[key]) end
        end
    end
    return db
end

function F.rgb(hex)
    return tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255,
        tonumber(hex:sub(5, 6), 16) / 255
end
