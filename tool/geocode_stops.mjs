// Geocodes every bus stop name via OpenStreetMap Nominatim (1 req/s, cached in data-raw/geocache.json).
import fs from 'node:fs';
import { readSheet } from './xlsx.mjs';

const CACHE = 'data-raw/geocache.json';
const cache = fs.existsSync(CACHE) ? JSON.parse(fs.readFileSync(CACHE, 'utf8')) : {};
const split = s => { const m = (s || '').trim().match(/^(.*?)\s*\((.*)\)\s*$/); return m ? { en: m[1].trim(), bn: m[2].trim() } : { en: (s || '').trim(), bn: '' }; };
const rows = readSheet('data-raw/localBusSeed.xlsx').slice(1);
const names = new Set();
for (const r of rows) for (const s of [r.B, ...(r.G || '').split(','), r.D]) { const x = split(s); if (x.en) names.add(x.en); }
const VIEWBOX = '90.15,24.15,90.65,23.55'; // greater Dhaka incl. Savar, Gazipur, Narayanganj
const sleep = ms => new Promise(r => setTimeout(r, ms));
async function q(text) {
  const u = `https://nominatim.openstreetmap.org/search?format=jsonv2&limit=5&countrycodes=bd&bounded=1&viewbox=${VIEWBOX}&q=${encodeURIComponent(text)}`;
  const res = await fetch(u, { headers: { 'User-Agent': 'patheek-app data builder (github.com/shakib-mehrab/patheek-app)', 'Accept-Language': 'en' } });
  if (!res.ok) throw new Error(res.status + ' ' + text);
  return res.json();
}
let done = 0;
for (const n of names) {
  if (cache[n] !== undefined) continue;
  let hits = [];
  for (const t of [`${n} bus stop`, n]) {
    try { hits = await q(t); } catch (e) { console.error(e.message); await sleep(5000); }
    await sleep(1100);
    if (hits.length) break;
  }
  const pick = hits.find(h => h.type === 'bus_stop' || h.category === 'highway') || hits[0];
  cache[n] = pick ? { lat: +(+pick.lat).toFixed(6), lon: +(+pick.lon).toFixed(6), osm: `${pick.osm_type}/${pick.osm_id}`, label: pick.display_name.split(',').slice(0, 3).join(','), kind: `${pick.category}/${pick.type}` } : null;
  fs.writeFileSync(CACHE, JSON.stringify(cache, null, 1));
  if (++done % 20 === 0) console.log(done, 'geocoded');
}
const miss = [...names].filter(n => !cache[n]);
console.log('total', names.size, 'missing', miss.length, JSON.stringify(miss));
