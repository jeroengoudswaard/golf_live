// Neemt banen over uit een export van golfevent.app (golfevent_nl_banen.json)
// en zet ze in tool/extra_banen.json, in het formaat van strokes_gained
// (nederland_banen.dart). genereer_banen.js leest dat bestand mee.
// Alleen de banen die je noemt (deel van de naam, hoofdletters maken niet uit).
//
//   node tool/importeer_golfevent.js "<pad>/golfevent_nl_banen.json" zeegersloot
const fs = require('fs');
const path = require('path');

const [bron, ...filters] = process.argv.slice(2);
if (!bron || !filters.length) {
  console.error('Gebruik: node tool/importeer_golfevent.js <json> <naam> [<naam> …]');
  process.exit(1);
}
const data = JSON.parse(fs.readFileSync(bron, 'utf8'));
const doel = path.join(__dirname, 'extra_banen.json');
const extra = fs.existsSync(doel) ? JSON.parse(fs.readFileSync(doel, 'utf8')) : [];
const opId = new Map(extra.map((b) => [b.id, b]));

// "Golfclub Zeegersloot Griend-Heuvel" → "Zeegersloot Griend-Heuvel"
const naamVan = (c) => c.replace(/^(Golfclub|Golfbaan|Golf ?& ?Country ?Club|Golfpark|Golf) /i, '').trim();
const soortVan = (lus) =>
  /^18 holes$/i.test(lus) ? '18h' : /1e 9/i.test(lus) ? '1e 9h' : /2e 9/i.test(lus) ? '2e 9h' : null;
const idVan = (s) => s.toLowerCase().normalize('NFD').replace(/[\u0300-\u036f]/g, '')
  .replace(/[^a-z0-9]+/g, '_').replace(/^_|_$/g, '');

let n = 0;
for (const c of data.courses) {
  if (!filters.some((f) => c.course.toLowerCase().includes(f.toLowerCase()))) continue;
  const naam = naamVan(c.course);
  for (const lus of c.loops) {
    const soort = soortVan(lus.name);
    if (!soort) { console.warn(`Overgeslagen: ${c.course} / ${lus.name}`); continue; }
    for (const heren of [true, false]) {
      const tees = lus.tees.filter((t) => (t.gender === 'heren') === heren)
        .map((t) => ({ kleur: t.tee, cr: t.cr, sr: t.sr, par: lus.par }));
      if (!tees.length) continue;
      const id = `${idVan(naam)}_${idVan(soort)}_${heren ? 'h' : 'd'}`;
      opId.set(id, { id, naam: `${naam} ${soort}`, isHeren: heren, tees });
      n++;
    }
  }
  console.log(`${c.course} → ${naam} (${c.loops.length} lussen)`);
}
const lijst = [...opId.values()].sort((a, b) =>
  a.naam.localeCompare(b.naam) || Number(b.isHeren) - Number(a.isHeren));
fs.writeFileSync(doel, JSON.stringify(lijst, null, 1) + '\n');
console.log(`${n} regels bijgewerkt; ${lijst.length} in ${doel}`);
console.log(`Bron: ${data.source} (${data.retrieved})`);
