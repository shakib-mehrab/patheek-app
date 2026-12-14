// Builds assets/data/dhakaBus.json from the Pathik team's bus list (data-raw/localBusSeed.xlsx)
// + stop coordinates from OpenStreetMap Nominatim (data-raw/geocache.json).
//
// Quality rules:
//  • A stop whose geocode makes a big detour on the routes that use it is treated as wrong and is
//    placed between its neighbours instead (marked approx: true). Same for stops Nominatim never found.
//  • Stops that geocode to the same OSM object, or share a normalised name, are merged.
import fs from 'node:fs';
import { readSheet } from './xlsx.mjs';
import { PINS, FAR_OK } from './stop_pins.mjs';

const geo = JSON.parse(fs.readFileSync('data-raw/geocache.json', 'utf8'));
for (const [n, [lat, lon]] of Object.entries(PINS)) geo[n] = { lat, lon, osm: 'pin/' + n, pinned: true };
const split = s => { const m = (s || '').trim().match(/^(.*?)\s*\((.*)\)\s*$/); return m ? { en: m[1].trim(), bn: m[2].trim() } : { en: (s || '').trim(), bn: '' }; };
const slug = s => s.toLowerCase().replace(/&/g, 'and').replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '');
const normName = s => s.toLowerCase().replace(/\b(moor|mor|more|bus stand|bus stop|stand)\b/g, '').replace(/golshan/g, 'gulshan').replace(/chourasta/g, 'chowrasta').replace(/[^a-z0-9]/g, '');
const hav = (a, b) => { const t = x => x * Math.PI / 180; const dl = t(b.lat - a.lat), dn = t(b.lon - a.lon); return 2 * 6371 * Math.asin(Math.sqrt(Math.sin(dl / 2) ** 2 + Math.cos(t(a.lat)) * Math.cos(t(b.lat)) * Math.sin(dn / 2) ** 2)); };
const to24 = s => { const m = (s || '').match(/(\d{1,2}):(\d{2})\s*(AM|PM)/i); if (!m) return null; let h = +m[1] % 12; if (/pm/i.test(m[3])) h += 12; return `${String(h).padStart(2, '0')}:${m[2]}`; };

const rows = readSheet('data-raw/localBusSeed.xlsx').slice(1).filter(r => r.A);
// ---- stops ----
const stops = new Map(); // canonical id -> stop
const idOfName = new Map(); // listed english name -> canonical id
const byOsm = new Map(), byNorm = new Map();
function stopId(raw) {
  const { en, bn } = split(raw);
  if (!en) return null;
  if (idOfName.has(en)) return idOfName.get(en);
  const g = geo[en];
  let id = (g && byOsm.get(g.osm)) || byNorm.get(normName(en));
  if (!id) {
    id = slug(en);
    while (stops.has(id)) id += '-2';
    stops.set(id, { id, en, bn, lat: g?.lat ?? null, lon: g?.lon ?? null, approx: !g });
    if (g) byOsm.set(g.osm, id);
    byNorm.set(normName(en), id);
  }
  idOfName.set(en, id);
  return id;
}
// ---- buses ----
const buses = [];
const seen = new Set();
for (const r of rows) {
  const { en, bn } = split(r.A);
  let list = (r.G || [r.B, r.C, r.D].join(',')).split(',').map(s => s.trim()).filter(Boolean).map(stopId).filter(Boolean);
  list = list.filter((s, i) => s !== list[i - 1]);
  if (list.length < 2) continue;
  let id = slug(en); while (seen.has(id)) id += '-2'; seen.add(id);
  const hours = (r.E || '').replace(/\s+/g, ' ');
  const [start, end] = [to24(hours.split('&')[0]), to24(hours.split('&')[1])];
  buses.push({ id, en, bn, type: /semi/i.test(r.F || '') ? 'semi' : 'seating', start, end, stops: list });
}
// ---- fix bad / missing coordinates ----
const neighbours = id => {
  const out = [];
  for (const b of buses) b.stops.forEach((s, i) => { if (s === id) out.push([b.stops[i - 1], b.stops[i + 1]]); });
  return out;
};
const good = s => s.lat != null && !s.approx;
let flagged = [];
for (let pass = 0; pass < 3; pass++) {
  for (const s of stops.values()) {
    if (!good(s) || geo[s.en]?.pinned || FAR_OK.has(s.en)) continue;
    let bad = 0, total = 0;
    for (const [p, n] of neighbours(s.id)) {
      const P = p && stops.get(p), N = n && stops.get(n);
      if (!P || !N || !good(P) || !good(N)) continue;
      total++;
      const via = hav(P, s) + hav(s, N), direct = hav(P, N);
      if (via - direct > 3 && via > direct * 2.2) bad++;
    }
    // also: an endpoint/isolated stop more than 12 km from every neighbour is wrong
    const far = neighbours(s.id).flat().filter(Boolean).map(x => stops.get(x)).filter(good).every(x => hav(x, s) > 12);
    if ((total && bad / total > 0.5) || (far && neighbours(s.id).flat().filter(Boolean).length)) { s.approx = true; s.reason = 'detour'; flagged.push(s.en); }
  }
}
// interpolate: average of neighbour midpoints, repeated so chains of unknown stops fill in
for (let it = 0; it < 10; it++) {
  for (const s of stops.values()) {
    if (!s.approx) continue;
    const pts = [];
    for (const [p, n] of neighbours(s.id)) {
      const P = p && stops.get(p), N = n && stops.get(n);
      const ok = x => x && x.lat != null && (!x.approx || x.interp);
      if (ok(P) && ok(N)) pts.push({ lat: (P.lat + N.lat) / 2, lon: (P.lon + N.lon) / 2 });
      else if (ok(P)) pts.push({ lat: P.lat + 0.004, lon: P.lon + 0.004 });
      else if (ok(N)) pts.push({ lat: N.lat - 0.004, lon: N.lon - 0.004 });
    }
    if (pts.length) { s.lat = pts.reduce((a, p) => a + p.lat, 0) / pts.length; s.lon = pts.reduce((a, p) => a + p.lon, 0) / pts.length; s.interp = true; }
  }
}
const unplaced = [...stops.values()].filter(s => s.lat == null).map(s => s.en);
// drop stops we could not place at all (and remove them from bus lists)
for (const b of buses) b.stops = b.stops.filter(id => stops.get(id).lat != null);
const used = new Set(buses.flatMap(b => b.stops));
const out = {
  checkedAt: new Date().toISOString().slice(0, 10),
  fare: { perKm: 2.70, min: 10, roundTo: 1, note: 'BRTA Dhaka metro bus rate, effective 22 Sep 2026 (notification 35.00.0000.020.26.005.16-540)' },
  sources: [
    { name: 'Pathik community bus list', url: 'https://pathik-db6ee.web.app/local-bus', license: 'Pathik' },
    { name: 'OpenStreetMap Nominatim (stop locations)', url: 'https://www.openstreetmap.org/copyright', license: 'ODbL 1.0 — © OpenStreetMap contributors' },
    { name: 'BRTA fare rate', url: 'https://brta.gov.bd/pages/static-pages/6922de89933eb65569e1b600' },
  ],
  stops: [...stops.values()].filter(s => used.has(s.id)).map(s => ({ id: s.id, en: s.en, bn: s.bn, lat: +s.lat.toFixed(6), lon: +s.lon.toFixed(6), ...(s.approx ? { approx: true } : {}) })),
  buses,
};
fs.mkdirSync('assets/data', { recursive: true });
fs.writeFileSync('assets/data/dhakaBus.json', JSON.stringify(out));
console.log('buses', buses.length, 'stops', out.stops.length, 'approx', out.stops.filter(s => s.approx).length, 'unplaced', unplaced);
console.log('flagged as detours:', flagged.join(', '));
const ids = new Set(out.stops.map(s => s.id));
console.log('example ids present:', ['mirpur-10', 'motijheel', 'abdullahpur', 'farmgate', 'gabtoli', 'gulistan', 'mohammadpur', 'jatrabari', 'savar', 'shahbag'].map(i => i + ':' + ids.has(i)).join(' '));
