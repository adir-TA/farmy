// ─── handlers/objects.js ──────────────────────────────────────────────────────
// PlacedObject management: auto-creation and interaction handlers.

'use strict';

const prisma = require('../db');
const { clients } = require('../state');
const { send, broadcastAll } = require('../broadcast');
const { serializePlacedObject } = require('../serializers');
const { INVENTORY_MAX_PER_ITEM, SPOIL_TIMES } = require('../config');

const FRIDGE_SLOTS       = 5;
const FRIDGE_MAX_PER_SLOT = 20;

const DEFAULT_OBJECTS = [
  { type: 'small_fridge', x: -4.0, y: 0.0, z: 2.0 },
];

async function ensureObjectsForFarm(farmId) {
  const existing = await prisma.placedObject.findMany({ where: { farmId } });
  const existingTypes = new Set(existing.map(o => o.objectType));

  for (const def of DEFAULT_OBJECTS) {
    if (!existingTypes.has(def.type)) {
      const emptySlots = Array(FRIDGE_SLOTS).fill(null);
      await prisma.placedObject.create({
        data: {
          farmId,
          objectType: def.type,
          x: def.x, y: def.y, z: def.z,
          data: JSON.stringify({ slots: emptySlots }),
        },
      });
    }
  }
}

// Move items from player inventory → fridge slot (freezes spoil timer)
async function handleStoreInFridge(ws, { object_id, item_type, qty }) {
  const info = clients.get(ws);
  if (!info) return;

  const obj = await prisma.placedObject.findUnique({ where: { id: object_id } });
  if (!obj || obj.farmId !== info.farmId || obj.objectType !== 'small_fridge') return;

  const fridgeData = JSON.parse(obj.data);
  const slots      = fridgeData.slots;

  const playerInv = await prisma.playerInventory.findUnique({
    where: { playerId_itemType: { playerId: info.playerId, itemType: item_type } },
  });
  if (!playerInv || playerInv.quantity < 1) return;

  const storeQty = Math.min(qty ?? playerInv.quantity, playerInv.quantity);
  if (storeQty <= 0) return;

  // Find matching slot or first empty slot
  let slotIdx = slots.findIndex(s => s && s.itemType === item_type);
  if (slotIdx === -1) slotIdx = slots.findIndex(s => s === null);
  if (slotIdx === -1) return send(ws, { type: 'error', message: 'Fridge is full' });

  const currentSlotQty = slots[slotIdx] ? slots[slotIdx].quantity : 0;
  const canStore       = FRIDGE_MAX_PER_SLOT - currentSlotQty;
  const actualStore    = Math.min(storeQty, canStore);
  if (actualStore <= 0) return send(ws, { type: 'error', message: 'Slot is full' });

  // Save remaining spoil time (ms) instead of absolute timestamp — pauses the timer
  const remainingMs = playerInv.spoilAt
    ? Math.max(0, playerInv.spoilAt.getTime() - Date.now())
    : null;

  slots[slotIdx] = {
    itemType:    item_type,
    quantity:    currentSlotQty + actualStore,
    remainingMs,
  };

  const newPlayerQty = playerInv.quantity - actualStore;

  const [updatedObj] = await Promise.all([
    prisma.placedObject.update({
      where: { id: object_id },
      data:  { data: JSON.stringify(fridgeData) },
    }),
    prisma.playerInventory.update({
      where: { playerId_itemType: { playerId: info.playerId, itemType: item_type } },
      data:  { quantity: newPlayerQty, spoilAt: newPlayerQty > 0 ? playerInv.spoilAt : null },
    }),
  ]);

  send(ws, { type: 'my_inventory_updated', my_inventory: { [item_type]: newPlayerQty } });
  broadcastAll(info.farmId, { type: 'object_updated', object: serializePlacedObject(updatedObj) });
}

// Move items from fridge slot → player inventory (restores frozen spoil timer)
async function handleTakeFromFridge(ws, { object_id, slot_index }) {
  const info = clients.get(ws);
  if (!info) return;

  const obj = await prisma.placedObject.findUnique({ where: { id: object_id } });
  if (!obj || obj.farmId !== info.farmId || obj.objectType !== 'small_fridge') return;

  const fridgeData = JSON.parse(obj.data);
  const slot       = fridgeData.slots[slot_index];
  if (!slot) return;

  const { itemType, quantity, remainingMs } = slot;

  const existing   = await prisma.playerInventory.findUnique({
    where: { playerId_itemType: { playerId: info.playerId, itemType } },
  });
  const currentQty = existing ? existing.quantity : 0;
  const takeQty    = Math.min(quantity, INVENTORY_MAX_PER_ITEM - currentQty);
  if (takeQty <= 0) return;

  const remaining = quantity - takeQty;
  fridgeData.slots[slot_index] = remaining > 0
    ? { itemType, quantity: remaining, remainingMs }
    : null;

  // Restore spoil timer from saved remaining time
  const spoilAt = remainingMs != null
    ? new Date(Date.now() + remainingMs)
    : (SPOIL_TIMES[itemType] ? new Date(Date.now() + SPOIL_TIMES[itemType]) : null);

  const [updatedObj, invRow] = await Promise.all([
    prisma.placedObject.update({
      where: { id: object_id },
      data:  { data: JSON.stringify(fridgeData) },
    }),
    prisma.playerInventory.upsert({
      where:  { playerId_itemType: { playerId: info.playerId, itemType } },
      update: { quantity: currentQty + takeQty, spoilAt },
      create: { playerId: info.playerId, itemType, quantity: takeQty, spoilAt },
    }),
  ]);

  send(ws, { type: 'my_inventory_updated', my_inventory: { [itemType]: invRow.quantity } });
  broadcastAll(info.farmId, { type: 'object_updated', object: serializePlacedObject(updatedObj) });
}

module.exports = { ensureObjectsForFarm, handleStoreInFridge, handleTakeFromFridge };
