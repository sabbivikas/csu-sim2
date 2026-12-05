// Shifts are generated in Cleveland civil time by the native catalog exporter.
export function officeAllows(data, venueId, officeId, channel, eventId, nowSeconds) {
  const offices = data.venues[venueId]?.box_offices ?? {};
  const office = Object.hasOwn(offices, officeId) && offices[officeId];
  const game = data.events[eventId] ?? data.presales?.[eventId];
  return Boolean(office && office.channel === channel && game?.venue === venueId &&
    nowSeconds < (game.ends ?? game.until) && office.shifts.some(([opens, ends, event]) =>
      opens <= nowSeconds && nowSeconds < ends && (venueId !== 'rocket' || event === eventId ||
        (game.date && data.events[event]?.date === game.date))));
}
