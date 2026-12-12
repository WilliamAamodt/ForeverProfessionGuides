-- Wowhead-styled Step-by-Step Leveling View with difficulty thresholds, inline rank
-- milestone banners, reagent status, "I'm at <skill>" advance buttons, and recipe swaps.

local _, ns = ...

local StepsView = {}
ns.StepsView = StepsView

local Theme = ns.Theme

local DIFF_TEXT_COLOR = {
    orange = { 0.08, 0.08, 0.08, 1 },
    yellow = { 0.08, 0.08, 0.08, 1 },
    green  = { 1.00, 1.00, 1.00, 1 },
    grey   = { 1.00, 1.00, 1.00, 1 },
}

function StepsView:Create(parent)
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetAllPoints(parent)
    frame.bannerPool = {}
    frame.cardPool = {}

    -- Column Header
    local colHeader = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    colHeader:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
    colHeader:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
    colHeader:SetHeight(24)
    Theme:ApplyBackdrop(colHeader, Theme.Colors.headerBg, Theme.Colors.border, 1)

    local function addCol(text, x, w, justify)
        local fs = colHeader:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        fs:SetPoint("LEFT", colHeader, "LEFT", x, 0)
        if w then
            fs:SetWidth(w)
        end
        fs:SetJustifyH(justify or "LEFT")
        fs:SetText(text)
        fs:SetTextColor(unpack(Theme.Colors.muted))
        return fs
    end

    addCol("SKILL", 10, 82, "LEFT")
    addCol("RECIPE", 104, 240, "LEFT")
    addCol("MATERIALS", 358, 200, "LEFT")
    addCol("SOURCE", 570, 150, "LEFT")
    addCol("CRAFTS", 730, 80, "LEFT")

    local body = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    body:SetPoint("TOPLEFT", colHeader, "BOTTOMLEFT", 0, -2)
    body:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
    Theme:ApplyBackdrop(body, Theme.Colors.panelBg, Theme.Colors.border, 1)

    local sf, content = Theme:CreateScrollFrame(body)
    sf:SetPoint("TOPLEFT", body, "TOPLEFT", 2, -2)
    sf:SetPoint("BOTTOMRIGHT", body, "BOTTOMRIGHT", -2, 2)

    local emptyText = content:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    emptyText:SetPoint("TOP", content, "TOP", 0, -40)
    emptyText:SetTextColor(unpack(Theme.Colors.muted))
    emptyText:Hide()

    frame.scrollFrame = sf
    frame.content = content
    frame.emptyText = emptyText

    local function acquireBanner(idx)
        if not frame.bannerPool[idx] then
            local b = CreateFrame("Frame", nil, content, "BackdropTemplate")
            b:SetHeight(42)
            Theme:ApplyBackdrop(b, Theme.Colors.blueBg, Theme.Colors.blue, 1)

            local icon = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            icon:SetPoint("TOPLEFT", b, "TOPLEFT", 10, -7)
            icon:SetText("|cff1d8dcd(i)|r")

            local title = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            title:SetPoint("LEFT", icon, "RIGHT", 6, 0)
            title:SetTextColor(1, 1, 1, 1)
            b.title = title

            local sub = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            sub:SetPoint("TOPLEFT", icon, "BOTTOMLEFT", 20, -2)
            sub:SetTextColor(unpack(Theme.Colors.muted))
            b.sub = sub

            frame.bannerPool[idx] = b
        end
        return frame.bannerPool[idx]
    end

    local function acquireCard(idx)
        if not frame.cardPool[idx] then
            local c = CreateFrame("Frame", nil, content, "BackdropTemplate")
            c.reagentButtons = {}
            c.altButtons = {}

            -- SKILL pill + "I'm at X" button
            local skillPill = CreateFrame("Frame", nil, c, "BackdropTemplate")
            skillPill:SetSize(74, 22)
            skillPill:SetPoint("TOPLEFT", c, "TOPLEFT", 8, -10)
            local skillText = skillPill:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            skillText:SetPoint("CENTER", skillPill, "CENTER", 0, 0)
            skillPill.text = skillText
            c.skillPill = skillPill

            local imAtBtn = Theme:CreateButton(c, 74, 20, "I'm at 1", "default")
            imAtBtn:SetPoint("TOPLEFT", skillPill, "BOTTOMLEFT", 0, -6)
            imAtBtn:SetScript("OnClick", function(self)
                if self.targetVal and ns.MainFrame and ns.MainFrame.SetStartSkill then
                    ns.MainFrame:SetStartSkill(self.targetVal)
                end
            end)
            c.imAtBtn = imAtBtn

            -- RECIPE header button (icon + name + tooltip)
            local recipeBtn = CreateFrame("Button", nil, c)
            recipeBtn:SetPoint("TOPLEFT", c, "TOPLEFT", 98, -8)
            recipeBtn:SetSize(250, 22)

            local rIcon = recipeBtn:CreateTexture(nil, "ARTWORK")
            rIcon:SetSize(18, 18)
            rIcon:SetPoint("LEFT", recipeBtn, "LEFT", 0, 0)
            recipeBtn.icon = rIcon

            local rName = recipeBtn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            rName:SetPoint("LEFT", rIcon, "RIGHT", 6, 0)
            rName:SetPoint("RIGHT", recipeBtn, "RIGHT", 0, 0)
            rName:SetJustifyH("LEFT")
            rName:SetWordWrap(false)
            rName:SetTextColor(unpack(Theme.Colors.gold))
            recipeBtn.nameText = rName

            recipeBtn:SetScript("OnEnter", function(self)
                if self.step then
                    Theme:ShowSpellTooltip(self, self.step.recipeId, self.step.name, function(tip)
                        if self.step.focus then
                            tip:AddLine("Requires: " .. tostring(self.step.focus), 0.35, 0.82, 0.95)
                        end
                        if self.step.forever then
                            tip:AddLine("WoW: Forever recipe", 0.49, 0.96, 0.52)
                        end
                        if self.step.note and self.step.note ~= "" then
                            tip:AddLine(self.step.note, 0.85, 0.88, 0.92, true)
                        end
                    end)
                end
            end)
            recipeBtn:SetScript("OnLeave", function()
                GameTooltip:Hide()
            end)
            c.recipeBtn = recipeBtn

            -- 4 Threshold badges [O][Y][G][Gr]
            local threshRow = CreateFrame("Frame", nil, c)
            threshRow:SetPoint("TOPLEFT", recipeBtn, "BOTTOMLEFT", 24, -2)
            threshRow:SetSize(190, 16)
            threshRow.chips = {}
            local chipKeys = { "orange", "yellow", "green", "grey" }
            local chipColors = {
                Theme.Colors.diffOrange,
                Theme.Colors.diffYellow,
                Theme.Colors.diffGreen,
                Theme.Colors.diffGrey,
            }
            for k = 1, 4 do
                local chip = CreateFrame("Frame", nil, threshRow, "BackdropTemplate")
                chip:SetSize(30, 15)
                chip:SetPoint("LEFT", threshRow, "LEFT", (k - 1) * 34, 0)
                Theme:ApplyBackdrop(chip, { 0.16, 0.17, 0.20, 0.95 }, Theme.Colors.border, 1)
                local cfs = chip:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                cfs:SetPoint("CENTER", chip, "CENTER", 0, 0)
                cfs:SetTextColor(unpack(chipColors[k]))
                chip.text = cfs
                chip.key = chipKeys[k]
                threshRow.chips[k] = chip
            end

            local tagText = threshRow:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            tagText:SetPoint("LEFT", threshRow.chips[4], "RIGHT", 6, 0)
            threshRow.tagText = tagText
            c.threshRow = threshRow

            -- Note / Focus line under thresholds
            local noteText = c:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            noteText:SetPoint("TOPLEFT", threshRow, "BOTTOMLEFT", 0, -4)
            noteText:SetWidth(226)
            noteText:SetJustifyH("LEFT")
            noteText:SetWordWrap(true)
            noteText:SetTextColor(unpack(Theme.Colors.muted))
            c.noteText = noteText

            -- SOURCE column
            local sourceText = c:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            sourceText:SetPoint("TOPLEFT", c, "TOPLEFT", 566, -10)
            sourceText:SetWidth(148)
            sourceText:SetJustifyH("LEFT")
            sourceText:SetWordWrap(true)
            c.sourceText = sourceText

            -- CRAFTS column
            local craftMain = c:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            craftMain:SetPoint("TOPLEFT", c, "TOPLEFT", 726, -10)
            craftMain:SetWidth(90)
            craftMain:SetJustifyH("LEFT")
            c.craftMain = craftMain

            local craftSub = c:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            craftSub:SetPoint("TOPLEFT", craftMain, "BOTTOMLEFT", 0, -2)
            craftSub:SetWidth(90)
            craftSub:SetJustifyH("LEFT")
            craftSub:SetTextColor(unpack(Theme.Colors.muted))
            c.craftSub = craftSub

            frame.cardPool[idx] = c
        end
        return frame.cardPool[idx]
    end

    local function acquireReagentBtn(card, idx)
        if not card.reagentButtons[idx] then
            local rb = CreateFrame("Button", nil, card)
            rb:SetHeight(18)
            rb:SetWidth(196)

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
                    local r = self.reagent
                    Theme:ShowItemTooltip(self, r.itemId, r.name, function(tip)
                        tip:AddLine(string.format("Step Need: %d (%d/craft) | Have: %d (Bag %d, Bank %d, Alts %d)",
                            r.needed, r.perCraft, r.haveTotal, r.haveBags, r.haveBank, r.haveAlts), 1, 0.82, 0)
                    end)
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

            card.reagentButtons[idx] = rb
        end
        return card.reagentButtons[idx]
    end

    local function acquireAltBtn(card, idx)
        if not card.altButtons[idx] then
            local ab = Theme:CreateButton(card, 110, 18, "Alt", "default")
            ab:SetScript("OnClick", function(self)
                if self.profId and self.stepIndex then
                    local charDB = ns:GetCharDB()
                    charDB.stepOverrides[self.profId] = charDB.stepOverrides[self.profId] or {}
                    if self.isReset then
                        charDB.stepOverrides[self.profId][self.stepIndex] = nil
                    else
                        charDB.stepOverrides[self.profId][self.stepIndex] = self.altSpellId
                    end
                    ns:FireCallback("UI_STATE_CHANGED")
                end
            end)
            card.altButtons[idx] = ab
        end
        return card.altButtons[idx]
    end

    frame.acquireBanner = acquireBanner
    frame.acquireCard = acquireCard
    frame.acquireReagentBtn = acquireReagentBtn
    frame.acquireAltBtn = acquireAltBtn
    self.frame = frame
    return frame
end

function StepsView:Update(profData, plan)
    local frame = self.frame
    if not frame then
        return
    end

    for _, b in ipairs(frame.bannerPool) do
        b:Hide()
    end
    for _, c in ipairs(frame.cardPool) do
        c:Hide()
    end

    if not plan or #plan.steps == 0 then
        frame.emptyText:SetText("No steps remaining in the selected skill bracket.")
        frame.emptyText:Show()
        frame.content:SetHeight(120)
        return
    end
    frame.emptyText:Hide()

    local charDB = ns:GetCharDB()
    local overrides = (charDB and charDB.stepOverrides and charDB.stepOverrides[profData.id]) or {}
    local tiersByThreshold = {}
    for _, t in ipairs(profData.tiers or {}) do
        if t.from > 1 then
            tiersByThreshold[t.from] = t
        end
    end

    local shownMilestone = {}
    local bannerIdx = 0
    local cardIdx = 0
    local y = -4
    local luckLabel = ({ avg = "average", p90 = "to be safe (9/10)", p99 = "to be safe (99/100)" })[plan.summary.luck] or "to be safe"

    for i, step in ipairs(plan.steps) do
        -- Insert Wowhead-style trainer milestone banner right before 75 / 150 / 225
        for _, cutoff in ipairs({ 75, 150, 225 }) do
            if not shownMilestone[cutoff] and step.to >= cutoff and plan.summary.startSkill < cutoff and tiersByThreshold[cutoff] then
                if step.from >= cutoff - 25 then
                    shownMilestone[cutoff] = true
                    local tier = tiersByThreshold[cutoff]
                    bannerIdx = bannerIdx + 1
                    local b = frame.acquireBanner(bannerIdx)
                    b:ClearAllPoints()
                    b:SetPoint("TOPLEFT", frame.content, "TOPLEFT", 2, y)
                    b:SetPoint("TOPRIGHT", frame.content, "TOPRIGHT", -2, y)
                    b.title:SetText(string.format("Train %s before %d", tier.name, tier.from))
                    b.sub:SetText(string.format("Requires %s skill %d and character level %d.", profData.name, tier.reqSkill or (cutoff - 25), tier.minCharLevel or 1))
                    b:Show()
                    y = y - 48
                end
            end
        end

        cardIdx = cardIdx + 1
        local c = frame.acquireCard(cardIdx)
        c:ClearAllPoints()
        c:SetPoint("TOPLEFT", frame.content, "TOPLEFT", 2, y)
        c:SetPoint("TOPRIGHT", frame.content, "TOPRIGHT", -2, y)

        local isCurrent = (i == 1)
        local bg = (i % 2 == 0) and Theme.Colors.rowEven or Theme.Colors.rowOdd
        Theme:ApplyBackdrop(c, bg, isCurrent and Theme.Colors.blue or Theme.Colors.border, 1)

        -- SKILL pill
        local dr, dg, db = Theme:GetDifficultyColor(step.difficulty)
        Theme:ApplyBackdrop(c.skillPill, { dr, dg, db, 1 }, { dr, dg, db, 1 }, 1)
        c.skillPill.text:SetText(string.format("%d -> %d", step.from, step.to))
        c.skillPill.text:SetTextColor(unpack(DIFF_TEXT_COLOR[step.difficulty] or DIFF_TEXT_COLOR.green))

        c.imAtBtn.targetVal = step.to
        c.imAtBtn:SetText("I'm at " .. tostring(step.to))

        -- RECIPE
        c.recipeBtn.step = step
        c.recipeBtn.icon:SetTexture(Theme:GetSpellIconSafe(step.recipeId))
        local titleExtra = ""
        if step.forever then
            titleExtra = " |cff7cf684[Forever]|r"
        end
        c.recipeBtn.nameText:SetText(step.name .. titleExtra)

        if step.colors then
            c.threshRow:Show()
            for k = 1, 4 do
                c.threshRow.chips[k]:Show()
                c.threshRow.chips[k].text:SetText(tostring(step.colors[k] or "-"))
            end
            c.threshRow.tagText:SetText(step.focus and ("|cff59d1f2[" .. step.focus .. "]|r") or "")
        else
            c.threshRow:Hide()
        end

        local noteStr = step.note or ""
        if noteStr ~= "" then
            c.noteText:SetText(noteStr)
            c.noteText:Show()
        else
            c.noteText:SetText("")
            c.noteText:Hide()
        end

        -- MATERIALS
        for _, rb in ipairs(c.reagentButtons) do
            rb:Hide()
        end
        local matY = -10
        for rIdx, r in ipairs(step.reagents or {}) do
            local rb = frame.acquireReagentBtn(c, rIdx)
            rb:ClearAllPoints()
            rb:SetPoint("TOPLEFT", c, "TOPLEFT", 354, matY)
            rb.reagent = r
            Theme:QueueItemLoad(r.itemId)
            rb.icon:SetTexture(Theme:GetItemIconSafe(r.itemId))

            local colorHex = "ff4d4d"
            if r.haveTotal >= r.needed then
                colorHex = "2ecc71"
            elseif r.haveTotal > 0 then
                colorHex = "ffd100"
            end
            rb.text:SetText(string.format("%dx %s |cff%s(%d/%d)|r", r.needed, r.name, colorHex, r.haveTotal, r.needed))
            rb:Show()
            matY = matY - 18
        end

        -- SOURCE
        local srcLine = step.sourceText or "Trainer"
        if step.sourceCost and step.sourceCost > 0 then
            srcLine = srcLine .. "\n" .. ns.Compat.FormatCopper(step.sourceCost)
        end
        if step.limited then
            srcLine = srcLine .. "\n|cffffad33Limited stock|r"
        end
        c.sourceText:SetText(srcLine)

        -- CRAFTS
        c.craftMain:SetText(tostring(step.crafts.avg))
        c.craftMain:SetTextColor(unpack(Theme.Colors.text))
        if step.crafts.guaranteed then
            c.craftSub:SetText("guaranteed")
        else
            c.craftSub:SetText(string.format("%d %s", step.selectedCrafts, luckLabel))
        end

        -- ALTERNATIVES (optional swap buttons below note)
        for _, ab in ipairs(c.altButtons) do
            ab:Hide()
        end
        local altRowHeight = 0
        local isSwapped = overrides[step.stepIndex] ~= nil
        if (step.alternatives and #step.alternatives > 0) or isSwapped then
            altRowHeight = 24
            local anchorBase = noteStr ~= "" and c.noteText or c.threshRow
            local altX = 0
            local btnCount = 0

            if isSwapped then
                btnCount = btnCount + 1
                local resetBtn = frame.acquireAltBtn(c, btnCount)
                resetBtn.profId = profData.id
                resetBtn.stepIndex = step.stepIndex
                resetBtn.isReset = true
                resetBtn:SetWidth(88)
                resetBtn:SetText("Use Default")
                resetBtn:ClearAllPoints()
                resetBtn:SetPoint("TOPLEFT", anchorBase, "BOTTOMLEFT", altX, -4)
                resetBtn:Show()
                altX = altX + 94
            end

            for _, alt in ipairs(step.alternatives or {}) do
                if alt.spellId ~= step.recipeId then
                    btnCount = btnCount + 1
                    local ab = frame.acquireAltBtn(c, btnCount)
                    ab.profId = profData.id
                    ab.stepIndex = step.stepIndex
                    ab.altSpellId = alt.spellId
                    ab.isReset = false
                    local label = "Alt: " .. alt.name
                    if #label > 22 then
                        label = string.sub(label, 1, 20) .. ".."
                    end
                    ab:SetWidth(134)
                    ab:SetText(label)
                    ab:ClearAllPoints()
                    ab:SetPoint("TOPLEFT", anchorBase, "BOTTOMLEFT", altX, -4)
                    ab:Show()
                    altX = altX + 140
                    if btnCount >= 2 then
                        break
                    end
                end
            end
        end

        local leftHeight = 56
        if noteStr ~= "" then
            local noteH = c.noteText:GetStringHeight() or 14
            leftHeight = leftHeight + noteH + 6
        end
        leftHeight = leftHeight + altRowHeight
        local matHeight = math.max(52, (#(step.reagents or {}) * 18) + 18)
        local cardHeight = math.max(66, leftHeight, matHeight)

        c:SetHeight(cardHeight)
        c:Show()
        y = y - cardHeight - 4
    end

    frame.content:SetHeight(math.max(120, -y + 10))
end
