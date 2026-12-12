-- Dedicated WoW: Forever Fishing Overview & Leveling View (1-300).

local _, ns = ...

local FishingView = {}
ns.FishingView = FishingView

local Theme = ns.Theme

function FishingView:Create(parent)
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetAllPoints(parent)
    frame.subTab = "route" -- "route" | "gear" | "trainers"
    frame.blocks = {}

    -- Sub-tab bar
    local subBar = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    subBar:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
    subBar:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
    subBar:SetHeight(30)
    Theme:ApplyBackdrop(subBar, Theme.Colors.panelBg, Theme.Colors.border, 1)

    local btnRoute = Theme:CreateButton(subBar, 165, 22, "Leveling Route & Quests", "tab")
    btnRoute:SetPoint("LEFT", subBar, "LEFT", 8, 0)

    local btnGear = Theme:CreateButton(subBar, 155, 22, "Poles, Lures & Boosts", "tab")
    btnGear:SetPoint("LEFT", btnRoute, "RIGHT", 6, 0)

    local btnTrainers = Theme:CreateButton(subBar, 170, 22, "Trainers & Forever Perks", "tab")
    btnTrainers:SetPoint("LEFT", btnGear, "RIGHT", 6, 0)

    frame.subButtons = {
        route = btnRoute,
        gear = btnGear,
        trainers = btnTrainers,
    }

    local body = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    body:SetPoint("TOPLEFT", subBar, "BOTTOMLEFT", 0, -4)
    body:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
    Theme:ApplyBackdrop(body, Theme.Colors.panelBg, Theme.Colors.border, 1)

    local sf, content = Theme:CreateScrollFrame(body)
    sf:SetPoint("TOPLEFT", body, "TOPLEFT", 2, -2)
    sf:SetPoint("BOTTOMRIGHT", body, "BOTTOMRIGHT", -2, 2)
    frame.scrollFrame = sf
    frame.content = content

    for key, btn in pairs(frame.subButtons) do
        btn:SetScript("OnClick", function()
            frame.subTab = key
            if frame.lastData then
                FishingView:Update(frame.lastData, frame.lastState)
            end
        end)
    end

    self.frame = frame
    return frame
end

local function clearBlocks(frame)
    for _, b in ipairs(frame.blocks) do
        b:Hide()
    end
end

local function createCard(frame, y, height, bg, border)
    local idx = 1
    while frame.blocks[idx] and frame.blocks[idx]:IsShown() do
        idx = idx + 1
    end
    local card = frame.blocks[idx]
    if not card then
        card = CreateFrame("Frame", nil, frame.content, "BackdropTemplate")
        card.labels = {}
        frame.blocks[idx] = card
    end
    for _, l in ipairs(card.labels) do
        l:Hide()
    end
    card:ClearAllPoints()
    card:SetPoint("TOPLEFT", frame.content, "TOPLEFT", 8, y)
    card:SetPoint("TOPRIGHT", frame.content, "TOPRIGHT", -8, y)
    card:SetHeight(height)
    Theme:ApplyBackdrop(card, bg or Theme.Colors.rowOdd, border or Theme.Colors.border, 1)
    card:Show()
    return card
end

local function addLabel(card, text, x, y, width, fontName, color, justify)
    local idx = 1
    while card.labels[idx] and card.labels[idx]:IsShown() do
        idx = idx + 1
    end
    local fs = card.labels[idx]
    if not fs then
        fs = card:CreateFontString(nil, "OVERLAY", fontName or "GameFontHighlightSmall")
        card.labels[idx] = fs
    end
    fs:SetFontObject(fontName or "GameFontHighlightSmall")
    fs:ClearAllPoints()
    fs:SetPoint("TOPLEFT", card, "TOPLEFT", x, y)
    if width then
        fs:SetWidth(width)
    else
        fs:SetWidth(680)
    end
    fs:SetJustifyH(justify or "LEFT")
    fs:SetWordWrap(true)
    fs:SetText(text or "")
    fs:SetTextColor(unpack(color or Theme.Colors.text))
    fs:Show()
    return fs
end

local function createItemCardRow(parent, y, itemId, labelText, rightText, borderCol)
    local row = CreateFrame("Button", nil, parent, "BackdropTemplate")
    row:SetPoint("TOPLEFT", parent, "TOPLEFT", 10, y)
    row:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -10, y)
    row:SetHeight(22)
    Theme:ApplyBackdrop(row, Theme.Colors.rowEven, borderCol or Theme.Colors.border, 0)

    local icon = row:CreateTexture(nil, "ARTWORK")
    icon:SetSize(16, 16)
    icon:SetPoint("LEFT", row, "LEFT", 6, 0)
    if itemId and itemId > 0 then
        Theme:QueueItemLoad(itemId)
        icon:SetTexture(Theme:GetItemIconSafe(itemId))
    else
        icon:SetTexture(136245)
    end

    local left = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    left:SetPoint("LEFT", icon, "RIGHT", 6, 0)
    left:SetPoint("RIGHT", row, "RIGHT", -160, 0)
    left:SetJustifyH("LEFT")
    left:SetWordWrap(false)
    left:SetText(labelText)

    local right = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    right:SetPoint("RIGHT", row, "RIGHT", -8, 0)
    right:SetWidth(150)
    right:SetJustifyH("RIGHT")
    right:SetText(rightText or "")

    row:SetScript("OnEnter", function(self)
        Theme:ApplyBackdrop(self, Theme.Colors.rowHover, Theme.Colors.border, 0)
        if itemId and itemId > 0 then
            Theme:ShowItemTooltip(self, itemId, labelText)
        end
    end)
    row:SetScript("OnLeave", function(self)
        Theme:ApplyBackdrop(self, Theme.Colors.rowEven, borderCol or Theme.Colors.border, 0)
        GameTooltip:Hide()
    end)
    row:SetScript("OnClick", function()
        if itemId and itemId > 0 then
            Theme:HandleItemClick(itemId)
        end
    end)

    return row
end

function FishingView:Update(fishingData, state)
    local frame = self.frame
    if not frame or not fishingData then
        return
    end
    frame.lastData = fishingData
    frame.lastState = state

    for k, btn in pairs(frame.subButtons) do
        btn:SetActive(frame.subTab == k)
    end

    clearBlocks(frame)
    -- Clean up any dynamically attached item buttons inside content
    if frame.dynamicRows then
        for _, r in ipairs(frame.dynamicRows) do
            r:Hide()
            r:SetParent(nil)
        end
    end
    frame.dynamicRows = {}

    local skill = (state and state.startSkill) or 1
    local settings = ns:GetSettings()
    local y = -8

    if frame.subTab == "route" then
        -- 1. Leveling Zone Brackets
        local hdr = createCard(frame, y, 24, Theme.Colors.headerBg, Theme.Colors.border)
        addLabel(hdr, "FISHING LEVELING ROUTE (1 - 300)", 10, -5, 400, "GameFontNormalSmall", Theme.Colors.gold)
        y = y - 28

        for _, br in ipairs(fishingData.levelingBrackets or {}) do
            local isActive = (skill >= br.from and skill <= br.to) or (skill < br.from and br.from == 1)
            local zoneParts = {}
            for _, z in ipairs(br.zones or {}) do
                local tag = ""
                if z.faction == "alliance" or z.faction == "alliance_preferred" then
                    tag = " |cff59d1f2(A)|r"
                elseif z.faction == "horde" or z.faction == "horde_preferred" then
                    tag = " |cffff4d4d(H)|r"
                end
                table.insert(zoneParts, z.name .. tag)
            end
            local zoneStr = table.concat(zoneParts, ", ")
            local tier = nil
            for _, t in ipairs(fishingData.tiers or {}) do
                if t.skillRange[1] == br.from then
                    tier = t
                    break
                end
            end
            local gateStr = tier and string.format("%s | Min Lvl %d | Unlock Skill %d", tier.rank, tier.reqCharLevel or 1, tier.reqSkill or 0) or ""

            local card = createCard(frame, y, 86, Theme.Colors.rowOdd, isActive and Theme.Colors.blue or Theme.Colors.border)
            addLabel(card, string.format("Skill %d -> %d  (%s)", br.from, br.to, gateStr), 10, -8, 660, "GameFontNormalSmall", isActive and Theme.Colors.gold or Theme.Colors.text)
            addLabel(card, string.format("Zones: %s   |   Min Skill: %d   |   100%% No-Getaway: %d",
                zoneStr, br.minFishingSkill or 1, br.noGetawaySkill or 25), 10, -26, 680, "GameFontHighlightSmall", Theme.Colors.cyan)
            addLabel(card, br.note or "", 10, -44, 680, "GameFontHighlightSmall", Theme.Colors.muted)
            y = y - 92
        end

        -- 2. Expert Book & Nat Pagle Quest Tracker
        local expert = fishingData.tiers and fishingData.tiers[3]
        if expert and expert.book then
            local bk = expert.book
            local inv = ns.Inventory and ns.Inventory:GetItemCounts(bk.itemId, settings) or { total = 0 }
            local statusStr = inv.total > 0 and "|cff2ecc71Owned (" .. inv.total .. ")|r" or "|cffffad33Buy 1g (Booty Bay)|r"
            local bCard = createCard(frame, y, 62, Theme.Colors.blueBg, Theme.Colors.blue)
            addLabel(bCard, "EXPERT FISHING UNLOCK (150 - 225): Requires Skill 125 & Character Level 20", 10, -6, 650, "GameFontNormalSmall", Theme.Colors.gold)
            local r = createItemCardRow(bCard, -28, bk.itemId,
                string.format("%s — %s, %s (%s)", bk.name, bk.vendor.name, bk.vendor.subzone, bk.vendor.waypoint),
                statusStr)
            table.insert(frame.dynamicRows, r)
            y = y - 68
        end

        local artisan = fishingData.tiers and fishingData.tiers[4]
        if artisan and artisan.quest then
            local q = artisan.quest
            local qCard = createCard(frame, y, 134, Theme.Colors.blueBg, Theme.Colors.blue)
            addLabel(qCard, string.format("ARTISAN QUEST (225 - 300): %s — %s (%s %s)", q.name, q.npcName, q.zone, q.waypoint),
                10, -6, 660, "GameFontNormalSmall", Theme.Colors.gold)
            local fy = -28
            for _, fish in ipairs(q.requiredFish or {}) do
                local inv = ns.Inventory and ns.Inventory:GetItemCounts(fish.itemId, settings) or { total = 0 }
                local statusStr = inv.total > 0 and "|cff2ecc71Ready (" .. inv.total .. ")|r" or "|cffff4d4dNeed 1|r"
                local r = createItemCardRow(qCard, fy, fish.itemId,
                    string.format("%s — %s (%s)", fish.name, fish.zone, fish.locationNote),
                    statusStr)
                table.insert(frame.dynamicRows, r)
                fy = fy - 24
            end
            y = y - 140
        end
    elseif frame.subTab == "gear" then
        local function renderGearGroup(title, list, formatRight)
            local hdr = createCard(frame, y, 24, Theme.Colors.headerBg, Theme.Colors.border)
            addLabel(hdr, title, 10, -5, 400, "GameFontNormalSmall", Theme.Colors.gold)
            y = y - 26

            local boxH = (#list * 24) + 8
            local box = createCard(frame, y, boxH, Theme.Colors.rowOdd, Theme.Colors.border)
            local ry = -4
            for _, entry in ipairs(list) do
                local inv = (entry.itemId and ns.Inventory) and ns.Inventory:GetItemCounts(entry.itemId, settings) or { total = 0 }
                local ownTag = (entry.itemId and inv.total > 0) and (" |cff2ecc71[Have " .. inv.total .. "]|r") or ""
                local foreverTag = entry.forever and " |cff7cf684[Forever]|r" or ""
                local left = string.format("%s%s%s", entry.name, foreverTag, ownTag)
                local r = createItemCardRow(box, ry, entry.itemId or 0, left, formatRight(entry))
                table.insert(frame.dynamicRows, r)
                ry = ry - 24
            end
            y = y - boxH - 8
        end

        renderGearGroup("FISHING POLES", fishingData.poles or {}, function(e)
            return string.format("+%d Skill (Req %d)", e.bonus or 0, e.minSkill or 1)
        end)
        renderGearGroup("FISHING LURES", fishingData.lures or {}, function(e)
            return string.format("+%d Skill (Req %d)", e.bonus or 0, e.minSkill or 1)
        end)
        renderGearGroup("BOOST FOOD & CONSUMABLES", fishingData.boostFoodAndTemp or {}, function(e)
            return string.format("+%d Skill (Lvl %d)", e.bonus or 0, e.minCharLevel or 1)
        end)
        renderGearGroup("EQUIPMENT & ENCHANTS", fishingData.equipmentAndEnchants or {}, function(e)
            return string.format("+%d Skill", e.bonus or 0)
        end)
    else
        -- Trainers & Forever Perks
        local fc = fishingData.foreverChanges or {}
        if fc.campfireRecipes then
            local hdr = createCard(frame, y, 24, Theme.Colors.headerBg, Theme.Colors.border)
            addLabel(hdr, "WOW: FOREVER — CAMPFIRE FISHING RECIPES", 10, -5, 450, "GameFontNormalSmall", Theme.Colors.forever)
            y = y - 26
            local boxH = (#fc.campfireRecipes * 24) + 8
            local box = createCard(frame, y, boxH, Theme.Colors.rowOdd, Theme.Colors.border)
            local ry = -4
            for _, cr in ipairs(fc.campfireRecipes) do
                local r = createItemCardRow(box, ry, cr.itemId,
                    string.format("%s (Skill %d) — %s", cr.name, cr.minSkill or 1, cr.source or ""),
                    "|cff7cf684Forever|r")
                table.insert(frame.dynamicRows, r)
                ry = ry - 24
            end
            y = y - boxH - 8
        end

        if fc.legacyPerks then
            local hdr = createCard(frame, y, 24, Theme.Colors.headerBg, Theme.Colors.border)
            addLabel(hdr, "WOW: FOREVER — LEGACY TALENT PERKS", 10, -5, 450, "GameFontNormalSmall", Theme.Colors.forever)
            y = y - 26
            for _, perk in ipairs(fc.legacyPerks) do
                local pCard = createCard(frame, y, 48, Theme.Colors.rowOdd, Theme.Colors.border)
                addLabel(pCard, string.format("%s (%d ranks)", perk.name, perk.ranks or 1), 10, -6, 650, "GameFontNormalSmall", Theme.Colors.gold)
                addLabel(pCard, perk.description or "", 10, -22, 680, "GameFontHighlightSmall", Theme.Colors.text)
                y = y - 52
            end
        end

        local function renderTrainers(title, list, col)
            local hdr = createCard(frame, y, 24, Theme.Colors.headerBg, Theme.Colors.border)
            addLabel(hdr, title, 10, -5, 450, "GameFontNormalSmall", col)
            y = y - 26
            local cardH = (#list * 16) + 12
            local tCard = createCard(frame, y, cardH, Theme.Colors.rowOdd, Theme.Colors.border)
            local ty = -6
            for _, tr in ipairs(list) do
                addLabel(tCard, string.format("|cffffd100%s|r — %s  |cff9aa4b2(%s)|r", tr.name, tr.location, tr.waypoint or ""),
                    10, ty, 680, "GameFontHighlightSmall", Theme.Colors.text)
                ty = ty - 16
            end
            y = y - cardH - 8
        end

        local trainers = fishingData.trainers or {}
        if trainers.neutralForever then
            renderTrainers("NEUTRAL TRAINERS (WOW: FOREVER)", trainers.neutralForever, Theme.Colors.forever)
        end
        if trainers.alliance then
            renderTrainers("ALLIANCE FISHING TRAINERS", trainers.alliance, Theme.Colors.cyan)
        end
        if trainers.horde then
            renderTrainers("HORDE FISHING TRAINERS", trainers.horde, Theme.Colors.missing)
        end
    end

    frame.content:SetHeight(math.max(150, -y + 14))
end
