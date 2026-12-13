// Maakt lib/data/banen_nl.dart uit strokes_gained:
//   - CR/SR/par per tee: lib/services/nederland_banen.dart, aangevuld met
//     lib/services/voorbeeld_banen.dart (o.a. Leeuwenbergh en Heiloo) en
//     tool/extra_banen.json (golfevent.app, via tool/importeer_golfevent.js)
//   - par-voorstel per hole: afstand tee → (knik) → green uit csv/*.csv,
//     met de grenzen van HoleBouwer.derivePar (≤ 200 m par 3, ≤ 430 m par 4).
// SI staat nergens: die vult de beheerder altijd zelf in.
//
// Gebruik: node tool/genereer_banen.js ../strokes_gained
const fs = require('fs');
const path = require('path');
const sg = process.argv[2] || path.join(__dirname, '..', '..', 'strokes_gained');

function leesJson(bestand) {
  const pad = path.join(sg, 'lib/services', bestand);
  if (!fs.existsSync(pad)) return [];
  const bron = fs.readFileSync(pad, 'utf8');
  return JSON.parse(bron.slice(bron.indexOf("'''") + 3, bron.lastIndexOf("'''")));
}
// Ontdubbelen op id; nederland_banen.dart gaat voor.
const lijst = [];
const ids = new Set();
const extraPad = path.join(__dirname, 'extra_banen.json');
const extra = fs.existsSync(extraPad) ? JSON.parse(fs.readFileSync(extraPad, 'utf8')) : [];
for (const b of [...leesJson('nederland_banen.dart'), ...leesJson('voorbeeld_banen.dart'), ...extra]) {
  if (ids.has(b.id)) continue;
  ids.add(b.id);
  lijst.push(b);
}

// CSV's: naam zonder " (NL)" → holes
const csvMap = new Map();
for (const f of fs.readdirSync(path.join(sg, 'csv'))) {
  if (!f.includes('(NL)')) continue;
  const tekst = fs.readFileSync(path.join(sg, 'csv', f), 'utf8');
  const holes = [];
  for (const regel of tekst.split(/\r?\n/)) {
    if (!regel || regel.startsWith('#')) continue;
    const d = regel.split(',').map(Number);
    if (d.length < 5 || isNaN(d[0])) continue;
    holes.push({ nr: d[0], tee: [d[1], d[2]], green: [d[3], d[4]], bocht: d.length >= 7 ? [d[5], d[6]] : null });
  }
  const sleutel = f.replace('.csv', '').replace(' (NL)', '').toLowerCase();
  csvMap.set(sleutel, holes);
}

function afstand(a, b) {
  const R = 6371000, rad = Math.PI / 180;
  const dLat = (b[0] - a[0]) * rad, dLon = (b[1] - a[1]) * rad;
  const h = Math.sin(dLat / 2) ** 2 + Math.cos(a[0] * rad) * Math.cos(b[0] * rad) * Math.sin(dLon / 2) ** 2;
  return 2 * R * Math.asin(Math.sqrt(h));
}
const derivePar = (m) => (m <= 200 ? 3 : m <= 430 ? 4 : 5);
function parsVan(holes) {
  return holes.sort((a, b) => a.nr - b.nr).map((h) => {
    const m = h.bocht ? afstand(h.tee, h.bocht) + afstand(h.bocht, h.green) : afstand(h.tee, h.green);
    return derivePar(m);
  });
}

function parVoorstel(naam) {
  const n = naam.toLowerCase();
  const direct = csvMap.get(n);
  if (direct && direct.length >= 18) return parsVan(direct).slice(0, 18);
  // Lussen: "<baan> <lus1>-<lus2>"
  const m = naam.match(/^(.*) (\S+)-(\S+)$/);
  if (m) {
    const a = csvMap.get(`${m[1]} ${m[2]}`.toLowerCase());
    const b = csvMap.get(`${m[1]} ${m[3]}`.toLowerCase());
    if (a && b && a.length >= 9 && b.length >= 9) return [...parsVan(a).slice(0, 9), ...parsVan(b).slice(0, 9)];
  }
  return null;
}

// Groeperen: "X 18h" / "X 1e 9h" / "X 2e 9h" → baan X; anders de naam zelf.
const banen = new Map();
for (const b of lijst) {
  let naam = b.naam, soort = '18';
  const m = naam.match(/^(.*) (18h|1e 9h|2e 9h)$/);
  if (m) { naam = m[1]; soort = m[2] === '18h' ? '18' : m[2] === '1e 9h' ? 'voor9' : 'achter9'; }
  if (!banen.has(naam)) banen.set(naam, { naam, r18: [], voor9: [], achter9: [] });
  const g = banen.get(naam);
  for (const t of b.tees) g[soort === '18' ? 'r18' : soort].push({ kleur: t.kleur, heren: b.isHeren, cr: t.cr, sr: t.sr, par: t.par });
}

const uit = [];
for (const g of banen.values()) {
  if (!g.r18.length) continue; // alleen 9-holes banen: (nog) niet
  const tees = g.r18.map((t) => {
    const zoek = (l) => l.find((x) => x.kleur === t.kleur && x.heren === t.heren);
    const v = zoek(g.voor9), a = zoek(g.achter9);
    const tee = { kleur: t.kleur, heren: t.heren, cr: t.cr, sr: t.sr, par: t.par };
    if (v) tee.voor9 = { cr: v.cr, sr: v.sr, par: v.par };
    if (a) tee.achter9 = { cr: a.cr, sr: a.sr, par: a.par };
    return tee;
  });
  const par = parVoorstel(g.naam);
  uit.push({ naam: g.naam, tees, ...(par ? { par } : {}) });
}
uit.sort((a, b) => a.naam.localeCompare(b.naam));

const doel = path.join(__dirname, '..', 'lib', 'data', 'banen_nl.dart');
fs.mkdirSync(path.dirname(doel), { recursive: true });
fs.writeFileSync(doel,
  `// GEGENEREERD door tool/genereer_banen.js — niet met de hand aanpassen.\n` +
  `// CR/SR uit strokes_gained (nederland_banen.dart + voorbeeld_banen.dart) en tool/extra_banen.json; "par" = voorstel per hole\n` +
  `// uit de afstanden in de GPS-CSV's. SI staat er bewust niet in.\n` +
  `// ignore_for_file: lines_longer_than_80_chars\n\n` +
  `const kBanenNlJson = r'''\n${JSON.stringify(uit)}\n''';\n`);
console.log(`${uit.length} banen, ${uit.filter((b) => b.par).length} met par-voorstel → ${doel}`);
