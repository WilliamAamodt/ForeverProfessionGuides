-- Draggable circular Minimap launcher button for Forever Profession Guides.

local _, ns = ...

local MinimapButton = {}
ns.MinimapButton = MinimapButton

local btn = nil

local function updatePosition()
    if not btn or not Minimap then
        return
    end
    local angle = (ForeverProfGuidesDB and ForeverProfGuidesDB.minimapAngle) or 220
    local rad = math.rad(angle)
    local radius = (Minimap:GetWidth() / 2) + 10
    btn:ClearAllPoints()
    btn:SetPoint("CENTER", Minimap, "CENTER", math.cos(rad) * radius, math.sin(rad) * radius)
end

function MinimapButton:Init()
    if btn or not Minimap then
        return
    end

    local b = CreateFrame("Button", "ForeverProfGuidesMinimapButton", Minimap)
    b:SetSize(31, 31)
    b:SetFrameStrata("MEDIUM")
    b:SetFrameLevel(8)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:RegisterForDrag("LeftButton")
    b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

    local bg = b:CreateTexture(nil, "BACKGROUND")
    bg:SetSize(22, 22)
    bg:SetPoint("CENTER", b, "CENTER", 0, 0)
    bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")

    local icon = b:CreateTexture(nil, "ARTWORK")
    icon:SetSize(20, 20)
    icon:SetPoint("CENTER", b, "CENTER", 0, 1)
    icon:SetTexture(136240)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    local border = b:CreateTexture(nil, "OVERLAY")
    border:SetSize(53, 53)
    border:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

    b:SetScript("OnClick", function(_, mouseButton)
        if mouseButton == "RightButton" then
            if ns.MiniTracker and ns.MiniTracker.Toggle then
                ns.MiniTracker:Toggle()
            end
        else
            if ns.MainFrame and ns.MainFrame.Toggle then
                ns.MainFrame:Toggle()
            end
        end
    end)

    b:SetScript("OnDragStart", function(self)
        self:SetScript("OnUpdate", function()
            local mx, my = Minimap:GetCenter()
            local cx, cy = GetCursorPosition()
            local scale = Minimap:GetEffectiveScale()
            cx, cy = cx / scale, cy / scale
            local angle = math.deg(math.atan2(cy - my, cx - mx))
            if ForeverProfGuidesDB then
                ForeverProfGuidesDB.minimapAngle = angle
            end
            updatePosition()
        end)
    end)

    b:SetScript("OnDragStop", function(self)
        self:SetScript("OnUpdate", nil)
    end)

    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:ClearLines()
        GameTooltip:AddLine("|cffffd100Forever Profession Guides|r")
        GameTooltip:AddLine("Left-Click: Toggle Main Guide Window", 0.9, 0.92, 0.95)
        GameTooltip:AddLine("Right-Click: Toggle Compact Mini-Tracker", 0.9, 0.92, 0.95)
        GameTooltip:AddLine("Drag: Move around Minimap", 0.6, 0.64, 0.7)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    btn = b
    updatePosition()
    self:SetShown(ns:GetSettings().showMinimapButton)
end

function MinimapButton:SetShown(show)
    if btn then
        if show then
            btn:Show()
        else
            btn:Hide()
        end
    end
end

ns:RegisterCallback("DB_READY", function()
    MinimapButton:Init()
end)
