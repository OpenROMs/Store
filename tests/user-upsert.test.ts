import { test } from 'node:test';
import assert from 'node:assert/strict';
import { DatabaseSync } from 'node:sqlite';

import type { D1Database } from '@cloudflare/workers-types';
import { upsertUser } from '../src/lib/users.ts';

/**
 * The remote D1 can lag behind the migrations. This schema is the one the
 * callback was hitting in production: it has no `profile_customized` column.
 */
const LEGACY_USERS = `
  CREATE TABLE users (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    github_id TEXT UNIQUE NOT NULL,
    github_username TEXT NOT NULL,
    name TEXT,
    avatar_url TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
  );
`;

const MIGRATED_USERS = `
  CREATE TABLE users (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    github_id TEXT UNIQUE NOT NULL,
    github_username TEXT NOT NULL,
    name TEXT,
    avatar_url TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    profile_customized INTEGER NOT NULL DEFAULT 0
  );
`;

const GITHUB = {
  id: 193546948,
  login: 'ClausValcaTD',
  name: 'Claus Valca',
  avatar_url: 'https://avatars.githubusercontent.com/u/193546948?v=4',
};

function testD1(schema: string) {
  const db = new DatabaseSync(':memory:');
  db.exec(schema);

  const d1 = {
    prepare(sql: string) {
      const statement = db.prepare(sql);
      return {
        bind(...params: unknown[]) {
          return {
            async first<T>() {
              return (statement.get(...params) ?? null) as T | null;
            },
          };
        },
      };
    },
  } as unknown as D1Database;

  return { db, d1 };
}

test('login upsert succeeds when migration 0004 has not run yet', async () => {
  const { db, d1 } = testD1(LEGACY_USERS);
  db.prepare(
    'INSERT INTO users (github_id, github_username, name, avatar_url) VALUES (?, ?, ?, ?)',
  ).run('193546948', 'old-name', 'Old Name', 'https://example.com/old.png');

  const row = await upsertUser(d1, GITHUB);

  assert.equal(row.github_id, '193546948');
  assert.equal(row.github_username, 'ClausValcaTD');
  assert.equal(row.name, 'Claus Valca');
  assert.equal(row.avatar_url, GITHUB.avatar_url);
});

test('login upsert creates a new account on the legacy schema', async () => {
  const { db, d1 } = testD1(LEGACY_USERS);

  const row = await upsertUser(d1, GITHUB);
  const count = db.prepare('SELECT COUNT(*) AS n FROM users').get() as { n: number };

  assert.equal(row.github_id, '193546948');
  assert.equal(count.n, 1);
});

test('login upsert refreshes GitHub fields when the profile is not customized', async () => {
  const { db, d1 } = testD1(MIGRATED_USERS);
  db.prepare(
    `INSERT INTO users
       (github_id, github_username, name, avatar_url, profile_customized)
     VALUES (?, ?, ?, ?, 0)`,
  ).run('193546948', 'old-name', 'Old Name', 'https://example.com/old.png');

  const row = await upsertUser(d1, GITHUB);

  assert.equal(row.github_username, 'ClausValcaTD');
  assert.equal(row.name, 'Claus Valca');
  assert.equal(row.avatar_url, GITHUB.avatar_url);
});

test('login upsert keeps a customized name and avatar', async () => {
  const { db, d1 } = testD1(MIGRATED_USERS);
  db.prepare(
    `INSERT INTO users
       (github_id, github_username, name, avatar_url, profile_customized)
     VALUES (?, ?, ?, ?, 1)`,
  ).run('193546948', 'old-name', 'Custom Name', 'data:image/webp;base64,AAAA');

  const row = await upsertUser(d1, GITHUB);

  assert.equal(row.github_username, 'ClausValcaTD');
  assert.equal(row.name, 'Custom Name');
  assert.equal(row.avatar_url, 'data:image/webp;base64,AAAA');
});
