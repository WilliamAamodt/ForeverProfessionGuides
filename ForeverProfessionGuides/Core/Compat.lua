-- WoW: Forever (Interface 16001 / camelot) API compatibility layer.
-- Isolates client API calls so minor patch differences can be handled in one place.

local ADDON_NAME, ns = ...

local Compat = {}
ns.Compat = Compat

local PROFESSION_BY_NAME = {
    ["Alchemy"] = "alchemy",
    ["Blacksmithing"] = "blacksmithing",
    ["Enchanting"] = "enchanting",
    ["Engineering"] = "engineering",
    ["Leatherworking"] = "leatherworking",
    ["Tailoring"] = "tailoring",
    ["Cooking"] = "cooking",
    ["First Aid"] = "firstaid",
    ["Fishing"] = "fishing",
}

local PROFESSION_BY_SKILL_LINE = {
    [171] = "alchemy",
    [164] = "blacksmithing",
    [333] = "enchanting",
    [202] = "engineering",
    [165] = "leatherworking",
    [197] = "tailoring",
    [185] = "cooking",
    [129] = "firstaid",
    [356] = "fishing",
}

function Compat.GetContainerNumSlots(bag)
    if C_Container and C_Container.GetContainerNumSlots then
        return C_Container.GetContainerNumSlots(bag) or 0
    elseif GetContainerNumSlots then
        return GetContainerNumSlots(bag) or 0
    end
    return 0
end

function Compat.GetContainerItemInfo(bag, slot)
    if C_Container and C_Container.GetContainerItemInfo then
        local info = C_Container.GetContainerItemInfo(bag, slot)
        if not info or not info.itemID then
            return nil
        end
        return {
            itemID = info.itemID,
            stackCount = info.stackCount or 1,
            hyperlink = info.hyperlink,
            iconFileID = info.iconFileID,
            quality = info.quality,
        }
    elseif GetContainerItemInfo then
        local icon, count, _, quality, _, _, link, _, _, itemID = GetContainerItemInfo(bag, slot)
        if not itemID and link then
            itemID = tonumber(string.match(link, "item:(%d+)"))
        end
        if not itemID then
            return nil
        end
        return {
            itemID = itemID,
            stackCount = count or 1,
            hyperlink = link,
            iconFileID = icon,
            quality = quality,
        }
    end
    return nil
end

function Compat.GetItemCount(itemID, includeBank)
    if not itemID then
        return 0
    end
    if C_Item and C_Item.GetItemCount then
        return C_Item.GetItemCount(itemID, includeBank) or 0
    elseif GetItemCount then
        return GetItemCount(itemID, includeBank) or 0
    end
    return 0
end

function Compat.GetItemInfo(itemID)
    if not itemID then
        return nil
    end
    if C_Item and C_Item.GetItemInfo then
        return C_Item.GetItemInfo(itemID)
    elseif GetItemInfo then
        return GetItemInfo(itemID)
    end
    return nil
end

function Compat.GetItemIcon(itemID)
    if not itemID then
        return nil
    end
    if C_Item and C_Item.GetItemIconByID then
        return C_Item.GetItemIconByID(itemID)
    elseif GetItemIcon then
        return GetItemIcon(itemID)
    end
    local _, _, _, _, _, _, _, _, _, icon = Compat.GetItemInfo(itemID)
    return icon
end

function Compat.GetSpellName(spellID)
    if not spellID or spellID == 0 then
        return nil
    end
    if C_Spell and C_Spell.GetSpellInfo then
        local info = C_Spell.GetSpellInfo(spellID)
        return info and info.name or nil
    elseif GetSpellInfo then
        return (GetSpellInfo(spellID))
    end
    return nil
end

function Compat.GetSpellIcon(spellID)
    if not spellID or spellID == 0 then
        return nil
    end
    if C_Spell and C_Spell.GetSpellInfo then
        local info = C_Spell.GetSpellInfo(spellID)
        return info and info.iconID or nil
    elseif GetSpellInfo then
        return select(3, GetSpellInfo(spellID))
    end
    return nil
end

function Compat.RequestItemData(itemID, callback)
    if not itemID then
        return
    end
    if Item and Item.CreateFromItemID then
        local item = Item:CreateFromItemID(itemID)
        if item and not item:IsItemEmpty() then
            if callback then
                item:ContinueOnItemLoad(function()
                    callback(itemID)
                end)
            else
                item:ContinueOnItemLoad(function() end)
            end
            return
        end
    end
    if C_Item and C_Item.RequestLoadItemDataByID then
        pcall(C_Item.RequestLoadItemDataByID, itemID)
    end
end

function Compat.GetBagIndices()
    local bags = {}
    local maxBag = NUM_BAG_SLOTS or 4
    for bag = 0, maxBag do
        table.insert(bags, bag)
    end
    if Enum and Enum.BagIndex and Enum.BagIndex.ReagentBag then
        local reagentBag = Enum.BagIndex.ReagentBag
        if reagentBag > maxBag and Compat.GetContainerNumSlots(reagentBag) > 0 then
            table.insert(bags, reagentBag)
        end
    end
    return bags
end

function Compat.GetBankBagIndices()
    local bags = {}
    local mainBank = (Enum and Enum.BagIndex and Enum.BagIndex.Bank) or -1
    if Compat.GetContainerNumSlots(mainBank) > 0 then
        table.insert(bags, mainBank)
    end

    local firstBankBag = (NUM_BAG_SLOTS or 4) + 1
    local numBankBags = NUM_BANKBAGSLOTS or 7
    for bag = firstBankBag, firstBankBag + numBankBags - 1 do
        if Compat.GetContainerNumSlots(bag) > 0 then
            table.insert(bags, bag)
        end
    end

    if Enum and Enum.BagIndex and Enum.BagIndex.Reagentbank then
        local reagentBank = Enum.BagIndex.Reagentbank
        if Compat.GetContainerNumSlots(reagentBank) > 0 then
            table.insert(bags, reagentBank)
        end
    end
    return bags
end

function Compat.GetPlayerCharacterInfo()
    local name = UnitName("player") or "Unknown"
    local realm = GetRealmName() or "UnknownRealm"
    local _, class = UnitClass("player")
    local faction = UnitFactionGroup("player") or "Neutral"
    local level = UnitLevel("player") or 1
    return {
        name = name,
        realm = realm,
        class = class or "WARRIOR",
        faction = faction,
        level = level,
    }
end

local function normalizeProfKey(skillLineID, name)
    if skillLineID and PROFESSION_BY_SKILL_LINE[skillLineID] then
        return PROFESSION_BY_SKILL_LINE[skillLineID]
    end
    if name and PROFESSION_BY_NAME[name] then
        return PROFESSION_BY_NAME[name]
    end
    return nil
end

function Compat.GetPlayerProfessions()
    local result = {}

    if GetProfessions and GetProfessionInfo then
        local slots = { GetProfessions() }
        for _, profIndex in ipairs(slots) do
            if profIndex then
                local name, icon, skillLevel, maxSkillLevel, _, _, skillLineID = GetProfessionInfo(profIndex)
                local key = normalizeProfKey(skillLineID, name)
                if key then
                    result[key] = {
                        key = key,
                        skillLineID = skillLineID,
                        name = name,
                        icon = icon,
                        rank = skillLevel or 0,
                        maxRank = maxSkillLevel or 0,
                    }
                end
            end
        end
    end

    -- Fallback / supplement via legacy skill lines if GetProfessions returned nothing
    if not next(result) and GetNumSkillLines and GetSkillLineInfo then
        local numLines = GetNumSkillLines() or 0
        for i = 1, numLines do
            local name, isHeader, _, skillRank, _, _, skillMaxRank = GetSkillLineInfo(i)
            if not isHeader and name then
                local key = normalizeProfKey(nil, name)
                if key then
                    result[key] = {
                        key = key,
                        skillLineID = nil,
                        name = name,
                        icon = nil,
                        rank = skillRank or 0,
                        maxRank = skillMaxRank or 0,
                    }
                end
            end
        end
    end

    return result
end

function Compat.FormatCopper(copper)
    copper = math.floor(tonumber(copper) or 0)
    if copper <= 0 then
        return "0c"
    end
    local g = math.floor(copper / 10000)
    local s = math.floor((copper % 10000) / 100)
    local c = copper % 100
    local parts = {}
    if g > 0 then
        table.insert(parts, g .. "|cffffd100g|r")
    end
    if s > 0 then
        table.insert(parts, s .. "|cffc7c7cfs|r")
    end
    if c > 0 or #parts == 0 then
        table.insert(parts, c .. "|cffeda55fc|r")
    end
    return table.concat(parts, " ")
end
