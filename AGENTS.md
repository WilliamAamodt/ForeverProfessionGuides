# AGENTS.md — Forever Profession Guides (`ForeverProfessionGuides`)

Guidelines, architecture context, and technical constraints for AI coding agents working in this repository.

> **Project Stage:** Code-complete v0.1.0 across Core, all 9 Wowhead *WoW: Forever* Data modules, Wowhead-styled UI (`MainFrame`, `ShoppingListView`, `StepsView`, `RecipesView`, `FishingView`, `MiniTracker`, `MinimapButton`), and `scripts/install.ps1`. Ready for live in-game verification in `_forever_`. See [`PLAN.md`](PLAN.md) for full details.

---

## Project Overview

**Forever Profession Guides** (`ForeverProfessionGuides`) is an in-game **World of Warcraft: Forever** (`_forever_`) AddOn that gives players an interactive UI to efficiently level all 9 professions (6 primary crafting + 3 secondary). It mirrors the look, feel, and functionality of Wowhead's *WoW: Forever* profession leveling guides while reading the player's live profession skill, bags, and bank inventory to compare acquired materials against estimated materials needed.

### Supported Professions & Reference Guides

| Profession | Category | Reference Guide |
| --- | --- | --- |
| Alchemy | Primary | https://www.wowhead.com/forever/profession-leveling-guides/alchemy |
| Blacksmithing | Primary | https://www.wowhead.com/forever/profession-leveling-guides/blacksmithing |
| Enchanting | Primary | https://www.wowhead.com/forever/profession-leveling-guides/enchanting |
| Tailoring | Primary | https://www.wowhead.com/forever/profession-leveling-guides/tailoring |
| Leatherworking | Primary | https://www.wowhead.com/forever/profession-leveling-guides/leatherworking |
| Engineering | Primary | https://www.wowhead.com/forever/profession-leveling-guides/engineering |
| Cooking | Secondary | https://www.wowhead.com/forever/profession-leveling-guides/cooking |
| First Aid | Secondary | https://www.wowhead.com/forever/profession-leveling-guides/first-aid |
| Fishing | Secondary | https://www.wowhead.com/forever/guide/professions/fishing/overview-leveling |

---

## Tech Stack & Runtime Environment

- **In-Game AddOn Runtime:** Lua 5.1 inside the **World of Warcraft: Forever** (`_forever_`) client.
- **TOC Metadata:**
  - `## Interface: 16001` (`1.60.x` client build line)
  - `## AllowLoadGameType: camelot` (or `standard, camelot` if cross-testing)
  - SavedVariables: `ForeverProfGuidesDB` (account-wide), `ForeverProfGuidesCharDB` (per-character)
  - Slash command: `/fpg`
- **Client UI & APIs:** Modernized Retail-derived Blizzard APIs used by *WoW: Forever* (`C_Container`, `C_Item`, `C_TradeSkillUI`, `Enum.BagIndex`, `BackdropTemplate` / `CreateFrame`).
- **Offline Tooling (Planned):** Node.js or Python scripts in `tools/` for validating guide datasets and running calculator tests; PowerShell script in `scripts/` for copying/symlinking the addon into `_forever_\Interface\AddOns\ForeverProfessionGuides`.

---

## Planned Directory Structure

```text
wowForeverProffesionGuides/
├── AGENTS.md                                      # Agent guidelines & technical rules (this file)
├── README.md                                      # User-facing overview & planned features
├── PLAN.md                                        # Detailed architecture, UI/UX, schema & roadmap
├── This project will be a World of War.txt        # Original user specification (preserve untouched)
├── ForeverProfessionGuides/                       # Deployable WoW AddOn folder (Phase 1+)
│   ├── ForeverProfessionGuides.toc
│   ├── Core/
│   │   ├── Init.lua                               # Addon namespace bootstrap, events, /fpg slash cmd
│   │   ├── Compat.lua                             # WoW: Forever API compatibility wrappers
│   │   ├── Inventory.lua                          # Bag scan, bank cache & item count aggregation
│   │   ├── SkillTracker.lua                       # Player profession detection & live skill tracking
│   │   └── Calculator.lua                         # Bracket filtering, craft counts & reagent math
│   ├── Data/
│   │   ├── Schema.lua                             # Runtime guide registration & schema helpers
│   │   ├── Alchemy.lua
│   │   ├── Blacksmithing.lua
│   │   ├── Enchanting.lua
│   │   ├── Tailoring.lua
│   │   ├── Leatherworking.lua
│   │   ├── Engineering.lua
│   │   ├── Cooking.lua
│   │   ├── FirstAid.lua
│   │   └── Fishing.lua
│   └── UI/
│       ├── Theme.lua                              # Wowhead-inspired colors, fonts & backdrop helpers
│       ├── MainFrame.lua                          # Main window shell, toolbar, track & TradeSkill hook
│       ├── ShoppingListView.lua                   # Grouped vendor/other bags/bank/alts/missing table
│       ├── StepsView.lua                          # Milestone banners, difficulty pills, reagents & swaps
│       ├── RecipesView.lua                        # Recipes to Learn checklist & realm alt manager
│       ├── FishingView.lua                        # Zone tiers, lure/pole & Nat Pagle quest view
│       ├── MiniTracker.lua                        # Compact floating HUD for active step & reagents
│       └── MinimapButton.lua                      # Draggable minimap launcher icon
├── tools/                                         # Offline data extraction/validation & calculator tests
├── scripts/                                       # PowerShell install/symlink helpers for _forever_
└── reference_guides/                              # Optional local Wowhead HTML/text exports (gitignored)
```

---

## WoW: Forever Technical Rules & Pitfalls

1. **Data Fidelity — Never Copy 2019 Classic Era Routes Blindly:**
   - *WoW: Forever* significantly overhauls professions relative to Vanilla/Classic Era: nearly 1,000 new/updated recipes, earlier skill-up cutoffs (25–35 points earlier on several legacy recipes), Healing Potions shifted into First Aid, Enchanting vellums, Merchant's Favor patterns (Azeroth Commerce Authority), profession Camp deployables, and Legacy Talents affecting Fishing.
   - Every step, skill bracket, orange/yellow/green/grey threshold, estimated craft count, and reagent quantity **must** be verified directly against the 9 Wowhead *WoW: Forever* guide URLs listed above. Never fabricate item IDs or material counts.

2. **Namespace Discipline & Clean Globals:**
   - Every Lua file inside `ForeverProfessionGuides/` must begin with `local ADDON_NAME, ns = ...` and attach internal modules to `ns`.
   - Do not pollute `_G` beyond the declared `SavedVariables` (`ForeverProfGuidesDB`, `ForeverProfGuidesCharDB`), `SLASH_FOREVERPROFGUIDES1` / `SlashCmdList["FOREVERPROFGUIDES"]`, and named frames that intentionally require global names for `UISpecialFrames` (Escape-to-close).

3. **API Compatibility Isolation (`Core/Compat.lua`):**
   - Route all WoW client API calls for bags (`C_Container`), item lookups/counts (`C_Item.GetItemCount`, `C_Item.GetItemInfo`), profession skill lines (`GetProfessions`, `GetProfessionInfo`, `GetSkillLineInfo`), and tradeskill info (`C_TradeSkillUI`) through `Core/Compat.lua`.
   - Guard against `nil` or slightly differing signatures across *WoW: Forever* client builds using safe fallbacks where appropriate so UI rendering never throws Lua errors.

4. **Asynchronous Item Metadata Loading:**
   - Item names, links, icons, and quality colors may not be cached by the client on first login (`C_Item.GetItemInfo(itemID)` returning `nil`).
   - Always render cleanly with `fallbackName` and a placeholder icon while queuing an async item load (`Item:CreateFromItemID` or `GET_ITEM_INFO_RECEIVED`), then refresh visible rows once item info arrives.

5. **Bank, Bag & Cross-Character Inventory Model:**
   - The WoW client only exposes live bank bag slots (`Enum.BagIndex.Bank`, etc.) when the bank frame is open.
   - Cross-character aggregation is a core v1 feature: automatically scan bags on `PLAYER_ENTERING_WORLD` / `BAG_UPDATE_DELAYED` and bank slots on `BANKFRAME_OPENED` / `PLAYERBANKSLOTS_CHANGED`, persisting `bags`, `bank`, `class`, `faction`, `bagsUpdatedAt`, and `bankUpdatedAt` into `ForeverProfGuidesDB.inventory[realm][charName]` (`sameFactionOnly = true` by default).
   - For the currently logged-in character prior to their first bank visit, `C_Item.GetItemCount(itemID, true) - bagCount` provides a live bank count fallback for known guide items. Never claim exact live bank deltas for logged-out alts without showing their cached snapshot state.

6. **Combat Lockdown & Taint Safety:**
   - All addon windows, buttons, tooltips, and trackers must be standard non-protected frames (`Frame`, `Button`, `ScrollFrame`) with `BackdropTemplate` where needed.
   - Never call protected functions or mutate secure Blizzard frames during combat (`InCombatLockdown()`).

7. **Lua 5.1 Compatibility:**
   - WoW uses Lua 5.1: avoid Lua 5.2+ features (`goto`, bitwise operators `&`/`|`, `table.pack`, `utf8` unless provided by WoW client). Use `math.floor`, `#table`, `ipairs`/`pairs`, and `string.format`.

---

## Development & Verification Commands

- **Available local runtime:** `node` (`C:\Program Files\nodejs\node.exe`). *(Note: `python` on Windows is only a Store stub; `luacheck` and `stylua` are not installed.)*
- **Regenerate all 9 `Data/*.lua` modules from `reference_guides/`:**
  ```powershell
  node tools/generate_lua_data.mjs
  ```
- **Validate all 9 guides, Lua syntax basics, and Alchemy probability parity:**
  ```powershell
  node tools/validate_data.mjs
  ```
- **Deploy / Junction into *WoW: Forever* for live testing:**
  ```powershell
  .\scripts\install.ps1 -Mode Copy
  # or live symlink:
  .\scripts\install.ps1 -Mode Junction
  ```
  Default target: `D:\Program Files (x86)\Battle.net\World of Warcraft\_forever_\Interface\AddOns\ForeverProfessionGuides`
- **In-game verification:** Test `/fpg status`, `/fpg scan`, `/fpg calc alchemy`, bag/bank/alt counts, and skill updates with `/console scriptErrors 1`.
- **v1 Scope:** Strictly focused on material counts (no Auctionator/TSM/AH gold-pricing dependencies).
