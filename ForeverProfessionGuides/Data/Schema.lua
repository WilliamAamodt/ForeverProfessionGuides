-- Guide registry and schema helper for all 9 WoW: Forever professions.

local _, ns = ...

local Schema = {}
ns.Schema = Schema

ns.ProfessionOrder = {
    "alchemy",
    "blacksmithing",
    "enchanting",
    "engineering",
    "leatherworking",
    "tailoring",
    "cooking",
    "firstaid",
    "fishing",
}

ns.Professions = ns.Professions or {}
ns.ProfessionsBySkillLine = ns.ProfessionsBySkillLine or {}

function Schema:RegisterProfession(data)
    if type(data) ~= "table" or not data.id then
        return
    end
    data.isFishing = false
    ns.Professions[data.id] = data
    if data.skillLineID then
        ns.ProfessionsBySkillLine[data.skillLineID] = data
    end
end

function Schema:RegisterFishingGuide(data)
    if type(data) ~= "table" or not data.id then
        return
    end
    data.isFishing = true
    ns.Professions[data.id] = data
    if data.skillLineID then
        ns.ProfessionsBySkillLine[data.skillLineID] = data
    end
end

function Schema:GetProfession(idOrSkillLineID)
    if type(idOrSkillLineID) == "number" then
        return ns.ProfessionsBySkillLine[idOrSkillLineID]
    end
    if type(idOrSkillLineID) == "string" then
        local key = string.lower(idOrSkillLineID):gsub("%s+", "")
        return ns.Professions[key]
    end
    return nil
end

function Schema:GetAllProfessions()
    local list = {}
    for _, key in ipairs(ns.ProfessionOrder) do
        if ns.Professions[key] then
            table.insert(list, ns.Professions[key])
        end
    end
    return list
end
