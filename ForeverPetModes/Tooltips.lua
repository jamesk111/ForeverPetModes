local _, F = ...
local GAP, MARGIN = 4, 4

-- Compare everything in UIParent units. The panel, its buttons and the
-- shared game tooltip can all have different effective scales.
local function bounds(frame)
    if not frame then return end
    local l, r, t, b = frame:GetLeft(), frame:GetRight(), frame:GetTop(), frame:GetBottom()
    if issecretvalue(l) or issecretvalue(r) or issecretvalue(t) or issecretvalue(b)
        or not (l and r and t and b) then return end
    local scale = frame:GetEffectiveScale() / UIParent:GetEffectiveScale()
    return {left=l*scale, right=r*scale, top=t*scale, bottom=b*scale}
end

local function footprint(surface, owner, midX, midY, width, height)
    local area = bounds(surface)
    if not area then return end
    -- A docked tracker under Solo need not push a tip under Attack down.
    -- Check the actual span after screen-edge clamping for each direction.
    local function include(frame)
        local rect = frame and frame:IsVisible() and bounds(frame)
        if not rect then return end
        if rect.left < midX + width/2 + GAP and rect.right > midX - width/2 - GAP then
            area.top = math.max(area.top, rect.top)
            area.bottom = math.min(area.bottom, rect.bottom)
        end
        if rect.bottom < midY + height/2 + GAP and rect.top > midY - height/2 - GAP then
            area.left = math.min(area.left, rect.left)
            area.right = math.max(area.right, rect.right)
        end
    end
    include(owner)
    local panel = F.panel
    if panel and (surface == panel or surface == panel.callCard) then
        if surface == panel then
            -- The visual footer can reflow while the secure frame is locked.
            include(panel.footer)
            include(panel.foodPicker)
            include(panel.stanceMenu)
        end
        local hawks = panel.hawkTracker and panel.hawkTracker.badge
        if hawks and hawks.anchor ~= UIParent then include(hawks) end
    end
    return area
end

-- Anchor the facing edge so extra tooltip lines grow away from the controls.
local function place(tip, target, owner, surface, width, height, scale)
    local screenW, screenH = UIParent:GetWidth(), UIParent:GetHeight()
    local x, y = (target.left + target.right)/2, (target.top + target.bottom)/2
    local edge, px, py, nearest
    local function consider(point, room, needed, distance, anchorX, anchorY)
        if room >= needed + GAP + MARGIN and (not nearest or distance < nearest) then
            edge, px, py, nearest = point, anchorX, anchorY, distance
        end
    end
    local midX = math.max(MARGIN + width/2, math.min(x, screenW - MARGIN - width/2))
    local midY = math.max(MARGIN + height/2, math.min(y, screenH - MARGIN - height/2))
    local area = surface and footprint(surface, owner, midX, midY, width, height) or target
    if width <= screenW then
        consider("BOTTOM", screenH - area.top, height, area.top - y, midX, area.top + GAP)
        consider("TOP", area.bottom, height, y - area.bottom, midX, area.bottom - GAP)
    end
    if height <= screenH then
        consider("LEFT", screenW - area.right, width, area.right - x, area.right + GAP, midY)
        consider("RIGHT", area.left, width, x - area.left, area.left - GAP, midY)
    end
    if not edge then return false end
    tip:ClearAllPoints()
    tip:SetPoint(edge, UIParent, "BOTTOMLEFT", px / scale, py / scale)
    return true
end

function F.positionTooltip(tip, owner, surface, width, height)
    local target = bounds(owner)
    if not target then return end
    if issecretvalue(width) or issecretvalue(height)
        or not width or not height or width <= 0 or height <= 0 then return false end
    local scale = tip:GetEffectiveScale() / UIParent:GetEffectiveScale()
    width, height = width * scale, height * scale
    if surface and place(tip, target, owner, surface, width, height, scale) then return true end
    -- A large panel or a small screen may leave room only beside the owner.
    return place(tip, target, owner, nil, width, height, scale)
end

-- Only call this for a tooltip the addon just populated with ANCHOR_NONE.
-- Show first so wrapping, binding hints and item details count toward its size.
function F.showTooltip(surface)
    local tip = GameTooltip
    local owner = tip:GetOwner()
    tip:Show()
    if not owner or not tip:IsOwned(owner) then return end
    if not F.positionTooltip(tip, owner, surface, tip:GetWidth(), tip:GetHeight()) then
        tip:Hide()
    end
end
