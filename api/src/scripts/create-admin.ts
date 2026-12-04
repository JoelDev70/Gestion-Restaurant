import bcrypt from 'bcryptjs';
import type { ResultSetHeader } from 'mysql2/promise';
import { z } from 'zod';

import { config } from '../config.js';
import { createPool } from '../db/pool.js';

const inputSchema = z.object({
  username: z.string().trim().toLowerCase().min(3).max(80),
  fullName: z.string().trim().min(1).max(160),
  password: z.string().min(12).max(200),
});

async function createAdmin(): Promise<void> {
  const input = inputSchema.parse({
    username: process.env.ADMIN_USERNAME,
    fullName: process.env.ADMIN_FULL_NAME,
    password: process.env.ADMIN_PASSWORD,
  });
  const passwordHash = await bcrypt.hash(input.password, 12);
  const pool = createPool(config);

  try {
    const [result] = await pool.execute<ResultSetHeader>(
      `INSERT INTO staff_users (full_name, username, password_hash, role)
       VALUES (?, ?, ?, 'admin')`,
      [input.fullName, input.username, passwordHash],
    );
    console.info(`Compte administrateur créé (id=${result.insertId}, username=${input.username}).`);
  } finally {
    await pool.end();
  }
}

createAdmin().catch((error: unknown) => {
  console.error('Création du compte administrateur impossible.', error);
  process.exitCode = 1;
});
