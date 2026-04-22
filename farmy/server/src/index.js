// ─── index.js ─────────────────────────────────────────────────────────────────
// Entry point — wires up the WebSocket server and routes messages.
// All actual game logic lives in the handler / tick modules.

'use strict';

const { WebSocketServer } = require('ws');
const http                = require('http');

const prisma = require('./db');
const { clients, farmRooms } = require('./state');
const { broadcast }          = require('./broadcast');
const { startTick }          = require('./tick');

const { handleJoin }       = require('./handlers/join');
const { handleMove, handlePlant, handleHarvest, handleSell } = require('./handlers/farm');
const { handleLoadMachine, handleCollectMachine } = require('./handlers/machines');
const { handleBuySeeds } = require('./handlers/shop');
const { handleFulfillContract } = require('./handlers/contracts');
const { handleUnlockZone } = require('./handlers/zones');
const { handleStoreInFridge, handleTakeFromFridge } = require('./handlers/objects');
const { handleDebug } = require('./handlers/debug');

// ─── HTTP + WebSocket server ──────────────────────────────────────────────────

const server = http.createServer();
const wss    = new WebSocketServer({ server });

// ─── Connection handler ───────────────────────────────────────────────────────

wss.on('connection', (ws) => {
  console.log('Client connected');

  ws.on('message', async (raw) => {
    try {
      const msg = JSON.parse(raw);
      await handleMessage(ws, msg);
    } catch (e) {
      console.error('Message error:', e.message);
    }
  });

  ws.on('close', async () => {
    const info = clients.get(ws);
    if (!info) return;
    clients.delete(ws);
    farmRooms.get(info.farmId)?.delete(ws);
    broadcast(info.farmId, { type: 'player_left', player_id: info.playerId });
    console.log(`${info.name} disconnected`);
  });
});

// ─── Message router ───────────────────────────────────────────────────────────

async function handleMessage(ws, msg) {
  switch (msg.type) {
    case 'join':        return handleJoin(ws, msg);
    case 'move':        return handleMove(ws, msg);
    case 'plant':       return handlePlant(ws, msg);
    case 'harvest':     return handleHarvest(ws, msg);
    case 'sell':        return handleSell(ws);
    case 'load_machine':      return handleLoadMachine(ws, msg);
    case 'collect_machine':   return handleCollectMachine(ws, msg);
    case 'buy_seeds':         return handleBuySeeds(ws, msg);
    case 'fulfill_contract':  return handleFulfillContract(ws, msg);
    case 'unlock_zone':       return handleUnlockZone(ws, msg);
    case 'store_in_fridge':   return handleStoreInFridge(ws, msg);
    case 'take_from_fridge':  return handleTakeFromFridge(ws, msg);
    case 'debug':             return handleDebug(ws, msg);
  }
}

// ─── Start ────────────────────────────────────────────────────────────────────

startTick();

const PORT = process.env.PORT || 3000;
server.listen(PORT, async () => {
  await prisma.$connect();
  console.log(`Farmy server on ws://localhost:${PORT}`);
});
