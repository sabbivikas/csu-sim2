// Copy the account's received message. Neither sender identity nor message
// content in the moderation record comes from editable client text.
export async function reportMessage(db, reporter, sender, now) {
  if (typeof sender !== 'string') return { ok: false, error: 'Choose a conversation' };
  const message = await db
    .prepare(
      `
    SELECT m.value ->> 'at' AS at, m.value ->> 'text' AS text, m.value ->> 'peer' AS sender
    FROM players p, json_each(p.extra,'$.social.mail') m
    WHERE p.pid=? AND (m.value ->> 'peer')=? AND (m.value ->> 'out')=0
    ORDER BY m.key DESC LIMIT 1`,
    )
    .bind(reporter, sender)
    .first();
  if (!message) return { ok: false, error: 'No received message to report' };
  await db
    .prepare(
      'INSERT OR IGNORE INTO chat_reports(reporter,sender,sent_at,reported_at,delivered_text) VALUES(?,?,?,?,?)',
    )
    .bind(reporter, message.sender, message.at, now, message.text)
    .run();
  return { ok: true };
}
