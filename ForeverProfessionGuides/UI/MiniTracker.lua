-- Compact floating Mini-Tracker HUD showing the active leveling step and immediate reagents.

local _, ns = ...

local MiniTracker = {}
ns.MiniTracker = MiniTracker

local Theme = ns.Theme

local frame = nil

local function ensureFrame()
    if frame then
        return frame
    end

    local f = CreateFrame("Frame", "ForeverProfGuidesMiniTracker", UIParent, "BackdropTemplate")
    f:SetSize(288, 175)
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    Theme:ApplyBackdrop(f, Theme.Colors.canvasBg, Theme.Colors.border, 1)

    local dbPos = ForeverProfGuidesDB and ForeverProfGuidesDB.miniTracker
    if dbPos and dbPos.point then
        f:SetPoint(dbPos.point, UIParent, dbPos.relPoint or dbPos.point, dbPos.x or 0, dbPos.y or 0)
    else
        f:SetPoint("RIGHT", UIParent, "RIGHT", -30, 60)
    end

    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, _, relPoint, x, y = self:GetPoint()
        if ForeverProfGuidesDB then
            ForeverProfGuidesDB.miniTracker = {
                point = point,
                relPoint = relPoint,
                x = math.floor((x or 0) + 0.5),
                y = math.floor((y or 0) + 0.5),
            }
        end
    end)

    -- Header bar
    local header = CreateFrame("Frame", nil, f, "BackdropTemplate")
    header:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
    header:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, -1)
    header:SetHeight(24)
    Theme:ApplyBackdrop(header, Theme.Colors.headerBg, Theme.Colors.border, 0)

    local title = header:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    title:SetPoint("LEFT", header, "LEFT", 8, 0)
    title:SetTextColor(unpack(Theme.Colors.gold))
    f.title = title

    local closeBtn = Theme:CreateButton(header, 20, 18, "X", "default")
    closeBtn:SetPoint("RIGHT", header, "RIGHT", -4, 0)
    closeBtn:SetScript("OnClick", function()
        MiniTracker:Hide()
    end)

    local fullBtn = Theme:CreateButton(header, 38, 18, "Full", "default")
    fullBtn:SetPoint("RIGHT", closeBtn, "LEFT", -4, 0)
    fullBtn:SetScript("OnClick", function()
        if ns.MainFrame and ns.MainFrame.Show then
            ns.MainFrame:Show()
        end
    end)

    -- Current step header
    local stepPill = CreateFrame("Frame", nil, f, "BackdropTemplate")
    stepPill:SetSize(64, 18)
    stepPill:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 8, -8)
    local stepPillText = stepPill:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    stepPillText:SetPoint("CENTER", stepPill, "CENTER", 0, 0)
    stepPill.text = stepPillText
    f.stepPill = stepPill

    local recipeText = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    recipeText:SetPoint("LEFT", stepPill, "RIGHT", 6, 0)
    recipeText:SetPoint("RIGHT", f, "RIGHT", -8, 0)
    recipeText:SetJustifyH("LEFT")
    recipeText:SetWordWrap(false)
    recipeText:SetTextColor(unpack(Theme.Colors.gold))
    f.recipeText = recipeText

    local subInfo = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    subInfo:SetPoint("TOPLEFT", stepPill, "BOTTOMLEFT", 0, -4)
    subInfo:SetPoint("RIGHT", f, "RIGHT", -8, 0)
    subInfo:SetJustifyH("LEFT")
    subInfo:SetTextColor(unpack(Theme.Colors.muted))
    f.subInfo = subInfo

    f.reagentRows = {}
    for i = 1, 6 do
        local rb = CreateFrame("Button", nil, f)
        rb:SetHeight(18)
        rb:SetPoint("TOPLEFT", subInfo, "BOTTOMLEFT", 0, -6 - ((i - 1) * 20))
        rb:SetPoint("RIGHT", f, "RIGHT", -8, 0)

        local icon = rb:CreateTexture(nil, "ARTWORK")
        icon:SetSize(14, 14)
        icon:SetPoint("LEFT", rb, "LEFT", 0, 0)
        rb.icon = icon

        local text = rb:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        text:SetPoint("LEFT", icon, "RIGHT", 5, 0)
        text:SetPoint("RIGHT", rb, "RIGHT", 0, 0)
        text:SetJustifyH("LEFT")
        text:SetWordWrap(false)
        rb.text = text

        rb:SetScript("OnEnter", function(self)
            if self.reagent then
                Theme:ShowItemTooltip(self, self.reagent.itemId, self.reagent.name)
            end
        end)
        rb:SetScript("OnLeave", function()
            GameTooltip:Hide()
        end)
        rb:SetScript("OnClick", function(self)
            if self.reagent then
                Theme:HandleItemClick(self.reagent.itemId)
            end
        end)
        rb:Hide()
        f.reagentRows[i] = rb
    end

    f:Hide()
    frame = f
    return f
end

function MiniTracker:Refresh()
    local f = ensureFrame()
    if not f:IsShown() then
        return
    end

    local settings = ns:GetSettings()
    local charDB = ns:GetCharDB()
    local profKey = (ns.MainFrame and ns.MainFrame.GetActiveProfessionKey and ns.MainFrame:GetActiveProfessionKey())
        or (ns.SkillTracker and ns.SkillTracker:GetDefaultProfessionKey())
        or "alchemy"
    local prof = ns.Schema:GetProfession(profKey)
    if not prof then
        return
    end

    local rank = ns.SkillTracker and ns.SkillTracker:GetSkill(prof.id) or 0
    local startSkill = (ns.MainFrame and ns.MainFrame.GetStartSkill and ns.MainFrame:GetStartSkill()) or math.max(1, rank)
    local targetSkill = (ns.MainFrame and ns.MainFrame.GetTargetSkill and ns.MainFrame:GetTargetSkill(prof.id)) or 300
    if targetSkill < startSkill then
        targetSkill = math.min(300, startSkill)
    end

    f.title:SetText(string.format("%s (%d/%d)", prof.name, rank > 0 and rank or startSkill, targetSkill))

    for _, rb in ipairs(f.reagentRows) do
        rb:Hide()
    end

    if prof.isFishing then
        Theme:ApplyBackdrop(f.stepPill, Theme.Colors.blue, Theme.Colors.blue, 1)
        f.stepPill.text:SetText("Fishing")
        f.stepPill.text:SetTextColor(1, 1, 1, 1)
        local activeBracket = prof.levelingBrackets and prof.levelingBrackets[1]
        for _, br in ipairs(prof.levelingBrackets or {}) do
            if startSkill >= br.from and startSkill <= br.to then
                activeBracket = br
                break
            end
        end
        if activeBracket then
            local zones = {}
            for _, z in ipairs(activeBracket.zones or {}) do
                table.insert(zones, z.name)
            end
            f.recipeText:SetText(table.concat(zones, ", "))
            f.subInfo:SetText(string.format("100%% No-Getaway: %d skill", activeBracket.noGetawaySkill or 25))
        end
        f:SetHeight(82)
        return
    end

    local plan = ns.Calculator:CalculatePlan(prof, startSkill, targetSkill, {
        luck = settings.luck,
        includeBank = settings.includeBank,
        includeAlts = settings.includeAlts,
        sameFactionOnly = settings.sameFactionOnly,
        rawMaterialsOnly = settings.rawMaterialsOnly,
        stepOverrides = charDB and charDB.stepOverrides and charDB.stepOverrides[prof.id] or nil,
    })

    local step = plan.steps[1]
    if not step then
        Theme:ApplyBackdrop(f.stepPill, Theme.Colors.complete, Theme.Colors.complete, 1)
        f.stepPill.text:SetText("Done")
        f.stepPill.text:SetTextColor(0.05, 0.05, 0.05, 1)
        f.recipeText:SetText("Target skill reached!")
        f.subInfo:SetText("Open Full window to change bracket.")
        f:SetHeight(82)
        return
    end

    local dr, dg, db = Theme:GetDifficultyColor(step.difficulty)
    Theme:ApplyBackdrop(f.stepPill, { dr, dg, db, 1 }, { dr, dg, db, 1 }, 1)
    f.stepPill.text:SetText(string.format("%d->%d", step.from, step.to))
    if step.difficulty == "orange" or step.difficulty == "yellow" then
        f.stepPill.text:SetTextColor(0.08, 0.08, 0.08, 1)
    else
        f.stepPill.text:SetTextColor(1, 1, 1, 1)
    end

    f.recipeText:SetText(step.name)
    f.subInfo:SetText(string.format("Crafts: %d avg (%d %s) | %s",
        step.crafts.avg, step.selectedCrafts, settings.luck or "p90", step.sourceText or "Trainer"))

    local count = 0
    for i, r in ipairs(step.reagents or {}) do
        if i <= 6 then
            count = count + 1
            local rb = f.reagentRows[i]
            rb.reagent = r
            Theme:QueueItemLoad(r.itemId)
            rb.icon:SetTexture(Theme:GetItemIconSafe(r.itemId))
            local hex = "ff4d4d"
            if r.haveTotal >= r.needed then
                hex = "2ecc71"
            elseif r.haveTotal > 0 then
                hex = "ffd100"
            end
            rb.text:SetText(string.format("%s: |cff%s%d / %d|r (Bag %d)", r.name, hex, r.haveTotal, r.needed, r.haveBags))
            rb:Show()
        end
    end

    f:SetHeight(80 + (count * 20))
end

function MiniTracker:Show()
    local f = ensureFrame()
    f:Show()
    if ns.GetSettings then
        ns:GetSettings().showMiniTracker = true
    end
    self:Refresh()
end

function MiniTracker:Hide()
    if frame then
        frame:Hide()
    end
    if ns.GetSettings then
        ns:GetSettings().showMiniTracker = false
    end
end

function MiniTracker:Toggle()
    local f = ensureFrame()
    if f:IsShown() then
        self:Hide()
    else
        self:Show()
    end
end

ns:RegisterCallback("DB_READY", function()
    if ns:GetSettings().showMiniTracker then
        MiniTracker:Show()
    end
end)
ns:RegisterCallback("INVENTORY_UPDATED", function()
    MiniTracker:Refresh()
end)
ns:RegisterCallback("SKILLS_UPDATED", function()
    MiniTracker:Refresh()
end)
ns:RegisterCallback("UI_STATE_CHANGED", function()
    MiniTracker:Refresh()
end)
