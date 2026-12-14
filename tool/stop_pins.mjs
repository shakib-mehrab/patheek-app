// Hand-placed coordinates (Pathik team) for well-known stops where the name search picks the wrong
// place (generic names like "Airport", "Mouchak", "Sign Board"). Accurate to a few hundred metres —
// enough for fare estimates. Fix freely: run `node tool/build_bus_data.mjs` afterwards.
export const PINS = {
  'Airport': [23.8513, 90.4086], 'Uttara': [23.8689, 90.4003], 'Mouchak': [23.7469, 90.4129], 'Wireless': [23.7800, 90.4072],
  'Bashundhara': [23.8137, 90.4248], 'Fulbaria': [23.7240, 90.4110], 'Kakali': [23.7935, 90.4010], 'Mogbazar': [23.7489, 90.4045],
  '300 Feet': [23.8200, 90.4600], 'Sign Board': [23.6930, 90.4810], 'Kanchan Bridge': [23.8290, 90.5420], 'Sonargao': [23.7520, 90.3910],
  'Ittefaq Moor': [23.7230, 90.4230], 'Bangladesh Bank': [23.7290, 90.4190], 'Zia Uddyan': [23.7650, 90.3780], 'Sreepur': [24.2000, 90.4800],
  'Hazipara': [23.7550, 90.4200], 'Kadamtali': [23.6880, 90.4370], 'Tejgaon College': [23.7585, 90.3885], 'Khejur Bagan': [23.7600, 90.3840],
  'Palashi': [23.7265, 90.3880], 'TT Para': [23.7220, 90.4300], 'Rupnagar': [23.8230, 90.3540], 'Bangla College': [23.7885, 90.3550],
  'Kawlar': [23.8390, 90.4170],
  // Second pass (Nominatim, checked against route neighbours):
  'Pallabi': [23.82464, 90.36759], 'Proshika Moor': [23.80963, 90.36101], 'Jamgora': [23.93727, 90.28574], 'Adamjee School': [23.79447, 90.39412],
  'Beribadh Tin Rastar Moor': [23.75705, 90.35580], 'Birulia': [23.85181, 90.33880], 'Kuchimura': [23.63571, 90.34411],
};
// Real far-away endpoints (ghats, towns) — never treat them as bad geocodes.
export const FAR_OK = new Set(['Paturia', 'Maowa', 'Barmi', 'Sreepur', 'Konabari', 'Chandra', 'Gazipur Chourasta']);
