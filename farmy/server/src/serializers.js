// ─── serializers.js ───────────────────────────────────────────────────────────
// Pure functions: DB model → wire-format object.
// Keep these in sync with the Prisma schema.

'use strict';

/** @param {import('@prisma/client').Plot} p */
function serializePlot(p) {
  return {
    id:        p.id,
    col:       p.col,
    row:       p.row,
    state:     p.state,
    crop_type: p.cropType,
    zone_id:   p.zoneId ?? null,
  };
}

/** @param {import('@prisma/client').DBWorker} w */
function serializeWorker(w) {
  return { id: w.id, x: w.posX, y: w.posY, z: w.posZ, state: w.state };
}

/** @param {import('@prisma/client').Player} p */
function serializePlayer(p) {
  return { id: p.id, name: p.name, x: p.posX, y: p.posY, z: p.posZ };
}

/** @param {import('@prisma/client').Machine} m */
function serializeMachine(m) {
  return {
    id:          m.id,
    type:        m.machineType,
    state:       m.state,
    input_item:  m.inputItem  ?? null,
    input_qty:   m.inputQty,
    output_item: m.outputItem ?? null,
    output_qty:  m.outputQty,
    x:           m.posX,
    y:           m.posY,
    z:           m.posZ,
  };
}

/**
 * Convert an array of { itemType, quantity } rows into a flat object.
 * Example: [{ itemType: 'wheat', quantity: 5 }] → { wheat: 5 }
 *
 * @param {{ itemType: string, quantity: number }[]} invArray
 * @returns {Record<string, number>}
 */
function serializeInventory(invArray) {
  const out = {};
  for (const row of invArray) {
    if (row.quantity > 0) out[row.itemType] = row.quantity;
  }
  return out;
}

/** @param {import('@prisma/client').Zone} z */
function serializeZone(z) {
  return {
    id:          z.id,
    name:        z.zoneName,
    unlocked:    z.unlocked,
    unlock_cost: z.unlockCost,
  };
}

/** @param {import('@prisma/client').Contract} c */
function serializeContract(c) {
  return {
    id:         c.id,
    slot:       c.slot,
    item_type:  c.itemType,
    quantity:   c.quantity,
    reward:     c.reward,
    status:     c.status,
    expires_at: c.expiresAt ? c.expiresAt.getTime() : null,
  };
}

/** @param {import('@prisma/client').PlacedObject} obj */
function serializePlacedObject(obj) {
  return {
    id:          obj.id,
    object_type: obj.objectType,
    x:           obj.x,
    y:           obj.y,
    z:           obj.z,
    rot_y:       obj.rotY,
    data:        JSON.parse(obj.data),
  };
}

module.exports = {
  serializePlot,
  serializeWorker,
  serializePlayer,
  serializeMachine,
  serializeInventory,
  serializeZone,
  serializeContract,
  serializePlacedObject,
};
