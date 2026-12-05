// NOAA's latest surface observation at Cleveland Burke Lakefront Airport, near campus.
const URL = 'https://aviationweather.gov/api/data/metar?ids=KBKL&format=json';
const INTERVAL = 15 * 60 * 1000;
const MAX_AGE = 2 * 60 * 60; // Seconds since the station observed it, including during provider outages.
const COVER = { CLR: 0, SKC: 0, FEW: 20, SCT: 45, BKN: 75, OVC: 100, VV: 100 };

export function weatherStore(env) {
  return env.SHARD.get(env.SHARD.idFromName('cleveland-weather'));
}

function observation(rows, now) {
  const r = Array.isArray(rows) && rows.find(row => row?.icaoId === 'KBKL');
  if (!r || !Number.isInteger(r.obsTime) || r.obsTime * 1000 > now ||
      (r.obsTime + MAX_AGE) * 1000 <= now || !Number.isFinite(r.temp)) return null;
  const cloud = COVER[r.cover];
  const wx = r.wxString || '';
  let code;
  if (wx.includes('TS')) code = 95;
  else if (/SN|SG|PL/.test(wx)) code = wx.includes('+') ? 75 : 73;
  else if (/RA|GR|GS/.test(wx)) code = wx.includes('+') ? 65 : 63;
  else if (wx.includes('DZ')) code = 53;
  else if (/FG|BR/.test(wx)) code = 45;
  else if (cloud !== undefined) code = cloud >= 90 ? 3 : cloud >= 40 ? 2 : cloud > 0 ? 1 : 0;
  else return null;
  return { observed: r.obsTime, current: { temperature_2m: r.temp * 9 / 5 + 32,
    weather_code: code, cloud_cover: cloud ?? 100,
    wind_direction_10m: Number.isFinite(r.wdir) ? r.wdir : null,
    wind_speed_10m: Number.isFinite(r.wspd) ? r.wspd * 1.150779 : null } };
}

function packet(state, now) {
  const reading = state.reading;
  const expires = reading ? reading.observed + MAX_AGE : 0;
  return { t: 'weather', interval: Math.floor(state.attempt / INTERVAL), expires,
    current: now < expires * 1000 ? reading.current : null };
}

export class ClevelandWeather {
  constructor(storage, fetchReading = (url, options) => fetch(url, options)) {
    this.storage = storage;
    this.fetchReading = fetchReading;
    this.pending = null;
  }

  async read(now = Date.now(), scheduled = false) {
    // Joins get the last broadcast. Only the first join can bootstrap the scheduled feed.
    const state = await this.storage.get('cleveland-metar');
    if (this.pending) return this.pending;
    if (state && (!scheduled || now - state.attempt < INTERVAL)) return packet(state, now);
    this.pending = this.refresh(now, state?.reading).finally(() => { this.pending = null; });
    return this.pending;
  }

  async refresh(now, previous) {
    const state = { attempt: now, reading: previous ?? null };
    // Persist the attempt before networking so an eviction or a failed fetch cannot cause a retry storm.
    await this.storage.put('cleveland-metar', state);
    let reading;
    try {
      const response = await this.fetchReading(URL, { signal: AbortSignal.timeout(8000),
        headers: { 'User-Agent': 'CSU-Simulator/1.0 (https://csusimulator.com)', Accept: 'application/json' } });
      if (response.ok) {
        reading = observation(await response.json(), now);
        if (!reading) console.warn('Cleveland weather: no usable KBKL observation');
      } else {
        console.warn('Cleveland weather: NOAA returned HTTP', response.status);
      }
    } catch (error) {
      console.warn('Cleveland weather: NOAA request failed', String(error));
    }
    if (reading && (!previous || reading.observed >= previous.observed)) {
      state.reading = reading;
      await this.storage.put('cleveland-metar', state);
    }
    return packet(state, now);
  }
}
