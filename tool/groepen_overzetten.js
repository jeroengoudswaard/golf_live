// Zet de gegevens van vóór de groepen (v1.1) over naar één groep.
//
// Oud (hoogste niveau)          → nieuw
//   golfToegang/{email}         → golfGroepen/{groep}/toegang/{email} (+ veld email)
//   golfLeden/{lidId}           → golfGroepen/{groep}/leden/{lidId}
//   golfInstellingen/groep      → golfGroepen/{groep}/instellingen/groep
//   golfRondes/{id}(/scores/*)  → golfGroepen/{groep}/rondes/{id}(/scores/*)
//   golfBanen/{id}              → blijft staan, krijgt veld groep
//
// Kopieert alleen; de oude documenten blijven staan (opruimen is een aparte
// stap, pas als iedereen de nieuwe app heeft). Nogmaals draaien overschrijft
// de kopie met de oude stand: draai het dus niet meer nadat er in de nieuwe
// groep gespeeld is.
//
//   node tool/groepen_overzetten.js --naam "Vrijdaggroep"              # proef: alleen tellen
//   node tool/groepen_overzetten.js --naam "Vrijdaggroep" --schrijf    # echt overzetten
//   … --emulator   tegen de emulator (127.0.0.1:8080) in plaats van live
//   … --id vrijdag  zelf de groeps-id kiezen (standaard afgeleid van de naam)
//
// Live gebruikt het token van de Firebase CLI (firebase login), zoals
// tool/rules_samenvoegen.js.
const fs = require('fs');
const path = require('path');
const os = require('os');

const PROJECT = 'strokes-gained-91d78';
const arg = (n) => { const i = process.argv.indexOf(n); return i < 0 ? null : process.argv[i + 1]; };
const vlag = (n) => process.argv.includes(n);
const NAAM = arg('--naam');
const EMULATOR = vlag('--emulator');
const SCHRIJF = vlag('--schrijf');
if (!NAAM || !NAAM.trim()) {
  console.error('Gebruik: node tool/groepen_overzetten.js --naam "Naam van de groep" [--schrijf] [--emulator] [--id id]');
  process.exit(1);
}
const ID = arg('--id') || NAAM.toLowerCase().normalize('NFD').replace(/[̀-ͯ]/g, '')
  .replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '') || 'groep';

const HOST = EMULATOR ? 'http://127.0.0.1:8080' : 'https://firestore.googleapis.com';
const ROOT = `projects/${PROJECT}/databases/(default)/documents`;

function leesTokens() {
  const cfg = JSON.parse(fs.readFileSync(
    path.join(os.homedir(), '.config', 'configstore', 'firebase-tools.json'), 'utf8'));
  return cfg.tokens || {};
}
async function token() {
  if (EMULATOR) return 'owner';
  let t = leesTokens();
  if (t.expires_at > Date.now() + 60000) return t.access_token;
  require('child_process').execSync('firebase projects:list --json', { stdio: 'ignore', shell: true });
  t = leesTokens();
  if (!t.access_token || !(t.expires_at > Date.now())) {
    throw new Error('Geen token: draai eerst `firebase login`.');
  }
  return t.access_token;
}

let TOKEN;
async function api(url, opties = {}) {
  const r = await fetch(url, {
    ...opties,
    headers: { Authorization: `Bearer ${TOKEN}`, 'Content-Type': 'application/json' },
  });
  const j = await r.json().catch(() => ({}));
  if (!r.ok) throw new Error(`${r.status} ${url}: ${JSON.stringify(j).slice(0, 300)}`);
  return j;
}

// Alle documenten van een collectie (met paginering).
async function lijst(pad) {
  const docs = [];
  let pagina = '';
  do {
    const j = await api(`${HOST}/v1/${ROOT}/${pad}?pageSize=300${pagina ? `&pageToken=${pagina}` : ''}`);
    docs.push(...(j.documents || []));
    pagina = j.nextPageToken || '';
  } while (pagina);
  return docs;
}
const id = (doc) => doc.name.split('/').pop();

(async () => {
  TOKEN = await token();
  const G = `golfGroepen/${ID}`;
  const writes = [];
  const zet = (pad, fields) => writes.push({ update: { name: `${ROOT}/${pad}`, fields } });

  const bestaat = await api(`${HOST}/v1/${ROOT}/${G}`).then(() => true).catch(() => false);
  if (bestaat) {
    console.error(`${G} bestaat al. Kies een andere --id of naam; er is niets gewijzigd.`);
    process.exit(1);
  }

  const toegang = await lijst('golfToegang');
  const hoofd = toegang.find((d) => d.fields?.hoofdbeheerder?.booleanValue === true);
  if (!hoofd) throw new Error('Geen hoofdbeheerder in golfToegang: niets gewijzigd.');
  zet(G, { naam: { stringValue: NAAM.trim() }, maker: { stringValue: id(hoofd) } });
  for (const d of toegang) {
    zet(`${G}/toegang/${id(d)}`, { ...d.fields, email: { stringValue: id(d) } });
  }
  const leden = await lijst('golfLeden');
  for (const d of leden) zet(`${G}/leden/${id(d)}`, d.fields || {});
  const inst = await lijst('golfInstellingen');
  for (const d of inst) zet(`${G}/instellingen/${id(d)}`, d.fields || {});
  const rondes = await lijst('golfRondes');
  let scores = 0;
  for (const d of rondes) {
    zet(`${G}/rondes/${id(d)}`, d.fields || {});
    for (const s of await lijst(`golfRondes/${id(d)}/scores`)) {
      zet(`${G}/rondes/${id(d)}/scores/${id(s)}`, s.fields || {});
      scores++;
    }
  }
  const banen = await lijst('golfBanen');
  for (const d of banen) {
    writes.push({
      update: { name: d.name, fields: { groep: { stringValue: ID } } },
      updateMask: { fieldPaths: ['groep'] },
    });
  }

  console.log(`${EMULATOR ? 'Emulator' : 'LIVE'} → ${G} "${NAAM.trim()}" (hoofdbeheerder ${id(hoofd)})`);
  console.log(`  toegang ${toegang.length}, leden ${leden.length}, instellingen ${inst.length}, `
    + `rondes ${rondes.length}, scores ${scores}, banen gestempeld ${banen.length}`);
  if (!SCHRIJF) {
    console.log('Proef: niets geschreven. Voeg --schrijf toe om over te zetten.');
    return;
  }
  for (let i = 0; i < writes.length; i += 400) {
    await api(`${HOST}/v1/${ROOT}:commit`, {
      method: 'POST',
      body: JSON.stringify({ writes: writes.slice(i, i + 400) }),
    });
  }
  console.log(`Klaar: ${writes.length} schrijfacties. De oude documenten staan er nog.`);
})().catch((e) => { console.error(e.message); process.exit(1); });
