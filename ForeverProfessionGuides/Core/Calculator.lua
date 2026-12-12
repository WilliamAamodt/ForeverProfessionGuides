-- Pure calculation engine: skill-up probability, craft counts, intermediate craft netting,
-- raw vs. intermediate material expansion, and owned vs. missing inventory comparison.

local _, ns = ...

local Calculator = {}
ns.Calculator = Calculator

local Z_BY_LUCK = {
    avg = 0,
    p90 = 1.28155,
    p99 = 2.32635,
}

local function round(x)
    return math.floor(x + 0.5)
end

-- Computes distribution moments for a skill bracket [fromSkill, toSkill).
-- Matches Wowhead's Monte Carlo planner using WoW's linear green/yellow skill-up curve.
function Calculator:ComputeStepMoments(fromSkill, toSkill, colors, skillUps, recipeId)
    if not fromSkill or not toSkill or fromSkill >= toSkill then
        return { mean = 0, variance = 0, m3 = 0, minCrafts = 0 }
    end

    local span = toSkill - fromSkill
    local stepGain = math.max(1, skillUps or 1)

    if recipeId == 0 or type(colors) ~= "table" or #colors < 4 then
        local c = math.ceil(span / stepGain)
        return { mean = c, variance = 0, m3 = 0, minCrafts = c }
    end

    local y = colors[2]
    local gr = colors[4]

    local mean = 0
    local variance = 0
    local m3 = 0
    local minCrafts = 0

    local s = fromSkill
    while s < toSkill do
        local p
        if s < y then
            p = 1.0
        elseif s >= gr then
            p = 0.01
        else
            p = math.max(0.01, math.min(1.0, (gr - s + 1) / math.max(1, gr - y + 1)))
        end

        mean = mean + (1 / p)
        variance = variance + ((1 - p) / (p * p))
        m3 = m3 + (((1 - p) * (2 - p)) / (p * p * p))
        minCrafts = minCrafts + 1
        s = s + stepGain
    end

    return {
        mean = mean,
        variance = variance,
        m3 = m3,
        minCrafts = minCrafts,
    }
end

function Calculator:SummarizeMoments(moments)
    local mean = moments.mean or 0
    local variance = moments.variance or 0
    local m3 = moments.m3 or 0
    local minCrafts = moments.minCrafts or 0

    local avg = math.max(minCrafts, round(mean))
    if variance <= 1e-9 then
        return {
            avg = avg,
            p90 = avg,
            p99 = avg,
            guaranteed = true,
            minCrafts = minCrafts,
        }
    end

    local function cornishFisher(z)
        local skewTerm = ((z * z - 1) / 6) * (m3 / variance)
        local est = mean + z * math.sqrt(variance) + skewTerm
        return math.max(avg, math.ceil(est))
    end

    return {
        avg = avg,
        p90 = cornishFisher(Z_BY_LUCK.p90),
        p99 = cornishFisher(Z_BY_LUCK.p99),
        guaranteed = false,
        minCrafts = minCrafts,
    }
end

function Calculator:GetDifficultyAt(skill, colors)
    if type(colors) ~= "table" or #colors < 4 then
        return "orange"
    end
    if skill < colors[2] then
        return "orange"
    elseif skill < colors[3] then
        return "yellow"
    elseif skill < colors[4] then
        return "green"
    end
    return "grey"
end

local function buildCraftRecipeByOutput(profData)
    local byOutput = {}
    if not profData or not profData.recipes then
        return byOutput
    end
    for _, rec in pairs(profData.recipes) do
        if rec.creates and rec.creates[1] then
            local outId = rec.creates[1]
            if not byOutput[outId] or rec.starter or rec.trainer then
                byOutput[outId] = rec
            end
        end
    end
    return byOutput
end

local function addMaterialMoments(bagMap, itemId, qtyPerCraft, stepMoments)
    local entry = bagMap[itemId]
    if not entry then
        entry = { itemId = itemId, mean = 0, variance = 0, m3 = 0, minCrafts = 0 }
        bagMap[itemId] = entry
    end
    local q = qtyPerCraft
    entry.mean = entry.mean + (q * stepMoments.mean)
    entry.variance = entry.variance + (q * q * stepMoments.variance)
    entry.m3 = entry.m3 + (q * q * q * stepMoments.m3)
    entry.minCrafts = entry.minCrafts + (q * stepMoments.minCrafts)
end

local function expandMaterial(profData, byOutput, bagMap, itemId, qtyPerCraft, stepMoments, rawMaterialsOnly, visited)
    local itemMeta = profData.items and profData.items[itemId]
    local craftRec = rawMaterialsOnly and itemMeta and itemMeta.type == "craft" and byOutput[itemId] or nil

    if craftRec and not visited[itemId] and craftRec.reagents and #craftRec.reagents > 0 then
        visited[itemId] = true
        local outQty = math.max(1, (craftRec.creates and craftRec.creates[2]) or 1)
        local ratio = qtyPerCraft / outQty
        for _, r in ipairs(craftRec.reagents) do
            expandMaterial(profData, byOutput, bagMap, r.itemId, r.qty * ratio, stepMoments, rawMaterialsOnly, visited)
        end
        visited[itemId] = nil
    else
        addMaterialMoments(bagMap, itemId, qtyPerCraft, stepMoments)
    end
end

local function resolveVendorText(recipe, profData, faction)
    if recipe.starter then
        return "Starter (Known)", 0, false
    end
    if recipe.trainer then
        return "Trainer", recipe.cost or 0, false
    end
    if type(recipe.vendor) == "table" and #recipe.vendor > 0 then
        local chosen = nil
        for _, v in ipairs(recipe.vendor) do
            local npc = profData.vendors and profData.vendors[v.npc]
            local side = npc and npc.side or "N"
            if side == "N" or not faction or faction == "both" or
               (faction == "Alliance" and side == "A") or
               (faction == "Horde" and side == "H") then
                chosen = v
                break
            end
        end
        chosen = chosen or recipe.vendor[1]
        local npc = profData.vendors and profData.vendors[chosen.npc]
        local npcName = npc and npc.name or ("NPC #" .. tostring(chosen.npc))
        local zone = npc and npc.zone or ""
        local text = zone ~= "" and string.format("Vendor: %s (%s)", npcName, zone) or ("Vendor: " .. npcName)
        return text, chosen.price or 0, (chosen.limited == true)
    end
    if recipe.drop then
        return "World / Dungeon Drop", 0, false
    end
    if recipe.quest then
        return "Quest Reward", 0, false
    end
    return "Special", 0, false
end

function Calculator:CalculatePlan(profData, startSkill, targetSkill, options)
    options = options or {}
    local luck = options.luck or "p90"
    if not Z_BY_LUCK[luck] then
        luck = "p90"
    end
    local rawMaterialsOnly = options.rawMaterialsOnly ~= false
    local stepOverrides = options.stepOverrides or {}
    local faction = options.faction or "both"

    startSkill = math.max(1, math.floor(tonumber(startSkill) or 1))
    targetSkill = math.min(profData.maxSkill or 300, math.floor(tonumber(targetSkill) or (profData.maxSkill or 300)))

    local byOutput = buildCraftRecipeByOutput(profData)
    local activeSteps = {}
    local totalMoments = { mean = 0, variance = 0, m3 = 0, minCrafts = 0 }
    local rawMatMoments = {}
    local producedCounts = {} -- [itemId] = conservative produced units from earlier steps
    local recipesSeen = {}
    local recipesToLearn = {}
    local recipeCostTotal = 0

    for idx, step in ipairs(profData.steps or {}) do
        local sFrom = math.max(step.from, startSkill)
        local sTo = math.min(step.to, targetSkill)

        if sFrom < sTo then
            local chosenSpellId = stepOverrides[idx] or step.recipe
            local recipe = (chosenSpellId ~= 0 and profData.recipes and profData.recipes[chosenSpellId]) or nil
            local colors = recipe and recipe.colors or nil
            local skillUps = recipe and recipe.skillUps or 1

            local moments = self:ComputeStepMoments(sFrom, sTo, colors, skillUps, chosenSpellId)
            local craftStats = self:SummarizeMoments(moments)
            local selectedCrafts = craftStats[luck] or craftStats.p90

            totalMoments.mean = totalMoments.mean + moments.mean
            totalMoments.variance = totalMoments.variance + moments.variance
            totalMoments.m3 = totalMoments.m3 + moments.m3
            totalMoments.minCrafts = totalMoments.minCrafts + moments.minCrafts

            local stepReagents = {}
            if recipe and recipe.reagents then
                for _, r in ipairs(recipe.reagents) do
                    local itemMeta = profData.items and profData.items[r.itemId]
                    local itemName = (itemMeta and itemMeta.name) or ("Item #" .. tostring(r.itemId))
                    local totalNeeded = r.qty * selectedCrafts
                    local inv = ns.Inventory and ns.Inventory:GetItemCounts(r.itemId, options) or { bags = 0, bank = 0, alts = 0, total = 0 }

                    -- Net out intermediates already crafted in earlier steps
                    local preCrafted = producedCounts[r.itemId] or 0
                    local netRatio = 1.0
                    if preCrafted > 0 and totalNeeded > 0 then
                        local usedPre = math.min(preCrafted, totalNeeded)
                        producedCounts[r.itemId] = preCrafted - usedPre
                        netRatio = (totalNeeded - usedPre) / totalNeeded
                    end

                    if netRatio > 0 then
                        local scaledMoments = {
                            mean = moments.mean * netRatio,
                            variance = moments.variance * netRatio * netRatio,
                            m3 = moments.m3 * netRatio * netRatio * netRatio,
                            minCrafts = moments.minCrafts * netRatio,
                        }
                        expandMaterial(profData, byOutput, rawMatMoments, r.itemId, r.qty, scaledMoments, rawMaterialsOnly, {})
                    end

                    table.insert(stepReagents, {
                        itemId = r.itemId,
                        name = itemName,
                        quality = (itemMeta and itemMeta.quality) or 1,
                        perCraft = r.qty,
                        needed = totalNeeded,
                        haveBags = inv.bags,
                        haveBank = inv.bank,
                        haveAlts = inv.alts,
                        haveTotal = inv.total,
                    })
                end
            end

            -- Record output produced by this step (e.g., Bolts, Powders, Grinding Stones)
            if recipe and recipe.creates and recipe.creates[1] then
                local outId = recipe.creates[1]
                local outMin = math.max(1, recipe.creates[2] or 1)
                producedCounts[outId] = (producedCounts[outId] or 0) + (craftStats.avg * outMin)
            end

            -- Source & recipe learning checklist
            local sourceText, copperCost, isLimited = "Disenchant Uncommon+ gear", 0, false
            if recipe then
                sourceText, copperCost, isLimited = resolveVendorText(recipe, profData, faction)
                if not recipesSeen[recipe.id] and not recipe.starter then
                    recipesSeen[recipe.id] = true
                    recipeCostTotal = recipeCostTotal + copperCost
                    table.insert(recipesToLearn, {
                        spellId = recipe.id,
                        name = recipe.name,
                        learn = recipe.learn,
                        sourceText = sourceText,
                        cost = copperCost,
                        limited = isLimited,
                        forever = recipe.forever,
                        recipeItem = recipe.recipeItem,
                    })
                end
            end

            local alts = {}
            if profData.stepAlternatives and profData.stepAlternatives[idx] then
                for _, altId in ipairs(profData.stepAlternatives[idx]) do
                    if profData.recipes and profData.recipes[altId] then
                        table.insert(alts, {
                            spellId = altId,
                            name = profData.recipes[altId].name,
                            forever = profData.recipes[altId].forever,
                        })
                    end
                end
            end

            table.insert(activeSteps, {
                stepIndex = idx,
                from = sFrom,
                to = sTo,
                origFrom = step.from,
                origTo = step.to,
                recipeId = chosenSpellId,
                name = recipe and recipe.name or "Disenchant Uncommon+ Items",
                colors = colors,
                difficulty = self:GetDifficultyAt(sFrom, colors),
                crafts = craftStats,
                selectedCrafts = selectedCrafts,
                reagents = stepReagents,
                note = step.note,
                sourceText = sourceText,
                sourceCost = copperCost,
                limited = isLimited,
                forever = recipe and recipe.forever or false,
                focus = recipe and recipe.focus or nil,
                alternatives = alts,
            })
        end
    end

    local totalCraftStats = self:SummarizeMoments(totalMoments)

    local vendorMaterials = {}
    local otherMaterials = {}
    local allMaterials = {}
    local vendorCopperTotal = 0
    local missingTypes = 0

    for itemId, moments in pairs(rawMatMoments) do
        local stats = self:SummarizeMoments(moments)
        local needed = stats[luck] or stats.p90
        if needed > 0 then
            local meta = (profData.items and profData.items[itemId]) or {}
            local inv = ns.Inventory and ns.Inventory:GetItemCounts(itemId, options) or {
                bags = 0, bank = 0, alts = 0, total = 0, altBreakdown = {}, bankIsEstimated = false,
            }
            local missing = math.max(0, needed - inv.total)
            if missing > 0 then
                missingTypes = missingTypes + 1
            end

            local unitPrice = meta.price or 0
            local vendorCost = (meta.type == "vendor") and (unitPrice * needed) or 0
            vendorCopperTotal = vendorCopperTotal + vendorCost

            local row = {
                itemId = itemId,
                name = meta.name or ("Item #" .. tostring(itemId)),
                quality = meta.quality or 1,
                itemType = meta.type or "other",
                madeBy = meta.madeBy,
                avg = stats.avg,
                p90 = stats.p90,
                p99 = stats.p99,
                needed = needed,
                vendorUnitPrice = unitPrice,
                vendorCost = vendorCost,
                haveBags = inv.bags,
                haveBank = inv.bank,
                haveAlts = inv.alts,
                haveTotal = inv.total,
                missing = missing,
                isComplete = (missing == 0),
                altBreakdown = inv.altBreakdown,
                bankIsEstimated = inv.bankIsEstimated,
            }
            table.insert(allMaterials, row)
            if row.itemType == "vendor" then
                table.insert(vendorMaterials, row)
            else
                table.insert(otherMaterials, row)
            end
        end
    end

    local function sortMats(a, b)
        if (a.missing > 0) ~= (b.missing > 0) then
            return a.missing > 0
        end
        if a.needed ~= b.needed then
            return a.needed > b.needed
        end
        return a.name < b.name
    end
    table.sort(vendorMaterials, sortMats)
    table.sort(otherMaterials, sortMats)
    table.sort(allMaterials, sortMats)

    local milestones = {}
    for _, tier in ipairs(profData.tiers or {}) do
        if tier.from > 1 and startSkill < tier.from and targetSkill >= tier.from then
            table.insert(milestones, tier)
        end
    end

    return {
        steps = activeSteps,
        vendorMaterials = vendorMaterials,
        otherMaterials = otherMaterials,
        allMaterials = allMaterials,
        recipesToLearn = recipesToLearn,
        milestones = milestones,
        summary = {
            startSkill = startSkill,
            targetSkill = targetSkill,
            luck = luck,
            totalAvgCrafts = totalCraftStats.avg,
            totalP90Crafts = totalCraftStats.p90,
            totalP99Crafts = totalCraftStats.p99,
            selectedCrafts = totalCraftStats[luck] or totalCraftStats.p90,
            distinctMaterials = #allMaterials,
            missingMaterialTypes = missingTypes,
            vendorCopperTotal = vendorCopperTotal,
            recipeCopperTotal = recipeCostTotal,
            grandVendorCopper = vendorCopperTotal + recipeCostTotal,
        },
    }
end
