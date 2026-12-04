// College time: same maths as scripts/world/college.gd (see there). cfg = data/college.json.
export const DAYS = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
export function make(cfg) {
  const week_s = cfg.real_days_per_college_week * 86400, day_s = week_s / 7, hour_s = day_s / 24;
  const semester_s = week_s * cfg.weeks_per_semester, month_s = week_s * cfg.weeks_per_month;
  function at(unix) {
    const real = Math.max(0, unix - cfg.epoch_utc);
    const sem = Math.floor(real / semester_s), inSem = real - sem * semester_s;
    const week = Math.floor(inSem / week_s), inWeek = inSem - week * week_s;
    const dow = Math.min(6, Math.max(0, Math.floor(inWeek / day_s)));
    const start = cfg.epoch_utc + sem * semester_s;
    return { semester: sem + 1, week: week + 1, dow, day: DAYS[dow], hour: (inWeek - dow * day_s) / hour_s, semester_start: start, semester_end: start + semester_s };
  }
  const to_unix = (semester, week, dow, hour) => cfg.epoch_utc + (semester - 1) * semester_s + (week - 1) * week_s + dow * day_s + hour * hour_s;
  return { week_s, day_s, hour_s, semester_s, month_s, at, to_unix };
}
