-- The shared tooltip only knows its final (wrapped) size after Show.
return function(F, test, soloButton, secret)
    local p, oldTip = F.panel, GameTooltip
    local oldWidth, oldHeight = UIParent.GetWidth, UIParent.GetHeight
    local screenW, screenH = 704, 500
    function UIParent:GetWidth() return screenW end
    function UIParent:GetHeight() return screenH end

    local tip = {width=250, height=84, scale=1}
    GameTooltip = tip
    function tip:SetOwner(owner, anchor)
        self.owner, self.anchor, self.shown, self.point = owner, anchor, false, nil
    end
    function tip:IsOwned(owner) return owner == self.owner end
    function tip:GetOwner() return self.owner end
    function tip:GetEffectiveScale() return self.scale * UIParent:GetEffectiveScale() end
    function tip:Show() self.shown = true end
    function tip:Hide() self.shown = false end
    function tip:GetWidth() assert(self.shown) return self.width end
    function tip:GetHeight() assert(self.shown) return self.height end
    function tip:ClearAllPoints() self.point = nil end
    function tip:SetPoint(point, relative, corner, x, y)
        assert(relative == UIParent and corner == "BOTTOMLEFT" and not self.point)
        self.point, self.x, self.y = point, x*self.scale, y*self.scale
    end
    function tip:SetText(title) self.title = title end
    function tip:AddLine() end

    local restore = {}
    local function box(frame, x, y, w, h, scale)
        scale = scale or 1
        if not restore[frame] then
            restore[frame] = {frame.GetLeft, frame.GetRight, frame.GetBottom, frame.GetTop, frame.GetEffectiveScale}
        end
        function frame:GetLeft() return x/scale end
        function frame:GetRight() return (x+w)/scale end
        function frame:GetBottom() return y/scale end
        function frame:GetTop() return (y+h)/scale end
        function frame:GetEffectiveScale() return scale*UIParent:GetEffectiveScale() end
        return {left=x, right=x+w, top=y+h, bottom=y}
    end
    local function hover(button, avoid)
        button.scripts.OnEnter(button)
        assert(tip.anchor == "ANCHOR_NONE" and tip.owner == button and tip.shown and tip.point)
        local w,h = tip.width*tip.scale, tip.height*tip.scale
        local x = tip.x - (tip.point == "LEFT" and 0 or tip.point == "RIGHT" and w or w/2)
        local y = tip.y - (tip.point == "BOTTOM" and 0 or tip.point == "TOP" and h or h/2)
        assert(x >= 0 and y >= 0 and x+w <= screenW and y+h <= screenH)
        assert(x >= avoid.right+3.99 or x+w <= avoid.left-3.99 or y >= avoid.top+3.99 or y+h <= avoid.bottom-3.99)
    end
    local stay = p.commands[3]
    test("Stay tooltip clears the top-edge command row and attached controls", function()
        local panel = box(p,26,324,589,176)
        box(stay,521,380,85,36)
        hover(stay,panel)
        assert(tip.title:find("Stay") and tip.point=="TOP")
        local food, tracker = p.foodPicker, p.hawkTracker
        local tray = {IsVisible=function() return true end}
        local hawk = {IsVisible=tray.IsVisible, anchor=tray}
        p.foodPicker, p.hawkTracker = tray, {badge=hawk}
        box(tray,26,270,589,50)
        local occupied = box(hawk,26,235,126,30)
        hover(stay,occupied)
        assert(tip.y == 266)
        box(soloButton,70,405,110,36)
        hover(soloButton,occupied)
        assert(tip.y == 231)
        hawk.anchor = UIParent
        hover(stay,panel)
        assert(tip.y == 266)
        p.foodPicker, p.hawkTracker = food, tracker
        stay.scripts.OnLeave(stay)
        assert(not tip.shown)
    end)

    test("Attack stays close beside a docked tracker while Solo clears it", function()
        local panel = box(p,14,324,590,176)
        local oldTracker = p.hawkTracker
        local hawk = {IsVisible=function() return true end, anchor=p}
        p.hawkTracker = {badge=hawk}
        local tracker = box(hawk,14,286,150,34)
        local attack = p.commands[1]
        box(attack,322,378,88,36)
        local oldWidth = tip.width
        tip.width = 272
        hover(attack,panel)
        assert(tip.point == "TOP" and tip.y == 320)
        box(soloButton,78,428,110,36)
        hover(soloButton,tracker)
        assert(tip.y == 282)
        tip.width = oldWidth
        p.hawkTracker = oldTracker
    end)

    test("tooltip placement keeps expanded and compact controls clear at every edge and scale", function()
        screenW, screenH = 1200, 800
        for _, compact in ipairs({false,true}) do
            assert(F.applySettings(F.loadSettings({petControlsCollapsed=compact})))
            local h = compact and 64 or 164
            local controls = compact and {soloButton,p.compactStance,p.viewToggle,p.chips[1]}
                or {soloButton,p.stanceControl,p.care[1],p.commands[1],p.commands[2],stay,p.settingsButton}
            for _, scale in ipairs({0.7,1,1.6}) do
                tip.scale = 1/scale
                for _, x in ipairs({0,700}) do
                    for _, y in ipairs({0,screenH-h}) do
                        local panel = box(p,x,y,500,h,scale)
                        for i, button in ipairs(controls) do
                            box(button,x+8+60*i,y+8,50,26,scale)
                            hover(button,panel)
                            button.scripts.OnLeave(button)
                        end
                    end
                end
            end
        end
        tip.scale = 1
        assert(F.applySettings(F.loadSettings({})))
    end)

    test("tooltip falls back to the hovered button on crowded screens and leaves other owners alone", function()
        screenW, screenH = 600, 300
        box(p,0,0,600,300)
        hover(stay,box(stay,520,120,80,40))
        local paw = p.readiness
        local notice = {context="Solo", profile=F.db.profiles[1], changes={}}
        box(paw,12,244,36,36)
        F.showReadinessCard(paw.card, p, notice)
        assert(paw.card:IsShown() and paw.card.lastPoint[2] == UIParent)
        box(paw,0,0,600,300)
        F.showReadinessCard(paw.card, p, notice)
        assert(not paw.card:IsShown())
        box(stay,0,0,600,300)
        stay.scripts.OnEnter(stay)
        assert(not tip.shown and not tip.point)
        tip.width = secret
        stay.scripts.OnEnter(stay)
        assert(not tip.shown and not tip.point)
        tip.width = 250
        local foreign = {}
        tip.Show = function(self) self.owner, self.shown = foreign, true end
        stay.scripts.OnEnter(stay)
        assert(tip.owner == foreign and tip.shown and not tip.point)
    end)
    GameTooltip = oldTip
    UIParent.GetWidth, UIParent.GetHeight = oldWidth, oldHeight
    for frame, original in pairs(restore) do
        frame.GetLeft, frame.GetRight, frame.GetBottom, frame.GetTop, frame.GetEffectiveScale = unpack(original)
    end
    assert(F.applySettings(F.loadSettings({})))
end
