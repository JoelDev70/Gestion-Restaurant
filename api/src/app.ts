import cors from 'cors';
import express, { type ErrorRequestHandler } from 'express';
import helmet from 'helmet';
import type { Pool, RowDataPacket } from 'mysql2/promise';
import pinoHttp from 'pino-http';
import { z } from 'zod';

import { createAuthRouter, requireSession } from './auth.js';
import type { AppConfig } from './config.js';
import { HttpError } from './http-errors.js';

type CatalogRow = RowDataPacket & {
  categoryId: number;
  categoryName: string;
  sortOrder: number;
  itemId: number;
  name: string;
  description: string;
  price: string;
  available: number;
  imageKey: string;
  kind: 'dish' | 'drink' | 'side';
};

export function createApp(pool: Pool, config: AppConfig): express.Express {
  const app = express();
  app.disable('x-powered-by');
  if (config.trustProxy) {
    app.set('trust proxy', 1);
  }

  app.use(helmet());
  app.use(
    cors({
      origin(origin, callback) {
        if (!origin || config.corsOrigins.includes(origin)) {
          callback(null, true);
          return;
        }
        callback(new HttpError(403, 'Origine non autorisée.'));
      },
      methods: ['GET', 'POST', 'PUT', 'PATCH', 'DELETE', 'OPTIONS'],
      allowedHeaders: ['Authorization', 'Content-Type'],
      maxAge: 600,
    }),
  );
  app.use(
    pinoHttp({
      redact: ['req.headers.authorization', 'req.headers.cookie'],
    }),
  );
  app.use(express.json({ limit: '32kb', strict: true }));

  app.get('/health/live', (_request, response) => {
    response.json({ status: 'ok' });
  });

  app.get('/health/ready', async (_request, response) => {
    try {
      await pool.query('SELECT 1');
      response.json({ status: 'ok', database: 'available' });
    } catch {
      response.status(503).json({ status: 'unavailable' });
    }
  });

  app.use('/api/v1/auth', createAuthRouter(pool, config));

  app.get(
    '/api/v1/catalog',
    requireSession(pool),
    async (_request, response, next) => {
      try {
        const [rows] = await pool.execute<CatalogRow[]>(
          `SELECT
             c.id AS categoryId,
             c.name AS categoryName,
             c.sort_order AS sortOrder,
             i.id AS itemId,
             i.name,
             i.description,
             i.price,
             i.available,
             i.image_key AS imageKey,
             i.kind
           FROM dish_categories c
           LEFT JOIN catalog_items i ON i.category_id = c.id
           ORDER BY c.sort_order, c.id, i.name`,
        );

        const categories = new Map<
          number,
          {
            id: number;
            name: string;
            sortOrder: number;
            items: Array<{
              id: number;
              name: string;
              description: string;
              price: string;
              available: boolean;
              imageKey: string;
              kind: string;
            }>;
          }
        >();

        for (const row of rows) {
          let category = categories.get(row.categoryId);
          if (!category) {
            category = {
              id: row.categoryId,
              name: row.categoryName,
              sortOrder: row.sortOrder,
              items: [],
            };
            categories.set(row.categoryId, category);
          }
          if (row.itemId !== null) {
            category.items.push({
              id: row.itemId,
              name: row.name,
              description: row.description,
              price: row.price,
              available: Boolean(row.available),
              imageKey: row.imageKey,
              kind: row.kind,
            });
          }
        }

        response.json({ categories: [...categories.values()] });
      } catch (error) {
        next(error);
      }
    },
  );

  app.use((_request, _response, next) => next(new HttpError(404, 'Ressource introuvable.')));

  const errorHandler: ErrorRequestHandler = (error: unknown, request, response, _next) => {
    if (error instanceof SyntaxError && 'body' in error) {
      response.status(400).json({ error: 'Corps JSON invalide.' });
      return;
    }
    if (error instanceof z.ZodError) {
      response.status(400).json({ error: 'Données invalides.' });
      return;
    }
    if (error instanceof HttpError) {
      response.status(error.statusCode).json({ error: error.message });
      return;
    }

    request.log.error({ err: error }, 'Erreur interne');
    response.status(500).json({ error: 'Une erreur interne est survenue.' });
  };
  app.use(errorHandler);

  return app;
}
