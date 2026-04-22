'use strict';

const prisma = require('../db');
const { clients } = require('../state');
const { send, broadcastAll } = require('../broadcast');
const { ZONES, PLOT_COLS }   = require('../config');
const { serializePlot, serializeZone } = require('../serializers');

async function handleDebug(ws, { cmd }) {
  const info = clients.get(ws);
  if (!info) return;

  if (cmd === 'give_wheat' || cmd === 'remove_wheat') {
    const delta = cmd === 'give_wheat' ? 1 : -1;
    const existing = await prisma.playerInventory.findUnique({
      where: { playerId_itemType: { playerId: info.playerId, itemType: 'wheat' } },
    });
    const currentQty = existing?.quantity ?? 0;
    const newQty = Math.max(0, currentQty + delta);
    await prisma.playerInventory.upsert({
      where:  { playerId_itemType: { playerId: info.playerId, itemType: 'wheat' } },
      update: { quantity: newQty },
      create: { playerId: info.playerId, itemType: 'wheat', quantity: newQty },
    });
    send(ws, { type: 'my_inventory_updated', my_inventory: { wheat: newQty } });

  } else if (cmd === 'give_money' || cmd === 'remove_money') {
    const delta = cmd === 'give_money' ? 10 : -10;
    const player = await prisma.player.update({
      where: { id: info.playerId },
      data:  { money: { increment: delta } },
    });
    send(ws, { type: 'money_updated', money: Math.max(0, player.money) });

  } else if (cmd === 'reset_farm') {
    // Wipe all plots
    await prisma.plot.deleteMany({ where: { farmId: info.farmId } });

    // Reset all zones to locked (except starter)
    await prisma.zone.updateMany({
      where: { farmId: info.farmId, zoneName: { not: 'starter' } },
      data:  { unlocked: false },
    });
    const starterZone = await prisma.zone.findFirst({ where: { farmId: info.farmId, zoneName: 'starter' } });

    // Create fresh starter plots (rows 0–1, cols 0–2)
    const starterDef = ZONES['starter'];
    const plotData = [];
    for (let row = starterDef.startRow; row < starterDef.startRow + starterDef.rows; row++) {
      for (let col = 0; col < PLOT_COLS; col++) {
        plotData.push({ farmId: info.farmId, zoneId: starterZone?.id ?? null, col, row, cropType: 'wheat' });
      }
    }
    await prisma.plot.createMany({ data: plotData });

    // Reset this player's money and inventory
    await prisma.player.update({ where: { id: info.playerId }, data: { money: 0 } });
    await prisma.playerInventory.deleteMany({ where: { playerId: info.playerId } });
    await prisma.playerInventory.create({
      data: { playerId: info.playerId, itemType: 'wheat', quantity: 5 },
    });

    // Broadcast fresh state to this player
    const freshPlots = await prisma.plot.findMany({ where: { farmId: info.farmId } });
    const allZones   = await prisma.zone.findMany({ where: { farmId: info.farmId } });
    send(ws, { type: 'money_updated', money: 0 });
    send(ws, { type: 'my_inventory_updated', my_inventory: { wheat: 5 } });
    broadcastAll(info.farmId, { type: 'plots_reset', plots: freshPlots.map(serializePlot) });
    for (const z of allZones) {
      broadcastAll(info.farmId, { type: 'zone_unlocked', zone: serializeZone(z) });
    }
  }
}

module.exports = { handleDebug };
