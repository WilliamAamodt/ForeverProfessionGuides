# Forever Profession Guides (`ForeverProfessionGuides`)

An in-game **World of Warcraft: Forever** (`_forever_`) AddOn designed to bring the look, feel, and functionality of **Wowhead's WoW: Forever Profession Leveling Guides** directly inside the game — complete with live bag and bank inventory tracking to compare what you already own against the estimated materials needed to reach your target skill.

> **Current Status:** AddOn v0.1.0 is code-complete across all 9 professions, core engine, and Wowhead-styled UI (`node tools/validate_data.mjs` passing). Ready for live testing in *WoW: Forever* (`_forever_`). See [`PLAN.md`](PLAN.md) and [`AGENTS.md`](AGENTS.md) for architecture and validation details.

---

## 📦 Download

* **[Download Latest Release (`ForeverProfessionGuides-v0.1.0.zip`)](https://github.com/WilliamAamodt/ForeverProfessionGuides/releases/latest)**

### Quick Manual Install
1. Download the latest `.zip` from **[GitHub Releases](https://github.com/WilliamAamodt/ForeverProfessionGuides/releases/latest)**.
2. Extract the `ForeverProfessionGuides/` folder directly into your *World of Warcraft: Forever* AddOns directory:
   ```text
   World of Warcraft\_forever_\Interface\AddOns\ForeverProfessionGuides\
   ```
   *(Verify that `ForeverProfessionGuides.toc` sits inside `Interface\AddOns\ForeverProfessionGuides\` — not nested inside an extra folder.)*

---

## ✨ Features

* **🎨 Wowhead-Inspired Look & Feel:** Dark charcoal panels, crisp borders, gold section headers, color-coded recipe difficulty brackets (Orange / Yellow / Green / Grey), interactive item links, and native in-game item tooltips on hover.
* **📦 Live Bag, Bank & Alt Material Comparison:** Automatically builds an inventory snapshot across your characters on the same realm as you log in and visit the bank, displaying **Bags**, **Bank**, **Alts** (same-faction by default, with per-character breakdown tooltips), **Est. Needed**, and **Missing** — strictly focused on material counts for v1.
* **🛒 Dynamic Remaining Shopping List:** Automatically filters out completed skill ranges based on your current profession level (or a custom `[Start -> Target]` skill bracket) so you know exactly what still needs to be farmed or bought from the Auction House.
* **📋 Step-by-Step Leveling Route:** Collapsible Apprentice (1–75), Journeyman (75–150), Expert (150–225), and Artisan (225–300) brackets showing what to craft, estimated craft counts, trainer/vendor/quest/Merchant's Favor callouts, and *WoW: Forever* Camp deployable notes.
* **🎣 Dedicated Fishing Overview & Route View:** Zone recommendations by skill tier, no-getaway thresholds, recommended poles and lures, Expert Fishing book vendor details, Artisan Nat Pagle quest tracking, and *WoW: Forever* Legacy Talent tips.
* **📌 Compact Floating Mini-Tracker & Quick Access:** Optional slim tracker HUD for your active step while crafting or shopping, plus `/fpg` slash command and minimap button.

---

## 📚 Supported Professions (9 Guides)

All routes, recipe thresholds, and *WoW: Forever*-specific changes (shifted skill cutoffs, First Aid healing potions, Enchanting vellums, Merchant's Favor patterns, and Camp deployables) are modeled directly from Wowhead's *WoW: Forever* guides:

| Profession | Type | Reference Guide |
| --- | --- | --- |
| **Alchemy** | Primary | [Wowhead Forever Alchemy Guide](https://www.wowhead.com/forever/profession-leveling-guides/alchemy) |
| **Blacksmithing** | Primary | [Wowhead Forever Blacksmithing Guide](https://www.wowhead.com/forever/profession-leveling-guides/blacksmithing) |
| **Enchanting** | Primary | [Wowhead Forever Enchanting Guide](https://www.wowhead.com/forever/profession-leveling-guides/enchanting) |
| **Tailoring** | Primary | [Wowhead Forever Tailoring Guide](https://www.wowhead.com/forever/profession-leveling-guides/tailoring) |
| **Leatherworking** | Primary | [Wowhead Forever Leatherworking Guide](https://www.wowhead.com/forever/profession-leveling-guides/leatherworking) |
| **Engineering** | Primary | [Wowhead Forever Engineering Guide](https://www.wowhead.com/forever/profession-leveling-guides/engineering) |
| **Cooking** | Secondary | [Wowhead Forever Cooking Guide](https://www.wowhead.com/forever/profession-leveling-guides/cooking) |
| **First Aid** | Secondary | [Wowhead Forever First Aid Guide](https://www.wowhead.com/forever/profession-leveling-guides/first-aid) |
| **Fishing** | Secondary | [Wowhead Forever Fishing Guide](https://www.wowhead.com/forever/guide/professions/fishing/overview-leveling) |

---

## 🏗️ Project Structure

```text
wowForeverProffesionGuides/
├── AGENTS.md                                      # AI coding agent instructions & API rules
├── README.md                                      # Project overview (this file)
├── PLAN.md                                        # Full design, schema, UI wireframe & roadmap
├── This project will be a World of War.txt        # Original project notes & reference URLs
├── ForeverProfessionGuides/                       # Deployable WoW AddOn directory (Phase 1+)
│   ├── ForeverProfessionGuides.toc
│   ├── Core/                                      # Bootstrap, API compat, bag/bank scanner, calculator
│   ├── Data/                                      # 9 profession datasets & schema helper
│   └── UI/                                        # Wowhead-styled frames, views & mini-tracker
├── tools/                                         # Offline schema validation & calculator tests
└── scripts/                                       # Install / symlink helper for _forever_
```

---

## 🚀 Installation & Usage

### From GitHub Release (Recommended for Players)
1. Download `ForeverProfessionGuides-v*.zip` from **[Releases](https://github.com/WilliamAamodt/ForeverProfessionGuides/releases/latest)**.
2. Extract so `ForeverProfessionGuides\ForeverProfessionGuides.toc` is inside `<World of Warcraft>\_forever_\Interface\AddOns\`.

### From Source (Developers)
1. Run the deploy script from PowerShell to copy or junction `ForeverProfessionGuides/` into your *WoW: Forever* AddOns folder (`D:\Program Files (x86)\Battle.net\World of Warcraft\_forever_\Interface\AddOns\ForeverProfessionGuides\`):
   ```powershell
   .\scripts\install.ps1 -Mode Copy
   # or live junction for instant /reload during development:
   .\scripts\install.ps1 -Mode Junction
   ```
2. Ensure **Forever Profession Guides** is enabled in the AddOns menu (client Interface `16001` / `camelot`).
3. In-game commands:
   * `/fpg` — Toggle the main Forever Profession Guides window.
   * `/fpg mini` — Toggle the compact floating mini-tracker.
   * `/fpg status` — Show detected professions and tracked characters on the realm.
   * `/fpg scan` — Rescan bags and profession skills.
   * `/fpg calc <prof> [from] [to]` — Preview material counts in chat.
   * Open your bank once per character to cache exact bank slot counts for alt aggregation (prior to visiting the bank, your active character still sees live bank totals via `GetItemCount`).

---

## 📖 Documentation

* [`PLAN.md`](PLAN.md) — Architecture, Wowhead UI/UX spec, data schema, phased roadmap, and open design questions.
* [`AGENTS.md`](AGENTS.md) — Technical constraints, *WoW: Forever* API rules, and verification guidelines.
* [`This project will be a World of War.txt`](This%20project%20will%20be%20a%20World%20of%20War.txt) — Original project brief.
