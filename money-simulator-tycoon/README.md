# Money Simulator Tycoon

Roblox tycoon / idle game: earn **Cash** passively, spend on **Machines**, **Employees**, and **Buildings**, chase quests and events, climb a global leaderboard, and unlock optional PvP.

Server-authoritative economy. Rojo-friendly source under `src/`.

## Architecture

```
money-simulator-tycoon/
├── default.project.json          # Rojo → DataModel mapping
├── README.md
└── src/
    ├── ServerScriptService/
    │   ├── Main.server.lua       # Bootstrap, remotes, hooks
    │   └── Services/             # Authoritative game logic
    │       ├── PlayerDataService.lua
    │       ├── EconomyService.lua
    │       ├── IncomeCalculator.lua
    │       ├── QuestService.lua
    │       ├── EventService.lua
    │       ├── CrateService.lua
    │       ├── LeaderboardService.lua
    │       ├── DailyRewardService.lua
    │       ├── SkinService.lua
    │       ├── PvPService.lua
    │       └── MonetizationService.lua
    ├── ReplicatedStorage/
    │   ├── Remotes/              # Central RemoteEvent/Function registry
    │   └── Shared/
    │       ├── Config/           # Economy, machines, quests, PvP, monetization…
    │       ├── Utils/            # SoftExponential, FormatNumber
    │       └── Types.lua         # Default player data shape
    ├── StarterPlayer/StarterPlayerScripts/
    │   ├── ClientBootstrap.client.lua
    │   └── Controllers/          # HUD, SFX, quests, leaderboard, PvP…
    ├── StarterGui/               # Optional Studio GUIs (HUD built in code)
    └── StarterPack/              # No auto weapons — granted by PvPService
```

### Authority model

| System | Owner |
|--------|--------|
| Cash balance & income tick | Server (`EconomyService`) |
| Purchases (machines / employees / buildings / skins) | Server validates price + unlock |
| Rate x2 events, crates, daily recharge | Server |
| Quest progress / rewards | Server |
| PvP damage, steal, protection | Server (`PvPService`) |
| Game Pass / DevProduct grants | Server (`ProcessReceipt`) |
| UI, pop-ups, SFX, music intensity | Client |

### Economy loop

1. Passive income every `TickInterval` (0.25s) from base + machines + employees, then × building multipliers, × Game Pass, × rate event.
2. Soft exponential prices: `base * growth^owned`.
3. Tier 1 machine is cheap (~2 minutes). Late tiers (galaxy / orbital) are tens of hours of play.
4. Quests: 5 min / 10 min / 3 h. Events: personal x2 for 10 minutes. Crates at income caps.

### Monetization (Roblox patterns)

Configured in `Shared/Config/MonetizationConfig.lua` (placeholder IDs = `0`):

- **Game Passes:** Double Income, Offline Farm  
- **DevProducts:** Cash packs  
- **Cosmetics:** no gameplay advantage  

With `ProductId` / `GamePassId` still `0`, Studio prompts **simulate** grants so you can test locally. Replace IDs before publishing.

## Launch / sync in Roblox Studio

### Option A — Rojo (recommended)

1. Install [Rojo](https://rojo.space/) 7.x (`aftman add rojo-rbx/rojo@7` or equivalent).
2. Create a place in Studio (or open an empty baseplate).
3. From this folder:

```bash
cd money-simulator-tycoon
rojo serve default.project.json
```

4. In Studio: Rojo plugin → **Connect** → sync.
5. Press Play. Enable **Studio Access to API Services** if you want DataStores / leaderboard persistence.

### Option B — Manual mirror

Copy folders to match the DataModel:

| Source | Studio location |
|--------|-----------------|
| `src/ServerScriptService/*` | ServerScriptService |
| `src/ReplicatedStorage/*` | ReplicatedStorage |
| `src/StarterPlayer/StarterPlayerScripts/*` | StarterPlayer.StarterPlayerScripts |
| `src/StarterGui/*` | StarterGui |
| `src/StarterPack/*` | StarterPack |

Rename `*.server.lua` → Script, `*.client.lua` → LocalScript, other `*.lua` → ModuleScript.

### Before publishing

1. Set real **Game Pass** and **Developer Product** IDs in `MonetizationConfig.lua`.
2. Replace placeholder SFX / music asset IDs in `SfxController.lua`.
3. Build a cartoon map / tycoon pads under `Workspace.TycoonBases` (folder is created by the project file).
4. Configure DataStore access for the experience.

## Controls (client)

- **Shop (bottom-left):** Machines / Employés / Bâtiments  
- **Quêtes / Classement / Daily / Skins / Robux:** top buttons  
- **PvP:** equip unlocked tool, click or **F** near another player  
- Walk into glowing **crates** to collect  

French UI strings; code comments in English.

## Honest gaps / next polish

- No custom 3D tycoon plot builder yet (logic is complete; map art is yours).
- Weapon Tools are simple neon Handles (swap for meshes in Studio).
- Leaderboard congrats fire when first entering top 100 / top 1000 brackets (OrderedDataStore); exact “100th place” needs a live ranked population.
- Audio IDs are placeholders from the public library.
- Monetization IDs must be filled for live Robux purchases.
