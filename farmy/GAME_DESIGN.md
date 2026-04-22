# Farmy — Game Design Document
**Version 1.0 | April 2026**
**Genre:** 4-player co-op farming / production management
**Platform:** PC (Steam)
**Engine:** Godot 4

---

## Overview

Farmy is a cooperative farming and production game for exactly 4 players. All players share a single farm and work together to scale it from a tiny manual operation into a massively automated agricultural business. There is no story, no magic, and no combat. The entire satisfaction loop comes from watching a shared system grow more powerful, more efficient, and more profitable over time — like running a company together.

The game starts slow and manual by design. Players are weak, money is tight, and every action matters. Over time, machines replace repetitive labor, production chains multiply the value of every crop, and the farm transforms into something that almost runs itself — except the players are now managing it at a higher level of complexity.

---

## 1. Core Gameplay Loop

### Moment-to-Moment Actions

At any given time, a player is doing one of the following:

- Walking to a farm plot and manually planting or harvesting
- Carrying harvested goods to a processing station
- Feeding raw materials into a machine
- Managing a processing chain (e.g. loading a mill, collecting flour, delivering to the bakery)
- Visiting the market to sell goods or check prices
- Visiting the shop to plan and purchase upgrades
- Coordinating with teammates about what to prioritize next

There is always something to do. No player should ever be standing idle waiting for others. The farm generates constant work — the question is whether the team is organized enough to handle it.

### Day Cycle

Each in-game day lasts **5 real-time minutes**.

| Phase | Duration | What Happens |
|---|---|---|
| Morning (Day start) | — | Crop timers reset, market prices for the day are revealed, daily contracts appear |
| Day | 4 minutes | Main play window — planting, harvesting, processing, selling |
| Evening | 45 seconds | Market prices locked in, last chance to sell before price reset |
| Night | 15 seconds | Short visual break, worker AI pauses, players can still interact with shop |

Market prices fluctuate slightly each day. Raw wheat is always the lowest value. Processed goods have higher base value but also more price variance (higher risk, higher reward).

### Co-op Interaction Structure

With 4 players sharing one farm, the game naturally pushes players toward different roles without forcing them. The workload is too large for any one player to handle alone.

**Natural Role Split (early game example):**

- Player 1 + 2: Planting and harvesting on the field
- Player 3: Running goods to the processing station and loading it
- Player 4: At the market selling finished goods, watching prices

This is not enforced — players switch roles freely. But the layout of the farm and the volume of work encourages organic specialization. Later in the game, roles shift toward management and optimization rather than manual labor.

---

## 2. Progression System

### Stage 1 — Early Game: "Getting Started" (Days 1–10)

**State of the farm:**
- 1 field row (3 plots), no machines, no workers
- Only crop: wheat
- Money starts at $0
- Players must manually plant and harvest everything

**What players do:**
- Walk back and forth planting and harvesting wheat
- Sell raw wheat at the market ($5 per unit)
- Save up to buy more plot rows and grow speed upgrades
- Hire the first worker to cover one area

**Unlock targets:**
- 3 field rows (9 plots total)
- Speed upgrade level 1
- 1 worker
- Unlock the Drying Shed (first processing building, ~$200)

**Feel:** Constant movement, every harvest feels earned, money accumulates slowly but visibly. The farm looks small and sparse.

---

### Stage 2 — Mid Game: "Building the Machine" (Days 10–30)

**State of the farm:**
- 5–9 field rows, multiple crop types unlocked
- 2–3 machines: Drying Shed, Mill, Packaging Station
- 2–4 workers
- Players are no longer manually harvesting everything — but processing requires attention

**What players do:**
- Manage multiple active production chains simultaneously
- Players split into "field crew" and "processing crew"
- Decide which crops to grow based on market demand or active contracts
- Plan which upgrades to buy next as a team

**Unlock targets:**
- Corn, sunflowers, tomatoes as additional crop types
- Drying Shed → Mill → Flour
- Pressing Machine → Sunflower Oil
- Canning Station → Canned Tomatoes
- Delivery Truck (new selling mechanic — see Section 5)
- First Greenhouse (grows crops faster but costs more to maintain)

**Feel:** The farm is visibly busier. Machines are running. There is always something to manage. Players are talking to each other constantly about what to process next. Money comes in faster but is immediately reinvested.

---

### Stage 3 — Late Game: "Optimization and Scale" (Days 30+)

**State of the farm:**
- Full field, 12–20 rows
- Full processing pipeline from raw crops to finished consumer goods
- 8–12 workers handling most of the field labor
- Players are managing the system, not manually farming

**What players do:**
- Route resources through complex production chains
- Monitor bottlenecks and reassign workers or upgrade machines
- Chase high-value contracts and market windows
- Expand into new crop categories (livestock products, specialty crops)
- Optimize delivery timing for maximum daily revenue

**Unlock targets:**
- Automated conveyor feeding machines (reduces manual loading)
- Refrigerated Storage (allows holding perishables for better market timing)
- Export Terminal (highest-value selling, but requires bulk orders and strict delivery windows)
- Full greenhouse array
- Farm manager role (one player can direct all workers via a management screen)

**Feel:** The farm is a roaring operation. Visual density is high — crops everywhere, machines running, workers moving, goods flowing. Players feel powerful. The challenge shifts from "how do I do this" to "how do I do this better."

---

### Progression Transitions

Each stage transition is gated by a key unlock that changes how the game feels:

- **Early → Mid:** Purchasing the first processing machine (Drying Shed). This is the moment players realize raw selling is not the long-term strategy.
- **Mid → Late:** Unlocking the first Automated Feeder or the Delivery Truck. The farm starts running without constant manual attention.
- **Late → Endgame:** Completing the Export Terminal. Players now operate at global scale, with large contracts, tight logistics, and meaningful optimization decisions.

---

## 3. Scaling and Power Fantasy

### How the Farm Gets Stronger

The game tracks three axes of power simultaneously:

1. **Volume** — how many crops are harvested per day
2. **Value multiplier** — how much processing increases the worth of raw goods
3. **Automation** — how much of the work happens without direct player input

All three increase over time, and they multiply each other. A farm with 5x more plots AND a 4x value chain AND 80% automation is not 5+4+0.8 times stronger — it is roughly 16x stronger.

### Concrete Numbers

**Raw wheat price:** $5/unit

| Good | Required Chain | Sale Price | Value Multiplier |
|---|---|---|---|
| Wheat | — | $5 | 1× |
| Flour | Wheat → Mill | $18 | 3.6× |
| Bread | Flour → Bakery Oven | $45 | 9× |
| Sunflower Oil | Sunflowers → Press | $22 | 4.4× |
| Roasted Sunflower Pack | Oil + Seeds → Packaging | $60 | 12× |
| Canned Tomatoes | Tomatoes → Cannery | $28 | 5.6× |
| Tomato Sauce | Canned → Sauce Station | $70 | 14× |
| Premium Export Box | Bread + Sauce + Oil | $220 | 44× |

A single harvest row of 3 wheat plots produces roughly 9 units. Raw value: $45. As flour: $162. As bread: $405. At late-game scale with 15 rows (45 plots) running full cycles: $18,225 per full harvest cycle from wheat-to-bread alone — versus $405 at the start.

### Unlock Systems

Unlocks fall into four categories:

**Tools** (personal, bought per player or shared):
- Basic Basket → Large Carry Bag → Cargo Cart: increases how much a player can carry in one trip
- Fertilizer Spreader: lets one player fertilize 3 plots at once instead of one

**Land:**
- Plot rows purchased at the Shop Stand (existing system)
- New field zones unlock at certain farm levels, allowing different crop categories (root vegetables, orchards, greenhouse crops)

**Machines** (shared, placed on the farm):
- Each machine has 3 upgrade levels: speed, capacity, and quality
- Higher machine quality reduces spoilage and increases output value

**Automation:**
- Workers: handle planting and harvesting
- Conveyor Belts: auto-deliver goods between machines
- Auto-Sorters: route goods to correct machines based on preset rules
- Farm Manager Console: one player interface that lets you assign workers to roles without walking to them

---

## 4. Co-op Design

### Systems That Require Teamwork

The following mechanics cannot be handled efficiently by a single player:

**Dual-input machines:** The Bread Oven requires one player to load flour and one player to manage temperature during baking. If temperature is not adjusted at the right moment, the batch is ruined. Two players can run it at full efficiency; one player produces at 40%.

**Delivery runs:** The Delivery Truck requires one player to drive and one player to load the truck before departure. The truck has a timed delivery window — if it departs late, the delivery bonus is lost.

**Crop crisis events:** Random events (aphid outbreak, unexpected frost) damage crops in a specific field zone. Fixing them requires gathering a repair item from the barn and applying it to each affected plot. One player cannot cover a full zone fast enough before the crop is lost.

**Bulk contracts:** Large buyer contracts appear with requirements like "200 units of flour within 3 days." Meeting this requires all players coordinating to grow the right crops, process them, and deliver on time. These contracts pay 2× to 3× market rate.

**Machine chain bottlenecks:** Mid-to-late game, machines need to be manually loaded until conveyors are purchased. A single player cannot feed three machines simultaneously. Players must choose what to prioritize or divide the work.

### Role Specialization Without Classes

There are no fixed classes. But four loose roles naturally emerge and players can switch at any time:

| Role | What They Do | Why It Matters |
|---|---|---|
| Field Hand | Planting, harvesting, fertilizing | Keeps raw crop supply flowing |
| Processor | Loading machines, collecting output, routing goods | Keeps the value chain running |
| Trader | Monitors market, times sales, picks up contracts | Maximizes revenue per unit |
| Manager | Plans what to grow, upgrades shop decisions, redirects workers | Sets the overall strategy |

In early game, all 4 players are Field Hands because that is all there is to do. By late game, 1 is usually managing, 1 is trading, and 2 are running the processing chain. But if the field needs emergency manual work, anyone can drop their role and cover it.

### Mechanics That Reward Coordination

- **Combo bonus:** If two players harvest the same field row within 5 seconds of each other, they each receive a 20% gold bonus on that harvest.
- **Synchronized delivery:** If a player delivers goods to the Delivery Truck while it is being loaded by another player, loading speed is doubled.
- **Chain efficiency:** If a processing chain runs without a gap (i.e., the next batch starts within 10 seconds of the previous one completing), the machine gains a 1.15× output multiplier that stacks up to 3 times.
- **Daily standup marker:** At the start of each day, a shared planning board shows the day's market prices and active contracts. Players who walk to the board and "acknowledge" it (press E) each add a 5% efficiency bonus to the first sale of the day — rewards teams that actually check prices before selling blind.

---

## 5. Production Chains

### Design Philosophy

Every raw crop can be sold immediately for low value, processed once for medium value, or run through a multi-step chain for high value. The tradeoff is time and labor. Longer chains need more machines, more player time, and more coordination — but the payout scales dramatically.

### Example Chain 1 — Wheat to Bread

```
Wheat (field)
  → Harvested by player / worker
  → Stored in Barn
  → Loaded into Mill (1 player, takes 20 seconds per batch of 10)
  → Flour produced (10 wheat → 8 flour, 20% loss from milling)
  → Loaded into Bakery Oven (2 players optimal — 1 loads, 1 monitors temp)
  → Bread produced (4 flour → 3 bread loaves, 25% loss from baking)
  → Delivered to market or Delivery Truck

Raw value: 10 wheat = $50
Flour value: 8 flour = $144
Bread value: 3 loaves = $135 (slightly less than flour total, BUT bread is accepted by premium contracts at $70/loaf = $210 total)
```

The chain teaches players that premium contracts change the math entirely. Bread sold at market is barely better than flour. Bread sold on contract is 4x better than wheat.

### Example Chain 2 — Sunflowers to Roasted Pack

```
Sunflowers (field, requires Field Zone 2 unlocked)
  → Harvested
  → Split: 60% seeds go to Roasting Drum, 40% go to Oil Press
  → Oil Press: sunflower seeds → sunflower oil (15 seeds → 5 oil bottles, 12 seconds)
  → Roasting Drum: sunflower seeds → roasted seeds (10 seeds → 8 roasted packs, 8 seconds)
  → Packaging Station: 1 oil bottle + 2 roasted packs → 1 Premium Pack (5 seconds)
  → Sell at market or Export Terminal

Raw value: 25 sunflowers = $125 (at $5/unit)
Premium Pack value: batch yields ~3 packs = $180
Export Terminal value: $240 with bonus
```

This chain requires a team decision on split ratio. More oil = higher per-unit value but fewer packs. More roasted seeds = more packs but lower value each. The optimal ratio depends on current market prices, which change daily.

### Example Chain 3 — Tomatoes to Tomato Sauce (Contract-only crop)

```
Tomatoes (field, greenhouse only — cannot grow outdoors at base farm level)
  → Harvested from greenhouse (higher yield: 4 per plant vs 3 for field crops)
  → Cannery: 6 tomatoes → 4 canned tomatoes (15 seconds)
  → Sauce Station: 4 canned tomatoes + 1 herb bundle → 3 jars of tomato sauce (25 seconds)
  → Herb bundles are either bought from supply shop ($8 each) or grown in herb patch (unlock)
  → Tomato Sauce sells at market for $70/jar
  → Premium contract: "10 jars of tomato sauce" pays $900 total ($90/jar)
```

This chain introduces a secondary input (herb bundles) and a greenhouse dependency. It cannot be rushed — the greenhouse has its own grow cycle. Teams must plan ahead and stock herbs before starting.

### Chain Overview Table

| Crop | Chain Length | Machines Required | Batch Time | Revenue per Crop Unit |
|---|---|---|---|---|
| Wheat | 1 step (raw) | None | — | $5 |
| Wheat | 3 steps (bread) | Mill + Oven | ~3 min | ~$21 |
| Sunflower | 3 steps (premium pack) | Press + Drum + Packager | ~2 min | ~$24 |
| Tomato | 3 steps (sauce) | Cannery + Sauce Station | ~2.5 min | ~$35 |
| Corn | 2 steps (cornmeal) | Grinder | ~1 min | ~$14 |
| Corn | 3 steps (corn chips) | Grinder + Fryer + Packager | ~3 min | ~$32 |

---

## 6. Risk vs Reward Systems

### Market Price Variance

Each day, goods have a base price plus a random ±20% variance. Players see next day's prices 30 seconds before the day ends.

Selling raw goods is safe but loses the chance to catch a price spike on processed goods. Holding goods for processing is risky if the market price drops by next session. Refrigerated Storage (late game unlock) lets teams hold perishables for up to 3 in-game days, which is a strategic tool for timing sales.

### Perishability

All harvested crops are perishable:
- Wheat: spoils after **4 in-game days** in barn
- Tomatoes: spoils after **1 in-game day** if not processed or refrigerated
- Processed goods: spoil after **2 in-game days** unless refrigerated

Spoiled goods are worth $0. This creates pressure to process quickly and sell on time. Teams that overbuy upgrades and grow too many crops too fast will find themselves losing goods before they can process them — a meaningful punishment for poor planning.

### Contracts vs Open Market

**Open market:** Sell anything at any time. Predictable, safe, no deadline.

**Contracts:** Buyer requests a specific quantity of a specific good by a specific deadline. Pays 1.5× to 3× market rate. Failing a contract incurs a cash penalty ($50–$200 depending on contract size) and temporarily locks that contract tier for 2 days.

Contracts are the high-risk path. A team that commits to a large contract must plan their entire crop cycle around it. The reward is transformative — one fulfilled premium contract can double a day's revenue. A failed one can set the team back two days.

### Crop Monoculture Risk

If the entire farm grows one crop, the team is exposed to:
- A single bad market day destroying revenue
- An aphid/frost event wiping out the whole field
- A contract requiring a different crop forcing emergency replanting

Diverse farms are more stable. Monoculture farms are faster to process and easier to coordinate — but vulnerable.

### Greenhouse Investment

Greenhouses cost significantly more than open field rows (approximately 3× the price) but produce:
- Higher yield per plant
- Faster growth cycle
- Protection from weather events

They are not obviously the right choice early, but become dominant in late game. Teams that invest in them early take a short-term cash hit for long-term efficiency gains — a classic risk/reward decision.

### The Oversized Batch Gamble

Every machine has a maximum batch size. Players can choose to run at half-capacity (safer, faster turnaround) or fill a full oversized batch (takes 2× longer, but produces 2.5× output). If the team is interrupted during an oversized batch (crop crisis, someone needs to leave), the batch is incomplete and output is halved. High reward for uninterrupted focus, punishing for chaotic play.

---

## 7. Endgame

### What the Farm Looks Like at Maximum Scale

At full progression, the farm is a functioning agricultural business. It has:

- 20 field rows across 3 field zones (wheat/corn, sunflower/root veg, greenhouse crops)
- 10–14 workers handling all routine field labor
- A full machine chain running constantly: 2 mills, 2 ovens, 1 oil press, 1 roasting drum, 2 canners, 1 sauce station, 2 packaging lines
- A conveyor network connecting most machines so goods move automatically
- A refrigerated warehouse holding overflow for price timing
- An Export Terminal accepting bulk orders from large buyers

At this scale, one full day of operation generates approximately $15,000–$25,000 depending on efficiency and market conditions.

### What Players Are Doing in Endgame

The manual labor is almost entirely automated. Players are now:

**Strategic layer:**
- Reviewing the day's contracts on the planning board and deciding which ones to accept
- Adjusting what workers are assigned to grow based on current orders
- Watching the market and deciding when to release refrigerated stock
- Managing export orders with specific delivery windows

**Operational layer:**
- Handling crop crisis events quickly (still manual, cannot be automated)
- Managing machine breakdowns (machines wear down and need repair items, late-game mechanic)
- Running the Dual-input machines that cannot be fully automated (Bread Oven)
- Delivering to the Export Terminal which requires player presence for inspection

**Optimization layer:**
- Tuning conveyor routing to reduce bottlenecks
- Deciding which machine upgrades to buy next
- Calculating whether a contract is profitable given current crop stock and machine time

### What Keeps It Engaging

Four systems prevent the endgame from becoming passive:

1. **Dynamic contracts:** High-value contracts rotate daily with different requirements. Teams must be flexible — the "always run bread" strategy is disrupted by a 3-day contract paying $500 for tomato sauce.

2. **Machine degradation:** Machines wear down over time. Players must spend money on maintenance or face reduced output. Ignoring this eventually causes machine failure, which stops a production chain entirely until repaired.

3. **Market events:** Large events (regional drought, supply glut, export demand spike) temporarily shift base prices ±40%. Teams that adapt fast profit heavily. Teams that ignore them miss major opportunities or take unexpected losses.

4. **Leaderboard and Farm Prestige:** A persistent leaderboard tracks cumulative farm revenue across all sessions. Completing a full day above a revenue threshold earns Prestige Points that unlock cosmetic upgrades to the farm (different building skins, field layouts, visual effects). This gives long-term players a reason to keep optimizing even after all functional upgrades are purchased.

### The Final Feeling

Late-game Farmy should feel like managing a successful small company with your friends. The panic of the early game is gone. In its place is a calm, satisfying hum of a system working well — punctuated by sudden high-stakes decisions (take the premium contract? push through the machine upgrade now? sell the refrigerated stock today or wait?). Players feel proud of what they built together, and they have the numbers to prove it.

---

## Appendix — Upgrade Cost Reference

### Plot Rows
| Level | Plots Added | Cost |
|---|---|---|
| 1 | Row 2 (plots 4–6) | $40 |
| 2 | Row 3 (plots 7–9) | $60 |
| 3 | Row 4 (plots 10–12) | $90 |
| 4 | Row 5 (plots 13–15) | $130 |
| 5 | Row 6 (plots 16–18) | $200 |
| 6 | Zone 2 unlock (rows 7–10) | $500 |
| 7 | Zone 3 unlock (rows 11–20) | $2,000 |

### Grow Speed
| Level | Multiplier | Cost |
|---|---|---|
| 1 | ×0.70 | $60 |
| 2 | ×0.50 | $90 |
| 3 | ×0.35 | $135 |
| 4 | ×0.25 | $250 |
| 5 | ×0.18 | $500 |

### Workers
| Count | Cost Each | Role |
|---|---|---|
| 1–2 | $80–$120 | Field workers (plant + harvest) |
| 3–4 | $180–$270 | Can be assigned to machine loading |
| 5–8 | $400–$600 | Advanced workers with patrol routes |
| 9–12 | $800–$1,200 | Specialized (field-only or machine-only) |

### Machines (approximate costs)
| Machine | Unlock Cost | Upgrade 1 | Upgrade 2 | Upgrade 3 |
|---|---|---|---|---|
| Drying Shed | $200 | $150 | $300 | $600 |
| Mill | $350 | $200 | $400 | $800 |
| Bread Oven | $500 | $300 | $600 | $1,200 |
| Oil Press | $600 | $350 | $700 | $1,400 |
| Roasting Drum | $400 | $250 | $500 | $1,000 |
| Canning Station | $550 | $320 | $640 | $1,280 |
| Sauce Station | $700 | $400 | $800 | $1,600 |
| Packaging Line | $450 | $280 | $560 | $1,120 |
| Refrigerated Storage | $1,500 | $800 | $1,600 | — |
| Delivery Truck | $1,200 | $600 | $1,200 | — |
| Export Terminal | $5,000 | — | — | — |
| Conveyor Belt (per segment) | $50 | — | — | — |
| Auto-Sorter | $300 | $200 | $400 | — |
| Farm Manager Console | $2,000 | — | — | — |
