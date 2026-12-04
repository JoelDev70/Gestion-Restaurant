import { createHash, randomBytes } from 'node:crypto';

import bcrypt from 'bcryptjs';
import { Router } from 'express';
import rateLimit from 'express-rate-limit';
import type { Pool, RowDataPacket } from 'mysql2/promise';
import { z } from 'zod';

import type { AppConfig } from './config.js';
import { HttpError } from './http-errors.js';

type StaffRow = RowDataPacket & {
  id: number;
  username: string;
  fullName: string;
  role: 'admin' | 'server' | 'cook' | 'cashier';
  passwordHash: string;
};

type SessionRow = RowDataPacket & {
  userId: number;
  role: 'admin' | 'server' | 'cook' | 'cashier';
};

const loginSchema = z.object({
  username: z.string().trim().min(1).max(80),
  password: z.string().min(1).max(200),
});

export type AuthContext = {
  userId: number;
  role: StaffRow['role'];
};

declare global {
  namespace Express {
    interface Request {
      auth?: AuthContext;
    }
  }
}

function hashToken(token: string): string {
  return createHash('sha256').update(token).digest('hex');
}

function unauthorized(): HttpError {
  return new HttpError(401, 'Authentification requise ou session expirée.');
}

export function createAuthRouter(pool: Pool, config: AppConfig): Router {
  const router = Router();
  const loginLimiter = rateLimit({
    windowMs: 15 * 60 * 1000,
    limit: 10,
    standardHeaders: 'draft-8',
    legacyHeaders: false,
    message: { error: 'Trop de tentatives. Réessayez plus tard.' },
  });

  router.post('/login', loginLimiter, async (request, response, next) => {
    const input = loginSchema.safeParse(request.body);
    if (!input.success) {
      next(new HttpError(400, 'Identifiant ou mot de passe invalide.'));
      return;
    }

    try {
      const username = input.data.username.toLowerCase();
      const [rows] = await pool.execute<StaffRow[]>(
        `SELECT id, username, full_name AS fullName, role, password_hash AS passwordHash
         FROM staff_users
         WHERE username = ? AND active = TRUE
         LIMIT 1`,
        [username],
      );
      const user = rows[0];
      if (!user || !(await bcrypt.compare(input.data.password, user.passwordHash))) {
        next(new HttpError(401, 'Identifiant ou mot de passe incorrect.'));
        return;
      }

      const token = randomBytes(32).toString('base64url');
      const expiresAt = new Date(Date.now() + config.sessionTtlHours * 60 * 60 * 1000);
      await pool.execute(
        'INSERT INTO staff_sessions (staff_user_id, token_hash, expires_at) VALUES (?, ?, ?)',
        [user.id, hashToken(token), expiresAt],
      );

      response.status(200).json({
        token,
        tokenType: 'Bearer',
        expiresAt: expiresAt.toISOString(),
        user: {
          id: user.id,
          username: user.username,
          fullName: user.fullName,
          role: user.role,
        },
      });
    } catch (error) {
      next(error);
    }
  });

  router.get('/me', requireSession(pool), async (request, response, next) => {
    try {
      const [rows] = await pool.execute<StaffRow[]>(
        `SELECT id, username, full_name AS fullName, role
         FROM staff_users
         WHERE id = ? AND active = TRUE
         LIMIT 1`,
        [request.auth!.userId],
      );
      const user = rows[0];
      if (!user) {
        next(unauthorized());
        return;
      }
      response.json({
        id: user.id,
        username: user.username,
        fullName: user.fullName,
        role: user.role,
      });
    } catch (error) {
      next(error);
    }
  });

  router.post('/logout', requireSession(pool), async (request, response, next) => {
    try {
      const authorization = request.header('authorization')!;
      const token = authorization.slice('Bearer '.length);
      await pool.execute(
        'UPDATE staff_sessions SET revoked_at = CURRENT_TIMESTAMP(3) WHERE token_hash = ? AND revoked_at IS NULL',
        [hashToken(token)],
      );
      response.status(204).end();
    } catch (error) {
      next(error);
    }
  });

  return router;
}

export function requireSession(pool: Pool) {
  return async (
    request: Express.Request,
    _response: Express.Response,
    next: Express.NextFunction,
  ): Promise<void> => {
    const authorization = request.header('authorization');
    if (!authorization?.startsWith('Bearer ')) {
      next(unauthorized());
      return;
    }

    const token = authorization.slice('Bearer '.length).trim();
    if (token.length < 32 || token.length > 100) {
      next(unauthorized());
      return;
    }

    try {
      const [rows] = await pool.execute<SessionRow[]>(
        `SELECT s.staff_user_id AS userId, u.role
         FROM staff_sessions s
         INNER JOIN staff_users u ON u.id = s.staff_user_id
         WHERE s.token_hash = ?
           AND s.revoked_at IS NULL
           AND s.expires_at > CURRENT_TIMESTAMP(3)
           AND u.active = TRUE
         LIMIT 1`,
        [hashToken(token)],
      );
      const session = rows[0];
      if (!session) {
        next(unauthorized());
        return;
      }

      request.auth = { userId: session.userId, role: session.role };
      next();
    } catch (error) {
      next(error);
    }
  };
}
