import { readFile } from 'node:fs/promises';
import { fileURLToPath } from 'node:url';

import { config } from '../config.js';
import { createPool } from './pool.js';

const migrationVersion = '001_initial';
const migrationPath = new URL('../../migrations/001_initial.sql', import.meta.url);

async function migrate(): Promise<void> {
  const pool = createPool(config);
  const connection = await pool.getConnection();
  let lockAcquired = false;

  try {
    const [lockRows] = await connection.query<Array<{ acquired: number | null }>>(
      "SELECT GET_LOCK('resto_gestion:migrations', 30) AS acquired",
    );
    if (lockRows[0]?.acquired !== 1) {
      throw new Error('Impossible d’obtenir le verrou des migrations MySQL.');
    }
    lockAcquired = true;

    await connection.query(`
      CREATE TABLE IF NOT EXISTS schema_migrations (
        version VARCHAR(120) NOT NULL PRIMARY KEY,
        applied_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3)
      ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    `);

    const [appliedRows] = await connection.execute<Array<{ version: string }>>(
      'SELECT version FROM schema_migrations WHERE version = ?',
      [migrationVersion],
    );
    if (appliedRows.length > 0) {
      console.info(`Migration ${migrationVersion} déjà appliquée.`);
      return;
    }

    const sql = await readFile(fileURLToPath(migrationPath), 'utf8');
    for (const statement of sql.split(';').map((part) => part.trim()).filter(Boolean)) {
      await connection.query(statement);
    }
    await connection.execute(
      'INSERT INTO schema_migrations (version) VALUES (?)',
      [migrationVersion],
    );
    console.info(`Migration ${migrationVersion} appliquée.`);
  } finally {
    if (lockAcquired) {
      await connection.query("SELECT RELEASE_LOCK('resto_gestion:migrations')");
    }
    connection.release();
    await pool.end();
  }
}

migrate().catch((error: unknown) => {
  console.error('Échec des migrations MySQL.', error);
  process.exitCode = 1;
});
