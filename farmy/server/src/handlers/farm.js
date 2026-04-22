// ─── handlers/farm.js ─────────────────────────────────────────────────────────
// Handles: move, plant, harvest, sell

'use strict';

const prisma                 = require('../db');
const { clients }            = require('../state');
const { send, broadcastAll } = require('../broadcast');
const { serializePlot, serializeInventory } = require('../serializers');
const { CROPS, PROCESSED_PRICES, INVENTORY_MAX_PER_ITEM, SPOIL_TIMES } = require('../config');

// ─── Move ─────────────────────────────────────────────────────────────────────

async function handleMove(ws, { x, y, z }) {
  const info = clients.get(ws);
  if (!info) return;
  await prisma.player.update({ where: { id: info.playerId }, data: { posX: x, posY: y, posZ: z } });
  broadcastAll(info.farmId, { type: 'player_moved', player_id: info.playerId, x, y, z }, ws);
}

// ─── Plant — consumes 1 seed from player inventory ───────────────────────────

async function handlePlant(ws, { plot_id, crop_type }) {
  const info = clients.get(ws);
  if (!info) return;

  const plot = await prisma.plot.findUnique({ where: { id: plot_id } });
  if (!plot || plot.farmId !== info.farmId || plot.state !== 'empty') return;

  const cropType = (crop_type && CROPS[crop_type]) ? crop_type : 'wheat';

  // Check player has at least 1 seed of this crop type
  const seedRow = await prisma.playerInventory.findUnique({
    where: { playerId_itemType: { playerId: info.playerId, itemType: cropType } },
  });
  if (!seedRow || seedRow.quantity < 1) return;

  // Consume 1 seed and plant
  const [updatedPlot, updatedInv] = await Promise.all([
    prisma.plot.update({
      where: { id: plot_id },
      data:  { state: 'planted', plantedAt: new Date(), cropType },
    }),
    prisma.playerInventory.update({
      where: { playerId_itemType: { playerId: info.playerId, itemType: cropType } },
      data:  { quantity: { decrement: 1 } },
    }),
  ]);

  broadcastAll(info.farmId, { type: 'plot_updated', plot: serializePlot(updatedPlot) });
  send(ws, { type: 'my_inventory_updated', my_inventory: { [cropType]: updatedInv.quantity } });
}

// ─── Harvest — adds crop to player inventory (max 20 per item) ───────────────

async function handleHarvest(ws, { plot_id }) {
  const info = clients.get(ws);
  if (!info) return;

  const plot = await prisma.plot.findUnique({ where: { id: plot_id } });
  if (!plot || plot.farmId !== info.farmId || plot.state !== 'ready') return;

  const itemType = plot.cropType || 'wheat';

  // Check inventory cap
  const existing = await prisma.playerInventory.findUnique({
    where: { playerId_itemType: { playerId: info.playerId, itemType } },
  });
  if (existing && existing.quantity >= INVENTORY_MAX_PER_ITEM) return;

  const spoilMs  = SPOIL_TIMES[itemType];
  const spoilAt  = spoilMs ? new Date(Date.now() + spoilMs) : null;

  const [, invRow] = await Promise.all([
    prisma.plot.update({ where: { id: plot_id }, data: { state: 'empty', plantedAt: null } }),
    prisma.playerInventory.upsert({
      where:  { playerId_itemType: { playerId: info.playerId, itemType } },
      update: { quantity: { increment: 1 }, spoilAt },
      create: { playerId: info.playerId, itemType, quantity: 1, spoilAt },
    }),
  ]);

  broadcastAll(info.farmId, {
    type: 'plot_updated',
    plot: serializePlot({ ...plot, state: 'empty', plantedAt: null }),
  });
  send(ws, { type: 'my_inventory_updated', my_inventory: { [itemType]: invRow.quantity } });
}

// ─── Sell — sells from player's own inventory ─────────────────────────────────

async function handleSell(ws) {
  const info = clients.get(ws);
  if (!info) return;

  const myInv = await prisma.playerInventory.findMany({ where: { playerId: info.playerId } });
  if (!myInv.length || myInv.every(i => i.quantity === 0)) return;

  let earned = 0;
  const cleared = {};
  for (const item of myInv) {
    const price = CROPS[item.itemType]?.sellPrice ?? PROCESSED_PRICES[item.itemType] ?? 0;
    earned += item.quantity * price;
    cleared[item.itemType] = 0;
  }
  if (earned <= 0) return;

  const resets = myInv.map(item =>
    prisma.playerInventory.update({ where: { id: item.id }, data: { quantity: 0 } })
  );
  const [, updatedPlayer] = await Promise.all([
    Promise.all(resets),
    prisma.player.update({ where: { id: info.playerId }, data: { money: { increment: earned } } }),
  ]);

  send(ws, { type: 'my_inventory_updated', my_inventory: cleared });
  send(ws, { type: 'money_updated', money: updatedPlayer.money });
}

module.exports = { handleMove, handlePlant, handleHarvest, handleSell };
