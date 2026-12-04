import 'dotenv/config';

import { z } from 'zod';

const configSchema = z.object({
  NODE_ENV: z.enum(['development', 'test', 'production']).default('development'),
  PORT: z.coerce.number().int().min(1).max(65535).default(3000),
  MYSQL_HOST: z.string().min(1),
  MYSQL_PORT: z.coerce.number().int().min(1).max(65535).default(3306),
  MYSQL_DATABASE: z.string().min(1),
  MYSQL_USER: z.string().min(1),
  MYSQL_PASSWORD: z.string().min(1),
  SESSION_TTL_HOURS: z.coerce.number().int().min(1).max(24).default(12),
  CORS_ORIGINS: z.string().default(''),
  TRUST_PROXY: z.enum(['true', 'false']).default('false'),
});

export type AppConfig = {
  nodeEnv: 'development' | 'test' | 'production';
  port: number;
  mysqlHost: string;
  mysqlPort: number;
  mysqlDatabase: string;
  mysqlUser: string;
  mysqlPassword: string;
  sessionTtlHours: number;
  corsOrigins: string[];
  trustProxy: boolean;
};

export function parseConfig(values: NodeJS.ProcessEnv): AppConfig {
  const parsed = configSchema.safeParse(values);
  if (!parsed.success) {
    const fields = parsed.error.issues.map((issue) => issue.path.join('.')).join(', ');
    throw new Error(`Configuration invalide. Vérifiez les variables : ${fields}`);
  }

  const corsOrigins = parsed.data.CORS_ORIGINS.split(',')
    .map((origin) => origin.trim())
    .filter(Boolean);

  if (parsed.data.NODE_ENV === 'production' && corsOrigins.length === 0) {
    throw new Error('CORS_ORIGINS doit contenir au moins une origine en production.');
  }

  return {
    nodeEnv: parsed.data.NODE_ENV,
    port: parsed.data.PORT,
    mysqlHost: parsed.data.MYSQL_HOST,
    mysqlPort: parsed.data.MYSQL_PORT,
    mysqlDatabase: parsed.data.MYSQL_DATABASE,
    mysqlUser: parsed.data.MYSQL_USER,
    mysqlPassword: parsed.data.MYSQL_PASSWORD,
    sessionTtlHours: parsed.data.SESSION_TTL_HOURS,
    corsOrigins,
    trustProxy: parsed.data.TRUST_PROXY === 'true',
  };
}

export const config = parseConfig(process.env);
