-- Wowhead-grouped Shopping List View:
-- Group 1: SOLD BY VENDORS | Group 2: GATHERED, DROPPED OR MADE BY OTHER PROFESSIONS
-- Compares live Bags, Bank, and Cross-Character Alts against Average / 9-in-10 / 99-in-100 needs.

local _, ns = ...

local ShoppingListView = {}
ns.ShoppingListView = ShoppingListView

local Theme = ns.Theme

function ShoppingListView:Create(parent)
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetAllPoints(parent)
    frame.rowPool = {}
    frame.headerPool = {}

    -- Top Filter Bar
    local filterBar = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    filterBar:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
    filterBar:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
    filterBar:SetHeight(30)
    Theme:ApplyBackdrop(filterBar, Theme.Colors.panelBg, Theme.Colors.border, 1)

    local settings = ns:GetSettings()
    local function toggleSetting(key, val)
        ns:GetSettings()[key] = val
        ns:FireCallback("UI_STATE_CHANGED")
    end

    local cbHide = Theme:CreateCheckbox(filterBar, "Hide Completed", settings.hideCompleted, function(v)
        toggleSetting("hideCompleted", v)
    end)
    cbHide:SetPoint("LEFT", filterBar, "LEFT", 10, 0)

    local cbBank = Theme:CreateCheckbox(filterBar, "Include Bank", settings.includeBank, function(v)
        toggleSetting("includeBank", v)
    end)
    cbBank:SetPoint("LEFT", cbHide, "RIGHT", 14, 0)

    local cbAlts = Theme:CreateCheckbox(filterBar, "Include Alts", settings.includeAlts, function(v)
        toggleSetting("includeAlts", v)
    end)
    cbAlts:SetPoint("LEFT", cbBank, "RIGHT", 14, 0)

    local cbFaction = Theme:CreateCheckbox(filterBar, "Same Faction", settings.sameFactionOnly, function(v)
        toggleSetting("sameFactionOnly", v)
    end)
    cbFaction:SetPoint("LEFT", cbAlts, "RIGHT", 14, 0)

    local cbRaw = Theme:CreateCheckbox(filterBar, "Raw Materials", settings.rawMaterialsOnly, function(v)
        toggleSetting("rawMaterialsOnly", v)
    end)
    cbRaw:SetPoint("LEFT", cbFaction, "RIGHT", 14, 0)

    local readyLabel = filterBar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    readyLabel:SetPoint("RIGHT", filterBar, "RIGHT", -10, 0)
    readyLabel:SetTextColor(unpack(Theme.Colors.muted))

    frame.filterChecks = {
        hideCompleted = cbHide,
        includeBank = cbBank,
        includeAlts = cbAlts,
        sameFactionOnly = cbFaction,
        rawMaterialsOnly = cbRaw,
    }
    frame.readyLabel = readyLabel

    -- Table Column Header
    local colHeader = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    colHeader:SetPoint("TOPLEFT", filterBar, "BOTTOMLEFT", 0, -4)
    colHeader:SetPoint("TOPRIGHT", filterBar, "BOTTOMRIGHT", 0, -4)
    colHeader:SetHeight(24)
    Theme:ApplyBackdrop(colHeader, Theme.Colors.headerBg, Theme.Colors.border, 1)

    local function addHeaderCol(text, anchorSide, xOff, width, justify)
        local fs = colHeader:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        fs:SetText(text)
        fs:SetTextColor(unpack(Theme.Colors.muted))
        if width then
            fs:SetWidth(width)
        end
        fs:SetJustifyH(justify or "RIGHT")
        fs:SetPoint(anchorSide, colHeader, anchorSide, xOff, 0)
        return fs
    end

    addHeaderCol("MATERIAL", "LEFT", 10, 260, "LEFT")
    addHeaderCol("MISSING", "RIGHT", -32, 62, "RIGHT")
    addHeaderCol("NEEDED", "RIGHT", -100, 62, "RIGHT")
    addHeaderCol("ALTS", "RIGHT", -168, 54, "RIGHT")
    addHeaderCol("BANK", "RIGHT", -228, 54, "RIGHT")
    addHeaderCol("BAGS", "RIGHT", -288, 54, "RIGHT")

    -- Scroll Body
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

    local function acquireGroupHeader(idx)
        if not frame.headerPool[idx] then
            local h = CreateFrame("Frame", nil, content, "BackdropTemplate")
            h:SetHeight(24)
            Theme:ApplyBackdrop(h, { 0.14, 0.15, 0.18, 1.0 }, Theme.Colors.border, 1)

            local title = h:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            title:SetPoint("LEFT", h, "LEFT", 8, 0)
            title:SetTextColor(unpack(Theme.Colors.gold))
            h.title = title

            local rightNote = h:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            rightNote:SetPoint("RIGHT", h, "RIGHT", -8, 0)
            rightNote:SetTextColor(unpack(Theme.Colors.muted))
            h.rightNote = rightNote

            frame.headerPool[idx] = h
        end
        return frame.headerPool[idx]
    end

    local function acquireRow(idx)
        if not frame.rowPool[idx] then
            local r = CreateFrame("Button", nil, content, "BackdropTemplate")
            r:SetHeight(26)

            local icon = r:CreateTexture(nil, "ARTWORK")
            icon:SetSize(18, 18)
            icon:SetPoint("LEFT", r, "LEFT", 8, 0)
            r.icon = icon

            local nameText = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            nameText:SetPoint("LEFT", icon, "RIGHT", 8, 0)
            nameText:SetPoint("RIGHT", r, "RIGHT", -332, 0)
            nameText:SetJustifyH("LEFT")
            nameText:SetWordWrap(false)
            r.nameText = nameText

            local function makeNumCol(xOff, width)
                local fs = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                fs:SetPoint("RIGHT", r, "RIGHT", xOff, 0)
                fs:SetWidth(width)
                fs:SetJustifyH("RIGHT")
                return fs
            end

            r.missingText = makeNumCol(-8, 62)
            r.neededText  = makeNumCol(-76, 62)
            r.altsText    = makeNumCol(-144, 54)
            r.bankText    = makeNumCol(-204, 54)
            r.bagsText    = makeNumCol(-264, 54)

            r:SetScript("OnEnter", function(self)
                Theme:ApplyBackdrop(self, Theme.Colors.rowHover, Theme.Colors.border, 0)
                if self.mat then
                    local mat = self.mat
                    Theme:ShowItemTooltip(self, mat.itemId, mat.name, function(tip)
                        tip:AddLine(" ")
                        tip:AddLine(string.format("Required (%s): %d  (Avg %d | 9/10: %d | 99/100: %d)",
                            self.luckLabel or "9/10", mat.needed, mat.avg, mat.p90, mat.p99), 1, 0.82, 0)
                        tip:AddLine(string.format("Current Character: %d Bags, %d Bank%s",
                            mat.haveBags, mat.haveBank, mat.bankIsEstimated and " (est.)" or ""), 0.9, 0.92, 0.95)
                        if mat.altBreakdown and #mat.altBreakdown > 0 then
                            tip:AddLine("Alts on Realm:", 0.35, 0.82, 0.95)
                            for _, alt in ipairs(mat.altBreakdown) do
                                local cname = Theme:GetClassColoredName(alt.name, alt.class)
                                tip:AddLine(string.format("  %s: %d (%d Bag, %d Bank%s)",
                                    cname, alt.total, alt.bags, alt.bank, alt.bankScanned and "" or ", no bank scan"), 0.85, 0.88, 0.92)
                            end
                        end
                        if mat.itemType == "vendor" and mat.vendorUnitPrice and mat.vendorUnitPrice > 0 then
                            tip:AddLine("Vendor Cost: " .. ns.Compat.FormatCopper(mat.vendorUnitPrice) .. " each (" .. ns.Compat.FormatCopper(mat.vendorCost) .. " total)", 1, 0.82, 0)
                        end
                    end)
                end
            end)
            r:SetScript("OnLeave", function(self)
                local bg = (self.stripeIndex % 2 == 0) and Theme.Colors.rowEven or Theme.Colors.rowOdd
                Theme:ApplyBackdrop(self, bg, Theme.Colors.border, 0)
                GameTooltip:Hide()
            end)
            r:SetScript("OnClick", function(self)
                if self.mat then
                    Theme:HandleItemClick(self.mat.itemId)
                end
            end)

            frame.rowPool[idx] = r
        end
        return frame.rowPool[idx]
    end

    frame.acquireGroupHeader = acquireGroupHeader
    frame.acquireRow = acquireRow
    self.frame = frame
    return frame
end

function ShoppingListView:Update(profData, plan)
    local frame = self.frame
    if not frame then
        return
    end

    local settings = ns:GetSettings()
    for k, cb in pairs(frame.filterChecks) do
        cb:SetChecked(settings[k])
    end

    for _, h in ipairs(frame.headerPool) do
        h:Hide()
    end
    for _, r in ipairs(frame.rowPool) do
        r:Hide()
    end

    if not plan or #plan.allMaterials == 0 then
        frame.readyLabel:SetText("0 / 0 ready")
        frame.emptyText:SetText("No materials needed for the selected skill bracket.")
        frame.emptyText:Show()
        frame.content:SetHeight(120)
        return
    end

    local readyCount = plan.summary.distinctMaterials - plan.summary.missingMaterialTypes
    frame.readyLabel:SetText(string.format("%d / %d materials ready", readyCount, plan.summary.distinctMaterials))

    local function filterRows(list)
        local out = {}
        for _, m in ipairs(list) do
            if not settings.hideCompleted or m.missing > 0 then
                table.insert(out, m)
            end
        end
        return out
    end

    local vendorRows = filterRows(plan.vendorMaterials)
    local otherRows = filterRows(plan.otherMaterials)

    if #vendorRows == 0 and #otherRows == 0 then
        frame.emptyText:SetText("All required materials for this bracket are already acquired!")
        frame.emptyText:Show()
        frame.content:SetHeight(120)
        return
    end
    frame.emptyText:Hide()

    local luckNames = { avg = "Avg", p90 = "9 in 10", p99 = "99 in 100" }
    local luckLabel = luckNames[plan.summary.luck] or "9 in 10"

    local y = -2
    local headerIdx = 0
    local rowIdx = 0

    local function renderSection(titleText, rightNoteText, rows)
        if #rows == 0 then
            return
        end
        headerIdx = headerIdx + 1
        local h = frame.acquireGroupHeader(headerIdx)
        h:ClearAllPoints()
        h:SetPoint("TOPLEFT", frame.content, "TOPLEFT", 2, y)
        h:SetPoint("TOPRIGHT", frame.content, "TOPRIGHT", -2, y)
        h.title:SetText(titleText)
        h.rightNote:SetText(rightNoteText or "")
        h:Show()
        y = y - 26

        for i, mat in ipairs(rows) do
            rowIdx = rowIdx + 1
            local r = frame.acquireRow(rowIdx)
            r:ClearAllPoints()
            r:SetPoint("TOPLEFT", frame.content, "TOPLEFT", 2, y)
            r:SetPoint("TOPRIGHT", frame.content, "TOPRIGHT", -2, y)
            r.mat = mat
            r.luckLabel = luckLabel
            r.stripeIndex = i

            local bg = (i % 2 == 0) and Theme.Colors.rowEven or Theme.Colors.rowOdd
            Theme:ApplyBackdrop(r, bg, Theme.Colors.border, 0)

            Theme:QueueItemLoad(mat.itemId)
            r.icon:SetTexture(Theme:GetItemIconSafe(mat.itemId))

            local qr, qg, qb = Theme:GetQualityColor(mat.quality)
            local displayName = mat.name
            if mat.madeBy and #mat.madeBy > 0 then
                displayName = displayName .. "  |cff9aa4b2[" .. table.concat(mat.madeBy, ", ") .. "]|r"
            end
            r.nameText:SetText(displayName)
            r.nameText:SetTextColor(qr, qg, qb)

            r.bagsText:SetText(tostring(mat.haveBags))
            r.bagsText:SetTextColor(unpack(mat.haveBags > 0 and Theme.Colors.text or Theme.Colors.muted))

            if settings.includeBank then
                r.bankText:SetText(mat.haveBank .. (mat.bankIsEstimated and "*" or ""))
                r.bankText:SetTextColor(unpack(mat.haveBank > 0 and Theme.Colors.text or Theme.Colors.muted))
            else
                r.bankText:SetText("-")
                r.bankText:SetTextColor(unpack(Theme.Colors.muted))
            end

            if settings.includeAlts then
                r.altsText:SetText(tostring(mat.haveAlts))
                r.altsText:SetTextColor(unpack(mat.haveAlts > 0 and Theme.Colors.cyan or Theme.Colors.muted))
            else
                r.altsText:SetText("-")
                r.altsText:SetTextColor(unpack(Theme.Colors.muted))
            end

            r.neededText:SetText(tostring(mat.needed))
            r.neededText:SetTextColor(unpack(Theme.Colors.gold))

            if mat.missing <= 0 then
                r.missingText:SetText("OK")
                r.missingText:SetTextColor(unpack(Theme.Colors.complete))
            else
                r.missingText:SetText("-" .. tostring(mat.missing))
                r.missingText:SetTextColor(unpack(Theme.Colors.missing))
            end

            r:Show()
            y = y - 26
        end
        y = y - 6
    end

    local vendorNote = plan.summary.vendorCopperTotal > 0
        and ("Est. vendor cost: " .. ns.Compat.FormatCopper(plan.summary.vendorCopperTotal))
        or ""
    renderSection("SOLD BY VENDORS", vendorNote, vendorRows)
    renderSection("GATHERED, DROPPED OR MADE BY OTHER PROFESSIONS (OR AH)", "", otherRows)

    frame.content:SetHeight(math.max(100, -y + 10))
end
