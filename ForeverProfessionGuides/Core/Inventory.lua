-- Bag, bank, and cross-character alt inventory tracking.
-- Automatically builds ForeverProfGuidesDB.inventory[realm][charName] on login and bank visits.

local _, ns = ...

local Inventory = {}
ns.Inventory = Inventory

local isBankOpen = false

local function getCharBucket()
    if not ForeverProfGuidesDB or not ForeverProfGuidesDB.inventory then
        return nil, nil
    end
    local info = ns.Compat.GetPlayerCharacterInfo()
    local realmDB = ForeverProfGuidesDB.inventory[info.realm]
    if not realmDB then
        realmDB = {}
        ForeverProfGuidesDB.inventory[info.realm] = realmDB
    end
    local charDB = realmDB[info.name]
    if not charDB then
        charDB = {
            class = info.class,
            faction = info.faction,
            bags = {},
            bank = {},
            bagsUpdatedAt = nil,
            bankUpdatedAt = nil,
        }
        realmDB[info.name] = charDB
    else
        charDB.class = info.class
        charDB.faction = info.faction
        charDB.bags = charDB.bags or {}
        charDB.bank = charDB.bank or {}
    end
    return charDB, info
end

local function scanBagList(bagIndices)
    local counts = {}
    local unique = 0
    for _, bag in ipairs(bagIndices) do
        local numSlots = ns.Compat.GetContainerNumSlots(bag)
        for slot = 1, numSlots do
            local itemInfo = ns.Compat.GetContainerItemInfo(bag, slot)
            if itemInfo and itemInfo.itemID then
                local id = itemInfo.itemID
                if not counts[id] then
                    counts[id] = 0
                    unique = unique + 1
                end
                counts[id] = counts[id] + (itemInfo.stackCount or 1)
            end
        end
    end
    return counts, unique
end

function Inventory:ScanBags()
    local charDB = getCharBucket()
    if not charDB then
        return 0
    end
    local counts, unique = scanBagList(ns.Compat.GetBagIndices())
    charDB.bags = counts
    charDB.bagsUpdatedAt = time()
    ns:FireCallback("INVENTORY_UPDATED")
    return unique
end

function Inventory:ScanBank()
    if not isBankOpen then
        return 0
    end
    local charDB = getCharBucket()
    if not charDB then
        return 0
    end
    local counts, unique = scanBagList(ns.Compat.GetBankBagIndices())
    charDB.bank = counts
    charDB.bankUpdatedAt = time()
    ns:FireCallback("INVENTORY_UPDATED")
    return unique
end

function Inventory:IsBankScannedForCurrentChar()
    local charDB = getCharBucket()
    return charDB ~= nil and charDB.bankUpdatedAt ~= nil
end

function Inventory:GetItemCounts(itemID, options)
    options = options or {}
    local includeBank = options.includeBank ~= false
    local includeAlts = options.includeAlts ~= false
    local sameFactionOnly = options.sameFactionOnly ~= false

    local charDB, info = getCharBucket()
    local myBags = (charDB and charDB.bags and charDB.bags[itemID]) or 0
    local myBank = 0
    local bankIsEstimated = false

    if includeBank and charDB then
        if charDB.bankUpdatedAt then
            myBank = (charDB.bank and charDB.bank[itemID]) or 0
        else
            -- Fallback before first bank visit: use live Blizzard GetItemCount(itemID, true) - bagCount
            local totalWithBank = ns.Compat.GetItemCount(itemID, true)
            myBank = math.max(0, totalWithBank - myBags)
            bankIsEstimated = true
        end
    end

    local altTotal = 0
    local altBreakdown = {}

    if includeAlts and ForeverProfGuidesDB and ForeverProfGuidesDB.inventory and info then
        local realmDB = ForeverProfGuidesDB.inventory[info.realm]
        if realmDB then
            for charName, data in pairs(realmDB) do
                if charName ~= info.name then
                    if (not sameFactionOnly) or (not data.faction) or (data.faction == info.faction) then
                        local b = (data.bags and data.bags[itemID]) or 0
                        local bk = includeBank and ((data.bank and data.bank[itemID]) or 0) or 0
                        local cTotal = b + bk
                        if cTotal > 0 then
                            altTotal = altTotal + cTotal
                            table.insert(altBreakdown, {
                                name = charName,
                                class = data.class,
                                faction = data.faction,
                                bags = b,
                                bank = bk,
                                total = cTotal,
                                bankScanned = data.bankUpdatedAt ~= nil,
                            })
                        end
                    end
                end
            end
        end
    end

    table.sort(altBreakdown, function(a, b)
        if a.total ~= b.total then
            return a.total > b.total
        end
        return a.name < b.name
    end)

    return {
        bags = myBags,
        bank = myBank,
        alts = altTotal,
        total = myBags + myBank + altTotal,
        altBreakdown = altBreakdown,
        bankIsEstimated = bankIsEstimated,
    }
end

function Inventory:GetTrackedCharacters(realm)
    local info = ns.Compat.GetPlayerCharacterInfo()
    realm = realm or info.realm
    local list = {}
    if not ForeverProfGuidesDB or not ForeverProfGuidesDB.inventory then
        return list
    end
    local realmDB = ForeverProfGuidesDB.inventory[realm]
    if not realmDB then
        return list
    end
    for charName, data in pairs(realmDB) do
        table.insert(list, {
            name = charName,
            class = data.class,
            faction = data.faction,
            bagsUpdatedAt = data.bagsUpdatedAt,
            bankUpdatedAt = data.bankUpdatedAt,
            isCurrent = (charName == info.name),
        })
    end
    table.sort(list, function(a, b)
        if a.isCurrent ~= b.isCurrent then
            return a.isCurrent
        end
        return a.name < b.name
    end)
    return list
end

function Inventory:RemoveCharacter(realm, charName)
    if ForeverProfGuidesDB and ForeverProfGuidesDB.inventory and ForeverProfGuidesDB.inventory[realm] then
        ForeverProfGuidesDB.inventory[realm][charName] = nil
        ns:FireCallback("INVENTORY_UPDATED")
    end
end

local invFrame = CreateFrame("Frame")
invFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
invFrame:RegisterEvent("BAG_UPDATE_DELAYED")
invFrame:RegisterEvent("BANKFRAME_OPENED")
invFrame:RegisterEvent("BANKFRAME_CLOSED")
invFrame:RegisterEvent("PLAYERBANKSLOTS_CHANGED")

invFrame:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_ENTERING_WORLD" then
        Inventory:ScanBags()
    elseif event == "BAG_UPDATE_DELAYED" then
        Inventory:ScanBags()
        if isBankOpen then
            Inventory:ScanBank()
        end
    elseif event == "BANKFRAME_OPENED" then
        isBankOpen = true
        Inventory:ScanBank()
    elseif event == "BANKFRAME_CLOSED" then
        isBankOpen = false
    elseif event == "PLAYERBANKSLOTS_CHANGED" then
        if isBankOpen then
            Inventory:ScanBank()
        end
    end
end)
