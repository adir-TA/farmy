// ─── broadcast.js ─────────────────────────────────────────────────────────────
// Helpers for sending messages to one or many clients.

'use strict';

const { farmRooms } = require('./state');

/**
 * Send a message to a single WebSocket connection.
 * Silently skips if the socket is not open.
 */
function send(ws, msg) {
  if (ws.readyState === 1) ws.send(JSON.stringify(msg));
}

/**
 * Send a message to every client in a farm room, optionally excluding one socket.
 * @param {string}    farmId
 * @param {object}    msg
 * @param {WebSocket} [excludeWs]
 */
function broadcast(farmId, msg, excludeWs = null) {
  const room = farmRooms.get(farmId);
  if (!room) return;
  const text = JSON.stringify(msg);
  for (const ws of room) {
    if (ws !== excludeWs && ws.readyState === 1) ws.send(text);
  }
}

/**
 * Send a message to ALL clients in a farm room (no exclusion).
 * @param {string} farmId
 * @param {object} msg
 */
function broadcastAll(farmId, msg) {
  broadcast(farmId, msg);
}

module.exports = { send, broadcast, broadcastAll };
