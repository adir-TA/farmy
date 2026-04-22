// ─── handlers/shop.js ─────────────────────────────────────────────────────────
// Handles: buy_seeds

'use strict';

const prisma  = require('../db');
const { clients } = require('../state');
const { send }    = require('../broadcast');
const { SEED_PRICES, INVENTORY_MAX_PER_ITEM } = require('../config');

async function handleBuySeeds(ws, { item_type, qty = 1 }) {
  const info = clients.get(ws);
  if (!info) return;

  const price = SEED_PRICES[item_type];
  if (!price || qty < 1) return;

  const totalCost = price * qty;

  const [player, existing] = await Promise.all([
    prisma.player.findUnique({ where: { id: info.playerId } }),
    prisma.playerInventory.findUnique({
      where: { playerId_itemType: { playerId: info.playerId, itemType: item_type } },
    }),
  ]);

  if (!player || player.money < totalCost) return;
  if ((existing?.quantity ?? 0) + qty > INVENTORY_MAX_PER_ITEM) return;

  const [updatedPlayer, invRow] = await Promise.all([
    prisma.player.update({
      where: { id: info.playerId },
      data:  { money: { decrement: totalCost } },
    }),
    prisma.playerInventory.upsert({
      where:  { playerId_itemType: { playerId: info.playerId, itemType: item_type } },
      update: { quantity: { increment: qty } },
      create: { playerId: info.playerId, itemType: item_type, quantity: qty },
    }),
  ]);

  send(ws, { type: 'money_updated',        money:        updatedPlayer.money });
  send(ws, { type: 'my_inventory_updated', my_inventory: { [item_type]: invRow.quantity } });
}

module.exports = { handleBuySeeds };
