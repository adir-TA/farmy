// ─── handlers/upgrades.js ─────────────────────────────────────────────────────
// Handles the 'buy_upgrade' message.

'use strict';

const prisma                 = require('../db');
const { clients }            = require('../state');
const { send, broadcastAll } = require('../broadcast');
const { serializePlot, serializeWorker } = require('../serializers');
const { UPGRADES, PLOT_COLS } = require('../config');

/**
 * @param {import('ws')} ws
 * @param {{ upgrade: 'plots' | 'speed' | 'worker' }} msg
 */
async function handleBuyUpgrade(ws, { upgrade }) {
  const info = clients.get(ws);
  if (!info) return;

  const [player, farm] = await Promise.all([
    prisma.player.findUnique({ where: { id: info.playerId } }),
    prisma.farm.findUnique({ where: { id: info.farmId } }),
  ]);

  let cost     = 0;
  let farmData = {};

  if (upgrade === 'plots') {
    cost = UPGRADES.plots.costs[farm.plotPurchases];
    if (cost === undefined || player.money < cost) return;

    farmData = {
      plotPurchases: farm.plotPurchases + 1,
      plotRows:      farm.plotRows + 1,
    };

    // Create the new row of plots; default crop_type is 'wheat'
    const newRow = farm.plotRows;
    const seeds  = [];
    for (let col = 0; col < PLOT_COLS; col++) {
      seeds.push({ farmId: farm.id, col, row: newRow, cropType: 'wheat' });
    }
    await prisma.plot.createMany({ data: seeds });

    const newPlots = await prisma.plot.findMany({
      where: { farmId: farm.id, row: newRow },
    });
    broadcastAll(info.farmId, {
      type:  'plots_added',
      plots: newPlots.map(serializePlot),
    });

  } else if (upgrade === 'speed') {
    cost = UPGRADES.speed.costs[farm.speedLevel];
    if (cost === undefined || player.money < cost) return;

    farmData = { speedLevel: farm.speedLevel + 1 };

  } else if (upgrade === 'worker') {
    cost = UPGRADES.worker.costs[farm.workerCount];
    if (cost === undefined || player.money < cost) return;

    farmData = { workerCount: farm.workerCount + 1 };

    const w = await prisma.dBWorker.create({
      data: { farmId: farm.id, posX: (Math.random() * 4) - 2, posY: 2, posZ: 4 },
    });
    broadcastAll(info.farmId, {
      type:   'worker_added',
      worker: serializeWorker(w),
    });

  } else {
    return; // unknown upgrade type — ignore
  }

  const [updatedFarm, updatedPlayer] = await Promise.all([
    prisma.farm.update({ where: { id: info.farmId }, data: farmData }),
    prisma.player.update({ where: { id: info.playerId }, data: { money: { decrement: cost } } }),
  ]);

  send(ws, { type: 'money_updated', money: updatedPlayer.money });

  broadcastAll(info.farmId, {
    type: 'farm_updated',
    farm: {
      plot_rows:      updatedFarm.plotRows,
      speed_level:    updatedFarm.speedLevel,
      plot_purchases: updatedFarm.plotPurchases,
      worker_count:   updatedFarm.workerCount,
    },
  });
}

module.exports = { handleBuyUpgrade };
