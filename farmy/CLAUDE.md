# My Steam Game Project

## Project Overview
I am building a Steam PC game using Godot 4 (GDScript).
This is my first game. I am a beginner.

## Engine & Language
- Game Engine: Godot 4
- Language: GDScript
- Platform: Windows (Steam)

## Rules for Claude
- Always write code in GDScript unless I ask otherwise
- Keep explanations simple, I am new to this
- When creating scripts, tell me which node to attach them to in Godot
- When I describe a feature, write the full working code for it
- If I get an error, help me fix it step by step

## My Game Idea
A 3D farming game playable **solo or with up to 3 friends (4 players total)**. All players share one farm. The goal is to scale up from manual wheat farming to a fully automated agricultural business. Singleplayer is the default mode; co-op is optional and uses the same farm/world.

## Game Feel & Story Direction
- The game is a **progression game** — you start with almost nothing and slowly unlock crops, machines, zones, and buildings. Every upgrade should feel like an event, not just a number going up.
- The framing/story: **you inherited a rundown farm and have to build it back up**. No cutscenes needed — the story is told through milestone moments (first harvest, first machine, first zone unlock).
- There may be a friendly **old farmer NPC** who gives tips and reacts to your progress as a soft narrative device.
- **No mechanic should ever require 2+ players.** Singleplayer must always be fully playable. Co-op makes things faster/easier but is never mandatory. (e.g. Delivery Truck: solo player drives, AI loads — never locked behind co-op)
- No Steam leaderboards needed.

## Project Structure
- Scenes go in /scenes
- Scripts go in /scripts
- Assets go in /assets
- Server (Node.js) goes in /server

---

## Architecture

### Current Setup (Singleplayer — Phase 6 complete)
All game logic runs in GDScript. No server required. The game runs fully offline.
- **Save file**: `user://save.json` — auto-saves every 30 seconds and on quit
- **Co-op**: not yet implemented. Next step is Godot built-in multiplayer (ENet), then GodotSteam for Steam release.
- The Node.js server (`/server`) still exists in the repo but is **not used** — kept for reference only.

### AutoLoad Singletons (always available everywhere)
- `GameConfig` (`scripts/game_config.gd`) — single source of truth for all client-side constants (crop definitions, upgrade costs, sell prices)
- `GameState` (`scripts/game_state.gd`) — holds local UI state (my_inventory, money, hotbar slots), emits `updated` signal when values change
- `GameLogic` (`scripts/game_logic.gd`) — **the game engine**: runs the tick loop, handles all actions (plant, harvest, sell, machines, contracts, zones, fridge), emits signals that world.gd and UI scripts listen to, saves/loads state
- `NetworkManager` (`scripts/network_manager.gd`) — handles player identity file only; WebSocket code kept but unused until co-op is added

### Scene Flow
1. **Lobby** (`scenes/lobby.tscn` / `scripts/lobby.gd`) — calls `GameLogic.initialize()`, waits for `farm_state_received` signal, then switches to main scene
2. **Main** (`scenes/main.tscn`) — the 3D world; contains the Player node and a World node
3. **World** (`scripts/world.gd`) — connects to `GameLogic` signals, spawns all farm plots, machines, placed objects on `farm_state_received`; checks `GameLogic.pending_farm_state` in case signal fired before ready

### GameLogic Signals (world.gd and UI listen to these)
| signal | when emitted |
|--------|-------------|
| `farm_state_received(data)` | on initialize — full farm state |
| `plot_updated(data)` | plot changed state |
| `plots_added(data)` | new plots created (zone unlock) |
| `my_inventory_updated(data)` | player inventory changed (partial dict) |
| `money_updated(data)` | money changed |
| `machine_updated(data)` | machine changed state |
| `items_spoiled(data)` | items expired |
| `contracts_updated(data)` | contracts changed |
| `contract_failed(data)` | a contract slot failed |
| `zone_unlocked(data)` | a zone was unlocked |
| `plots_reset(data)` | debug reset |
| `object_updated(data)` | placed object (fridge) data changed |

### GameLogic Actions (scripts call these instead of sending WebSocket messages)
| method | called from |
|--------|------------|
| `GameLogic.plant(plot_id, crop_type)` | farm_plot.gd |
| `GameLogic.harvest(plot_id)` | farm_plot.gd |
| `GameLogic.sell()` | market.gd |
| `GameLogic.buy_seeds(item_type, qty)` | seed_shop_ui.gd |
| `GameLogic.load_machine(machine_id)` | mill.gd |
| `GameLogic.collect_machine(machine_id)` | mill.gd |
| `GameLogic.fulfill_contract(contract_id)` | contracts_ui.gd |
| `GameLogic.unlock_zone(zone_name)` | zones_ui.gd |
| `GameLogic.store_in_fridge(object_id, item_type, qty)` | inventory_ui.gd |
| `GameLogic.take_from_fridge(object_id, slot_index)` | inventory_ui.gd |
| `GameLogic.debug_reset()` | debug_ui.gd |

### GameLogic Tick (runs every 2 seconds)
- Advances crop growth: `planted` → `growing` (at 30% of grow time) → `ready` (at 100%)
- Checks machine processing completion
- Checks contract expiry: failed contracts get 30s lockout then regenerate
- Checks perishable spoil timers, removes expired inventory
- Note: `expires_at` in contracts is stored in **milliseconds** (to match contracts_ui.gd expectations)

### Co-op Roadmap (not yet started)
- **Stage 3**: Add Godot built-in ENet multiplayer — one player hosts, others join by IP
- **Stage 4**: Swap ENet for GodotSteam — friends join through Steam, zero server cost for developer

### Player Identity
- Stored in `user://identity.json` (persists between sessions)
- **In editor/debug mode**: stored in `user://debug_identity.json`

---

## Game Objects

### Farm Plot (`scenes/farm_plot.tscn` / `scripts/farm_plot.gd`)
- States: `empty` → `planted` → `growing` → `ready`
- Color-coded: brown (empty), dark brown (planted), green (growing), yellow (ready)
- Player presses **E** to plant (empty) or harvest (ready)
- Calls `GameLogic.plant(plot_id, crop_type)` or `GameLogic.harvest(plot_id)` directly

### Player (`scripts/player.gd`)
- WASD movement, mouse-look camera (SpringArm3D)
- **E** key interacts with nearest object within 4.0 units
- **1–5** select hotbar slot; **TAB** opens/closes inventory panel; **ESC** releases/captures mouse
- Position sync is a no-op for now (will use Godot multiplayer RPCs when co-op is added)
- Falls below y=-10 → teleports back to spawn (0, 2, 0) with velocity reset
- ESC close order: FridgeUI (closes storage panel only, inventory stays) → InventoryUI → ContractsUI → ZonesUI → mouse release/capture

### Other Players (`scenes/other_player.tscn` / `scripts/other_player.gd`)
- Blue box mesh with name label above
- Position smoothly lerped from server `player_moved` messages
- Spawned/removed by `world.gd` based on `player_joined` / `player_left` signals

### Workers (`scenes/worker.tscn` / `scripts/worker.gd`)
- Orange box mesh, AI-controlled on the server (tick every 2 seconds)
- Automatically plants empty plots and harvests ready plots
- Client just receives position/state updates and lerps visually
- **Currently disabled** — worker hiring and speed upgrades removed from shop; will return in a later step

### Market (`scenes/market.tscn` / `scripts/market.gd`)
- Press **E** to sell everything in your personal inventory
- Price per item comes from `GameConfig.get_sell_price()`, money goes to the player who sold

### HUD (`scripts/hud.gd`) — CanvasLayer
- Top-left: inventory text (e.g. "Inventory: Wheat x5  Corn x2"), money, total value
- Bottom-center: **Hotbar** (`scripts/hotbar_ui.gd`) — 5 slots, 1–5 to select, yellow border = selected
- **Inventory panel** (`scripts/inventory_ui.gd`) — opens with TAB (or auto-opens when storage opens)
  - Default width 400px, widens to 588px when a storage container is attached
  - Left side: 12 inventory slots + 5 hotbar slots in a grid
  - Right side (when storage open): separator line + storage header + storage grid
  - Unified drag system: click to pick up (HELD_INV / HELD_HOTBAR / HELD_STORAGE), click destination to place
  - Dropping a storage item on inventory/hotbar → sends `take_from_fridge` to server
  - Dropping an inventory item on storage slot → sends `store_in_fridge` to server
- **FridgeUI** (`scripts/fridge_ui.gd`) — thin controller node; `visible` = "storage is open" flag for ESC chain; calls `inv.open_storage()` / `inv.close_storage()`, relays `object_updated` to `inv.update_storage_data()`
- **Debug panel** (`scripts/debug_ui.gd`) — small overlay in bottom-left, visible in editor; buttons: "Reset Farm" (wipes plots, resets money/inventory to starter state)

### Inventory System
- Each player has their own `my_inventory: Dictionary` (e.g. `{ "wheat": 5, "corn": 2 }`)
- Max 20 of any single item type
- Players must hold at least 1 seed to plant that crop
- Items with count 0 are erased from the dictionary — they never show in UI
- New players start with 5 wheat seeds (given by server on first join)
- Crops available: `wheat` ($5), `corn` ($15), `tomato` ($40)

### Shop Stands
- Upgrade shop stands removed for now (workers and speed upgrades to be re-added later)
- Plot expansion is now handled by Zone Unlocking (Z key)

### Small Fridge (`scenes/small_fridge.tscn` / `scripts/small_fridge.gd`)
- Blue box mesh (1.0×1.6×0.8), interactable, spawned automatically at (-4, 0, 2) on every farm
- 5 slots × 20 items each (100 items max); spoil timer is **paused** while items are stored
- **E** to open; opens as right panel of InventoryUI — drag items in/out with same click system
- GameLogic stores `remainingMs` (not absolute timestamp) so timer freezes while in fridge; restores `spoilAt = now + remainingMs` on take-out
- Part of the **PlacedObject** system (see below)

### PlacedObject System
- `GameLogic._placed_objects` dictionary: `object_id → { id, object_type, x, y, z, rot_y, data }`
- Fridge slot data format: `{ itemType, quantity, remainingMs }` or `null` (camelCase to match legacy UI code)
- `world.gd` spawns placed objects from `farm_state`; tracks them in `_placed_objects` dictionary
- `_on_object_updated` in `world.gd` updates `node.fridge_data`; UI refresh triggered via `fridge_ui.gd → inv.update_storage_data()`
- Future placeable items (tables, chairs, lockers) follow the same pattern

### World / Ground Layout
- Ground mesh: 40×0.2×80, center at (0, -0.1, 15) — covers z=-25 to z=+55
- Starter plots start at z=4.0; Hill Farmlands zone reaches z≈30+, so the extended ground is required

---

## Known Issues / Notes
- **GDScript type inference**: never use `:=` when the right-hand side is `Dictionary.get()` or an untyped ternary — always annotate explicitly (`: String`, `: int`, `: bool`) to avoid "Cannot infer type" errors
- **Contract `expires_at`**: stored in **milliseconds** in GameLogic (not seconds) to match what `contracts_ui.gd` expects. All comparisons in GameLogic use `now * 1000.0`
- **Pending farm state**: `GameLogic.pending_farm_state` stores the last emitted farm state so `world.gd` can read it on `_ready()` even if the signal already fired during scene transition
- Contracts: 3 min active window, 30 sec lockout after failure
- The `/server` folder is legacy and unused — do not add new game logic there

---

## Development Roadmap

---

### PHASE 1 — Core Loop ✅
**Goal: working farm that feels good to play**

#### ✅ Step 1 — Foundation
- WebSocket server + Prisma/SQLite, players can join/move/see each other
- Wheat planting, harvesting, market selling, shop upgrades (plots, speed, workers)

#### ✅ Step 2 — Multiple Crops
- Wheat ($5, 15s), Corn ($15, 40s), Tomato ($40, 90s)
- `GameConfig` / `server/src/config.js` as single sources of truth

#### ✅ Step 3 — Player Inventory + Hotbar
- Per-player inventory (max 20 per item), must hold seeds to plant
- Minecraft-style hotbar (5 slots, keys 1–5), TAB opens inventory panel
- True drag/drop inventory: items land in inv_slots[12], shift+click to move to hotbar
- Seed Shop accessible with B key (buy wheat/corn/tomato/sunflower seeds)

---

### PHASE 2 — Production Chains ✅
**Goal: raw crops become processed goods worth much more**

#### ✅ Step 4 — Mill (first machine)
- Interactable building: load wheat → collect flour after a timer
- Flour sells for $18 (3.6× wheat). Introduces the "processing loop"

#### ✅ Step 5 — Perishables
- Harvested crops spoil: wheat 4 min, corn 3 min, tomato 1 min, sunflower 3 min
- Spoiled items removed automatically; HUD flash notification on spoil

#### ✅ Step 6 — More Machines
- **Oven**: Flour → Bread ($45)
- **Oil Press**: Sunflower → Oil ($35)
- **Cannery**: Tomato → Canned Tomato ($55)
- Sunflower crop added ($20, 60s grow time)
- All 4 machines auto-created on farm join

---

### PHASE 3 — Economy & Depth
**Goal: decisions matter, co-op feels necessary**

#### ✅ Step 7 — Contracts Board
- 3 rotating contracts per farm: "Deliver X of Y within 3 min for $W"
- Contracts pay 1.5×–3× market rate; items paid from player inventory
- Failed contract locks that slot for 30 seconds (then regenerates)
- C key opens Contracts UI; timers count down live
- Server: `handlers/contracts.js`, `CONTRACT_CONFIG` in `config.js`, `Contract.slot` field in schema
- Client: `scripts/contracts_ui.gd`, `GameState.contracts` array, `contracts_updated` signal

#### 🔲 Step 8 — Dynamic Market Prices
- Crop and processed goods prices swing ±40% every in-game day
- Players can time their sales for max profit
- Shown in HUD as a price ticker

#### 🔲 Step 9 — Weather Events
- Random events: drought (crops grow 50% slower), bumper harvest (crops grow 2× faster), storm (machines break)
- Shown as a HUD warning banner
- Forces the team to react and adapt

---

### PHASE 4 — World Expansion
**Goal: the farm feels big and alive**

#### ✅ Step 10 — Zone Unlocking
- Farm has 3 zones: Starter Fields (free, 6 plots), South Fields ($500, 9 plots), Hill Farmlands ($2000, 12 plots)
- Z key opens Zones panel; Unlock button available when player has enough money
- Workers and speed upgrades removed for now (will return in a later step)
- Server: `handlers/zones.js`, `ZONES` config with `startRow`/`rows` layout
- Client: `scripts/zones_ui.gd`, `GameState.zones` array, `zone_unlocked` signal
- Bug fixed: `createMany({ skipDuplicates: true })` silently failed in SQLite; replaced with pre-check
- Bug fixed: Hill Farmlands plots were floating (ground too short); ground extended to 40×80, center z=15

#### ✅ Step 11 — Refrigerated Storage (Small Fridge)
- Small Fridge auto-spawned at (-4, 0, 2) on every farm; 5 slots × 20 items = 100 items max
- Spoil timer paused while in fridge (stores `remainingMs`), resumes from correct point when taken out
- Opens as right-side panel of InventoryUI (same drag system — click to hold, click to place)
- Architecture: PlacedObject DB model with JSON `data` field; `handlers/objects.js`; `world.gd` spawns from `farm_state.placed_objects`
- Future furniture (tables, chairs, lockers) will use the same PlacedObject system
- **Does not cost money yet** — auto-created for all farms at join time

#### 🔲 Step 12 — Delivery Truck (co-op mechanic)
- Unlocks at $1,200. Carries bulk goods to special buyers for 2× payout
- Requires 2 players: one drives, one loads
- In singleplayer mode: player drives, AI worker loads (slower)

---

### PHASE 5 — Endgame
**Goal: feel like running a real agricultural business**

#### 🔲 Step 13 — Machine Degradation
- Machines wear down after heavy use and need repairs (costs money + time)
- Adds a maintenance role for one player to own

#### 🔲 Step 14 — Export Terminal
- The final unlock ($5,000). Accepts Premium Export Boxes only
- Premium Box = Bread + Canned Sauce + Oil packed together (worth $220)
- Reaching it marks "true endgame" — farm generates $15k–$25k/day

#### 🔲 Step 15 — Prestige & Leaderboard
- After hitting Export Terminal, players can prestige: reset farm, keep a bonus multiplier
- Steam leaderboard showing total earnings all-time

---

### PHASE 6 — Architecture: Singleplayer + Co-op
**Goal: game works offline and for Steam co-op without requiring a separate server**

#### ✅ Step 16 — Singleplayer Mode
- All game logic migrated from Node.js to `GameLogic` GDScript autoload
- Game runs fully offline, no server needed
- Save/load via `user://save.json` (auto-saves every 30s and on quit)
- Node.js server kept in `/server` for reference but not used

#### 🔲 Step 17 — Co-op Multiplayer
- Add Godot built-in ENet multiplayer — one player hosts, others join by IP
- GameLogic runs on host; clients send action RPCs, receive state updates
- Then swap ENet for GodotSteam so friends join through Steam (zero server cost)

---

### PHASE 7 — Polish & Ship
**Goal: looks and feels like a real game**

#### 🔲 Step 18 — Visual Polish (IN PROGRESS — sourcing assets)
- 3D models for all crops, machines, buildings (replace colored boxes)
- See `models-needed.txt` for full list of required assets
- Particle effects: planting, harvesting, machine smoke
- Ambient sound + music

#### 🔲 Step 19 — UI Polish
- Proper stylized fonts and UI skin
- Loading screen, main menu, settings screen
- In-game day/clock display

#### 🔲 Step 20 — Steam Integration
- Steam achievements (first harvest, first contract, prestige)
- Cloud saves
- Steam friends co-op invite flow (via GodotSteam)

---

## Game Design Vision

Full design document is at `GAME_DESIGN.md`. This section is the condensed version for future Claude context.

### Core Concept
4-player co-op farming/production game. All players share one farm. The entire game is scaling up production, efficiency, and profit together — from manual wheat farming to a fully automated agricultural business. No magic, no story, no classes. Pure systems and progression.

### Progression Stages

**Early Game (Days 1–10):**
- Manual planting and harvesting only, 1–3 rows, wheat only
- Sell raw wheat at $5/unit
- First big goal: buy the Drying Shed ($200) — the unlock that signals the next stage
- Farm feels sparse; every dollar matters

**Mid Game (Days 10–30):**
- 5–9 rows, multiple crops (corn, sunflowers, tomatoes), 2–4 workers
- Processing machines running: Mill → Flour, Oil Press → Sunflower Oil, Cannery → Canned Tomatoes
- Players split into field crew and processing crew naturally
- Contracts appear; teams must plan crop cycles around them
- Key unlock: Delivery Truck ($1,200)

**Late Game (Days 30+):**
- 12–20 rows across 3 field zones, 8–12 workers handle field labor
- Full production pipeline running with conveyor belts and auto-sorters
- Players manage the system, not the labor — assign workers, monitor bottlenecks, time sales
- Key unlock: Export Terminal ($5,000) — marks true endgame

### Production Chains (value multipliers vs raw wheat at $5)
- Wheat → Flour (Mill): 3.6×
- Wheat → Bread (Mill + Oven): 9× base, up to ~40× on premium contract
- Sunflower → Premium Pack (Press + Drum + Packager): 12×
- Tomato → Tomato Sauce (Cannery + Sauce Station): 14×
- Premium Export Box (Bread + Sauce + Oil combined): 44×

All crops are perishable. Wheat spoils in 4 days, tomatoes in 1 day. Refrigerated Storage (late game) lets teams hold goods to time market price spikes.

### Co-op Design Principles
- The farm always generates more work than one player can handle — teamwork is required, not optional
- Natural roles: Field Hand (planting/harvesting), Processor (running machines), Trader (market + contracts), Manager (planning + worker assignment)
- Roles are fluid — players switch based on need
- Mechanics that require 2+ players: Bread Oven (1 loads, 1 monitors temp), Delivery Truck (1 drives, 1 loads), crop crisis events (too large for one player), bulk contracts (require coordinated crop planning)
- Combo bonuses reward coordination: harvest same row within 5 seconds = 20% gold bonus; chain efficiency bonus for uninterrupted machine batches

### Risk vs Reward
- Contracts pay 1.5×–3× market rate but failing incurs cash penalty and 2-day lockout
- Perishables spoil if processing is too slow — overexpansion is punishing
- Monoculture farms are efficient but vulnerable to weather events and market swings
- Oversized machine batches yield 2.5× output but take 2× longer — high reward for focused play, punishing for chaos

### Endgame Feel
- Farm generates $15,000–$25,000/day at full scale
- Players are managing a business: reviewing contracts, timing refrigerated stock sales, routing conveyors, handling machine breakdowns
- Dynamic systems prevent passivity: daily contract rotation, machine degradation, market events (±40% price swings), prestige leaderboard
- Goal: feels like running a successful small company with friends — calm, proud, and occasionally high-stakes
