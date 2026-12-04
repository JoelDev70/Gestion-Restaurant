import { config } from './config.js';
import { createApp } from './app.js';
import { createPool } from './db/pool.js';

const pool = createPool(config);
const app = createApp(pool, config);
const server = app.listen(config.port, '0.0.0.0', () => {
  console.info(`API démarrée sur le port ${config.port} (${config.nodeEnv}).`);
});

let isShuttingDown = false;

async function shutdown(signal: string): Promise<void> {
  if (isShuttingDown) return;
  isShuttingDown = true;
  console.info(`Arrêt demandé (${signal}).`);

  server.close(async (error) => {
    if (error) {
      console.error('Erreur lors de l’arrêt du serveur HTTP.', error);
      process.exitCode = 1;
    }
    try {
      await pool.end();
    } catch (poolError) {
      console.error('Erreur lors de la fermeture du pool MySQL.', poolError);
      process.exitCode = 1;
    }
  });
}

process.on('SIGTERM', () => void shutdown('SIGTERM'));
process.on('SIGINT', () => void shutdown('SIGINT'));
