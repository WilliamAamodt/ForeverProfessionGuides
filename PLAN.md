# PLAN.md — Forever Profession Guides (`ForeverProfessionGuides`)

Master engineering, UI/UX, data schema, and implementation plan for the **World of Warcraft: Forever** (`_forever_`) in-game profession leveling AddOn.

---

## 1. Project Vision & Requirements

Derived directly from [`This project will be a World of War.txt`](This%20project%20will%20be%20a%20World%20of%20War.txt):

1. **In-Game Profession Leveling UI for WoW: Forever:** Give players a fast, intuitive in-game interface showing the most efficient route to skill up their professions from `1` to `300`.
2. **Bag & Bank Inventory Comparison:** Automatically scan acquired items in the player's **bags** and **bank** and compare them against the **estimated items needed** (both total for a bracket and remaining from the player's current skill level).
3. **Wowhead Look, Feel & Functionality:** Mirror the visual polish, structure, and interactive conveniences of Wowhead's *WoW: Forever* profession guides inside the game client so players do not need to constantly Alt-Tab.
4. **Full Coverage of All 9 Professions:** Support Alchemy, Blacksmithing, Enchanting, Tailoring, Leatherworking, Engineering, Cooking, First Aid, and Fishing.

---

## 2. Reference Guides & WoW: Forever System Specifics

### 2.1 Reference URLs

1. **Alchemy:** https://www.wowhead.com/forever/profession-leveling-guides/alchemy
2. **Blacksmithing:** https://www.wowhead.com/forever/profession-leveling-guides/blacksmithing
3. **Enchanting:** https://www.wowhead.com/forever/profession-leveling-guides/enchanting
4. **Tailoring:** https://www.wowhead.com/forever/profession-leveling-guides/tailoring
5. **Leatherworking:** https://www.wowhead.com/forever/profession-leveling-guides/leatherworking
6. **Engineering:** https://www.wowhead.com/forever/profession-leveling-guides/engineering
7. **Cooking:** https://www.wowhead.com/forever/profession-leveling-guides/cooking
8. **First Aid:** https://www.wowhead.com/forever/profession-leveling-guides/first-aid
9. **Fishing:** https://www.wowhead.com/forever/guide/professions/fishing/overview-leveling

### 2.2 Critical *WoW: Forever* Differences vs. Standard Classic Era

*WoW: Forever* overhauls professions heavily compared to 2019 Classic Era. Addon data **must not** blindly reuse Classic Era routes:

- **Shifted Skill-Up Thresholds:** Many legacy crafting recipes turn green/grey 25–35 points earlier than in Classic Era, while certain intermediate stones/reagents have adjusted ceilings.
- **New & Reworked Recipes (~1,000+ across professions):** Major recipe additions across Leatherworking, Blacksmithing, Tailoring, Enchanting, Engineering, Cooking, and First Aid.
- **First Aid vs. Alchemy Split:** Healing potions are integrated into **First Aid** in *WoW: Forever*, changing early First Aid and Alchemy leveling paths.
- **Enchanting Vellums:** Enchanting supports vellums, allowing crafted enchants to be itemized/traded cleanly.
- **Merchant's Favor & Azeroth Commerce Authority:** Specific patterns/recipes are gated or purchased via Merchant's Favor currency and must be flagged in step notes.
- **Camp Deployables:** Professions unlock camp utility/crafting stations (e.g., Anvil, Master Forge, Mana Well, Fermenter, Fishing Rack) at milestones.
- **Fishing & Legacy Talents:** Fishing guide includes zone tiers, no-getaway skill requirements, lures/poles, Expert book & Artisan Nat Pagle quest steps, and Legacy Talent interactions (e.g., *Luremaster*).
- **Modernized Client Runtime (`16001` / `camelot`):** Uses Lua 5.1 with Retail-style API namespaces (`C_Container`, `C_Item.GetItemCount`, `C_TradeSkillUI`, `Enum.BagIndex`, `BackdropTemplate`).

---

## 3. UI/UX Design (Wowhead Look, Feel & Functionality)

### 3.1 Visual Theme Tokens (`UI/Theme.lua`)

| Element | Hex / RGBA | Usage |
| --- | --- | --- |
| Window Backdrop | `#141414` (`0.96` alpha) | Main frame background (Wowhead dark canvas) |
| Panel / Card Surface | `#202020` (`0.95` alpha) | Shopping list rows, step cards, sidebar |
| Elevated Header / Hover | `#2A2D34` | Active tabs, hovered rows, table headers |
| Subtle Border | `#333944` | 1px card/frame dividers |
| Wowhead Gold Accent | `#FFD100` | Section titles, recipe/item links, trainer notes |
| Wowhead Blue Accent | `#1D8DCD` | Active luck pill, selected card border, milestone alerts |
| Primary Text | `#F0F2F5` | Standard labels and counts |
| Secondary / Muted Text | `#9AA4B2` | Notes, sublabels, completed/greyed steps |
| **Difficulty: Orange** | `#FF8040` | Guaranteed skill-up range |
| **Difficulty: Yellow** | `#FFFF00` | High skill-up chance range |
| **Difficulty: Green** | `#40BF40` | Low skill-up chance range |
| **Difficulty: Grey** | `#808080` | No skill-up |
| **Inventory: Complete** | `#1EFF00` / `#2ECC71` | Owned >= Estimated Needed |
| **Inventory: Partial** | `#FFD100` | Owned > 0 and < Needed (e.g., in bank/partial) |
| **Inventory: Missing** | `#FF4D4D` | Deficit remaining to farm/buy |

### 3.2 Main Window Wireframe

```text
+-----------------------------------------------------------------------------------+
| [Icon] Forever Profession Guides   [Alchemy v]   Skill: 142 / 300   [_] [Mini] [X]|
+-----------------------------------------------------------------------------------+
| Professions: [Alch*] [BS] [Ench] [Tail] [LW] [Eng] [Cook*] [FA*] [Fish*]          |
+-----------------------------------------------------------------------------------+
| Bracket: [142] ----[======|=========]----> [300]   Mode: (•) Remaining  ( ) Full  |
| View:    [ Shopping List ]  [ Leveling Steps ]  [ Trainers & Unlocks ]            |
+-----------------------------------------------------------------------------------+
|                                                                                   |
|  (Shopping List View)                          | (or Step-by-Step Guide View)     |
|  [x] Hide Completed   [x] Include Bank         |  v Journeyman (75 - 150)  [DONE] |
|  [x] Include Alts     [x] Raw Materials Only   |  v Expert (150 - 225)     [NOW]  |
|  --------------------------------------------  |    142->155  Elixir of XYZ  x15  |
|  Item            Bags Bank Alts Need Missing   |      [O->Y->G]  Need: 15x HerbA  |
|  [icon] Herb A     12   20   10   45    3     |      Have: 32 (12 Bag / 20 Bank) |
|  [icon] Vial B      0   50    0   40    0 OK  |    155->180  Potion of ABC  x30  |
|  [icon] Catalyst C  4    0    4   20   12     |      Note: Vendor / Trainer tip  |
|                                                                                   |
+-----------------------------------------------------------------------------------+
| Status: Bank cached 12m ago | Shift-Click item to link in Chat/AH | /fpg          |
+-----------------------------------------------------------------------------------+
```
*(Professions marked `*` highlight those the active character actually has trained; all 9 remain browsable for planning alts.)*

### 3.3 Core Interactive Workflows

1. **Skill Bracket, Faction & "Choose Your Luck" Controls (Wowhead Planner Parity):**
   - **Profession Toolbar:** Icon tabs for all 9 professions, inline `Skill` / `Target skill` inputs, `Alliance | Horde` faction filter, and `Mode: Remaining | Full`.
   - **Choose Your Luck:** `Average` | `9 in 10` *(default)* | `99 in 100` — uses our verified geometric + Cornish-Fisher distribution model matching Wowhead's 600-run Monte Carlo estimates (`319 / 326 / 333` on Alchemy 1–300).
   - **Segmented 1–300 Progress Track:** Horizontal proportional track showing step segments, `75` / `150` / `225` rank markers, and `You · <skill>` marker.
2. **Shopping List View (`UI/ShoppingListView.lua`):**
   - Grouped into **`SOLD BY VENDORS`** and **`GATHERED, DROPPED OR MADE BY OTHER PROFESSIONS`**, plus a **`Recipes to Learn`** checklist with trainer/vendor source & zone, strictly focused on material counts in v1 (no AH gold-price columns).
   - Columns: **Item** (icon + quality-colored name), **Bags**, **Bank**, **Alts** (enabled by default for same-faction characters on the realm, with per-character breakdown tooltips on hover), **Est. Needed** (for chosen luck), **Missing**, and **Source** (`Mining` / `Vendor` / etc.).
   - **Raw vs. Intermediate Toggle:** Choose whether intermediate crafts (e.g., *Bolt of Linen Cloth*, *Coarse Blasting Powder*, *Grinding Stones*) are expanded into raw materials or listed directly as intermediates (with earlier crafted outputs automatically netted out).
   - **Wowhead-Style Interactivity:** Hover shows full Blizzard `GameTooltip` (plus per-character bag/bank inventory breakdown); Shift-Click inserts item link into active chat edit box or Auction House search box; "Hide Completed" collapses items where `Missing == 0`.
3. **Leveling Steps View (`UI/StepsView.lua`):**
   - Collapsible rank brackets with inline blue **Milestone Callouts** (`Train Journeyman before 75`, `Needs skill 50 and character level 10`, etc.).
   - Columns matching Wowhead: **`SKILL`** (solid difficulty-colored `from -> to` pill + `I'm at <to>` quick-advance button), **`RECIPE`** (clickable link + 4 `[O][Y][G][Gr]` threshold badges + inline notes/Focus camp station), **`MATERIALS`** (owned/needed feedback), **`SOURCE`** (Starter/Trainer/Vendor+zone/Limited stock), **`CRAFTS`** (`avg` + `guaranteed` or `<N> to be safe`), and **`ALTERNATIVES`** (`Use instead` recipe swap).
4. **Dedicated Fishing View (`UI/FishingView.lua`):**
   - Because Fishing has no crafted reagents, its view mirrors Wowhead's Fishing overview:
     - Current skill + effective skill (with equipped pole/lure note).
     - Skill-tier zone table (Alliance / Horde / Neutral zones, skill range, no-getaway threshold).
     - **Expert Fishing (125->225)** book vendor tracker (*Old Man Heming* in Booty Bay, level 20).
     - **Artisan Fishing (225->300)** Nat Pagle quest tracker (4 required quest fish + bag/bank checkmarks for each).
     - Recommended poles, lures, and *WoW: Forever* Legacy Talent tips.
5. **Compact Floating Mini-Tracker (`UI/MiniTracker.lua`):**
   - Lightweight, draggable mini-panel showing only the current step (`142 -> 155`), remaining crafts estimated, and its 2–4 immediate reagents with live bag counts. Ideal while standing at a forge, trainer, or Auction House.

---

## 4. Technical Architecture & File Plan

### 4.1 `.toc` Specification (`ForeverProfessionGuides/ForeverProfessionGuides.toc`)

```text
## Interface: 16001
## AllowLoadGameType: camelot
## Title: |cffffd100Forever Profession Guides|r
## Notes: Wowhead-inspired profession leveling guides (1-300) with live bag & bank material tracking for World of Warcraft: Forever.
## Author: ForeverProfessionGuides Contributors
## Version: 0.1.0
## SavedVariables: ForeverProfGuidesDB
## SavedVariablesPerCharacter: ForeverProfGuidesCharDB

Core\Compat.lua
Core\Init.lua
Core\Inventory.lua
Core\SkillTracker.lua
Core\Calculator.lua
Data\Schema.lua
Data\Alchemy.lua
Data\Blacksmithing.lua
Data\Enchanting.lua
Data\Tailoring.lua
Data\Leatherworking.lua
Data\Engineering.lua
Data\Cooking.lua
Data\FirstAid.lua
Data\Fishing.lua
UI\Theme.lua
UI\ShoppingListView.lua
UI\StepsView.lua
UI\FishingView.lua
UI\MiniTracker.lua
UI\MinimapButton.lua
UI\MainFrame.lua
```

### 4.2 Core Module Responsibilities

| Module | Responsibilities |
| --- | --- |
| `Core/Compat.lua` | Thin abstraction over *WoW: Forever* APIs: `GetBagNumSlots`, `GetBagItemInfo`, `GetItemCount`, `GetItemInfo`, `GetPlayerProfessions`, `GetTradeSkillInfo`, `RegisterItemLoadCallback`. |
| `Core/Init.lua` | Initializes `ns`, SavedVariables defaults (`ForeverProfGuidesDB`, `ForeverProfGuidesCharDB`), `/fpg` slash commands, and central event dispatcher. |
| `Core/Inventory.lua` | Scans bags (`PLAYER_ENTERING_WORLD`, `BAG_UPDATE_DELAYED`) and caches bank slot contents (`BANKFRAME_OPENED`, `PLAYERBANKSLOTS_CHANGED`) per character into `ForeverProfGuidesDB.inventory[realm][charName]` so cross-character inventory builds up automatically as you log into alts. Uses `C_Item.GetItemCount(id, true) - bagCount` as a live fallback for the active character's bank before their first bank visit. |
| `Core/SkillTracker.lua` | Detects player's trained primary & secondary professions and current/max skill ranks (`SKILL_LINES_CHANGED`, `CHAT_MSG_SKILL`, `PLAYER_ENTERING_WORLD`) and caches them per character in `ForeverProfGuidesDB.professions[realm][charName]`. Notifies UI to refresh brackets & progress bars. |
| `Core/Calculator.lua` | Pure calculation engine: given `(professionData, startSkill, targetSkill, options, inventorySnapshot)`, computes active steps, proportional remaining crafts for partially-completed steps, raw vs. intermediate material expansion, and `haveBags` / `haveBank` / `haveAlts` / `needed` / `missing` rows (plus per-alt breakdown metadata). |
| `Data/Schema.lua` | Registry (`ns:RegisterProfession(data)`) and lightweight runtime validation/defaults for profession guide tables. |

### 4.3 SavedVariables Schema (`ForeverProfGuidesDB`)

Account-wide `ForeverProfGuidesDB` stores cross-character inventory and profession snapshots on each realm so players automatically build up a complete material picture as they log into characters:

```lua
ForeverProfGuidesDB = {
    settings = {
        includeBank = true,
        includeAlts = true,
        sameFactionOnly = true, -- filter alt aggregation to player's faction by default
        hideCompleted = false,
        rawMaterialsOnly = true,
        showMinimapButton = true,
    },
    inventory = {
        ["Realm Name"] = {
            ["CharacterName"] = {
                class = "MAGE",
                faction = "Alliance",
                bagsUpdatedAt = 1797195197, -- time()
                bankUpdatedAt = 1797194800, -- nil until bank visited; fallback uses GetItemCount(id, true) - bagCount for active char
                bags = {
                    [2447] = 12, -- [itemID] = count
                },
                bank = {
                    [2447] = 20,
                },
            },
        },
    },
    professions = {
        ["Realm Name"] = {
            ["CharacterName"] = {
                alchemy = { rank = 142, maxRank = 225, updatedAt = 1797195197 },
            },
        },
    },
}
```

- **Live Active-Character Fallback:** Before a character visits the bank for the first time, `bankUpdatedAt` is `nil`. For the currently logged-in character, `Core/Inventory.lua` computes `math.max(0, C_Item.GetItemCount(itemID, true) - bagCount)` so their own bank items are still reflected for known guide `itemID`s without waiting for a bank visit. Once `BANKFRAME_OPENED` fires, exact bank slot counts are scanned and persisted for both the active character and future alt lookups.

---

## 5. Data Schema Specification

### 5.1 Crafting Profession Dataset Example (`Data/*.lua`)

```lua
local _, ns = ...

ns:RegisterProfession({
    id = "alchemy",
    name = "Alchemy",
    category = "primary", -- "primary" | "secondary"
    skillLineID = 171,
    icon = 136240,
    maxSkill = 300,
    sourceUrl = "https://www.wowhead.com/forever/profession-leveling-guides/alchemy",

    tiers = {
        { id = "apprentice", name = "Apprentice", from = 1,   to = 75,  minCharLevel = 1,  note = "Learn from any city or starter hub Alchemy trainer." },
        { id = "journeyman", name = "Journeyman", from = 75,  to = 150, minCharLevel = 10, note = "Train Journeyman Alchemy (requires level 10)." },
        { id = "expert",     name = "Expert",     from = 150, to = 225, minCharLevel = 20, note = "Train Expert Alchemy (requires level 20)." },
        { id = "artisan",    name = "Artisan",    from = 225, to = 300, minCharLevel = 35, note = "Train Artisan Alchemy (requires level 35)." },
    },

    steps = {
        {
            id = "alch_01",
            tier = "apprentice",
            fromSkill = 1,
            toSkill = 13,
            recipeSpellID = 0,          -- Verified Spell ID from Forever guide
            itemID = 0,                 -- Output Item ID (for tooltip & icon)
            fallbackName = "Example Starter Elixir",
            estCrafts = 12,             -- Estimated crafts from Wowhead guide
            thresholds = { orange = 1, yellow = 10, green = 13, grey = 20 },
            faction = "both",           -- "both" | "alliance" | "horde"
            notes = nil,                -- e.g. trainer, vendor, Merchant's Favor, or Camp note
            reagents = {
                { itemID = 2447, fallbackName = "Peacebloom", perCraft = 1, source = "gather" },
                { itemID = 3371, fallbackName = "Empty Vial", perCraft = 1, source = "vendor" },
            },
            alternatives = {
                -- Optional alternate recipe option if guide lists multiple paths for this bracket
            },
        },
    },
})
```

### 5.2 Fishing Dataset Example (`Data/Fishing.lua`)

```lua
local _, ns = ...

ns:RegisterFishingGuide({
    id = "fishing",
    name = "Fishing",
    category = "secondary",
    skillLineID = 356,
    icon = 136245,
    maxSkill = 300,
    sourceUrl = "https://www.wowhead.com/forever/guide/professions/fishing/overview-leveling",

    tiers = {
        {
            id = "apprentice",
            name = "Apprentice (1 - 75)",
            from = 1,
            to = 75,
            minCharLevel = 1,
            unlockNote = "Train Apprentice Fishing near starter hubs or capital cities.",
            zones = {
                { name = "Elwynn Forest / Dun Morogh / Teldrassil", faction = "alliance", minSkill = 1, noGetawaySkill = 25 },
                { name = "Durotar / Mulgore / Tirisfal Glades", faction = "horde", minSkill = 1, noGetawaySkill = 25 },
            },
        },
        -- Journeyman (75-150), Expert (150-225, Booty Bay book), Artisan (225-300, Nat Pagle quest)
    },

    questItems = {
        -- e.g. Nat Pagle's 4 Artisan quest fish with itemIDs for live bag/bank checkmarks
    },

    gearAndLures = {
        -- Recommended poles (+skill), lures (+25/+50/+75/+100), and Forever Legacy Talent notes
    },
})
```

---

## 6. Phased Implementation Roadmap

### Phase 0: Wowhead Guide Research & Data Extraction *(DONE)*
- Extracted exact structured JSON from all 8 crafting/secondary Wowhead *WoW: Forever* guides (`catalog` + `guides`) and the Fishing 1–300 guide, archived in `reference_guides/`.
- Built `tools/generate_lua_data.mjs` and `tools/validate_data.mjs`, verifying all 9 `Data/*.lua` files and achieving exact math parity (`avg=319, p90=326, p99=333`) with Wowhead's Alchemy benchmark.

### Phase 1: Addon Skeleton, Compat Layer & Deploy Script *(DONE)*
- Created `ForeverProfessionGuides/ForeverProfessionGuides.toc` (`16001`, `camelot`), `Core/Compat.lua`, `Core/Init.lua` (`/fpg`, `/fpg status`, `/fpg scan`, `/fpg calc`), `Data/Schema.lua`, and all 9 `Data/*.lua` modules.
- Added `scripts/install.ps1` defaulting to `D:\Program Files (x86)\Battle.net\World of Warcraft\_forever_\Interface\AddOns\ForeverProfessionGuides` (`Copy` or `Junction`).

### Phase 2: Inventory, Skill Tracking & Material Calculator Engine *(DONE)*
- Implemented `Core/Inventory.lua` (live bag scanning, persistent bank snapshots, cross-character alt aggregation in `ForeverProfGuidesDB.inventory`, and active-char `GetItemCount` bank fallback).
- Implemented `Core/SkillTracker.lua` (live profession rank detection + per-character caching).
- Implemented `Core/Calculator.lua` (geometric + Cornish-Fisher probability engine, intermediate craft netting, raw vs. intermediate expansion, grouped vendor/other shopping list, recipes to learn, and milestones).

### Phase 3: Wowhead-Styled UI Framework & Views *(DONE)*
- Built `UI/Theme.lua` (Wowhead `#141414` / `#202020` / `#FFD100` / `#1D8DCD` palette, difficulty & quality colors, pooled rows, async item refresh, tooltips, Shift-Click linking).
- Built `UI/MainFrame.lua` (resizable window, 9 profession icon tabs with trained badges, `Skill -> Target` inputs, `Alliance | Horde` filter, `Choose Your Luck` segmented toggle, segmented 1–300 progress track with `75 / 150 / 225` & `You · <skill>` markers).
- Built `UI/ShoppingListView.lua` (`SOLD BY VENDORS` vs `GATHERED, DROPPED OR MADE BY OTHER PROFESSIONS` groups, `Bags | Bank | Alts | Needed | Missing` columns, per-character hover breakdown, `Raw Materials` / `Hide Completed` / `Same Faction` toggles).
- Built `UI/StepsView.lua` (inline blue rank milestone banners, `SKILL` difficulty pills + `I'm at <to>` advance buttons, 4 threshold chips, reagent status, source/limited tags, `Average` / `To be safe` craft counts, and `Alt` recipe swaps).
- Built `UI/RecipesView.lua` (`Recipes to Learn` checklist + `Tracked Characters on Realm` manager with `[Remove]` button).
- Built `UI/FishingView.lua` (3 sub-tabs: leveling zone brackets & Nat Pagle/Expert book trackers, Poles/Lures/Boosts with owned counts, and Trainers & *WoW: Forever* Legacy Perks/campfire recipes).

### Phase 4: Populate & Verify All 9 Profession Datasets *(DONE in Phase 0/1 via JSON Generator)*
- All 9 datasets (`Alchemy.lua`, `Blacksmithing.lua`, `Enchanting.lua`, `Engineering.lua`, `Leatherworking.lua`, `Tailoring.lua`, `Cooking.lua`, `FirstAid.lua`, `Fishing.lua`) are generated and validated via `node tools/validate_data.mjs`.

### Phase 5: Quality-of-Life, Mini-Tracker & In-Game Verification *(Code Complete — Ready for Live Smoke Test)*
- Implemented `UI/MiniTracker.lua` (compact draggable floating step/reagent HUD) and `UI/MinimapButton.lua`.
- Added safe TradeSkill frame quick-launch button (`"FPG Guide"`, guarded against `InCombatLockdown()`).
- Next: Deploy via `.\scripts\install.ps1` and run live in-game verification checklist on *WoW: Forever* (`_forever_`) with `/console scriptErrors 1`.
- *(Post-v1 / Future Enhancements: optional Auctionator/TSM gold-cost estimate column.)*

---

## 7. Locked Decisions & Phase 0 Input

All initial architectural decisions are confirmed:

1. **Wowhead Guide Acquisition (Phase 0):**
   - Direct HTTP fetch (`curl.exe`) to `https://www.wowhead.com/forever/profession-leveling-guides/alchemy` returned `HTTP 403` (`Generated by cloudfront — Request blocked`).
   - Phase 0 will ingest guide data from local user-saved HTML/text files placed in `reference_guides/` (gitignored) or via `/browser` review, without bypassing anti-bot protections.
2. **Inventory Tracking Scope (Cross-Character Aggregation):**
   - Automatically build up inventory across characters on the same realm inside `ForeverProfGuidesDB.inventory[realm][charName]` as the player logs into each character and opens their bank (`bags`, `bank`, `class`, `faction`, `bagsUpdatedAt`, `bankUpdatedAt`).
   - Default to `sameFactionOnly = true` (toggleable in UI) with per-character breakdown tooltips on hover, plus live `C_Item.GetItemCount(itemID, true) - bagCount` fallback for the active character's bank before their first bank visit.
3. **Addon Name & Slash Command:**
   - Confirmed **`ForeverProfessionGuides`** and **`/fpg`**.
4. **v1 Feature Scope:**
   - Strictly focused on material counts (`Bags`, `Bank`, `Alts`, `Est. Needed`, `Missing`). Auction House gold-pricing integrations (Auctionator/TSM) are deferred to post-v1.
5. **Local *WoW: Forever* Installation Path:**
   - Confirmed `D:\Program Files (x86)\Battle.net\World of Warcraft\_forever_` (AddOn target: `D:\Program Files (x86)\Battle.net\World of Warcraft\_forever_\Interface\AddOns\ForeverProfessionGuides`).
