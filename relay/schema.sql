-- D1 "csu-game" schema (overnight build, 4 Dec 2026). Includes migrations through 0004_chat_reports.sql.
-- Money is integer cents. Times are unix seconds (UTC). JSON columns hold each domain's sub-dictionary.
CREATE TABLE IF NOT EXISTS players (
  num       INTEGER PRIMARY KEY AUTOINCREMENT,   -- the numeric id other players see in join / snap
  pid       TEXT NOT NULL UNIQUE,                -- account id ("g" + 12 base32), the economy's pid
  name      TEXT NOT NULL DEFAULT '',
  look      TEXT NOT NULL DEFAULT '{}',
  origin    TEXT NOT NULL DEFAULT '',
  money     INTEGER NOT NULL DEFAULT 0,
  created   INTEGER NOT NULL,
  lease     TEXT NOT NULL DEFAULT '',
  housing   TEXT NOT NULL DEFAULT '{}',
  jobs      TEXT NOT NULL DEFAULT '{}',
  school    TEXT NOT NULL DEFAULT '{}',
  ledger    TEXT NOT NULL DEFAULT '[]',
  extra     TEXT NOT NULL DEFAULT '{}',          -- any other Player field a rules module adds
  ver       INTEGER NOT NULL DEFAULT 0,          -- optimistic concurrency (trigger below)
  last_tick INTEGER NOT NULL DEFAULT 0,
  last_seen INTEGER NOT NULL DEFAULT 0
);
CREATE INDEX IF NOT EXISTS players_name ON players(name);

-- Device keys: SHA-256 of each device's secret key (a new device gets its own key after recovery).
CREATE TABLE IF NOT EXISTS keys (
  key_hash TEXT PRIMARY KEY,
  pid      TEXT NOT NULL,
  created  INTEGER NOT NULL
);
CREATE INDEX IF NOT EXISTS keys_pid ON keys(pid);

-- Recovery codes: SHA-256 of the normalised code (100 random bits), shown once at creation.
CREATE TABLE IF NOT EXISTS recovery (
  code_hash TEXT PRIMARY KEY,
  pid       TEXT NOT NULL,
  created   INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS units (
  id       TEXT PRIMARY KEY,
  building TEXT NOT NULL DEFAULT '',
  data     TEXT NOT NULL DEFAULT '{}',
  ver      INTEGER NOT NULL DEFAULT 0
);
CREATE INDEX IF NOT EXISTS units_building ON units(building);

CREATE TABLE IF NOT EXISTS groups (
  id    TEXT PRIMARY KEY,
  code  TEXT NOT NULL DEFAULT '',
  data  TEXT NOT NULL DEFAULT '{}',
  ver   INTEGER NOT NULL DEFAULT 0
);
CREATE INDEX IF NOT EXISTS groups_code ON groups(code);

-- Events for players who were offline when they happened; delivered (and deleted) when they connect.
CREATE TABLE IF NOT EXISTS inbox (
  id   INTEGER PRIMARY KEY AUTOINCREMENT,
  pid  TEXT NOT NULL,
  at   INTEGER NOT NULL,
  kind TEXT NOT NULL,
  text TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS inbox_pid ON inbox(pid);

-- A row may only be written by someone who read its current version: every UPDATE must set ver = old ver + 1.
CREATE TRIGGER IF NOT EXISTS players_ver BEFORE UPDATE ON players WHEN NEW.ver != OLD.ver + 1
BEGIN SELECT RAISE(ABORT, 'conflict'); END;
CREATE TRIGGER IF NOT EXISTS units_ver BEFORE UPDATE ON units WHEN NEW.ver != OLD.ver + 1
BEGIN SELECT RAISE(ABORT, 'conflict'); END;
CREATE TRIGGER IF NOT EXISTS groups_ver BEFORE UPDATE ON groups WHEN NEW.ver != OLD.ver + 1
BEGIN SELECT RAISE(ABORT, 'conflict'); END;

-- The receipt and its player's versioned balance/inventory update commit in the same D1 batch.
CREATE TABLE IF NOT EXISTS food_receipts (
  pid TEXT NOT NULL REFERENCES players(pid),
  order_id TEXT NOT NULL,
  request TEXT NOT NULL,
  receipt TEXT NOT NULL,
  PRIMARY KEY (pid, order_id)
) WITHOUT ROWID;

-- 0003: ticket, museum admission and concession receipts (src/life.mjs).
CREATE TABLE IF NOT EXISTS life_receipts (
  pid TEXT NOT NULL REFERENCES players(pid),
  order_id TEXT NOT NULL,
  request TEXT NOT NULL,
  receipt TEXT NOT NULL,
  PRIMARY KEY (pid, order_id)
) WITHOUT ROWID;

-- Moderators can review delivered messages even after a player blocks the sender.
CREATE TABLE IF NOT EXISTS chat_reports (
  reporter TEXT NOT NULL,
  sender TEXT NOT NULL,
  sent_at INTEGER NOT NULL,
  reported_at INTEGER NOT NULL,
  delivered_text TEXT NOT NULL,
  PRIMARY KEY (reporter, sender, sent_at)
);
