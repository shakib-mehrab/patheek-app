// Second pass for stops Nominatim couldn't find by their listed spelling: try known alternative names.
import fs from 'node:fs';
const CACHE = 'data-raw/geocache.json';
const cache = JSON.parse(fs.readFileSync(CACHE, 'utf8'));
export const ALIASES = {
  'ECB Square': ['ECB Chattar', 'ECB Chottor'], 'Madhya Badda': ['Middle Badda', 'Moddho Badda'], 'Zia Uddyan': ['Chandrima Udyan', 'Zia Udyan'],
  'Golshan 1': ['Gulshan 1', 'Gulshan Circle 1'], 'Matsya Bhaban': ['Matshya Bhaban', 'Motsho Bhaban'], 'Gazipur Chourasta': ['Gazipur Chowrasta', 'Joydebpur Chowrasta'],
  'Duairipara': ['Duaripara'], 'Proshika Moor': ['Proshika Mor', 'Proshika'], 'Asulia Bazar': ['Ashulia Bazar', 'Ashulia'], 'Chiriyakhana': ['Dhaka Zoo', 'National Zoo'],
  'Malibaag Moor': ['Malibagh Mor', 'Malibagh'], 'Dainik Bangla Moor': ['Dainik Bangla Mor', 'Dainik Bangla'], 'Sayapabad': ['Sayedabad'], 'Maowa': ['Mawa Ghat', 'Mawa'],
  'Dia Bari': ['Diabari'], 'Sonargao': ['Pan Pacific Sonargaon', 'Sonargaon Crossing'], 'Songsod Bhaban': ['Jatiya Sangsad Bhaban', 'National Parliament House'],
  'Kanchan Bridge': ['Kanchan Bridge Rupganj', 'Kanchan'], 'Nila Market': ['Nila Market Purbachal'], 'Kuril Chourasta': ['Kuril Chowrasta', 'Kuril Bishwa Road'],
  'Jakir Hossain Road': ['Zakir Hossain Road'], 'Panthopoth': ['Panthapath'], 'Janapoth Moor': ['Janapath Mor', 'Jonopoth'], 'Khilgaon Khidmah Hospital': ['Khidmah Hospital'],
  'Narsinghapur': ['Narasinghapur', 'Narsinghapur Ashulia'], 'Surabari': ['Surabari Kashimpur'], 'Kazla': ['Kajla', 'Kazla Jatrabari'], 'Ittefaq Moor': ['Ittefaq Mor', 'Ittefaq Bhaban'],
  'Paturia': ['Paturia Ghat'], 'Chalantika Mor': ['Chalantika'], 'Barmi': ['Barmi Bazar', 'Barmi Sreepur'], 'Kuchimura': ['Kuchimura Mohammadpur'], 'Jarun': ['Jarun Konabari'],
};
const VIEWBOX = '89.70,24.40,90.80,23.30'; // wider: Paturia, Barmi, Mawa
const sleep = ms => new Promise(r => setTimeout(r, ms));
for (const [name, alts] of Object.entries(ALIASES)) {
  if (cache[name]) continue;
  for (const a of alts) {
    const u = `https://nominatim.openstreetmap.org/search?format=jsonv2&limit=3&countrycodes=bd&bounded=1&viewbox=${VIEWBOX}&q=${encodeURIComponent(a)}`;
    const hits = await fetch(u, { headers: { 'User-Agent': 'patheek-app data builder (github.com/shakib-mehrab/patheek-app)', 'Accept-Language': 'en' } }).then(r => r.json()).catch(() => []);
    await sleep(1100);
    if (hits.length) { const h = hits[0]; cache[name] = { lat: +(+h.lat).toFixed(6), lon: +(+h.lon).toFixed(6), osm: `${h.osm_type}/${h.osm_id}`, label: h.display_name.split(',').slice(0, 3).join(','), kind: `${h.category}/${h.type}`, alias: a }; break; }
  }
  console.log(name, '→', cache[name] ? cache[name].label : 'still missing');
}
fs.writeFileSync(CACHE, JSON.stringify(cache, null, 1));
