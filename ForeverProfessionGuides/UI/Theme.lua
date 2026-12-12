-- Wowhead-inspired dark visual theme, reusable widgets, tooltips, and async item loader.

local _, ns = ...

local Theme = {}
ns.Theme = Theme

Theme.Colors = {
    canvasBg    = { 0.078, 0.078, 0.078, 0.96 }, -- #141414
    panelBg     = { 0.125, 0.125, 0.125, 0.95 }, -- #202020
    headerBg    = { 0.165, 0.176, 0.204, 1.00 }, -- #2A2D34
    rowEven     = { 0.105, 0.110, 0.122, 0.95 },
    rowOdd      = { 0.125, 0.129, 0.145, 0.95 },
    rowHover    = { 0.180, 0.200, 0.235, 1.00 },
    border      = { 0.200, 0.224, 0.267, 1.00 }, -- #333944
    gold        = { 1.000, 0.820, 0.000, 1.00 }, -- #FFD100
    blue        = { 0.114, 0.553, 0.804, 1.00 }, -- #1D8DCD
    blueBg      = { 0.063, 0.125, 0.188, 0.92 }, -- #102030
    text        = { 0.941, 0.949, 0.961, 1.00 }, -- #F0F2F5
    muted       = { 0.604, 0.643, 0.698, 1.00 }, -- #9AA4B2
    complete    = { 0.180, 0.800, 0.443, 1.00 }, -- #2ECC71
    partial     = { 1.000, 0.820, 0.000, 1.00 }, -- #FFD100
    missing     = { 1.000, 0.302, 0.302, 1.00 }, -- #FF4D4D
    cyan        = { 0.350, 0.820, 0.950, 1.00 },
    forever     = { 0.486, 0.965, 0.518, 1.00 }, -- #7CF684
    amber       = { 1.000, 0.680, 0.200, 1.00 },

    diffOrange  = { 1.000, 0.502, 0.251, 1.00 }, -- #FF8040
    diffYellow  = { 1.000, 1.000, 0.000, 1.00 }, -- #FFFF00
    diffGreen   = { 0.251, 0.749, 0.251, 1.00 }, -- #40BF40
    diffGrey    = { 0.502, 0.502, 0.502, 1.00 }, -- #808080
}

Theme.QualityColors = {
    [0] = { 0.616, 0.616, 0.616 }, -- Poor
    [1] = { 1.000, 1.000, 1.000 }, -- Common
    [2] = { 0.118, 1.000, 0.000 }, -- Uncommon
    [3] = { 0.000, 0.439, 0.867 }, -- Rare
    [4] = { 0.639, 0.208, 0.933 }, -- Epic
    [5] = { 1.000, 0.502, 0.000 }, -- Legendary
}

local CLASS_HEX = {
    DRUID   = "ff7c0a",
    HUNTER  = "aad372",
    MAGE    = "3fc7eb",
    PALADIN = "f48cba",
    PRIEST  = "ffffff",
    ROGUE   = "fff468",
    SHAMAN  = "0070dd",
    WARLOCK = "8788ee",
    WARRIOR = "c69b6d",
}

local WHITE8X8 = "Interface\\Buttons\\WHITE8x8"
local PLACEHOLDER_ICON = 134400 -- Interface\\Icons\\INV_Misc_QuestionMark

function Theme:GetQualityColor(quality)
    local c = Theme.QualityColors[quality or 1] or Theme.QualityColors[1]
    return c[1], c[2], c[3]
end

function Theme:GetDifficultyColor(diff)
    if diff == "orange" then
        return unpack(Theme.Colors.diffOrange)
    elseif diff == "yellow" then
        return unpack(Theme.Colors.diffYellow)
    elseif diff == "green" then
        return unpack(Theme.Colors.diffGreen)
    end
    return unpack(Theme.Colors.diffGrey)
end

function Theme:GetClassColoredName(name, classFile)
    local hex = CLASS_HEX[classFile or ""] or "f0f2f5"
    return "|cff" .. hex .. tostring(name or "Unknown") .. "|r"
end

function Theme:ApplyBackdrop(frame, bg, border, edgeSize)
    if not frame or not frame.SetBackdrop then
        return
    end
    edgeSize = edgeSize or 1
    frame:SetBackdrop({
        bgFile = WHITE8X8,
        edgeFile = WHITE8X8,
        tile = false,
        edgeSize = edgeSize,
        insets = { left = edgeSize, right = edgeSize, top = edgeSize, bottom = edgeSize },
    })
    local bgc = bg or Theme.Colors.panelBg
    local bdc = border or Theme.Colors.border
    frame:SetBackdropColor(bgc[1], bgc[2], bgc[3], bgc[4] or 1)
    frame:SetBackdropBorderColor(bdc[1], bdc[2], bdc[3], bdc[4] or 1)
end

function Theme:CreateButton(parent, width, height, text, variant)
    variant = variant or "default"
    local btn = CreateFrame("Button", nil, parent, "BackdropTemplate")
    btn:SetSize(width or 90, height or 24)
    btn.variant = variant
    btn.isActive = false

    local fs = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetPoint("CENTER", btn, "CENTER", 0, 0)
    fs:SetText(text or "")
    btn.label = fs

    local function updateVisual(isHover)
        if btn.isActive then
            if variant == "tab" then
                Theme:ApplyBackdrop(btn, Theme.Colors.headerBg, Theme.Colors.gold, 1)
                fs:SetTextColor(unpack(Theme.Colors.gold))
            else
                Theme:ApplyBackdrop(btn, { 0.11, 0.34, 0.50, 0.95 }, Theme.Colors.blue, 1)
                fs:SetTextColor(1, 1, 1, 1)
            end
        elseif isHover then
            Theme:ApplyBackdrop(btn, Theme.Colors.rowHover, Theme.Colors.blue, 1)
            fs:SetTextColor(1, 1, 1, 1)
        elseif variant == "accent" then
            Theme:ApplyBackdrop(btn, { 0.12, 0.35, 0.52, 0.90 }, Theme.Colors.blue, 1)
            fs:SetTextColor(1, 1, 1, 1)
        elseif variant == "tab" then
            Theme:ApplyBackdrop(btn, Theme.Colors.canvasBg, Theme.Colors.border, 1)
            fs:SetTextColor(unpack(Theme.Colors.muted))
        else
            Theme:ApplyBackdrop(btn, Theme.Colors.headerBg, Theme.Colors.border, 1)
            fs:SetTextColor(unpack(Theme.Colors.text))
        end
    end

    function btn:SetActive(active)
        self.isActive = active and true or false
        updateVisual(false)
    end

    function btn:SetText(newText)
        self.label:SetText(newText or "")
    end

    btn:SetScript("OnEnter", function()
        updateVisual(true)
    end)
    btn:SetScript("OnLeave", function()
        updateVisual(false)
    end)

    updateVisual(false)
    return btn
end

function Theme:CreateCheckbox(parent, labelText, checked, onChange)
    local holder = CreateFrame("Button", nil, parent)
    holder:SetHeight(20)
    holder.checked = checked and true or false

    local box = CreateFrame("Frame", nil, holder, "BackdropTemplate")
    box:SetSize(14, 14)
    box:SetPoint("LEFT", holder, "LEFT", 0, 0)

    local mark = box:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    mark:SetPoint("CENTER", box, "CENTER", 0, 0)
    mark:SetText("✓")

    local label = holder:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    label:SetPoint("LEFT", box, "RIGHT", 6, 0)
    label:SetText(labelText or "")
    label:SetTextColor(unpack(Theme.Colors.text))

    local function syncVisual()
        if holder.checked then
            Theme:ApplyBackdrop(box, Theme.Colors.blue, Theme.Colors.blue, 1)
            mark:Show()
            mark:SetTextColor(1, 1, 1, 1)
        else
            Theme:ApplyBackdrop(box, Theme.Colors.canvasBg, Theme.Colors.border, 1)
            mark:Hide()
        end
    end

    function holder:SetChecked(val)
        self.checked = val and true or false
        syncVisual()
    end

    function holder:GetChecked()
        return self.checked
    end

    holder:SetScript("OnClick", function()
        holder.checked = not holder.checked
        syncVisual()
        if onChange then
            onChange(holder.checked)
        end
    end)

    holder:SetScript("OnEnter", function()
        Theme:ApplyBackdrop(box, holder.checked and Theme.Colors.blue or Theme.Colors.rowHover, Theme.Colors.gold, 1)
    end)
    holder:SetScript("OnLeave", function()
        syncVisual()
    end)

    holder:SetWidth(24 + (label:GetStringWidth() or 70))
    syncVisual()
    return holder
end

function Theme:CreateScrollFrame(parent)
    local sf = CreateFrame("ScrollFrame", nil, parent, "UIPanelScrollFrameTemplate")
    local content = CreateFrame("Frame", nil, sf)
    content:SetSize(1, 1)
    sf:SetScrollChild(content)

    sf:SetScript("OnSizeChanged", function(self, w)
        if w and w > 30 then
            content:SetWidth(w - 24)
        end
    end)

    return sf, content
end

function Theme:FormatRelativeTime(ts)
    if not ts or ts <= 0 then
        return "never"
    end
    local diff = math.max(0, (time() or ts) - ts)
    if diff < 60 then
        return "just now"
    elseif diff < 3600 then
        return math.floor(diff / 60) .. "m ago"
    elseif diff < 86400 then
        return math.floor(diff / 3600) .. "h ago"
    end
    return math.floor(diff / 86400) .. "d ago"
end

function Theme:GetItemIconSafe(itemId)
    local icon = itemId and ns.Compat.GetItemIcon(itemId) or nil
    return icon or PLACEHOLDER_ICON
end

function Theme:GetSpellIconSafe(spellId)
    local icon = spellId and spellId ~= 0 and ns.Compat.GetSpellIcon(spellId) or nil
    return icon or PLACEHOLDER_ICON
end

-- Debounced async item cache refresher so uncached items populate smoothly
local queuedItems = {}
local refreshScheduled = false
local refreshCallbacks = {}

function Theme:RegisterItemRefreshCallback(fn)
    table.insert(refreshCallbacks, fn)
end

function Theme:QueueItemLoad(itemId)
    if not itemId or itemId <= 0 or queuedItems[itemId] then
        return
    end
    if ns.Compat.GetItemInfo(itemId) then
        return
    end
    queuedItems[itemId] = true
    ns.Compat.RequestItemData(itemId, function()
        if not refreshScheduled and C_Timer and C_Timer.After then
            refreshScheduled = true
            C_Timer.After(0.2, function()
                refreshScheduled = false
                for _, fn in ipairs(refreshCallbacks) do
                    pcall(fn)
                end
            end)
        end
    end)
end

function Theme:HandleItemClick(itemId)
    if not itemId or itemId <= 0 then
        return
    end
    if IsShiftKeyDown and IsShiftKeyDown() and ChatEdit_InsertLink then
        local _, link = ns.Compat.GetItemInfo(itemId)
        if link then
            ChatEdit_InsertLink(link)
        else
            local name = "Item #" .. tostring(itemId)
            ChatEdit_InsertLink(string.format("|cffffffff|Hitem:%d::::::::60:::::::|h[%s]|h|r", itemId, name))
        end
    end
end

function Theme:ShowItemTooltip(owner, itemId, fallbackName, extraLinesFn)
    if not owner or not GameTooltip then
        return
    end
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    local ok = false
    if itemId and itemId > 0 and GameTooltip.SetItemByID then
        ok = pcall(GameTooltip.SetItemByID, GameTooltip, itemId)
    end
    if not ok then
        GameTooltip:ClearLines()
        GameTooltip:AddLine(fallbackName or ("Item #" .. tostring(itemId or 0)), 1, 0.82, 0)
    end
    if extraLinesFn then
        extraLinesFn(GameTooltip)
    end
    GameTooltip:AddLine("Shift-Click to link in Chat / AH search", 0.55, 0.60, 0.68)
    GameTooltip:Show()
end

function Theme:ShowSpellTooltip(owner, spellId, fallbackName, extraLinesFn)
    if not owner or not GameTooltip then
        return
    end
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    local ok = false
    if spellId and spellId > 0 and GameTooltip.SetSpellByID then
        ok = pcall(GameTooltip.SetSpellByID, GameTooltip, spellId)
    end
    if not ok then
        GameTooltip:ClearLines()
        GameTooltip:AddLine(fallbackName or "Skill Step", 1, 0.82, 0)
    end
    if extraLinesFn then
        extraLinesFn(GameTooltip)
    end
    GameTooltip:Show()
end
