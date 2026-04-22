// ─── config.js ────────────────────────────────────────────────────────────────
// ALL game constants live here.
// Adding a new crop   → add an entry to CROPS
// Adding a new machine→ add an entry to MACHINES
// Changing any number → change it here, nowhere else

'use strict';

// ─── Crops ────────────────────────────────────────────────────────────────────
const CROPS = {
  wheat:     { growTime:  15_000, sellPrice:  5, label: 'Wheat'     },
  corn:      { growTime:  40_000, sellPrice: 15, label: 'Corn'      },
  tomato:    { growTime:  90_000, sellPrice: 40, label: 'Tomato'    },
  sunflower: { growTime:  60_000, sellPrice: 20, label: 'Sunflower' },
};

// Fraction of growTime at which each stage triggers
const GROW_STAGES = {
  planted: 0,
  growing: 0.3,
  ready:   1.0,
};

// ─── Processed goods ──────────────────────────────────────────────────────────
// Sell prices for items produced by machines (flour, bread, oil, …).
// Add new processed items here when adding machines.
const PROCESSED_PRICES = {
  flour:         18,
  bread:         45,
  oil:           35,
  canned_tomato: 55,
};

// ─── Machines ─────────────────────────────────────────────────────────────────
const MACHINES = {
  mill:    { label: 'Mill',      input: 'wheat',     inputQty: 3, output: 'flour',        outputQty: 2, processingTime: 10_000 },
  oven:    { label: 'Oven',      input: 'flour',     inputQty: 2, output: 'bread',         outputQty: 1, processingTime: 20_000 },
  press:   { label: 'Oil Press', input: 'sunflower', inputQty: 4, output: 'oil',           outputQty: 1, processingTime: 15_000 },
  cannery: { label: 'Cannery',   input: 'tomato',    inputQty: 3, output: 'canned_tomato', outputQty: 2, processingTime: 12_000 },
};

// ─── Upgrades ─────────────────────────────────────────────────────────────────
const UPGRADES = {
  plots:  { costs: [40, 60, 90, 130, 200] },
  speed:  { costs: [60, 90, 135], mults: [1.0, 0.7, 0.5, 0.35] },
  worker: { costs: [80, 120, 180, 270, 400] },
};

// ─── Zones ────────────────────────────────────────────────────────────────────
// Each zone occupies a contiguous block of plot rows.
// startRow: first row index for this zone's plots
// rows:     how many rows of plots it contains
const ZONES = {
  starter: { label: 'Starter Fields', unlockCost:    0, startRow: 0, rows: 2 },
  fields:  { label: 'South Fields',   unlockCost:  500, startRow: 3, rows: 3 },
  hills:   { label: 'Hill Farmlands', unlockCost: 2000, startRow: 7, rows: 4 },
};

// ─── World layout ─────────────────────────────────────────────────────────────
const PLOT_COLS     = 3;
const PLOT_SPACING  = 2.6;
const PLOT_START_X  = -((PLOT_COLS - 1) * PLOT_SPACING) / 2.0;
const PLOT_START_Z  = 4.0;

// ─── Perishables ─────────────────────────────────────────────────────────────
// How long each raw crop lasts in the player's inventory (ms).
// Processed goods (flour, bread, oil) don't spoil.
const SPOIL_TIMES = {
  wheat:     4 * 60 * 1000,  // 4 minutes
  corn:      3 * 60 * 1000,  // 3 minutes
  tomato:    1 * 60 * 1000,  // 1 minute
  sunflower: 3 * 60 * 1000,  // 3 minutes
};

// ─── Seed shop ────────────────────────────────────────────────────────────────
// Buy price for 1 seed of each crop type.
const SEED_PRICES = {
  wheat:     3,
  corn:      8,
  tomato:    20,
  sunflower: 10,
};

// ─── Contracts ────────────────────────────────────────────────────────────────
const CONTRACT_CONFIG = {
  duration: 3 * 60 * 1000,  // 3 minutes active window
  lockout:  30 * 1000,       // 30 second slot lockout after failure
  slots:    3,
  pool: [
    { type: 'wheat',         qty: [5,  15], mult: [1.5, 2.0] },
    { type: 'corn',          qty: [3,   8], mult: [1.5, 2.5] },
    { type: 'tomato',        qty: [2,   5], mult: [2.0, 3.0] },
    { type: 'flour',         qty: [3,   8], mult: [1.5, 2.0] },
    { type: 'bread',         qty: [2,   5], mult: [2.0, 3.0] },
    { type: 'oil',           qty: [2,   5], mult: [1.5, 2.5] },
    { type: 'canned_tomato', qty: [2,   5], mult: [1.5, 2.5] },
  ],
};

// ─── Simulation ───────────────────────────────────────────────────────────────
const TICK_MS           = 2000;
const WORKER_SPEED      = 6.0; // units per tick (tick = TICK_MS)
const INVENTORY_MAX_PER_ITEM = 20;   // max stack size per item in player inventory
const STARTING_ITEMS = { wheat: 5 }; // seeds given to a brand-new player

module.exports = {
  CROPS,
  GROW_STAGES,
  PROCESSED_PRICES,
  MACHINES,
  UPGRADES,
  ZONES,
  SPOIL_TIMES,
  SEED_PRICES,
  CONTRACT_CONFIG,
  PLOT_COLS,
  PLOT_SPACING,
  PLOT_START_X,
  PLOT_START_Z,
  TICK_MS,
  WORKER_SPEED,
  INVENTORY_MAX_PER_ITEM,
  STARTING_ITEMS,
};
