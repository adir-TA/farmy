// ─── handlers/machines.js ─────────────────────────────────────────────────────
// Handles: load_machine, collect_machine

'use strict';

const prisma                 = require('../db');
const { clients }            = require('../state');
const { send, broadcastAll } = require('../broadcast');
const { serializeMachine }   = require('../serializers');
const { MACHINES, INVENTORY_MAX_PER_ITEM } = require('../config');

// ─── Load — player puts input items into idle machine ─────────────────────────

async function handleLoadMachine(ws, { machine_id }) {
  const info = clients.get(ws);
  if (!info) return;

  const machine = await prisma.machine.findUnique({ where: { id: machine_id } });
  if (!machine || machine.farmId !== info.farmId || machine.state !== 'idle') return;

  const def = MACHINES[machine.machineType];
  if (!def) return;

  // Check player has enough input items
  const seedRow = await prisma.playerInventory.findUnique({
    where: { playerId_itemType: { playerId: info.playerId, itemType: def.input } },
  });
  if (!seedRow || seedRow.quantity < def.inputQty) return;

  const [updatedMachine, updatedInv] = await Promise.all([
    prisma.machine.update({
      where: { id: machine_id },
      data: {
        state:      'processing',
        inputItem:  def.input,
        inputQty:   def.inputQty,
        outputItem: def.output,
        outputQty:  def.outputQty,
        startedAt:  new Date(),
      },
    }),
    prisma.playerInventory.update({
      where: { playerId_itemType: { playerId: info.playerId, itemType: def.input } },
      data:  { quantity: { decrement: def.inputQty } },
    }),
  ]);

  broadcastAll(info.farmId, { type: 'machine_updated', machine: serializeMachine(updatedMachine) });
  send(ws, { type: 'my_inventory_updated', my_inventory: { [def.input]: updatedInv.quantity } });
}

// ─── Collect — player takes output items from done machine ────────────────────

async function handleCollectMachine(ws, { machine_id }) {
  const info = clients.get(ws);
  if (!info) return;

  const machine = await prisma.machine.findUnique({ where: { id: machine_id } });
  if (!machine || machine.farmId !== info.farmId || machine.state !== 'done') return;

  const { outputItem, outputQty } = machine;
  if (!outputItem || outputQty <= 0) return;

  // Check there is space in inventory
  const existing = await prisma.playerInventory.findUnique({
    where: { playerId_itemType: { playerId: info.playerId, itemType: outputItem } },
  });
  if ((existing?.quantity ?? 0) + outputQty > INVENTORY_MAX_PER_ITEM) return;

  const [updatedMachine, invRow] = await Promise.all([
    prisma.machine.update({
      where: { id: machine_id },
      data: {
        state:      'idle',
        inputItem:  null,
        inputQty:   0,
        outputItem: null,
        outputQty:  0,
        startedAt:  null,
      },
    }),
    prisma.playerInventory.upsert({
      where:  { playerId_itemType: { playerId: info.playerId, itemType: outputItem } },
      update: { quantity: { increment: outputQty } },
      create: { playerId: info.playerId, itemType: outputItem, quantity: outputQty },
    }),
  ]);

  broadcastAll(info.farmId, { type: 'machine_updated', machine: serializeMachine(updatedMachine) });
  send(ws, { type: 'my_inventory_updated', my_inventory: { [outputItem]: invRow.quantity } });
}

module.exports = { handleLoadMachine, handleCollectMachine };
