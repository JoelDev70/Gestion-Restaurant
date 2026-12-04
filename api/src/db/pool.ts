import mysql from 'mysql2/promise';

import type { AppConfig } from '../config.js';

export function createPool(config: AppConfig): mysql.Pool {
  return mysql.createPool({
    host: config.mysqlHost,
    port: config.mysqlPort,
    database: config.mysqlDatabase,
    user: config.mysqlUser,
    password: config.mysqlPassword,
    charset: 'utf8mb4',
    connectionLimit: 10,
    maxIdle: 5,
    idleTimeout: 60_000,
    queueLimit: 0,
    enableKeepAlive: true,
    decimalNumbers: false,
    timezone: 'Z',
  });
}
