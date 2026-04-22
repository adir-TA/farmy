// ─── handlers/zones.js ────────────────────────────────────────────────────────
// Zone creation and unlocking logic.

'use strict';

const prisma               = require('../db');
const { broadcastAll, send } = require('../broadcast');
const { clients }          = require('../state');
const { serializePlot, serializeZone } = require('../serializers');
const { ZONES, PLOT_COLS } = require('../config');

/** Create any missing zones for a farm (safe to call on every join). */
async function ensureZonesForFarm(farmId) {
  const existing     = await prisma.zone.findMany({ where: { farmId } });
  const existingNames = new Set(existing.map(z => z.zoneName));

  for (const [name, def] of Object.entries(ZONES)) {
    if (!existingNames.has(name)) {
      await prisma.zone.create({
        data: {
          farmId,
          zoneName:   name,
          unlocked:   name === 'starter',
          unlockCost: def.unlockCost,
        },
      });
    }
  }

  // Assign any unzoned plots to the starter zone
  const starterZone = await prisma.zone.findFirst({ where: { farmId, zoneName: 'starter' } });
  if (starterZone) {
    await prisma.plot.updateMany({
      where: { farmId, zoneId: null },
      data:  { zoneId: starterZone.id },
    });
  }
}

async function handleUnlockZone(ws, { zone_name }) {
  const info = clients.get(ws);
  if (!info) return;

  const def = ZONES[zone_name];
  if (!def || zone_name === 'starter') return;

  const zone = await prisma.zone.findFirst({
    where: { farmId: info.farmId, zoneName: zone_name },
  });
  if (!zone || zone.unlocked) return;

  const player = await prisma.player.findUnique({ where: { id: info.playerId } });
  if (!player || player.money < def.unlockCost) {
    return send(ws, { type: 'error', message: `Need $${def.unlockCost} to unlock ${def.label}` });
  }

  const updatedPlayer = await prisma.player.update({
    where: { id: info.playerId },
    data:  { money: { decrement: def.unlockCost } },
  });

  const unlockedZone = await prisma.zone.update({
    where: { id: zone.id },
    data:  { unlocked: true },
  });

  // Create only plots that don't already exist for this zone's rows
  const existingPlots = await prisma.plot.findMany({
    where: { farmId: info.farmId, row: { gte: def.startRow, lt: def.startRow + def.rows } },
    select: { col: true, row: true },
  });
  const existingSet = new Set(existingPlots.map(p => `${p.col},${p.row}`));
  const plotData = [];
  for (let row = def.startRow; row < def.startRow + def.rows; row++) {
    for (let col = 0; col < PLOT_COLS; col++) {
      if (!existingSet.has(`${col},${row}`)) {
        plotData.push({ farmId: info.farmId, zoneId: zone.id, col, row, cropType: 'wheat' });
      }
    }
  }
  if (plotData.length > 0) {
    await prisma.plot.createMany({ data: plotData });
  }

  const newPlots = await prisma.plot.findMany({ where: { farmId: info.farmId, zoneId: zone.id } });

  send(ws, { type: 'money_updated', money: updatedPlayer.money });
  broadcastAll(info.farmId, {
    type:  'plots_added',
    plots: newPlots.map(serializePlot),
  });
  broadcastAll(info.farmId, {
    type: 'zone_unlocked',
    zone: serializeZone(unlockedZone),
  });
}

module.exports = { ensureZonesForFarm, handleUnlockZone };
