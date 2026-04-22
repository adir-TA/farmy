// ─── db.js ────────────────────────────────────────────────────────────────────
// Prisma client singleton — import this everywhere you need DB access.

'use strict';

const { PrismaClient } = require('@prisma/client');

module.exports = new PrismaClient();
