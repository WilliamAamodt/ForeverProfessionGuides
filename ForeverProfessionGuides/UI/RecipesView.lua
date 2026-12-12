-- Recipes to Learn checklist & Tracked Characters on Realm manager.

local _, ns = ...

local RecipesView = {}
ns.RecipesView = RecipesView

local Theme = ns.Theme

function RecipesView:Create(parent)
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetAllPoints(parent)
    frame.recipeRows = {}
    frame.charRows = {}

    local body = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    body:SetAllPoints(frame)
    Theme:ApplyBackdrop(body, Theme.Colors.panelBg, Theme.Colors.border, 1)

    local sf, content = Theme:CreateScrollFrame(body)
    sf:SetPoint("TOPLEFT", body, "TOPLEFT", 2, -2)
    sf:SetPoint("BOTTOMRIGHT", body, "BOTTOMRIGHT", -2, 2)

    local recHeader = content:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    recHeader:SetPoint("TOPLEFT", content, "TOPLEFT", 10, -10)
    recHeader:SetText("RECIPES TO LEARN IN THIS BRACKET")
    recHeader:SetTextColor(unpack(Theme.Colors.gold))

    local recSub = content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    recSub:SetPoint("LEFT", recHeader, "RIGHT", 12, 0)
    recSub:SetTextColor(unpack(Theme.Colors.muted))

    local charHeader = content:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    charHeader:SetText("TRACKED CHARACTERS ON REALM (BAGS & BANK CACHE)")
    charHeader:SetTextColor(unpack(Theme.Colors.gold))

    frame.scrollFrame = sf
    frame.content = content
    frame.recHeader = recHeader
    frame.recSub = recSub
    frame.charHeader = charHeader

    local function acquireRecipeRow(idx)
        if not frame.recipeRows[idx] then
            local r = CreateFrame("Button", nil, content, "BackdropTemplate")
            r:SetHeight(24)

            local lvl = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            lvl:SetPoint("LEFT", r, "LEFT", 8, 0)
            lvl:SetWidth(42)
            lvl:SetJustifyH("LEFT")
            r.lvl = lvl

            local name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            name:SetPoint("LEFT", lvl, "RIGHT", 6, 0)
            name:SetWidth(230)
            name:SetJustifyH("LEFT")
            name:SetWordWrap(false)
            r.name = name

            local src = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            src:SetPoint("LEFT", name, "RIGHT", 8, 0)
            src:SetPoint("RIGHT", r, "RIGHT", -110, 0)
            src:SetJustifyH("LEFT")
            src:SetWordWrap(false)
            r.src = src

            local cost = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            cost:SetPoint("RIGHT", r, "RIGHT", -8, 0)
            cost:SetWidth(96)
            cost:SetJustifyH("RIGHT")
            r.cost = cost

            r:SetScript("OnEnter", function(self)
                Theme:ApplyBackdrop(self, Theme.Colors.rowHover, Theme.Colors.border, 0)
                if self.rec then
                    Theme:ShowSpellTooltip(self, self.rec.spellId, self.rec.name, function(tip)
                        tip:AddLine("Source: " .. tostring(self.rec.sourceText), 0.9, 0.92, 0.95)
                        if self.rec.limited then
                            tip:AddLine("Limited stock vendor recipe", 1, 0.68, 0.2)
                        end
                    end)
                end
            end)
            r:SetScript("OnLeave", function(self)
                local bg = (self.stripeIndex % 2 == 0) and Theme.Colors.rowEven or Theme.Colors.rowOdd
                Theme:ApplyBackdrop(self, bg, Theme.Colors.border, 0)
                GameTooltip:Hide()
            end)

            frame.recipeRows[idx] = r
        end
        return frame.recipeRows[idx]
    end

    local function acquireCharRow(idx)
        if not frame.charRows[idx] then
            local r = CreateFrame("Frame", nil, content, "BackdropTemplate")
            r:SetHeight(26)

            local cname = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            cname:SetPoint("LEFT", r, "LEFT", 8, 0)
            cname:SetWidth(190)
            cname:SetJustifyH("LEFT")
            r.cname = cname

            local faction = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            faction:SetPoint("LEFT", cname, "RIGHT", 6, 0)
            faction:SetWidth(75)
            faction:SetJustifyH("LEFT")
            r.faction = faction

            local bagsAge = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            bagsAge:SetPoint("LEFT", faction, "RIGHT", 6, 0)
            bagsAge:SetWidth(145)
            bagsAge:SetJustifyH("LEFT")
            r.bagsAge = bagsAge

            local bankAge = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            bankAge:SetPoint("LEFT", bagsAge, "RIGHT", 6, 0)
            bankAge:SetWidth(165)
            bankAge:SetJustifyH("LEFT")
            r.bankAge = bankAge

            local delBtn = Theme:CreateButton(r, 70, 20, "Remove", "default")
            delBtn:SetPoint("RIGHT", r, "RIGHT", -8, 0)
            delBtn:SetScript("OnClick", function(self)
                if self.realm and self.charName and ns.Inventory then
                    ns.Inventory:RemoveCharacter(self.realm, self.charName)
                end
            end)
            r.delBtn = delBtn

            frame.charRows[idx] = r
        end
        return frame.charRows[idx]
    end

    frame.acquireRecipeRow = acquireRecipeRow
    frame.acquireCharRow = acquireCharRow
    self.frame = frame
    return frame
end

function RecipesView:Update(profData, plan)
    local frame = self.frame
    if not frame then
        return
    end

    for _, r in ipairs(frame.recipeRows) do
        r:Hide()
    end
    for _, r in ipairs(frame.charRows) do
        r:Hide()
    end

    local y = -32
    if plan and plan.recipesToLearn and #plan.recipesToLearn > 0 then
        local totalStr = plan.summary.grandVendorCopper > 0
            and ("Recipes + vendor mats: " .. ns.Compat.FormatCopper(plan.summary.grandVendorCopper))
            or ""
        frame.recSub:SetText(string.format("(%d non-starter recipes)  %s", #plan.recipesToLearn, totalStr))

        for i, rec in ipairs(plan.recipesToLearn) do
            local r = frame.acquireRecipeRow(i)
            r:ClearAllPoints()
            r:SetPoint("TOPLEFT", frame.content, "TOPLEFT", 8, y)
            r:SetPoint("TOPRIGHT", frame.content, "TOPRIGHT", -8, y)
            r.rec = rec
            r.stripeIndex = i
            local bg = (i % 2 == 0) and Theme.Colors.rowEven or Theme.Colors.rowOdd
            Theme:ApplyBackdrop(r, bg, Theme.Colors.border, 0)

            r.lvl:SetText("Skill " .. tostring(rec.learn or 1))
            r.lvl:SetTextColor(unpack(Theme.Colors.muted))

            local nameStr = rec.name
            if rec.forever then
                nameStr = nameStr .. " |cff7cf684[Forever]|r"
            end
            r.name:SetText(nameStr)
            r.name:SetTextColor(unpack(Theme.Colors.gold))

            local srcStr = rec.sourceText or ""
            if rec.limited then
                srcStr = srcStr .. " |cffffad33(Limited)|r"
            end
            r.src:SetText(srcStr)
            r.src:SetTextColor(unpack(Theme.Colors.text))

            r.cost:SetText((rec.cost and rec.cost > 0) and ns.Compat.FormatCopper(rec.cost) or "Free")
            r:Show()
            y = y - 24
        end
    else
        frame.recSub:SetText("(Only starter / already-learned recipes in this bracket)")
        y = y - 10
    end

    y = y - 16
    frame.charHeader:ClearAllPoints()
    frame.charHeader:SetPoint("TOPLEFT", frame.content, "TOPLEFT", 10, y)
    y = y - 22

    local info = ns.Compat.GetPlayerCharacterInfo()
    local chars = ns.Inventory and ns.Inventory:GetTrackedCharacters(info.realm) or {}
    for i, c in ipairs(chars) do
        local r = frame.acquireCharRow(i)
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", frame.content, "TOPLEFT", 8, y)
        r:SetPoint("TOPRIGHT", frame.content, "TOPRIGHT", -8, y)
        local bg = (i % 2 == 0) and Theme.Colors.rowEven or Theme.Colors.rowOdd
        Theme:ApplyBackdrop(r, bg, c.isCurrent and Theme.Colors.blue or Theme.Colors.border, 1)

        local label = Theme:GetClassColoredName(c.name, c.class)
        if c.isCurrent then
            label = label .. " |cff2ecc71(Current)|r"
        end
        r.cname:SetText(label)

        r.faction:SetText(c.faction or "?")
        r.faction:SetTextColor(unpack(c.faction == "Alliance" and Theme.Colors.cyan or (c.faction == "Horde" and Theme.Colors.missing or Theme.Colors.muted)))

        r.bagsAge:SetText("Bags: " .. Theme:FormatRelativeTime(c.bagsUpdatedAt))
        r.bagsAge:SetTextColor(unpack(Theme.Colors.text))

        if c.bankUpdatedAt then
            r.bankAge:SetText("Bank: " .. Theme:FormatRelativeTime(c.bankUpdatedAt))
            r.bankAge:SetTextColor(unpack(Theme.Colors.complete))
        else
            r.bankAge:SetText("Bank: visit bank to cache")
            r.bankAge:SetTextColor(unpack(Theme.Colors.amber))
        end

        if c.isCurrent then
            r.delBtn:Hide()
        else
            r.delBtn.realm = info.realm
            r.delBtn.charName = c.name
            r.delBtn:Show()
        end

        r:Show()
        y = y - 28
    end

    frame.content:SetHeight(math.max(150, -y + 12))
end
