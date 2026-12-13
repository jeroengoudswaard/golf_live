// Firestore rules samenvoegen voor project strokes-gained-91d78.
//
// Het project heeft één set rules (ook Strokes Gained en Gym Tracker). Dit
// script haalt de LIVE rules op, vervangt (of voegt toe) het blok tussen
// "── Golf Live" en "── einde Golf Live" door firestore_golf.rules en schrijft
// het geheel naar build/firestore.rules. Met --publiceer wordt dat geheel
// gepubliceerd. Gebruikt het token van de Firebase CLI (firebase login).
//
//   node tool/rules_samenvoegen.js              # alleen samenvoegen
//   node tool/rules_samenvoegen.js --publiceer  # samenvoegen en publiceren
const fs = require('fs');
const path = require('path');
const os = require('os');

const PROJECT = 'strokes-gained-91d78';
const API = 'https://firebaserules.googleapis.com/v1';

function leesTokens() {
  const cfg = JSON.parse(fs.readFileSync(
    path.join(os.homedir(), '.config', 'configstore', 'firebase-tools.json'), 'utf8'));
  return cfg.tokens || {};
}

async function token() {
  let t = leesTokens();
  if (t.expires_at > Date.now() + 60000) return t.access_token;
  // Verlopen: een willekeurig CLI-commando laat de Firebase CLI het token
  // vernieuwen (zo staat er geen client-sleutel in deze repo).
  require('child_process').execSync('firebase projects:list --json', { stdio: 'ignore', shell: true });
  t = leesTokens();
  if (!t.access_token || !(t.expires_at > Date.now())) {
    throw new Error('Geen token: draai eerst `firebase login`.');
  }
  return t.access_token;
}

// Gedeelde regel van Strokes Gained en Gym Tracker (alleen Google-inlog):
// sinds Golf Live e-mail/wachtwoord toelaat, eist users/{uid} een bevestigd
// adres, zodat een los aangemaakt wachtwoord-account daar niets kan opslaan.
const USERS_OUD = 'allow read, write: if request.auth != null && request.auth.uid == uid;';
const USERS_NIEUW = 'allow read, write: if request.auth != null && request.auth.uid == uid\n'
  + '        && request.auth.token.email_verified == true;';
function usersBevestigd(rules) {
  if (rules.includes(USERS_OUD)) {
    console.log('users/{uid}: eis bevestigd e-mailadres toegevoegd');
    return rules.replace(USERS_OUD, USERS_NIEUW);
  }
  return rules;
}

function voegSamen(live, golf) {
  const begin = live.indexOf('// ── Golf Live');
  const eind = live.indexOf('// ── einde Golf Live');
  if (begin >= 0 && eind > begin) {
    const regelBegin = live.lastIndexOf('\n', begin) + 1;
    const regelEind = live.indexOf('\n', eind) + 1;
    return live.slice(0, regelBegin) + golf.trimEnd() + '\n' + live.slice(regelEind);
  }
  // Nieuw: vóór de sluitende } van `match /databases/{database}/documents`.
  const m = live.match(/match\s+\/databases\/\{database\}\/documents\s*\{/);
  if (!m) throw new Error('Geen documents-match gevonden in de live rules.');
  let diepte = 0;
  for (let i = m.index + m[0].length - 1; i < live.length; i++) {
    if (live[i] === '{') diepte++;
    if (live[i] === '}') {
      diepte--;
      if (diepte === 0) {
        const regelBegin = live.lastIndexOf('\n', i) + 1;
        return live.slice(0, regelBegin) + '\n' + golf.trimEnd() + '\n' + live.slice(regelBegin);
      }
    }
  }
  throw new Error('Haakjes kloppen niet in de live rules.');
}

(async () => {
  const publiceer = process.argv.includes('--publiceer');
  const h = { Authorization: 'Bearer ' + (await token()), 'Content-Type': 'application/json' };
  const release = await (await fetch(`${API}/projects/${PROJECT}/releases/cloud.firestore`, { headers: h })).json();
  const ruleset = await (await fetch(`${API}/${release.rulesetName}`, { headers: h })).json();
  const live = ruleset.source.files[0].content;
  const golf = fs.readFileSync(path.join(__dirname, '..', 'firestore_golf.rules'), 'utf8');
  const samen = usersBevestigd(voegSamen(live, golf));
  const uit = path.join(__dirname, '..', 'build', 'firestore.rules');
  fs.mkdirSync(path.dirname(uit), { recursive: true });
  fs.writeFileSync(path.join(path.dirname(uit), 'firestore.live.rules'), live);
  fs.writeFileSync(uit, samen);
  console.log(`Live ruleset: ${release.rulesetName}`);
  console.log(`Samengevoegd: ${uit}`);
  if (!publiceer) return;

  const nieuw = await (await fetch(`${API}/projects/${PROJECT}/rulesets`, {
    method: 'POST', headers: h,
    body: JSON.stringify({ source: { files: [{ name: 'firestore.rules', content: samen }] } }),
  })).json();
  if (!nieuw.name) { console.error(JSON.stringify(nieuw, null, 2)); process.exit(1); }
  const r = await (await fetch(`${API}/projects/${PROJECT}/releases/cloud.firestore`, {
    method: 'PATCH', headers: h,
    body: JSON.stringify({ release: { name: `projects/${PROJECT}/releases/cloud.firestore`, rulesetName: nieuw.name } }),
  })).json();
  if (!r.rulesetName) { console.error(JSON.stringify(r, null, 2)); process.exit(1); }
  console.log(`Gepubliceerd: ${r.rulesetName} (vorige: ${release.rulesetName})`);
})().catch((e) => { console.error(e.message); process.exit(1); });
