-- Orbit vote counter (services/orbit-vote/worker.js): D1, which is SQLite.

-- One row per browser that has voted.
CREATE TABLE IF NOT EXISTS votes (
  voter TEXT PRIMARY KEY,   -- the random code kept in the fan's browser
  orbit TEXT NOT NULL,      -- one of the six orbit ids
  first_at TEXT NOT NULL,   -- when this browser first voted (UTC, ISO 8601)
  updated_at TEXT NOT NULL  -- when it last changed its vote
);
CREATE INDEX IF NOT EXISTS votes_by_orbit ON votes (orbit);

-- A new random salt each day. Each is deleted the next day, with that day's
-- network codes.
CREATE TABLE IF NOT EXISTS salts (
  day TEXT PRIMARY KEY,
  salt TEXT NOT NULL
);

-- New voters per network per day, for the daily cap. The hash is made from
-- the day's salt and the visitor's address; the address itself is never kept.
CREATE TABLE IF NOT EXISTS ip_day (
  hash TEXT NOT NULL,
  day TEXT NOT NULL,
  n INTEGER NOT NULL DEFAULT 0,
  PRIMARY KEY (hash, day)
);
