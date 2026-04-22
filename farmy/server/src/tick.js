// ─── tick.js ──────────────────────────────────────────────────────────────────
// Server simulation loop: crop growth + worker AI.
// Runs every TICK_MS milliseconds.

'use strict';

const prisma                    = require('./db');
const { broadcastAll }          = require('./broadcast');
const { send }                  = require('./broadcast');
const { findWsByPlayerId }      = require('./state');
const { serializePlot, serializeMachine, serializeContract } = require('./serializers');
const {
  CROPS,
  GROW_STAGES,
  UPGRADES,
  MACHINES,
  SPOIL_TIMES,
  CONTRACT_CONFIG,
  TICK_MS,
} = require('./config');
const { generateContractsForFarm, getContractsForFarm } = require('./handlers/contracts');

const SPEED_MULTS = UPGRADES.speed.mults; // [1.0, 0.7, 0.5, 0.35]

/**
 * Start the server tick loop.
 * Call once at startup.
 */
function startTick() {
  setInterval(async () => {
    try {
      const farms = await prisma.farm.findMany({
        include: {
          plots:    true,
          machines: { where: { state: 'processing' } },
        },
      });

      for (const farm of farms) {
        const speedMult = SPEED_MULTS[farm.speedLevel] ?? 1.0;
        const now       = new Date();

        // ── Plot growth ───────────────────────────────────────────────────────
        for (const plot of farm.plots) {
          if (plot.state !== 'planted' && plot.state !== 'growing') continue;

          const cropDef  = CROPS[plot.cropType] ?? CROPS.wheat;
          const growTime = cropDef.growTime * speedMult;
          const elapsed  = now - new Date(plot.plantedAt);

          let next = plot.state;
          if (plot.state === 'planted' && elapsed >= growTime * GROW_STAGES.growing) {
            next = 'growing';
          }
          if (plot.state === 'growing' && elapsed >= growTime * GROW_STAGES.ready) {
            next = 'ready';
          }

          if (next !== plot.state) {
            await prisma.plot.update({ where: { id: plot.id }, data: { state: next } });
            broadcastAll(farm.id, {
              type: 'plot_updated',
              plot: serializePlot({ ...plot, state: next }),
            });
          }
        }

        // ── Machine processing ────────────────────────────────────────────
        for (const machine of farm.machines) {
          const def = MACHINES[machine.machineType];
          if (!def) continue;
          const elapsed = now - new Date(machine.startedAt);
          if (elapsed >= def.processingTime) {
            const updated = await prisma.machine.update({
              where: { id: machine.id },
              data:  { state: 'done' },
            });
            broadcastAll(farm.id, {
              type:    'machine_updated',
              machine: serializeMachine(updated),
            });
          }
        }

        // ── Contract expiry ───────────────────────────────────────────────────
        const expiredContracts = await prisma.contract.findMany({
          where: { farmId: farm.id, status: 'active', expiresAt: { lt: now } },
        });
        if (expiredContracts.length > 0) {
          const lockoutExpiry = new Date(now.getTime() + CONTRACT_CONFIG.lockout);
          await prisma.contract.updateMany({
            where: { id: { in: expiredContracts.map(c => c.id) } },
            data:  { status: 'failed', expiresAt: lockoutExpiry },
          });
          for (const c of expiredContracts) {
            broadcastAll(farm.id, { type: 'contract_failed', slot: c.slot });
          }
          await generateContractsForFarm(farm.id);
          const updatedContracts = await getContractsForFarm(farm.id);
          broadcastAll(farm.id, {
            type:      'contracts_updated',
            contracts: updatedContracts.map(serializeContract),
          });
        }
      }

      // ── Perishables ───────────────────────────────────────────────────────────
      const spoiled = await prisma.playerInventory.findMany({
        where: { quantity: { gt: 0 }, spoilAt: { lt: new Date(), not: null } },
      });
      for (const row of spoiled) {
        await prisma.playerInventory.update({
          where: { id: row.id },
          data:  { quantity: 0, spoilAt: null },
        });
        const ws = findWsByPlayerId(row.playerId);
        if (ws) {
          send(ws, { type: 'my_inventory_updated', my_inventory: { [row.itemType]: 0 } });
          send(ws, { type: 'items_spoiled', items: { [row.itemType]: row.quantity } });
        }
      }

    } catch (e) {
      console.error('Tick error:', e.message);
    }
  }, TICK_MS);
}

module.exports = { startTick };
