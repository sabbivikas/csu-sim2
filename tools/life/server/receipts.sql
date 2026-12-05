CREATE TABLE IF NOT EXISTS life_receipts (
  pid TEXT NOT NULL REFERENCES players(pid),
  order_id TEXT NOT NULL,
  request TEXT NOT NULL,
  receipt TEXT NOT NULL,
  PRIMARY KEY (pid, order_id)
) WITHOUT ROWID;
