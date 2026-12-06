-- Moderators can review delivered messages even after a player blocks the sender.
CREATE TABLE IF NOT EXISTS chat_reports (
  reporter TEXT NOT NULL,
  sender TEXT NOT NULL,
  sent_at INTEGER NOT NULL,
  reported_at INTEGER NOT NULL,
  delivered_text TEXT NOT NULL,
  PRIMARY KEY (reporter, sender, sent_at)
);
