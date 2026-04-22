// ─── state.js ─────────────────────────────────────────────────────────────────
// Shared mutable runtime state for all connected clients.

'use strict';

// ws → { playerId, farmId, name }
const clients = new Map();

// farmId → Set<ws>
const farmRooms = new Map();

function findWsByPlayerId(playerId) {
  for (const [ws, info] of clients) {
    if (info.playerId === playerId) return ws;
  }
  return null;
}

module.exports = { clients, farmRooms, findWsByPlayerId };
