local _, F = ...
local G, catalog = F.training, F.trainingCatalog
local alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local digits = {}
for i = 1, #alphabet do digits[alphabet:byte(i)] = i - 1 end

function G.point(packed, i)
    local a,b,c = packed:byte(i,i+2)
    local value = digits[a] * 4096 + digits[b] * 64 + digits[c]
    return math.floor(value / 501) / 500, (value % 501) / 500
end

local function zoneName(map, npc)
    local info = map and C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(map)
    if info and info.name then return info.name end
    if npc.zone then return npc.zone end
    local names = {}
    for _, id in ipairs(npc.zones or {}) do
        local name = C_Map and C_Map.GetAreaInfo and C_Map.GetAreaInfo(id)
        if name then names[#names+1] = name end
    end
    return #names > 0 and table.concat(names, ", ") or "Location unconfirmed"
end

local function locations(id, npc)
    if npc.locations then return npc.locations end
    local rows = {}
    local function add(map, packed)
        local instance = npc.instance == true
        local mapInfo = map and C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(map)
        if mapInfo and Enum.UIMapType and mapInfo.mapType == Enum.UIMapType.Dungeon then instance = true end
        rows[#rows+1] = {id=id, name=npc.name, map=map, zone=zoneName(map,npc), packed=packed,
            x=npc.x,y=npc.y,min=npc.min,max=npc.max,side=npc.side,class=npc.class,instance=instance}
    end
    for map, packed in pairs(npc.maps or {}) do add(map, packed) end
    if #rows == 0 then add(npc.map) end
    npc.locations = rows
    return rows
end

function G.sources(rank)
    local rows = {}
    local playerMap = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
    local level = UnitLevel("player")
    local faction = UnitFactionGroup and UnitFactionGroup("player")
    if issecretvalue(playerMap) then playerMap = nil end
    if issecretvalue(level) then level = nil end
    if issecretvalue(faction) then faction = nil end
    faction = faction and faction:lower()
    if rank.sourceCache and rank.sourceMap==playerMap and rank.sourceLevel==level and rank.sourceFaction==faction then
        return rank.sourceCache
    end
    local function add(id,npc)
        for _, loc in ipairs(locations(id,npc)) do rows[#rows+1] = loc end
    end
    if rank.skill.trainer and (rank.skill.key ~= "growl" or rank.number > 2) then
        for id in pairs(rank.offers or {}) do
            local npc = catalog.trainers[id]
            if npc and (npc.side == "both" or npc.side == faction) then add(id,npc) end
        end
    else
        for _, id in ipairs(rank.teachers or {}) do add(id,catalog.beasts[id]) end
    end
    local function order(row)
        local weight = not row.side and not row.min and 24 or (row.min and level and row.min > level and 16 or 0)
        if row.map ~= playerMap or not playerMap then weight = weight + 8 end
        if row.instance then weight = weight + 4 end
        if row.class then weight = weight + 2 end
        if not row.x and not row.packed then weight = weight + 1 end
        return weight
    end
    table.sort(rows,function(a,b)
        local x,y = order(a),order(b)
        if x ~= y then return x < y end
        if a.name ~= b.name then return a.name < b.name end
        if a.id ~= b.id then return a.id < b.id end
        return (a.map or 0) < (b.map or 0)
    end)
    rank.sourceCache,rank.sourceMap,rank.sourceLevel,rank.sourceFaction = rows,playerMap,level,faction
    return rows
end

-- A catalog match is a fact about a beast. A destination additionally needs
-- a useful rank, a readable hunter level and an accessible teacher.
function G.destinations(rank, pet)
    local rows = {}
    if not pet or not rank then return rows end
    local state = G.advice(rank, pet, pet == G.pet)
    if state ~= "beast" and state ~= "trainer" then return rows end
    local level = UnitLevel("player")
    if issecretvalue(level) or not level or level <= 0 then return rows end
    for _, row in ipairs(G.sources(rank)) do
        if row.side or (row.min and row.min <= level) then rows[#rows+1] = row end
    end
    return rows
end

function G.canNavigate(rank, pet, source)
    if not source then return false end
    for _, row in ipairs(G.destinations(rank, pet)) do
        if row == source then return true end
    end
    return false
end

local function sourceMatch(row,query)
    return row.name:lower():find(query,1,true) or row.zone:lower():find(query,1,true)
end

function G.currentMap()
    local map = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
    if not issecretvalue(map) then return map end
end

function G.alsoTeaches(source, rank, pet)
    local extra = {}
    if not source or source.side or not pet then return extra end
    for _, other in ipairs(G.discover(source.id, source.min, "Useful upgrades", pet)) do
        if other.skill ~= rank.skill then extra[#extra+1] = other end
    end
    return extra
end

-- Index on demand, but evaluate the current pet and hunter on each visit.
local zoneIndex
function G.zoneTrips(pet, map, query)
    local trips = {}
    if not pet or not map then return trips end
    if not zoneIndex then
        zoneIndex = {}
        for id,npc in pairs(catalog.beasts) do
            for _,loc in ipairs(locations(id,npc)) do
                if loc.map then
                    local list = zoneIndex[loc.map] or {}
                    list[#list+1] = loc
                    zoneIndex[loc.map] = list
                end
            end
        end
    end
    for _,loc in ipairs(zoneIndex[map] or {}) do
        local upgrades = G.discover(loc.id, loc.min, "Useful upgrades", pet)
        local names, selected = {}, nil
        for _,r in ipairs(upgrades) do
            local name = G.name(r.skill)
            names[#names+1] = name .. " " .. r.number
            if not selected and (name:lower():find(query,1,true) or r.skill.name:lower():find(query,1,true)) then
                selected = r
            end
        end
        if not selected and sourceMatch(loc,query) then selected = upgrades[1] end
        if selected then
            trips[#trips+1] = {skill=selected.skill,rank=selected,source=loc,upgrades=upgrades,
                hint=table.concat(names, " + ")}
        end
    end
    table.sort(trips, function(a,b)
        if #a.upgrades ~= #b.upgrades then return #a.upgrades > #b.upgrades end
        if a.source.name ~= b.source.name then return a.source.name < b.source.name end
        return a.source.id < b.source.id
    end)
    return trips
end

function G.searchRank(skill, query, pet)
    if query=="" or G.name(skill):lower():find(query,1,true) or skill.name:lower():find(query,1,true) then
        local rank, score, label = G.best(skill,pet)
        if rank then return rank, score, label end
        -- Keep the index browseable even when no recommendation qualifies.
        local first = skill.ranks[1]
        local _, hint = G.advice(first,pet,pet and pet == G.pet)
        return first, 1200, hint
    end
    local best, score, label, match
    for _, rank in ipairs(skill.ranks) do
        for _, row in ipairs(G.destinations(rank,pet)) do
            if sourceMatch(row,query) then
                if not score or -rank.number < score then
                    best, score, match = rank, -rank.number, row
                    label = row.name .. "  ·  Rank " .. rank.number
                end
                break
            end
        end
    end
    return best,score,label,match
end

local GRID_X, GRID_Y = 36, 24
local DOT_GRID_X, DOT_GRID_Y = 20, 14
local MAX_CLUSTER_PINS = 4
local areaTiles, spawnMarks, pins, hookedCanvases = {}, {}, {}, {}
local activeSource, activeAnalysis, activeX, activeY
local selectedMap, activeCanvas, layerCanvas, lastRender
local mapHooked, providerAttached
local areaLayer, pinLayer, callout, notice

local function applyCircleMask(parent, tex)
    if not parent or not parent.CreateMaskTexture then return nil end
    local mask = parent:CreateMaskTexture()
    mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    mask:SetAllPoints(tex)
    tex:AddMaskTexture(mask)
    return mask
end

local function createEdges(parent, r, g, b, a)
    if F.skinTexture then
        local edge = parent:CreateTexture(nil, "BORDER")
        edge:SetAllPoints()
        F.skinTexture(edge, "Edge", 6, 4)
        edge:SetVertexColor(r, g, b, a)
        return {edge}
    end
    local edges = {}
    for _, side in ipairs({
        {"TOPLEFT", "TOPRIGHT", 0, 1},
        {"BOTTOMLEFT", "BOTTOMRIGHT", 0, 1},
        {"TOPLEFT", "BOTTOMLEFT", 1, 0},
        {"TOPRIGHT", "BOTTOMRIGHT", 1, 0},
    }) do
        local line = parent:CreateTexture(nil, "BORDER")
        line:SetColorTexture(r, g, b, a)
        line:SetPoint(side[1])
        line:SetPoint(side[2])
        if side[3] > 0 then line:SetWidth(side[3]) end
        if side[4] > 0 then line:SetHeight(side[4]) end
        edges[#edges + 1] = line
    end
    return edges
end

local function measureText(fontString)
    local textValue = fontString:GetText() or ""
    if fontString.GetUnboundedStringWidth then
        local w = fontString:GetUnboundedStringWidth()
        if w and w > 0 then return w end
    end
    if fontString.GetStringWidth then
        local w = fontString:GetStringWidth()
        if w and w > 0 then return w end
    end
    return #textValue:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") * 6
end

local function hideOverlay()
    activeCanvas, lastRender = nil, nil
    for _, tile in ipairs(areaTiles) do
        tile.fill:Hide()
        tile.edgeN:Hide()
        tile.edgeS:Hide()
        tile.edgeW:Hide()
        tile.edgeE:Hide()
    end
    for _, mark in ipairs(spawnMarks) do
        mark.border:Hide()
        mark.core:Hide()
    end
    for _, pin in ipairs(pins) do
        if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(pin) then GameTooltip:Hide() end
        if pin.pulseGroup and pin.pulseGroup.Stop then pin.pulseGroup:Stop() end
        pin:Hide()
    end
    if callout then
        if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(callout) then GameTooltip:Hide() end
        callout:Hide()
    end
    if notice then
        if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(notice) then GameTooltip:Hide() end
        notice:Hide()
    end
end

local function clearOverlay()
    activeSource, activeAnalysis, activeX, activeY, selectedMap = nil, nil, nil, nil, nil
    hideOverlay()
end

local function queryLevel(mgr, name)
    if not mgr or not mgr.GetValidFrameLevel then return nil end
    local ok, level = pcall(mgr.GetValidFrameLevel, mgr, name)
    if ok and type(level) == "number" and level > 0 then return level end
    return nil
end

local function resolveLayerLevels(mapFrame, canvas)
    local mgr = mapFrame and (mapFrame.pinFrameLevelsManager
        or (mapFrame.GetPinFrameLevelsManager and mapFrame:GetPinFrameLevelsManager()))
    local areaPoi = queryLevel(mgr, "PIN_FRAME_LEVEL_AREA_POI")
    local exploration = queryLevel(mgr, "PIN_FRAME_LEVEL_MAP_EXPLORATION")
    local topPin = math.max(
        areaPoi or 0,
        queryLevel(mgr, "PIN_FRAME_LEVEL_SUPER_TRACKED_CONTENT") or 0,
        queryLevel(mgr, "PIN_FRAME_LEVEL_WAYPOINT") or 0,
        queryLevel(mgr, "PIN_FRAME_LEVEL_GROUP_MEMBER") or 0,
        queryLevel(mgr, "PIN_FRAME_LEVEL_PLAYER_PING") or 0
    )
    local canvasLevel = canvas and canvas.GetFrameLevel and canvas:GetFrameLevel() or 0
    if topPin > 0 then
        local areaLevel
        if exploration and areaPoi and areaPoi > exploration + 1 then
            areaLevel = math.max(exploration + 2, areaPoi - 2)
        else
            areaLevel = math.max(2005, (areaPoi or topPin) - 2)
        end
        return areaLevel, topPin + 120
    end
    if mapFrame and mapFrame.AddDataProvider then
        return math.max(canvasLevel + 50, 2020), math.max(canvasLevel + 170, 2500)
    end
    return canvasLevel + 52, canvasLevel + 74
end

local function ensureLayers(mapFrame, canvas)
    if not areaLayer then
        areaLayer = CreateFrame("Frame", nil, canvas)
        areaLayer:EnableMouse(false)
        areaLayer:SetAllPoints(canvas)
        pinLayer = CreateFrame("Frame", nil, canvas)
        pinLayer:EnableMouse(false)
        pinLayer:SetAllPoints(canvas)
        layerCanvas = canvas
    elseif layerCanvas ~= canvas then
        areaLayer:SetParent(canvas)
        areaLayer:ClearAllPoints()
        areaLayer:SetAllPoints(canvas)
        pinLayer:SetParent(canvas)
        pinLayer:ClearAllPoints()
        pinLayer:SetAllPoints(canvas)
        layerCanvas = canvas
    end
    local areaLevel, pinLevel = resolveLayerLevels(mapFrame, canvas)
    areaLayer:SetFrameLevel(areaLevel)
    pinLayer:SetFrameLevel(pinLevel)
    areaLayer:Show()
    pinLayer:Show()
    return areaLevel, pinLevel
end

local function getPinScale(mapFrame)
    local cs = mapFrame and mapFrame.GetCanvasScale and mapFrame:GetCanvasScale()
    if type(cs) == "number" and cs > 1 then
        return math.max(0.45, math.min(1.0, 1 / (cs ^ 0.75)))
    end
    return 1
end

local function positionOnCanvas(frame, parent, nx, ny, w, h, scale)
    scale = scale or 1
    frame:SetScale(scale)
    frame:ClearAllPoints()
    frame:SetPoint("CENTER", parent, "TOPLEFT", (nx * w) / scale, -(ny * h) / scale)
end

local function analyzeSpawns(packed, px, py)
    local points, cells = {}, {}
    for i = 1, #packed, 3 do
        local sx, sy = G.point(packed, i)
        points[#points + 1] = {sx, sy}
        local gx = math.min(GRID_X - 1, math.max(0, math.floor(sx * GRID_X)))
        local gy = math.min(GRID_Y - 1, math.max(0, math.floor(sy * GRID_Y)))
        local key = gx * 64 + gy
        local cell = cells[key]
        if not cell then
            cell = {gx = gx, gy = gy, key = key, sumX = sx, sumY = sy, count = 1, pts = {{sx, sy}}}
            cells[key] = cell
        else
            cell.sumX = cell.sumX + sx
            cell.sumY = cell.sumY + sy
            cell.count = cell.count + 1
            cell.pts[#cell.pts + 1] = {sx, sy}
        end
    end
    -- Fill 1-cell interior gaps surrounded on at least 3 sides so wide zones read cleanly.
    if #points > 1 then
        local holes = {}
        for _, cell in pairs(cells) do
            for _, dir in ipairs({{1, 0}, {-1, 0}, {0, 1}, {0, -1}}) do
                local nx, ny = cell.gx + dir[1], cell.gy + dir[2]
                local nkey = nx * 64 + ny
                if nx >= 0 and nx < GRID_X and ny >= 0 and ny < GRID_Y and not cells[nkey] and not holes[nkey] then
                    local adj = 0
                    for _, d2 in ipairs({{1, 0}, {-1, 0}, {0, 1}, {0, -1}}) do
                        if cells[(nx + d2[1]) * 64 + (ny + d2[2])] then adj = adj + 1 end
                    end
                    if adj >= 3 then
                        holes[nkey] = {gx = nx, gy = ny, key = nkey, synthetic = true, sumX = 0, sumY = 0, count = 0, pts = {}}
                    end
                end
            end
        end
        for k, hole in pairs(holes) do cells[k] = hole end
    end
    local cellList = {}
    for _, cell in pairs(cells) do
        cell.edgeN = not cells[cell.gx * 64 + (cell.gy - 1)]
        cell.edgeS = not cells[cell.gx * 64 + (cell.gy + 1)]
        cell.edgeW = not cells[(cell.gx - 1) * 64 + cell.gy]
        cell.edgeE = not cells[(cell.gx + 1) * 64 + cell.gy]
        cellList[#cellList + 1] = cell
    end
    table.sort(cellList, function(a, b) return a.key < b.key end)
    local visited, clusters = {}, {}
    for _, start in ipairs(cellList) do
        if not visited[start.key] and not start.synthetic then
            visited[start.key] = true
            local queue = {start}
            local head, sumX, sumY, total, clusterPts = 1, 0, 0, 0, {}
            while head <= #queue do
                local cur = queue[head]
                head = head + 1
                sumX = sumX + cur.sumX
                sumY = sumY + cur.sumY
                total = total + cur.count
                for _, pt in ipairs(cur.pts) do clusterPts[#clusterPts + 1] = pt end
                for dx = -1, 1 do
                    for dy = -1, 1 do
                        local nkey = (cur.gx + dx) * 64 + (cur.gy + dy)
                        local nb = cells[nkey]
                        if nb and not visited[nkey] then
                            visited[nkey] = true
                            queue[#queue + 1] = nb
                        end
                    end
                end
            end
            local cx, cy = sumX / total, sumY / total
            local ax, ay, bestDist = clusterPts[1][1], clusterPts[1][2]
            for _, pt in ipairs(clusterPts) do
                local d = (pt[1] - cx) ^ 2 + (pt[2] - cy) ^ 2
                if not bestDist or d < bestDist then ax, ay, bestDist = pt[1], pt[2], d end
            end
            clusters[#clusters + 1] = {x = ax, y = ay, count = total, pts = clusterPts}
        end
    end
    table.sort(clusters, function(a, b)
        if a.count ~= b.count then return a.count > b.count end
        if a.x ~= b.x then return a.x < b.x end
        return a.y < b.y
    end)
    local primaryCluster, tx, ty = 1, clusters[1] and clusters[1].x, clusters[1] and clusters[1].y
    if px and py then
        local bestPlayerDist
        for idx, cluster in ipairs(clusters) do
            for _, pt in ipairs(cluster.pts) do
                local d = (pt[1] - px) ^ 2 + (pt[2] - py) ^ 2
                if not bestPlayerDist or d < bestPlayerDist then
                    tx, ty, bestPlayerDist, primaryCluster = pt[1], pt[2], d, idx
                end
            end
        end
    end
    local displayClusters = {{x = tx, y = ty, isPrimary = true}}
    for idx, cluster in ipairs(clusters) do
        if idx ~= primaryCluster and #displayClusters < MAX_CLUSTER_PINS then
            displayClusters[#displayClusters + 1] = {x = cluster.x, y = cluster.y, isPrimary = false}
        end
    end
    local dotUsed, dots = {}, {}
    if #points > 1 then
        for _, pt in ipairs(points) do
            local sx, sy = pt[1], pt[2]
            local dx = math.min(DOT_GRID_X - 1, math.max(0, math.floor(sx * DOT_GRID_X)))
            local dy = math.min(DOT_GRID_Y - 1, math.max(0, math.floor(sy * DOT_GRID_Y)))
            local dkey = dx * 32 + dy
            if not dotUsed[dkey] then
                dotUsed[dkey] = true
                local nearAnchor = false
                for _, cluster in ipairs(displayClusters) do
                    if ((sx - cluster.x) ^ 2 + (sy - cluster.y) ^ 2) < 0.032 ^ 2 then
                        nearAnchor = true
                        break
                    end
                end
                if not nearAnchor then dots[#dots + 1] = {sx, sy} end
            end
        end
    end
    return {
        totalPoints = #points,
        cells = cellList,
        clusters = clusters,
        displayClusters = displayClusters,
        primaryCluster = primaryCluster,
        tx = tx,
        ty = ty,
        dots = dots,
    }
end

local function placeAreaTile(index, cell, w, h)
    local tile = areaTiles[index]
    if not tile then
        local fill = areaLayer:CreateTexture(nil, "BACKGROUND", nil, 0)
        fill:SetColorTexture(0.96, 0.56, 0.14, 0.26)
        local function edge(p1, p2, ew, eh)
            local t = areaLayer:CreateTexture(nil, "BACKGROUND", nil, 1)
            t:SetColorTexture(1.0, 0.84, 0.34, 0.88)
            t:SetPoint(p1, fill, p1)
            t:SetPoint(p2, fill, p2)
            if ew > 0 then t:SetWidth(ew) end
            if eh > 0 then t:SetHeight(eh) end
            return t
        end
        tile = {
            fill = fill,
            edgeN = edge("TOPLEFT", "TOPRIGHT", 0, 2),
            edgeS = edge("BOTTOMLEFT", "BOTTOMRIGHT", 0, 2),
            edgeW = edge("TOPLEFT", "BOTTOMLEFT", 2, 0),
            edgeE = edge("TOPRIGHT", "BOTTOMRIGHT", 2, 0),
        }
        areaTiles[index] = tile
    end
    local cellW, cellH = w / GRID_X, h / GRID_Y
    tile.gx, tile.gy = cell.gx, cell.gy
    tile.fill:SetSize(cellW, cellH)
    tile.fill:ClearAllPoints()
    tile.fill:SetPoint("TOPLEFT", areaLayer, "TOPLEFT", cell.gx * cellW, -cell.gy * cellH)
    tile.fill:Show()
    tile.edgeN:SetShown(cell.edgeN)
    tile.edgeS:SetShown(cell.edgeS)
    tile.edgeW:SetShown(cell.edgeW)
    tile.edgeE:SetShown(cell.edgeE)
end

local function placeSpawnMark(index, sx, sy, w, h)
    local mark = spawnMarks[index]
    if not mark then
        local border = areaLayer:CreateTexture(nil, "ARTWORK", nil, 0)
        border:SetColorTexture(0.06, 0.08, 0.07, 0.92)
        border:SetSize(6, 6)
        local core = areaLayer:CreateTexture(nil, "ARTWORK", nil, 1)
        core:SetColorTexture(1.0, 0.84, 0.36, 0.96)
        core:SetSize(4, 4)
        core:SetPoint("CENTER", border, "CENTER")
        mark = {border = border, core = core}
        spawnMarks[index] = mark
    end
    mark.nx, mark.ny = sx, sy
    mark.border:ClearAllPoints()
    mark.border:SetPoint("CENTER", areaLayer, "TOPLEFT", sx * w, -sy * h)
    mark.border:Show()
    mark.core:Show()
end

local function showPinTooltip(pin)
    if not pin.source or not GameTooltip or not GameTooltip.SetOwner then return end
    local s = pin.source
    local title = s.name or s.zone or "Location"
    GameTooltip:SetOwner(pin, "ANCHOR_NONE")
    GameTooltip:SetText(title)
    local detail = s.zone or ""
    if s.min then
        detail = "Lv. " .. s.min .. (s.max and s.max ~= s.min and ("–" .. s.max) or "") .. "  ·  " .. detail
    end
    if s.class then detail = detail .. "  ·  " .. s.class end
    if s.side and s.side ~= "both" then
        detail = detail .. "  ·  " .. s.side:gsub("^%l", string.upper)
    end
    GameTooltip:AddLine(detail, 1, 1, 1, true)
    if pin.nx and pin.ny then
        local coordsLine = string.format("Coordinates: %.1f, %.1f", pin.nx * 100, pin.ny * 100)
        if activeAnalysis and activeAnalysis.totalPoints and activeAnalysis.totalPoints > 1 then
            coordsLine = coordsLine .. "  ·  " .. activeAnalysis.totalPoints .. " recorded spawns"
        end
        GameTooltip:AddLine(coordsLine, 0.85, 0.75, 0.52, true)
    end
    GameTooltip:AddLine("Right-click marker to clear", 0.58, 0.56, 0.50, true)
    F.showTooltip()
end

local function createPulseGroup(pulse)
    if not pulse.CreateAnimationGroup then return nil end
    local group = pulse:CreateAnimationGroup()
    if not group then return nil end
    group:SetLooping("REPEAT")
    local scaleAnim = group:CreateAnimation("Scale")
    scaleAnim:SetScaleFrom(0.85, 0.85)
    scaleAnim:SetScaleTo(1.70, 1.70)
    scaleAnim:SetDuration(1.8)
    scaleAnim:SetSmoothing("OUT")
    local alphaAnim = group:CreateAnimation("Alpha")
    alphaAnim:SetFromAlpha(0.75)
    alphaAnim:SetToAlpha(0)
    alphaAnim:SetDuration(1.8)
    alphaAnim:SetSmoothing("OUT")
    return group
end

local function placePin(index, x, y, kind, primary, source, pinLayerLevel, w, h, scale)
    local pin = pins[index]
    if not pin then
        pin = CreateFrame("Button", nil, pinLayer)
        pin:EnableMouse(true)
        if pin.RegisterForClicks then pin:RegisterForClicks("RightButtonUp") end
        local pulse = pin:CreateTexture(nil, "BACKGROUND", nil, 0)
        pulse:SetTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
        pulse:SetBlendMode("ADD")
        pulse:SetVertexColor(1.0, 0.84, 0.34, 0.70)
        pulse:SetSize(44, 44)
        pulse:SetPoint("CENTER")
        pin.pulse = pulse
        pin.pulseGroup = createPulseGroup(pulse)
        local rim = pin:CreateTexture(nil, "BACKGROUND", nil, 1)
        rim:SetAllPoints()
        rim:SetColorTexture(0.96, 0.79, 0.38, 1)
        applyCircleMask(pin, rim)
        pin.rim = rim
        local bg = pin:CreateTexture(nil, "BORDER")
        bg:SetPoint("TOPLEFT", 2, -2)
        bg:SetPoint("BOTTOMRIGHT", -2, 2)
        bg:SetColorTexture(0.06, 0.08, 0.07, 0.96)
        applyCircleMask(pin, bg)
        pin.bg = bg
        local icon = pin:CreateTexture(nil, "ARTWORK")
        icon:SetPoint("TOPLEFT", 3, -3)
        icon:SetPoint("BOTTOMRIGHT", -3, 3)
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        applyCircleMask(pin, icon)
        pin.icon = icon
        local hl = pin:CreateTexture(nil, "HIGHLIGHT")
        hl:SetTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
        hl:SetBlendMode("ADD")
        hl:SetAllPoints()
        pin.hl = hl
        pin:SetScript("OnEnter", showPinTooltip)
        pin:SetScript("OnLeave", function(self)
            if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
        end)
        pin:SetScript("OnClick", clearOverlay)
        pins[index] = pin
    end
    pin.pinKind, pin.nx, pin.ny, pin.primary, pin.source = kind, x, y, primary, source
    local size = (kind == "npc" and 28) or (primary and 26 or 20)
    pin:SetSize(size, size)
    pin.rim:SetColorTexture(0.96, 0.79, 0.38, 1)
    pin.bg:SetPoint("TOPLEFT", 2, -2)
    pin.bg:SetPoint("BOTTOMRIGHT", -2, 2)
    pin.bg:SetColorTexture(0.06, 0.08, 0.07, 0.96)
    pin.icon:SetTexture(source and source.side and "Interface\\Icons\\Ability_Hunter_BeastTraining"
        or "Interface\\Icons\\Ability_Hunter_BeastTaming")
    pin.icon:Show()
    if primary then
        pin.pulse:SetSize(size + 18, size + 18)
        pin.pulse:Show()
        if pin.pulseGroup and pin.pulseGroup.Play then pin.pulseGroup:Play() end
    else
        pin.pulse:Hide()
        if pin.pulseGroup and pin.pulseGroup.Stop then pin.pulseGroup:Stop() end
    end
    pin:SetFrameLevel(pinLayerLevel + (primary and 12 or 6))
    positionOnCanvas(pin, pinLayer, x, y, w, h, scale)
    pin:Show()
    return size
end

local function ensureCallout()
    if callout then return callout end
    callout = CreateFrame("Button", nil, pinLayer)
    callout:EnableMouse(true)
    if callout.RegisterForClicks then callout:RegisterForClicks("RightButtonUp") end
    local bg = callout:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0.06, 0.075, 0.07, 0.94)
    callout.edges = createEdges(callout, 0.84, 0.72, 0.44, 0.90)
    local label = callout:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    label:SetPoint("LEFT", 9, 0)
    label:SetPoint("RIGHT", -9, 0)
    label:SetJustifyH("CENTER")
    label:SetWordWrap(false)
    callout.label = label
    callout:SetScript("OnClick", clearOverlay)
    return callout
end

local function anchorCallout(w, h, pinScale)
    if not callout or not activeX or not activeY then return end
    local width = callout.pillWidth or 120
    local pinHalf = (callout.pinSize or 26) * 0.5
    local halfW = width * 0.5 * pinScale
    local cx = math.max(halfW + 8, math.min(w - halfW - 8, activeX * w))
    local yGap = pinHalf + 16
    local yLocal = -(activeY * h) / pinScale + (activeY > 0.85 and yGap or -yGap)
    callout:SetScale(pinScale)
    callout:ClearAllPoints()
    callout:SetPoint("CENTER", pinLayer, "TOPLEFT", cx / pinScale, yLocal)
end

local function positionCallout(x, y, pinLayerLevel, w, h, scale, pinSize)
    local c = ensureCallout()
    local title = activeSource.name or activeSource.zone or "Location"
    local labelText = title
    if activeSource.packed and activeAnalysis and activeAnalysis.totalPoints > 1 then
        if activeSource.min then
            local maxPart = activeSource.max and activeSource.max ~= activeSource.min and ("–" .. activeSource.max) or ""
            labelText = labelText .. "  |cffd8be84Lv. " .. activeSource.min .. maxPart .. "|r"
        elseif #activeAnalysis.clusters > 1 then
            labelText = labelText .. "  |cffd8be84" .. #activeAnalysis.clusters .. " areas|r"
        end
    else
        labelText = string.format("%s  |cffd8be84(%d, %d)|r", title,
            math.floor(x * 100 + 0.5), math.floor(y * 100 + 0.5))
    end
    c.label:SetText(labelText)
    local width = math.max(96, math.min(280, math.ceil(measureText(c.label)) + 18))
    c.pillWidth, c.pinSize = width, pinSize or 26
    c:SetSize(width, 20)
    c:SetFrameLevel(pinLayerLevel + 40)
    anchorCallout(w, h, scale)
    c:Show()
end

local function showZoneNotice(pinLayerLevel, w, h, scale)
    if not notice then
        notice = CreateFrame("Button", nil, pinLayer)
        notice:EnableMouse(true)
        if notice.RegisterForClicks then notice:RegisterForClicks("RightButtonUp") end
        local bg = notice:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        bg:SetColorTexture(0.06, 0.075, 0.07, 0.94)
        notice.edges = createEdges(notice, 0.84, 0.72, 0.44, 0.90)
        local label = notice:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        label:SetPoint("LEFT", 10, 0)
        label:SetPoint("RIGHT", -10, 0)
        label:SetJustifyH("CENTER")
        label:SetWordWrap(false)
        notice.label = label
        notice:SetScript("OnClick", clearOverlay)
    end
    local title = activeSource.name or activeSource.zone or "Location"
    notice.label:SetText(title .. "  |cffd8be84· Exact spawns not recorded in this zone|r")
    local width = math.max(180, math.min(360, math.ceil(measureText(notice.label)) + 20))
    notice:SetSize(width, 22)
    notice:SetScale(scale)
    notice:SetFrameLevel(pinLayerLevel + 40)
    notice:ClearAllPoints()
    notice:SetPoint("CENTER", pinLayer, "TOPLEFT", (0.5 * w) / scale, -(0.93 * h) / scale)
    notice:Show()
end

local function repositionAll(w, h, pinScale)
    if areaLayer and activeAnalysis then
        local cellW, cellH = w / GRID_X, h / GRID_Y
        for _, tile in ipairs(areaTiles) do
            if tile.fill:IsShown() then
                tile.fill:SetSize(cellW, cellH)
                tile.fill:ClearAllPoints()
                tile.fill:SetPoint("TOPLEFT", areaLayer, "TOPLEFT", tile.gx * cellW, -tile.gy * cellH)
            end
        end
        for _, mark in ipairs(spawnMarks) do
            if mark.border:IsShown() then
                mark.border:ClearAllPoints()
                mark.border:SetPoint("CENTER", areaLayer, "TOPLEFT", mark.nx * w, -mark.ny * h)
            end
        end
    end
    for _, pin in ipairs(pins) do
        if pin:IsShown() then
            positionOnCanvas(pin, pinLayer, pin.nx, pin.ny, w, h, pinScale)
        end
    end
    if callout and callout:IsShown() and activeX and activeY then
        anchorCallout(w, h, pinScale)
    end
    if notice and notice:IsShown() then
        notice:SetScale(pinScale)
        notice:ClearAllPoints()
        notice:SetPoint("CENTER", pinLayer, "TOPLEFT", (0.5 * w) / pinScale, -(0.93 * h) / pinScale)
    end
end

local function renderOverlay()
    if not activeSource or not WorldMapFrame or not WorldMapFrame:IsShown() or not WorldMapFrame.GetCanvas then
        hideOverlay()
        return
    end
    local currentMap = WorldMapFrame.GetMapID and WorldMapFrame:GetMapID()
    if currentMap and currentMap ~= selectedMap then
        hideOverlay()
        return
    end
    local canvas = WorldMapFrame:GetCanvas()
    if not canvas then return end
    if canvas.HookScript and not hookedCanvases[canvas] then
        canvas:HookScript("OnSizeChanged", function(c)
            if c == activeCanvas and activeSource then renderOverlay() end
        end)
        hookedCanvases[canvas] = true
    end
    local w, h = canvas:GetWidth(), canvas:GetHeight()
    if not w or not h or w <= 0 or h <= 0 then return end
    local pinScale = getPinScale(WorldMapFrame)
    if activeCanvas == canvas and lastRender and lastRender.source == activeSource and lastRender.map == selectedMap
        and math.abs(lastRender.w - w) < 0.5 and math.abs(lastRender.h - h) < 0.5
        and math.abs(lastRender.scale - pinScale) < 0.001 then
        return
    end
    hideOverlay()
    activeCanvas = canvas
    lastRender = {source = activeSource, map = selectedMap, w = w, h = h, scale = pinScale}
    local _, pinLayerLevel = ensureLayers(WorldMapFrame, canvas)
    if activeSource.packed and activeAnalysis and activeAnalysis.totalPoints > 1 then
        for i, cell in ipairs(activeAnalysis.cells) do
            placeAreaTile(i, cell, w, h)
        end
        for i, pt in ipairs(activeAnalysis.dots) do
            placeSpawnMark(i, pt[1], pt[2], w, h)
        end
        local primarySize = 26
        for i, cluster in ipairs(activeAnalysis.displayClusters) do
            local size = placePin(i, cluster.x, cluster.y, "cluster", cluster.isPrimary, activeSource, pinLayerLevel, w, h, pinScale)
            if cluster.isPrimary then primarySize = size end
        end
        positionCallout(activeX, activeY, pinLayerLevel, w, h, pinScale, primarySize)
    elseif activeX and activeY then
        local kind = activeSource.side and "npc" or "cluster"
        local size = placePin(1, activeX, activeY, kind, true, activeSource, pinLayerLevel, w, h, pinScale)
        positionCallout(activeX, activeY, pinLayerLevel, w, h, pinScale, size)
    else
        showZoneNotice(pinLayerLevel, w, h, pinScale)
    end
end

local function rescaleAndReposition()
    if not activeSource or not activeCanvas or not WorldMapFrame or not WorldMapFrame:IsShown() then return end
    local w, h = activeCanvas:GetWidth(), activeCanvas:GetHeight()
    if not w or not h or w <= 0 or h <= 0 then return end
    local pinScale = getPinScale(WorldMapFrame)
    repositionAll(w, h, pinScale)
    if lastRender then lastRender.scale, lastRender.w, lastRender.h = pinScale, w, h end
end

local function attachMapHooks(mapFrame)
    if not mapFrame then return end
    if mapHooked ~= mapFrame then
        mapFrame:HookScript("OnHide", function()
            clearOverlay()
            if F.returnFromTrainingMap then F.returnFromTrainingMap() end
        end)
        hooksecurefunc(mapFrame, "SetMapID", function(_, id)
            if not activeSource then return end
            if id ~= selectedMap then hideOverlay() else renderOverlay() end
        end)
        mapHooked = mapFrame
    end
    if mapFrame.AddDataProvider and providerAttached ~= mapFrame then
        local provider = (CreateFromMixins and MapCanvasDataProviderMixin)
            and CreateFromMixins(MapCanvasDataProviderMixin) or {}
        function provider:OnShow() renderOverlay() end
        function provider:OnHide() hideOverlay() end
        function provider:OnMapChanged() renderOverlay() end
        function provider:OnCanvasSizeChanged() renderOverlay() end
        function provider:RefreshAllData() renderOverlay() end
        function provider:OnCanvasScaleChanged() rescaleAndReposition() end
        function provider:RemoveAllData() hideOverlay() end
        mapFrame:AddDataProvider(provider)
        providerAttached = mapFrame
    end
end

function G.mapLocation(source, waypoint)
    if not source or not source.map or InCombatLockdown() then return end
    local x, y, analysis = source.x, source.y, nil
    if source.packed then
        local px, py
        if C_Map and C_Map.GetPlayerMapPosition then
            local pos = C_Map.GetPlayerMapPosition(source.map, "player")
            if pos then px, py = pos:GetXY() end
        end
        analysis = analyzeSpawns(source.packed, px, py)
        x, y = analysis.tx, analysis.ty
    end
    if waypoint and x and y and C_Map and C_Map.SetUserWaypoint and UiMapPoint and
        (not C_Map.CanSetUserWaypointOnMap or C_Map.CanSetUserWaypointOnMap(source.map)) then
        C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(source.map, x, y))
        if C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then
            C_SuperTrack.SetSuperTrackedUserWaypoint(true)
        end
    end
    activeSource, activeAnalysis, activeX, activeY, selectedMap, lastRender = source, analysis, x, y, source.map, nil
    if OpenWorldMap then
        OpenWorldMap(source.map)
    elseif WorldMapFrame then
        if ToggleWorldMap and not WorldMapFrame:IsShown() then ToggleWorldMap() end
        if not WorldMapFrame:IsShown() then WorldMapFrame:Show() end
        WorldMapFrame:SetMapID(source.map)
    end
    if not WorldMapFrame then return end
    attachMapHooks(WorldMapFrame)
    renderOverlay()
    if C_Timer and C_Timer.After then
        C_Timer.After(0, function()
            if activeSource == source and WorldMapFrame and WorldMapFrame:IsShown() then
                renderOverlay()
            end
        end)
    end
end
