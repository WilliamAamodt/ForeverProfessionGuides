-- Main Wowhead-inspired Forever Profession Guides window, toolbar, segmented 1-300
-- progress track, Choose Your Luck controls, view switcher, and TradeSkill launcher.

local _, ns = ...

local MainFrame = {}
ns.MainFrame = MainFrame

local Theme = ns.Theme

local frame = nil
local activeProfKey = nil
local activeView = "shopping" -- "steps" | "shopping" | "recipes"
local customStartSkill = nil
local selectedFaction = nil
local tradeSkillHooked = false

local function getDefaultFaction()
    local info = ns.Compat.GetPlayerCharacterInfo()
    if info.faction == "Alliance" or info.faction == "Horde" then
        return info.faction
    end
    return "both"
end

function MainFrame:GetActiveProfessionKey()
    if activeProfKey and ns.Schema:GetProfession(activeProfKey) then
        return activeProfKey
    end
    activeProfKey = ns.SkillTracker and ns.SkillTracker:GetDefaultProfessionKey() or "alchemy"
    return activeProfKey
end

function MainFrame:GetStartSkill()
    if customStartSkill then
        return customStartSkill
    end
    local key = self:GetActiveProfessionKey()
    local rank = ns.SkillTracker and ns.SkillTracker:GetSkill(key) or 0
    return math.max(1, rank)
end

function MainFrame:SetStartSkill(val)
    local v = math.max(1, math.min(299, math.floor(tonumber(val) or 1)))
    customStartSkill = v
    if ns.GetCharDB then
        ns:GetCharDB().mode = "custom"
        ns:GetCharDB().customStartSkill = v
    end
    ns:FireCallback("UI_STATE_CHANGED")
end

-- Target skill is remembered per profession in ForeverProfGuidesCharDB.targetSkills.
function MainFrame:GetTargetSkill(profKey)
    profKey = profKey or self:GetActiveProfessionKey()
    local charDB = ns.GetCharDB and ns:GetCharDB()
    local saved = charDB and charDB.targetSkills and charDB.targetSkills[profKey]
    return math.max(1, math.min(300, math.floor(tonumber(saved) or 300)))
end

function MainFrame:SetTargetSkill(val)
    local v = math.max(1, math.min(300, math.floor(tonumber(val) or 300)))
    local charDB = ns.GetCharDB and ns:GetCharDB()
    if charDB then
        charDB.targetSkills = charDB.targetSkills or {}
        charDB.targetSkills[self:GetActiveProfessionKey()] = v
    end
    ns:FireCallback("UI_STATE_CHANGED")
end

-- Resets the Skill box to the logged-in character's trained rank (Target is left alone).
function MainFrame:UseCharacterSkill()
    local rank = ns.SkillTracker and ns.SkillTracker:GetSkill(self:GetActiveProfessionKey()) or 0
    customStartSkill = math.max(1, rank)
    ns:FireCallback("UI_STATE_CHANGED")
end

function MainFrame:SelectProfession(profKey, resetSkillToTrained)
    if not ns.Schema:GetProfession(profKey) then
        return
    end
    activeProfKey = profKey
    local charDB = ns.GetCharDB and ns:GetCharDB()
    if charDB then
        charDB.selectedProfession = profKey
    end
    if resetSkillToTrained ~= false then
        local rank = ns.SkillTracker and ns.SkillTracker:GetSkill(profKey) or 0
        customStartSkill = math.max(1, rank)
    end
    ns:FireCallback("UI_STATE_CHANGED")
end

local function updateSegmentedTrack(f, profData, plan, startSkill, targetSkill)
    for _, seg in ipairs(f.trackSegments) do
        seg:Hide()
    end

    local trackW = f.trackBar:GetWidth() or 780
    if trackW <= 20 then
        trackW = 780
    end
    local maxSkill = profData.maxSkill or 300

    local function xForSkill(s)
        local ratio = math.max(0, math.min(1, s / maxSkill))
        return ratio * trackW
    end

    -- Rank markers at 75, 150, 225
    for idx, cutoff in ipairs({ 75, 150, 225 }) do
        local tick = f.trackTicks[idx]
        tick:ClearAllPoints()
        tick:SetPoint("TOP", f.trackBar, "TOPLEFT", xForSkill(cutoff), 12)
        tick.label:SetText(tostring(cutoff))
    end

    -- Player / Start marker
    f.youMarker:ClearAllPoints()
    f.youMarker:SetPoint("TOP", f.trackBar, "TOPLEFT", xForSkill(startSkill), -11)
    f.youLabel:SetText("You · " .. tostring(startSkill))

    if profData.isFishing then
        local brackets = profData.levelingBrackets or {}
        for i, br in ipairs(brackets) do
            local seg = f.trackSegments[i]
            if not seg then
                seg = CreateFrame("Frame", nil, f.trackBar)
                seg:SetHeight(10)
                seg.tex = seg:CreateTexture(nil, "ARTWORK")
                seg.tex:SetAllPoints(seg)
                f.trackSegments[i] = seg
            end
            local x1 = xForSkill(br.from)
            local x2 = xForSkill(br.to)
            seg:ClearAllPoints()
            seg:SetPoint("LEFT", f.trackBar, "LEFT", x1, 0)
            seg:SetWidth(math.max(2, x2 - x1 - 1))
            local isNow = (startSkill >= br.from and startSkill <= br.to)
            if isNow then
                seg.tex:SetColorTexture(0.114, 0.553, 0.804, 1)
            elseif i % 2 == 0 then
                seg.tex:SetColorTexture(0.506, 0.506, 0.506, 1)
            else
                seg.tex:SetColorTexture(0.280, 0.280, 0.280, 1)
            end
            seg:Show()
        end
        return
    end

    local steps = profData.steps or {}
    for i, st in ipairs(steps) do
        local seg = f.trackSegments[i]
        if not seg then
            seg = CreateFrame("Frame", nil, f.trackBar)
            seg:SetHeight(10)
            seg.tex = seg:CreateTexture(nil, "ARTWORK")
            seg.tex:SetAllPoints(seg)
            f.trackSegments[i] = seg
        end
        local x1 = xForSkill(st.from)
        local x2 = xForSkill(st.to)
        seg:ClearAllPoints()
        seg:SetPoint("LEFT", f.trackBar, "LEFT", x1, 0)
        seg:SetWidth(math.max(2, x2 - x1 - 1))

        if startSkill >= st.to then
            seg.tex:SetColorTexture(0.18, 0.65, 0.35, 0.85)
        elseif startSkill >= st.from and startSkill < st.to then
            seg.tex:SetColorTexture(0.114, 0.553, 0.804, 1)
        elseif st.from >= targetSkill then
            seg.tex:SetColorTexture(0.20, 0.20, 0.22, 0.7)
        elseif i % 2 == 0 then
            seg.tex:SetColorTexture(0.506, 0.506, 0.506, 1)
        else
            seg.tex:SetColorTexture(0.290, 0.290, 0.310, 1)
        end
        seg:Show()
    end
end

local function createMainFrame()
    if frame then
        return frame
    end

    local f = CreateFrame("Frame", "ForeverProfGuidesMainFrame", UIParent, "BackdropTemplate")
    f:SetSize(880, 620)
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:SetResizable(true)
    if f.SetResizeBounds then
        f:SetResizeBounds(760, 500, 1180, 840)
    elseif f.SetMinResize then
        f:SetMinResize(760, 500)
        f:SetMaxResize(1180, 840)
    end
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    Theme:ApplyBackdrop(f, Theme.Colors.canvasBg, Theme.Colors.border, 1)

    local winDB = ForeverProfGuidesDB and ForeverProfGuidesDB.window
    if winDB and winDB.width and winDB.height then
        f:SetSize(winDB.width, winDB.height)
    end
    if winDB and winDB.point then
        f:SetPoint(winDB.point, UIParent, winDB.relPoint or winDB.point, winDB.x or 0, winDB.y or 0)
    else
        f:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    end

    local function saveWindowGeometry()
        if not ForeverProfGuidesDB then
            return
        end
        local point, _, relPoint, x, y = f:GetPoint()
        ForeverProfGuidesDB.window = {
            point = point,
            relPoint = relPoint,
            x = math.floor((x or 0) + 0.5),
            y = math.floor((y or 0) + 0.5),
            width = math.floor((f:GetWidth() or 880) + 0.5),
            height = math.floor((f:GetHeight() or 620) + 0.5),
        }
    end

    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        saveWindowGeometry()
    end)

    table.insert(UISpecialFrames, "ForeverProfGuidesMainFrame")

    -- Resize Grip (bottom right)
    local grip = CreateFrame("Button", nil, f)
    grip:SetSize(16, 16)
    grip:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -2, 2)
    local gripTex = grip:CreateTexture(nil, "OVERLAY")
    gripTex:SetAllPoints(grip)
    gripTex:SetTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:SetScript("OnMouseDown", function()
        f:StartSizing("BOTTOMRIGHT")
    end)
    grip:SetScript("OnMouseUp", function()
        f:StopMovingOrSizing()
        saveWindowGeometry()
        MainFrame:Refresh()
    end)

    -- 1. Title Bar
    local titleBar = CreateFrame("Frame", nil, f, "BackdropTemplate")
    titleBar:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
    titleBar:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, -1)
    titleBar:SetHeight(32)
    Theme:ApplyBackdrop(titleBar, Theme.Colors.headerBg, Theme.Colors.border, 0)

    local logoIcon = titleBar:CreateTexture(nil, "ARTWORK")
    logoIcon:SetSize(20, 20)
    logoIcon:SetPoint("LEFT", titleBar, "LEFT", 10, 0)
    logoIcon:SetTexture(136240)
    f.logoIcon = logoIcon

    local titleText = titleBar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    titleText:SetPoint("LEFT", logoIcon, "RIGHT", 8, 0)
    titleText:SetText("|cffffd100Forever Profession Guides|r  |cff7cf684(WoW: Forever)|r")
    f.titleText = titleText

    local closeBtn = Theme:CreateButton(titleBar, 24, 22, "X", "default")
    closeBtn:SetPoint("RIGHT", titleBar, "RIGHT", -8, 0)
    closeBtn:SetScript("OnClick", function()
        MainFrame:Hide()
    end)

    local miniBtn = Theme:CreateButton(titleBar, 52, 22, "Mini", "default")
    miniBtn:SetPoint("RIGHT", closeBtn, "LEFT", -6, 0)
    miniBtn:SetScript("OnClick", function()
        if ns.MiniTracker and ns.MiniTracker.Toggle then
            ns.MiniTracker:Toggle()
        end
    end)

    local rescanBtn = Theme:CreateButton(titleBar, 64, 22, "Rescan", "default")
    rescanBtn:SetPoint("RIGHT", miniBtn, "LEFT", -6, 0)
    rescanBtn:SetScript("OnClick", function()
        if ns.Inventory then
            ns.Inventory:ScanBags()
        end
        if ns.SkillTracker then
            ns.SkillTracker:Scan()
        end
        MainFrame:Refresh()
    end)

    -- 2. Global Toolbar (9 Profession Icon Tabs + Skill/Target Inputs + Faction)
    local toolbar = CreateFrame("Frame", nil, f, "BackdropTemplate")
    toolbar:SetPoint("TOPLEFT", titleBar, "BOTTOMLEFT", 8, -8)
    toolbar:SetPoint("TOPRIGHT", titleBar, "BOTTOMRIGHT", -8, -8)
    toolbar:SetHeight(42)
    Theme:ApplyBackdrop(toolbar, Theme.Colors.panelBg, Theme.Colors.border, 1)

    f.profButtons = {}
    local profList = ns.Schema:GetAllProfessions()
    for i, p in ipairs(profList) do
        local pb = CreateFrame("Button", nil, toolbar, "BackdropTemplate")
        pb:SetSize(32, 32)
        pb:SetPoint("LEFT", toolbar, "LEFT", 8 + ((i - 1) * 36), 0)
        Theme:ApplyBackdrop(pb, Theme.Colors.canvasBg, Theme.Colors.border, 1)

        local icon = pb:CreateTexture(nil, "ARTWORK")
        icon:SetPoint("TOPLEFT", pb, "TOPLEFT", 2, -2)
        icon:SetPoint("BOTTOMRIGHT", pb, "BOTTOMRIGHT", -2, 2)
        icon:SetTexture(p.icon or 134400)
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        pb.icon = icon

        local badge = pb:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        badge:SetPoint("BOTTOMRIGHT", pb, "BOTTOMRIGHT", -1, 1)
        badge:SetTextColor(unpack(Theme.Colors.forever))
        pb.badge = badge
        pb.profKey = p.id

        pb:SetScript("OnClick", function()
            MainFrame:SelectProfession(p.id, true)
        end)
        pb:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
            GameTooltip:ClearLines()
            GameTooltip:AddLine(p.name, 1, 0.82, 0)
            local rank, maxRank, isTrained = ns.SkillTracker and ns.SkillTracker:GetSkill(p.id)
            if isTrained then
                GameTooltip:AddLine(string.format("Trained: %d / %d", rank, maxRank), 0.18, 0.8, 0.44)
            else
                GameTooltip:AddLine("Not trained on this character (browsing mode)", 0.6, 0.64, 0.7)
            end
            GameTooltip:Show()
        end)
        pb:SetScript("OnLeave", function()
            GameTooltip:Hide()
        end)

        f.profButtons[p.id] = pb
    end

    -- Skill & Target inputs
    -- Values apply on Enter, Tab, or clicking away; Escape reverts. Focusing selects the
    -- existing text so typing replaces it (3-digit limit would otherwise drop keystrokes).
    local function createNumBox(labelTxt, anchorTarget, xOff, tooltipTitle, tooltipBody, onApply)
        local lbl = toolbar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        lbl:SetPoint("LEFT", anchorTarget, "RIGHT", xOff, 0)
        lbl:SetText(labelTxt)
        lbl:SetTextColor(unpack(Theme.Colors.muted))

        local box = CreateFrame("EditBox", nil, toolbar, "BackdropTemplate")
        box:SetSize(42, 24)
        box:SetPoint("LEFT", lbl, "RIGHT", 6, 0)
        box:SetAutoFocus(false)
        box:SetNumeric(true)
        box:SetMaxLetters(3)
        box:SetJustifyH("CENTER")
        box:SetFontObject("GameFontHighlightSmall")
        Theme:ApplyBackdrop(box, Theme.Colors.canvasBg, Theme.Colors.border, 1)

        box:SetScript("OnEditFocusGained", function(self)
            self.reverting = false
            self:HighlightText()
            Theme:ApplyBackdrop(self, Theme.Colors.canvasBg, Theme.Colors.blue, 1)
        end)
        box:SetScript("OnEditFocusLost", function(self)
            self:HighlightText(0, 0)
            Theme:ApplyBackdrop(self, Theme.Colors.canvasBg, Theme.Colors.border, 1)
            if self.reverting then
                self.reverting = false
                MainFrame:Refresh()
                return
            end
            local v = tonumber(self:GetText())
            if v then
                onApply(v)
            else
                MainFrame:Refresh()
            end
        end)
        box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
        box:SetScript("OnTabPressed", function(self) self:ClearFocus() end)
        box:SetScript("OnEscapePressed", function(self)
            self.reverting = true
            self:ClearFocus()
        end)
        box:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
            GameTooltip:ClearLines()
            GameTooltip:AddLine(tooltipTitle, 1, 0.82, 0)
            GameTooltip:AddLine(tooltipBody, 0.9, 0.92, 0.95, true)
            GameTooltip:AddLine("Type a number and press Enter (Esc cancels).", 0.6, 0.64, 0.7, true)
            GameTooltip:Show()
        end)
        box:SetScript("OnLeave", function() GameTooltip:Hide() end)
        return box
    end

    local anchorRightOfProfs = f.profButtons[profList[#profList].id]
    local skillBox = createNumBox("Skill", anchorRightOfProfs, 16,
        "Starting Skill",
        "The skill level to plan from. Defaults to your character's current rank.",
        function(v) MainFrame:SetStartSkill(v) end)
    local targetBox = createNumBox("Target", skillBox, 10,
        "Target Skill",
        "The skill level to plan up to. Steps and the Shopping List only count materials needed to reach this level. Saved per profession.",
        function(v) MainFrame:SetTargetSkill(v) end)

    local mySkillBtn = Theme:CreateButton(toolbar, 60, 24, "My Skill", "default")
    mySkillBtn:SetPoint("LEFT", targetBox, "RIGHT", 8, 0)
    mySkillBtn:SetScript("OnClick", function()
        skillBox.reverting = true
        skillBox:ClearFocus()
        targetBox:ClearFocus()
        MainFrame:UseCharacterSkill()
    end)
    mySkillBtn:HookScript("OnEnter", function(self)
        local key = MainFrame:GetActiveProfessionKey()
        local prof = ns.Schema:GetProfession(key)
        local rank, maxRank, isTrained = ns.SkillTracker and ns.SkillTracker:GetSkill(key)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:ClearLines()
        GameTooltip:AddLine("Use My Current Skill", 1, 0.82, 0)
        if isTrained then
            GameTooltip:AddLine(string.format("Set Skill to this character's %s rank (%d / %d).",
                prof and prof.name or key, rank or 0, maxRank or 0), 0.9, 0.92, 0.95, true)
        else
            GameTooltip:AddLine(string.format("%s is not trained on this character, so Skill resets to 1.",
                prof and prof.name or key), 0.9, 0.92, 0.95, true)
        end
        GameTooltip:AddLine("Your Target is not changed.", 0.6, 0.64, 0.7, true)
        GameTooltip:Show()
    end)
    mySkillBtn:HookScript("OnLeave", function() GameTooltip:Hide() end)

    -- Faction segmented toggle on right
    local btnHorde = Theme:CreateButton(toolbar, 56, 24, "Horde", "default")
    btnHorde:SetPoint("RIGHT", toolbar, "RIGHT", -8, 0)
    local btnAlliance = Theme:CreateButton(toolbar, 62, 24, "Alliance", "default")
    btnAlliance:SetPoint("RIGHT", btnHorde, "LEFT", -2, 0)

    btnAlliance:SetScript("OnClick", function()
        selectedFaction = (selectedFaction == "Alliance") and "both" or "Alliance"
        ns:FireCallback("UI_STATE_CHANGED")
    end)
    btnHorde:SetScript("OnClick", function()
        selectedFaction = (selectedFaction == "Horde") and "both" or "Horde"
        ns:FireCallback("UI_STATE_CHANGED")
    end)

    f.skillBox = skillBox
    f.targetBox = targetBox
    f.btnAlliance = btnAlliance
    f.btnHorde = btnHorde

    -- 3. Sub-Toolbar: View Tabs + Choose Your Luck
    local subBar = CreateFrame("Frame", nil, f, "BackdropTemplate")
    subBar:SetPoint("TOPLEFT", toolbar, "BOTTOMLEFT", 0, -6)
    subBar:SetPoint("TOPRIGHT", toolbar, "BOTTOMRIGHT", 0, -6)
    subBar:SetHeight(34)
    Theme:ApplyBackdrop(subBar, Theme.Colors.panelBg, Theme.Colors.border, 1)

    local tabShopping = Theme:CreateButton(subBar, 118, 24, "Shopping List", "tab")
    tabShopping:SetPoint("LEFT", subBar, "LEFT", 8, 0)
    local tabSteps = Theme:CreateButton(subBar, 112, 24, "Leveling Steps", "tab")
    tabSteps:SetPoint("LEFT", tabShopping, "RIGHT", 6, 0)
    local tabRecipes = Theme:CreateButton(subBar, 134, 24, "Recipes & Chars", "tab")
    tabRecipes:SetPoint("LEFT", tabSteps, "RIGHT", 6, 0)

    tabShopping:SetScript("OnClick", function()
        activeView = "shopping"
        MainFrame:Refresh()
    end)
    tabSteps:SetScript("OnClick", function()
        activeView = "steps"
        MainFrame:Refresh()
    end)
    tabRecipes:SetScript("OnClick", function()
        activeView = "recipes"
        MainFrame:Refresh()
    end)

    f.viewTabs = {
        shopping = tabShopping,
        steps = tabSteps,
        recipes = tabRecipes,
    }

    -- Choose Your Luck (Average | 9 in 10 | 99 in 100)
    local luck99 = Theme:CreateButton(subBar, 66, 22, "99 in 100", "pill")
    luck99:SetPoint("RIGHT", subBar, "RIGHT", -8, 0)
    local luck90 = Theme:CreateButton(subBar, 60, 22, "9 in 10", "pill")
    luck90:SetPoint("RIGHT", luck99, "LEFT", -2, 0)
    local luckAvg = Theme:CreateButton(subBar, 62, 22, "Average", "pill")
    luckAvg:SetPoint("RIGHT", luck90, "LEFT", -2, 0)

    local luckLabel = subBar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    luckLabel:SetPoint("RIGHT", luckAvg, "LEFT", -8, 0)
    luckLabel:SetText("Luck:")
    luckLabel:SetTextColor(unpack(Theme.Colors.muted))

    local function setLuck(val)
        ns:GetSettings().luck = val
        ns:FireCallback("UI_STATE_CHANGED")
    end
    luckAvg:SetScript("OnClick", function() setLuck("avg") end)
    luck90:SetScript("OnClick", function() setLuck("p90") end)
    luck99:SetScript("OnClick", function() setLuck("p99") end)

    f.luckButtons = { avg = luckAvg, p90 = luck90, p99 = luck99 }
    f.luckLabel = luckLabel

    -- 4. Segmented 1-300 Progress Track Panel
    local trackPanel = CreateFrame("Frame", nil, f, "BackdropTemplate")
    trackPanel:SetPoint("TOPLEFT", subBar, "BOTTOMLEFT", 0, -6)
    trackPanel:SetPoint("TOPRIGHT", subBar, "BOTTOMRIGHT", 0, -6)
    trackPanel:SetHeight(56)
    Theme:ApplyBackdrop(trackPanel, Theme.Colors.panelBg, Theme.Colors.border, 1)

    local summaryLine = trackPanel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    summaryLine:SetPoint("TOPLEFT", trackPanel, "TOPLEFT", 10, -7)
    summaryLine:SetPoint("RIGHT", trackPanel, "RIGHT", -10, 0)
    summaryLine:SetJustifyH("LEFT")
    summaryLine:SetTextColor(unpack(Theme.Colors.text))
    f.summaryLine = summaryLine

    local trackBar = CreateFrame("Frame", nil, trackPanel, "BackdropTemplate")
    trackBar:SetPoint("TOPLEFT", trackPanel, "TOPLEFT", 14, -30)
    trackBar:SetPoint("TOPRIGHT", trackPanel, "TOPRIGHT", -14, -30)
    trackBar:SetHeight(10)
    Theme:ApplyBackdrop(trackBar, Theme.Colors.canvasBg, Theme.Colors.border, 1)
    f.trackBar = trackBar
    f.trackSegments = {}
    f.trackTicks = {}

    for i = 1, 3 do
        local tick = CreateFrame("Frame", nil, trackBar)
        tick:SetSize(24, 12)
        local tfs = tick:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        tfs:SetPoint("CENTER", tick, "CENTER", 0, 0)
        tfs:SetTextColor(unpack(Theme.Colors.muted))
        tick.label = tfs
        f.trackTicks[i] = tick
    end

    local youMarker = CreateFrame("Frame", nil, trackBar)
    youMarker:SetSize(64, 12)
    local youLabel = youMarker:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    youLabel:SetPoint("CENTER", youMarker, "CENTER", 0, 0)
    youLabel:SetTextColor(unpack(Theme.Colors.cyan))
    f.youMarker = youMarker
    f.youLabel = youLabel

    trackBar:SetScript("OnSizeChanged", function()
        if f:IsShown() then
            MainFrame:Refresh()
        end
    end)

    -- 5. Bottom Status Bar
    local statusBar = CreateFrame("Frame", nil, f, "BackdropTemplate")
    statusBar:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 8, 8)
    statusBar:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -8, 8)
    statusBar:SetHeight(24)
    Theme:ApplyBackdrop(statusBar, Theme.Colors.panelBg, Theme.Colors.border, 1)

    local statusLeft = statusBar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    statusLeft:SetPoint("LEFT", statusBar, "LEFT", 10, 0)
    statusLeft:SetTextColor(unpack(Theme.Colors.muted))
    f.statusLeft = statusLeft

    local statusRight = statusBar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    statusRight:SetPoint("RIGHT", statusBar, "RIGHT", -20, 0)
    statusRight:SetText("Shift-Click item to link in Chat/AH  |  /fpg")
    statusRight:SetTextColor(unpack(Theme.Colors.muted))

    -- 6. Content Container
    local contentContainer = CreateFrame("Frame", nil, f)
    contentContainer:SetPoint("TOPLEFT", trackPanel, "BOTTOMLEFT", 0, -6)
    contentContainer:SetPoint("BOTTOMRIGHT", statusBar, "TOPRIGHT", 0, 6)
    f.contentContainer = contentContainer

    f.shoppingFrame = ns.ShoppingListView:Create(contentContainer)
    f.stepsFrame = ns.StepsView:Create(contentContainer)
    f.recipesFrame = ns.RecipesView:Create(contentContainer)
    f.fishingFrame = ns.FishingView:Create(contentContainer)

    f:Hide()
    frame = f
    return f
end

function MainFrame:Refresh()
    local f = createMainFrame()
    if not f:IsShown() then
        return
    end

    local profKey = self:GetActiveProfessionKey()
    local prof = ns.Schema:GetProfession(profKey)
    if not prof then
        return
    end

    selectedFaction = selectedFaction or getDefaultFaction()
    local settings = ns:GetSettings()
    local charDB = ns:GetCharDB()
    local startSkill = self:GetStartSkill()
    local targetSkill = self:GetTargetSkill(profKey)
    if targetSkill < startSkill then
        targetSkill = math.min(300, startSkill)
    end

    f.logoIcon:SetTexture(prof.icon or 136240)

    -- Profession toolbar active & trained badges
    for id, pb in pairs(f.profButtons) do
        local _, _, isTrained = ns.SkillTracker and ns.SkillTracker:GetSkill(id)
        local rank = ns.SkillTracker and ns.SkillTracker:GetSkill(id) or 0
        if id == profKey then
            Theme:ApplyBackdrop(pb, Theme.Colors.headerBg, Theme.Colors.gold, 2)
        elseif isTrained then
            Theme:ApplyBackdrop(pb, Theme.Colors.canvasBg, Theme.Colors.complete, 1)
        else
            Theme:ApplyBackdrop(pb, Theme.Colors.canvasBg, Theme.Colors.border, 1)
        end
        pb.badge:SetText(isTrained and tostring(rank) or "")
    end

    if not f.skillBox:HasFocus() then
        f.skillBox:SetText(tostring(startSkill))
    end
    if not f.targetBox:HasFocus() then
        f.targetBox:SetText(tostring(targetSkill))
    end

    f.btnAlliance:SetActive(selectedFaction == "Alliance")
    f.btnHorde:SetActive(selectedFaction == "Horde")

    for k, btn in pairs(f.luckButtons) do
        btn:SetActive(settings.luck == k)
    end

    if prof.isFishing then
        for _, tab in pairs(f.viewTabs) do
            tab:Hide()
        end
        for _, btn in pairs(f.luckButtons) do
            btn:Hide()
        end
        f.luckLabel:Hide()

        f.shoppingFrame:Hide()
        f.stepsFrame:Hide()
        f.recipesFrame:Hide()
        f.fishingFrame:Show()

        local rank, maxRank, isTrained = ns.SkillTracker and ns.SkillTracker:GetSkill("fishing")
        local rankNote = isTrained and string.format("Trained %d/%d", rank, maxRank) or "Not trained"
        f.summaryLine:SetText(string.format("|cffffd100Fishing Overview (1 - 300)|r  —  %s  |  Viewing skill %d", rankNote, startSkill))

        updateSegmentedTrack(f, prof, nil, startSkill, targetSkill)
        ns.FishingView:Update(prof, { startSkill = startSkill, targetSkill = targetSkill, faction = selectedFaction })
    else
        for key, tab in pairs(f.viewTabs) do
            tab:Show()
            tab:SetActive(activeView == key)
        end
        for _, btn in pairs(f.luckButtons) do
            btn:Show()
        end
        f.luckLabel:Show()
        f.fishingFrame:Hide()

        local overrides = (charDB and charDB.stepOverrides and charDB.stepOverrides[prof.id]) or {}
        local plan = ns.Calculator:CalculatePlan(prof, startSkill, targetSkill, {
            luck = settings.luck,
            faction = selectedFaction,
            includeBank = settings.includeBank,
            includeAlts = settings.includeAlts,
            sameFactionOnly = settings.sameFactionOnly,
            rawMaterialsOnly = settings.rawMaterialsOnly,
            stepOverrides = overrides,
        })

        local readyCount = plan.summary.distinctMaterials - plan.summary.missingMaterialTypes
        f.summaryLine:SetText(string.format(
            "|cffffd100%s|r (%d -> %d): about |cffffffff%d|r crafts avg, |cff1d8dcd%d|r to cover 9 in 10 (|cffffffff%d|r for 99 in 100)  |  |cff2ecc71%d/%d|r mats ready",
            prof.name, startSkill, targetSkill,
            plan.summary.totalAvgCrafts, plan.summary.totalP90Crafts, plan.summary.totalP99Crafts,
            readyCount, plan.summary.distinctMaterials
        ))

        updateSegmentedTrack(f, prof, plan, startSkill, targetSkill)

        if activeView == "steps" then
            f.shoppingFrame:Hide()
            f.recipesFrame:Hide()
            f.stepsFrame:Show()
            ns.StepsView:Update(prof, plan)
        elseif activeView == "recipes" then
            f.shoppingFrame:Hide()
            f.stepsFrame:Hide()
            f.recipesFrame:Show()
            ns.RecipesView:Update(prof, plan)
        else
            f.stepsFrame:Hide()
            f.recipesFrame:Hide()
            f.shoppingFrame:Show()
            ns.ShoppingListView:Update(prof, plan)
        end
    end

    -- Status bar
    local info = ns.Compat.GetPlayerCharacterInfo()
    local chars = ns.Inventory and ns.Inventory:GetTrackedCharacters(info.realm) or {}
    local currentChar = chars[1]
    local bankStatus = "Bank: visit bank to cache exact slots (using live total)"
    if currentChar and currentChar.bankUpdatedAt then
        bankStatus = "Bank cached " .. Theme:FormatRelativeTime(currentChar.bankUpdatedAt)
    end
    f.statusLeft:SetText(string.format("%s  |  %d tracked char(s) on %s", bankStatus, #chars, info.realm))
end

function MainFrame:Show()
    local f = createMainFrame()
    if not activeProfKey then
        activeProfKey = ns.SkillTracker and ns.SkillTracker:GetDefaultProfessionKey() or "alchemy"
        local rank = ns.SkillTracker and ns.SkillTracker:GetSkill(activeProfKey) or 0
        customStartSkill = math.max(1, rank)
    end
    f:Show()
    self:Refresh()
end

function MainFrame:Hide()
    if frame then
        frame:Hide()
    end
end

function MainFrame:Toggle()
    local f = createMainFrame()
    if f:IsShown() then
        self:Hide()
    else
        self:Show()
    end
end

-- Safe TradeSkill window quick-launch button (never mutates protected frames during combat)
local function tryAttachTradeSkillButton()
    if tradeSkillHooked or (InCombatLockdown and InCombatLockdown()) then
        return
    end
    local targetParent = TradeSkillFrame or ProfessionsFrame
    if not targetParent then
        return
    end
    local ok = pcall(function()
        local btn = Theme:CreateButton(targetParent, 84, 22, "FPG Guide", "accent")
        btn:SetPoint("TOPRIGHT", targetParent, "TOPRIGHT", -36, -4)
        btn:SetScript("OnClick", function()
            local tradeName = nil
            if GetTradeSkillLine then
                tradeName = GetTradeSkillLine()
            elseif C_TradeSkillUI and C_TradeSkillUI.GetTradeSkillLine then
                local _, name = C_TradeSkillUI.GetTradeSkillLine()
                tradeName = name
            end
            local prof = tradeName and ns.Schema:GetProfession(tradeName)
            if prof then
                MainFrame:SelectProfession(prof.id, true)
            end
            MainFrame:Show()
        end)
        tradeSkillHooked = true
    end)
    if not ok then
        tradeSkillHooked = false
    end
end

local hookFrame = CreateFrame("Frame")
hookFrame:RegisterEvent("TRADE_SKILL_SHOW")
hookFrame:SetScript("OnEvent", function()
    tryAttachTradeSkillButton()
end)

Theme:RegisterItemRefreshCallback(function()
    MainFrame:Refresh()
    if ns.MiniTracker and ns.MiniTracker.Refresh then
        ns.MiniTracker:Refresh()
    end
end)

ns:RegisterCallback("INVENTORY_UPDATED", function()
    MainFrame:Refresh()
end)
ns:RegisterCallback("SKILLS_UPDATED", function()
    MainFrame:Refresh()
end)
ns:RegisterCallback("UI_STATE_CHANGED", function()
    MainFrame:Refresh()
end)
