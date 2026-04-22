// ─── handlers/contracts.js ────────────────────────────────────────────────────
// Contract generation, fulfillment, and slot management.

'use strict';

const prisma              = require('../db');
const { broadcastAll, send } = require('../broadcast');
const { clients }         = require('../state');
const { serializeContract } = require('../serializers');
const { CROPS, PROCESSED_PRICES, CONTRACT_CONFIG } = require('../config');

function randInt(min, max) {
  return Math.floor(Math.random() * (max - min + 1)) + min;
}

function getSellPrice(itemType) {
  return CROPS[itemType]?.sellPrice ?? PROCESSED_PRICES[itemType] ?? 5;
}

function pickContractDef() {
  const pool = CONTRACT_CONFIG.pool;
  const def  = pool[Math.floor(Math.random() * pool.length)];
  const qty  = randInt(def.qty[0], def.qty[1]);
  const mult = def.mult[0] + Math.random() * (def.mult[1] - def.mult[0]);
  const reward = Math.max(1, Math.floor(qty * getSellPrice(def.type) * mult));
  return { itemType: def.type, quantity: qty, reward };
}

/** Ensure all CONTRACT_CONFIG.slots slots have an active or locked contract. */
async function generateContractsForFarm(farmId) {
  const now      = new Date();
  const existing = await prisma.contract.findMany({ where: { farmId } });

  for (let slot = 0; slot < CONTRACT_CONFIG.slots; slot++) {
    const slotRows = existing.filter(c => c.slot === slot);
    const active   = slotRows.find(c => c.status === 'active');
    const locked   = slotRows.find(c => c.status === 'failed' && c.expiresAt && c.expiresAt > now);
    if (active || locked) continue;

    // Remove stale rows for this slot before creating a fresh one
    const staleIds = slotRows.map(c => c.id);
    if (staleIds.length > 0) {
      await prisma.contract.deleteMany({ where: { id: { in: staleIds } } });
    }

    const { itemType, quantity, reward } = pickContractDef();
    await prisma.contract.create({
      data: {
        farmId,
        slot,
        itemType,
        quantity,
        reward,
        status:    'active',
        expiresAt: new Date(now.getTime() + CONTRACT_CONFIG.duration),
      },
    });
  }
}

/** Return only active + currently-locked contracts for the farm. */
async function getContractsForFarm(farmId) {
  const now = new Date();
  return prisma.contract.findMany({
    where: {
      farmId,
      OR: [
        { status: 'active' },
        { status: 'failed', expiresAt: { gt: now } },
      ],
    },
  });
}

async function handleFulfillContract(ws, { contract_id }) {
  const info = clients.get(ws);
  if (!info) return;

  const contract = await prisma.contract.findUnique({ where: { id: contract_id } });
  if (!contract || contract.farmId !== info.farmId || contract.status !== 'active') {
    return send(ws, { type: 'error', message: 'Contract not available' });
  }
  if (contract.expiresAt && contract.expiresAt < new Date()) {
    return send(ws, { type: 'error', message: 'Contract has expired' });
  }

  const invRow = await prisma.playerInventory.findUnique({
    where: { playerId_itemType: { playerId: info.playerId, itemType: contract.itemType } },
  });
  const have = invRow?.quantity ?? 0;
  if (have < contract.quantity) {
    return send(ws, {
      type:    'error',
      message: `Need ${contract.quantity} ${contract.itemType}, you have ${have}`,
    });
  }

  const newQty = have - contract.quantity;
  await prisma.playerInventory.update({
    where: { playerId_itemType: { playerId: info.playerId, itemType: contract.itemType } },
    data:  { quantity: newQty },
  });

  const player = await prisma.player.update({
    where: { id: info.playerId },
    data:  { money: { increment: contract.reward } },
  });

  await prisma.contract.update({ where: { id: contract_id }, data: { status: 'completed' } });

  send(ws, { type: 'my_inventory_updated', my_inventory: { [contract.itemType]: newQty } });
  send(ws, { type: 'money_updated', money: player.money });

  await generateContractsForFarm(info.farmId);
  const updated = await getContractsForFarm(info.farmId);
  broadcastAll(info.farmId, {
    type:      'contracts_updated',
    contracts: updated.map(serializeContract),
  });
}

module.exports = { handleFulfillContract, generateContractsForFarm, getContractsForFarm };
