-- Tracks the active character's trained professions and current/max skill ranks.

local _, ns = ...

local SkillTracker = {}
ns.SkillTracker = SkillTracker

local currentSkills = {}

function SkillTracker:Scan()
    local scanned = ns.Compat.GetPlayerProfessions()
    currentSkills = scanned

    if ForeverProfGuidesDB and ForeverProfGuidesDB.professions then
        local info = ns.Compat.GetPlayerCharacterInfo()
        local realmDB = ForeverProfGuidesDB.professions[info.realm]
        if not realmDB then
            realmDB = {}
            ForeverProfGuidesDB.professions[info.realm] = realmDB
        end
        local charProfDB = {}
        local now = time()
        for key, p in pairs(scanned) do
            charProfDB[key] = {
                rank = p.rank,
                maxRank = p.maxRank,
                updatedAt = now,
            }
        end
        realmDB[info.name] = charProfDB
    end

    ns:FireCallback("SKILLS_UPDATED", currentSkills)
    return currentSkills
end

function SkillTracker:GetSkill(profKey)
    local entry = currentSkills[profKey]
    if entry then
        return entry.rank or 0, entry.maxRank or 0, true
    end
    return 0, 0, false
end

function SkillTracker:GetTrainedProfessions()
    return currentSkills
end

function SkillTracker:GetDefaultProfessionKey()
    local charDB = ns.GetCharDB and ns:GetCharDB()
    if charDB and charDB.selectedProfession and ns.Schema:GetProfession(charDB.selectedProfession) then
        return charDB.selectedProfession
    end
    for _, key in ipairs(ns.ProfessionOrder or {}) do
        if currentSkills[key] and key ~= "fishing" then
            return key
        end
    end
    for _, key in ipairs(ns.ProfessionOrder or {}) do
        if currentSkills[key] then
            return key
        end
    end
    return "alchemy"
end

local skillFrame = CreateFrame("Frame")
skillFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
skillFrame:RegisterEvent("SKILL_LINES_CHANGED")
skillFrame:RegisterEvent("CHAT_MSG_SKILL")
skillFrame:RegisterEvent("TRADE_SKILL_SHOW")
skillFrame:RegisterEvent("TRADE_SKILL_LIST_UPDATE")

skillFrame:SetScript("OnEvent", function()
    SkillTracker:Scan()
end)
