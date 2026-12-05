-- Ticket, museum admission and concession receipts (life.ticket / life.concession, src/life.mjs). Like food_receipts,
-- the receipt and its player's versioned balance/inventory update commit in the same D1 batch.
CREATE TABLE IF NOT EXISTS life_receipts (
  pid TEXT NOT NULL REFERENCES players(pid),
  order_id TEXT NOT NULL,
  request TEXT NOT NULL,
  receipt TEXT NOT NULL,
  PRIMARY KEY (pid, order_id)
) WITHOUT ROWID;
