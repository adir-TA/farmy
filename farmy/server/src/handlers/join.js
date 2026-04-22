// ─── handlers/join.js ─────────────────────────────────────────────────────────
// Handles the 'join' message: upsert player, get/create farm, send full state.

'use strict';

const prisma                = require('../db');
const { clients, farmRooms } = require('../state');
const { send, broadcast }   = require('../broadcast');
const {
  serializePlot,
  serializePlayer,
  serializeMachine,
  serializeInventory,
  serializeZone,
  serializeContract,
  serializePlacedObject,
} = require('../serializers');
const { PLOT_COLS, STARTING_ITEMS } = require('../config');
const { generateContractsForFarm, getContractsForFarm } = require('./contracts');
const { ensureZonesForFarm } = require('./zones');
const { ensureObjectsForFarm } = require('./objects');

/**
 * @param {import('ws')} ws
 * @param {{ player_id: string, name: string, farm_name?: string }} msg
 */
async function handleJoin(ws, { player_id, name, farm_name = 'default' }) {
  // 1. Upsert player; give starting seeds if brand new (no inventory, no money)
  const existing = await prisma.player.findUnique({
    where:   { id: player_id },
    include: { inventory: true },
  });

  await prisma.player.upsert({
    where:  { id: player_id },
    update: { name },
    create: { id: player_id, name, money: 0 },
  });

  const isNew = !existing || (existing.money === 0 && existing.inventory.length === 0);
  if (isNew) {
    for (const [itemType, quantity] of Object.entries(STARTING_ITEMS)) {
      await prisma.playerInventory.upsert({
        where:  { playerId_itemType: { playerId: player_id, itemType } },
        update: { quantity: { increment: quantity } },
        create: { playerId: player_id, itemType, quantity },
      });
    }
  }

  // 2. Get or create farm; seed initial plots if brand-new
  let farm = await prisma.farm.findUnique({ where: { name: farm_name } });
  if (!farm) {
    farm = await prisma.farm.create({ data: { name: farm_name } });
    const seeds = [];
    for (let row = 0; row < farm.plotRows; row++) {
      for (let col = 0; col < PLOT_COLS; col++) {
        seeds.push({ farmId: farm.id, col, row, cropType: 'wheat' });
      }
    }
    await prisma.plot.createMany({ data: seeds });
  }

  // Ensure all default machines exist (safe every join — only creates what's missing)
  const DEFAULT_MACHINES = [
    { type: 'mill',    x:  8.0, y: 0.0, z:  0.0 },
    { type: 'oven',    x:  8.0, y: 0.0, z:  4.0 },
    { type: 'press',   x:  8.0, y: 0.0, z:  8.0 },
    { type: 'cannery', x:  8.0, y: 0.0, z: 12.0 },
  ];
  const existingMachineRows = await prisma.machine.findMany({
    where: { farmId: farm.id }, select: { machineType: true },
  });
  const existingTypes = new Set(existingMachineRows.map(m => m.machineType));
  for (const { type, x, y, z } of DEFAULT_MACHINES) {
    if (!existingTypes.has(type)) {
      await prisma.machine.create({
        data: { farmId: farm.id, machineType: type, posX: x, posY: y, posZ: z },
      });
    }
  }

  // Ensure all zones exist and unzoned plots are assigned to starter
  await ensureZonesForFarm(farm.id);

  // Ensure default placed objects exist (fridge, etc.)
  await ensureObjectsForFarm(farm.id);

  // Ensure 3 active contracts exist for this farm
  await generateContractsForFarm(farm.id);

  // 3. Assign player to farm and track connection
  await prisma.player.update({
    where: { id: player_id },
    data:  { farmId: farm.id },
  });

  clients.set(ws, { playerId: player_id, farmId: farm.id, name });
  if (!farmRooms.has(farm.id)) farmRooms.set(farm.id, new Set());
  farmRooms.get(farm.id).add(ws);

  // 4. Load full state in parallel
  const [plots, allPlayers, player, farmInventory, machines, contracts, zones, placedObjects] = await Promise.all([
    prisma.plot.findMany({ where: { farmId: farm.id } }),
    prisma.player.findMany({ where: { farmId: farm.id } }),
    prisma.player.findUnique({
      where:   { id: player_id },
      include: { inventory: true },
    }),
    prisma.farmInventory.findMany({ where: { farmId: farm.id } }),
    prisma.machine.findMany({ where: { farmId: farm.id } }),
    getContractsForFarm(farm.id),
    prisma.zone.findMany({ where: { farmId: farm.id } }),
    prisma.placedObject.findMany({ where: { farmId: farm.id } }),
  ]);

  // 5. Filter to only currently-connected players (skip DB ghosts)
  const connectedIds = new Set(
    [...farmRooms.get(farm.id)]
      .map(w => clients.get(w)?.playerId)
      .filter(Boolean)
  );
  const activePlayers = allPlayers.filter(p => connectedIds.has(p.id));

  // 6. Send full farm_state to the joining client
  // NOTE: stock_updated is replaced by inventory_updated — update client accordingly
  send(ws, {
    type:           'farm_state',
    plots:          plots.map(serializePlot),
    players:        activePlayers.map(serializePlayer),
    machines:       machines.map(serializeMachine),
    zones:          zones.map(serializeZone),
    placed_objects: placedObjects.map(serializePlacedObject),
    farm_inventory: serializeInventory(farmInventory),
    my_money:       player.money,
    my_inventory:   serializeInventory(player.inventory),
    contracts:      contracts.map(serializeContract),
  });

  // 7. Announce arrival to everyone else in the room
  broadcast(farm.id, {
    type:      'player_joined',
    player_id: player_id,
    name,
    x: player.posX,
    y: player.posY,
    z: player.posZ,
  }, ws);

  console.log(`${name} joined farm "${farm_name}"`);
}

module.exports = { handleJoin };
