-- Addon bootstrap, SavedVariables defaults, event pub/sub, and /fpg slash commands.

local ADDON_NAME, ns = ...

ns.Version = "0.1.0"
ns.callbacks = {}

local DEFAULT_DB = {
    settings = {
        luck = "p90", -- "avg" | "p90" | "p99"
        includeBank = true,
        includeAlts = true,
        sameFactionOnly = true,
        hideCompleted = false,
        rawMaterialsOnly = true,
        showMinimapButton = true,
        showMiniTracker = false,
    },
    inventory = {},
    professions = {},
    minimapAngle = 220,
    window = {},
    miniTracker = {},
}

local DEFAULT_CHAR_DB = {
    selectedProfession = nil,
    targetSkills = {}, -- [profKey] = target skill level (defaults to 300)
    mode = "remaining", -- "remaining" | "full"
    customStartSkill = 1,
    stepOverrides = {}, -- [profKey] = { [stepIndex] = altSpellId }
}

local function applyDefaults(target, defaults)
    if type(target) ~= "table" then
        target = {}
    end
    for k, v in pairs(defaults) do
        if type(v) == "table" then
            if type(target[k]) ~= "table" then
                target[k] = {}
            end
            applyDefaults(target[k], v)
        elseif target[k] == nil then
            target[k] = v
        end
    end
    return target
end

function ns:Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cffffd100[Forever Professions]|r " .. tostring(msg))
end

function ns:RegisterCallback(event, fn)
    if not self.callbacks[event] then
        self.callbacks[event] = {}
    end
    table.insert(self.callbacks[event], fn)
end

function ns:FireCallback(event, ...)
    local list = self.callbacks[event]
    if not list then
        return
    end
    for _, fn in ipairs(list) do
        local ok, err = pcall(fn, ...)
        if not ok then
            self:Print("|cffff4444Callback error (" .. tostring(event) .. "):|r " .. tostring(err))
        end
    end
end

function ns:GetSettings()
    return ForeverProfGuidesDB.settings
end

function ns:GetCharDB()
    return ForeverProfGuidesCharDB
end

local function handleSlashCommand(msg)
    local args = {}
    for word in string.gmatch(msg or "", "%S+") do
        table.insert(args, word)
    end
    local cmd = args[1] and string.lower(args[1]) or ""

    if cmd == "" then
        if ns.MainFrame and ns.MainFrame.Toggle then
            ns.MainFrame:Toggle()
            return
        end
        cmd = "status"
    end

    if cmd == "status" then
        local info = ns.Compat.GetPlayerCharacterInfo()
        ns:Print(string.format("v%s loaded for |cff00ff98%s - %s|r (%s).", ns.Version, info.name, info.realm, info.faction))

        local trained = ns.SkillTracker and ns.SkillTracker:GetTrainedProfessions() or {}
        if next(trained) then
            local parts = {}
            for _, key in ipairs(ns.ProfessionOrder or {}) do
                local p = trained[key]
                if p then
                    table.insert(parts, string.format("%s %d/%d", p.name, p.rank, p.maxRank))
                end
            end
            ns:Print("Trained: " .. table.concat(parts, ", "))
        else
            ns:Print("Trained professions: none detected yet.")
        end

        local chars = ns.Inventory and ns.Inventory:GetTrackedCharacters(info.realm) or {}
        local bankCount = 0
        for _, c in ipairs(chars) do
            if c.bankUpdatedAt then
                bankCount = bankCount + 1
            end
        end
        ns:Print(string.format("Tracked characters on %s: %d (%d with cached bank).", info.realm, #chars, bankCount))
    elseif cmd == "scan" then
        if ns.Inventory then
            local bagUnique = ns.Inventory:ScanBags()
            if ns.SkillTracker then
                ns.SkillTracker:Scan()
            end
            ns:Print(string.format("Rescanned bags (%d distinct items) and profession skills.", bagUnique or 0))
        end
    elseif cmd == "calc" then
        local profArg = args[2] and string.lower(args[2]) or nil
        if not profArg then
            ns:Print("Usage: /fpg calc <profession> [from] [to] (e.g. /fpg calc alchemy)")
            return
        end
        local prof = ns.Schema:GetProfession(profArg)
        if not prof then
            ns:Print("Unknown profession '" .. tostring(profArg) .. "'. Try: alchemy, blacksmithing, enchanting, engineering, leatherworking, tailoring, cooking, firstaid.")
            return
        end
        if prof.id == "fishing" then
            ns:Print("Fishing has no crafted material shopping list; open Fishing in /fpg.")
            return
        end
        local rank = ns.SkillTracker and ns.SkillTracker:GetSkill(prof.id) or 1
        local fromSkill = tonumber(args[3]) or math.max(1, rank)
        local toSkill = tonumber(args[4]) or 300
        local settings = ns:GetSettings()
        local plan = ns.Calculator:CalculatePlan(prof, fromSkill, toSkill, {
            luck = settings.luck,
            includeBank = settings.includeBank,
            includeAlts = settings.includeAlts,
            sameFactionOnly = settings.sameFactionOnly,
            rawMaterialsOnly = settings.rawMaterialsOnly,
        })
        ns:Print(string.format(
            "%s (%d -> %d, luck=%s): ~%d crafts (%d steps), %d distinct materials, %d missing items.",
            prof.name, fromSkill, toSkill, settings.luck,
            plan.summary.selectedCrafts, #plan.steps, plan.summary.distinctMaterials, plan.summary.missingMaterialTypes
        ))
        local shown = 0
        for _, mat in ipairs(plan.allMaterials) do
            if mat.missing > 0 then
                ns:Print(string.format("  Missing %dx %s (Need %d | Bag %d | Bank %d | Alts %d)",
                    mat.missing, mat.name, mat.needed, mat.haveBags, mat.haveBank, mat.haveAlts))
                shown = shown + 1
                if shown >= 8 then
                    break
                end
            end
        end
        if shown == 0 then
            ns:Print("  All required materials for this bracket are already acquired!")
        end
    elseif cmd == "mini" then
        if ns.MiniTracker and ns.MiniTracker.Toggle then
            ns.MiniTracker:Toggle()
        else
            ns:Print("Mini-Tracker UI is not loaded.")
        end
    else
        ns:Print("Commands:")
        ns:Print("  /fpg — Toggle main guide window (or status summary)")
        ns:Print("  /fpg mini — Toggle compact floating mini-tracker")
        ns:Print("  /fpg status — Show trained professions and tracked character bank status")
        ns:Print("  /fpg scan — Force rescan of bags and profession skills")
        ns:Print("  /fpg calc <prof> [from] [to] — Preview material deficit in chat")
    end
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")

eventFrame:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" and arg1 == ADDON_NAME then
        ForeverProfGuidesDB = applyDefaults(ForeverProfGuidesDB, DEFAULT_DB)
        ForeverProfGuidesCharDB = applyDefaults(ForeverProfGuidesCharDB, DEFAULT_CHAR_DB)

        SLASH_FOREVERPROFGUIDES1 = "/fpg"
        SlashCmdList["FOREVERPROFGUIDES"] = handleSlashCommand

        ns:FireCallback("DB_READY")
        eventFrame:UnregisterEvent("ADDON_LOADED")
    end
end)
