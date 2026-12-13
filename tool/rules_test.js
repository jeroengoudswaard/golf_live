// Test de Firestore rules tegen de emulator (firebase emulators:start
// --only firestore,auth, met build/firestore.rules uit rules_samenvoegen.js).
//
//   node tool/rules_test.js
const P = process.env.PROJECT || 'strokes-gained-91d78';
const BASE = `http://127.0.0.1:8080/v1/projects/${P}/databases/(default)/documents`;

// '!' voor het adres = onbevestigd wachtwoord-account.
function jwt(wie) {
  const onbevestigd = wie.startsWith('!');
  const email = onbevestigd ? wie.slice(1) : wie;
  const b = (o) => Buffer.from(JSON.stringify(o)).toString('base64url');
  const nu = Math.floor(Date.now() / 1000);
  return `${b({ alg: 'none', typ: 'JWT' })}.${b({
    iss: `https://securetoken.google.com/${P}`, aud: P, sub: email, user_id: email,
    email, email_verified: !onbevestigd, iat: nu, exp: nu + 3600, auth_time: nu,
    firebase: { sign_in_provider: onbevestigd ? 'password' : 'google.com', identities: {} },
  })}.`;
}

function waarde(v) {
  if (v === null) return { nullValue: null };
  if (typeof v === 'boolean') return { booleanValue: v };
  if (typeof v === 'number') return Number.isInteger(v) ? { integerValue: String(v) } : { doubleValue: v };
  if (typeof v === 'string') return { stringValue: v };
  if (Array.isArray(v)) return { arrayValue: { values: v.map(waarde) } };
  return { mapValue: { fields: velden(v) } };
}
const velden = (o) => Object.fromEntries(Object.entries(o).map(([k, v]) => [k, waarde(v)]));
const naam = (pad) => `projects/${P}/databases/(default)/documents/${pad}`;

async function commit(wie, writes) {
  const r = await fetch(`${BASE}:commit`, {
    method: 'POST',
    headers: { Authorization: `Bearer ${wie === 'owner' ? 'owner' : jwt(wie)}`, 'Content-Type': 'application/json' },
    body: JSON.stringify({ writes }),
  });
  return r.status === 200;
}
const zet = (pad, data) => ({ update: { name: naam(pad), fields: velden(data) } });
const wijzig = (pad, data, paden) => ({
  update: { name: naam(pad), fields: velden(data) },
  updateMask: { fieldPaths: paden },
  currentDocument: { exists: true },
});
const weg = (pad) => ({ delete: naam(pad) });
async function lees(wie, pad) {
  const r = await fetch(`${BASE}/${pad}`, { headers: { Authorization: `Bearer ${jwt(wie)}` } });
  return r.status === 200 || r.status === 404;
}

let fouten = 0;
async function verwacht(omschrijving, belofte, ok) {
  const r = await belofte;
  const goed = r === ok;
  if (!goed) fouten++;
  console.log(`${goed ? '✓' : '✗'} ${omschrijving} (${ok ? 'mag' : 'mag niet'})`);
}

(async () => {
  await fetch(`${BASE}`, { method: 'DELETE', headers: { Authorization: 'Bearer owner' } })
    .catch(() => {});
  await fetch(`http://127.0.0.1:8080/emulator/v1/projects/${P}/databases/(default)/documents`, { method: 'DELETE' });

  const J = 'jeroen@test.nl', M = 'mark@test.nl', K = 'kees@test.nl', S = 'sanne@test.nl', T = 'tom@test.nl', X = 'vreemd@test.nl';
  await commit('owner', [
    zet(`golfToegang/${J}`, { lidId: 'j', beheerder: true, hoofdbeheerder: true }),
    zet(`golfToegang/${M}`, { lidId: 'm', beheerder: true }),
    zet(`golfToegang/${K}`, { lidId: 'k', beheerder: false }),
    zet(`golfToegang/${S}`, { lidId: 's', beheerder: false }),
    zet(`golfToegang/${T}`, { lidId: 't', beheerder: false }),
    zet('golfLeden/j', { naam: 'Jeroen', handicapIndex: 18.4, geslacht: 'm', standaardTee: 'geel' }),
    zet('golfLeden/k', { naam: 'Kees', handicapIndex: 27.5, geslacht: 'm', standaardTee: 'geel' }),
  ]);

  console.log('— Toegang en lezen');
  await verwacht('niet-lid leest leden', lees(X, 'golfLeden/j'), false);
  await verwacht('niet-lid leest eigen toegang', lees(X, `golfToegang/${X}`), false);
  await verwacht('lid leest leden', lees(K, 'golfLeden/j'), true);
  await verwacht('niet-lid vraagt toegang (aanvragen bestaan niet meer)', commit(X, [zet(`golfAanvragen/${X}`, { naam: 'X', tijd: 1 })]), false);
  await verwacht('adres met hoofdletters in het token = lid', lees('Kees@Test.NL', 'golfLeden/j'), true);

  // Een open ronde met een scoredocument om op te testen.
  await commit('owner', [
    zet('golfRondes/r9', { datum: 1, maker: K, status: 'open', spelers: {} }),
    zet('golfRondes/r9/scores/k', { flight: 1, flightEmails: [K], holes: {} }),
  ]);
  const O = 'onbekend@test.nl';
  for (const [wie, wat] of [['!' + K, 'onbevestigd lid'], [O, 'bevestigd maar onbekend']]) {
    console.log(`— ${wat}: niets`);
    const eigen = wie.replace('!', '');
    for (const pad of [`golfToegang/${eigen}`, `golfToegang/${J}`, 'golfLeden/k', 'golfBanen/x',
      'golfInstellingen/groep', 'golfRondes/r9', 'golfRondes/r9/scores/k']) {
      await verwacht(`${wat} leest ${pad}`, lees(wie, pad), false);
    }
    await verwacht(`${wat} zet eigen toegang`, commit(wie, [zet(`golfToegang/${eigen}`, { lidId: 'k' })]), false);
    await verwacht(`${wat} wijzigt eigen HI`, commit(wie, [wijzig('golfLeden/k', { handicapIndex: 1 }, ['handicapIndex'])]), false);
    await verwacht(`${wat} maakt ronde`, commit(wie, [zet('golfRondes/rx', { datum: 1, maker: eigen, status: 'open', spelers: {} })]), false);
    await verwacht(`${wat} zet score`, commit(wie, [wijzig('golfRondes/r9/scores/k', { holes: { 1: 5 } }, ['holes.`1`'])]), false);
    await verwacht(`${wat} vraagt toegang`, commit(wie, [zet(`golfAanvragen/${eigen}`, { naam: 'X', tijd: 1 })]), false);
    await verwacht(`${wat} wijzigt banen`, commit(wie, [zet('golfBanen/x', { naam: 'X' })]), false);
  }
  await verwacht('Strokes Gained/Gym: onbevestigd eigen users/{uid}', commit('!' + O, [zet(`users/${O}/gym_sessions/a`, { x: 1 })]), false);

  console.log('— Eigen handicap');
  await verwacht('lid wijzigt eigen HI', commit(K, [wijzig('golfLeden/k', { handicapIndex: 26.1 }, ['handicapIndex'])]), true);
  await verwacht('lid wijzigt eigen naam', commit(K, [wijzig('golfLeden/k', { naam: 'K' }, ['naam'])]), false);
  await verwacht('lid wijzigt HI van een ander', commit(K, [wijzig('golfLeden/j', { handicapIndex: 1 }, ['handicapIndex'])]), false);
  await verwacht('beheerder wijzigt een lid', commit(M, [wijzig('golfLeden/k', { naam: 'Kees B' }, ['naam'])]), true);

  console.log('— Beheerders');
  await verwacht('beheerder voegt gewoon lid toe', commit(M, [zet(`golfToegang/${X}`, { lidId: 'x', beheerder: false })]), true);
  await verwacht('beheerder maakt iemand beheerder', commit(M, [wijzig(`golfToegang/${X}`, { beheerder: true }, ['beheerder'])]), false);
  await verwacht('beheerder geeft zichzelf hoofdbeheerder', commit(M, [wijzig(`golfToegang/${M}`, { hoofdbeheerder: true }, ['hoofdbeheerder'])]), false);
  await verwacht('lid geeft zichzelf beheerder', commit(K, [wijzig(`golfToegang/${K}`, { beheerder: true }, ['beheerder'])]), false);
  await verwacht('beheerder verwijdert hoofdbeheerder', commit(M, [weg(`golfToegang/${J}`)]), false);
  await verwacht('hoofdbeheerder maakt iemand beheerder', commit(J, [wijzig(`golfToegang/${X}`, { beheerder: true }, ['beheerder'])]), true);
  await verwacht('beheerder verwijdert andere beheerder', commit(M, [weg(`golfToegang/${X}`)]), false);
  await verwacht('hoofdbeheerder haalt beheerder weg', commit(J, [wijzig(`golfToegang/${X}`, { beheerder: false }, ['beheerder'])]), true);
  await verwacht('hoofdbeheerder wijzigt eigen toegang', commit(J, [wijzig(`golfToegang/${J}`, { lidId: 'zz' }, ['lidId'])]), false);
  await verwacht('niemand zet hoofdbeheerder', commit(J, [wijzig(`golfToegang/${M}`, { hoofdbeheerder: true }, ['hoofdbeheerder'])]), false);
  await verwacht('lid wijzigt banen', commit(K, [zet('golfBanen/b', { naam: 'B' })]), false);
  await verwacht('beheerder wijzigt banen', commit(M, [zet('golfBanen/b', { naam: 'B' })]), true);
  await verwacht('lid wijzigt allowance', commit(K, [zet('golfInstellingen/groep', { allowance: 100 })]), false);

  console.log('— Rondes en scores');
  const ronde = { datum: 1, maker: S, status: 'open', wieBetaalt: true, spelers: {} };
  const sc = { flight: 1, flightEmails: [J, K], holes: {} };
  await verwacht('lid maakt ronde voor een ander als maker', commit(S, [zet('golfRondes/r0', { ...ronde, maker: J })]), false);
  await verwacht('lid maakt ronde met scores (batch)', commit(S, [
    zet('golfRondes/r1', ronde), zet('golfRondes/r1/scores/j', sc), zet('golfRondes/r1/scores/k', sc),
  ]), true);
  await verwacht('flightgenoot zet score per hole', commit(K, [wijzig('golfRondes/r1/scores/j', { holes: { 3: 5 } }, ['holes.`3`'])]), true);
  await verwacht('flightgenoot zet gestopt', commit(K, [wijzig('golfRondes/r1/scores/k', { gestopt: { naHole: 3, inPot: true } }, ['gestopt'])]), true);
  await verwacht('flightgenoot wijzigt flightEmails', commit(K, [wijzig('golfRondes/r1/scores/j', { flightEmails: [K] }, ['flightEmails'])]), false);
  await verwacht('lid uit andere flight zet score', commit(T, [wijzig('golfRondes/r1/scores/j', { holes: { 4: 5 } }, ['holes.`4`'])]), false);
  await verwacht('beheerder (niet in flight) zet score', commit(M, [wijzig('golfRondes/r1/scores/j', { holes: { 4: 6 } }, ['holes.`4`'])]), true);
  // Ronde aanpassen: rondedocument vervangen, nieuwe speler, flights bijwerken.
  await verwacht('beheerder past ronde aan (nieuwe speler, flight)', commit(M, [
    zet('golfRondes/r1', { ...ronde, inleg: 600 }),
    zet('golfRondes/r1/scores/t', { flight: 2, flightEmails: [T], holes: {} }),
    wijzig('golfRondes/r1/scores/k', { flight: 2, flightEmails: [K, T] }, ['flight', 'flightEmails']),
  ]), true);
  await verwacht('speler voegt speler toe', commit(K, [zet('golfRondes/r1/scores/x', { flight: 1, flightEmails: [K], holes: {} })]), false);
  await verwacht('beheerder wijzigt maker', commit(M, [zet('golfRondes/r1', { ...ronde, maker: M })]), false);
  await verwacht('speler zet wieBetaalt', commit(K, [wijzig('golfRondes/r1', { wieBetaalt: false }, ['wieBetaalt'])]), false);
  await verwacht('beheerder zet wieBetaalt', commit(M, [wijzig('golfRondes/r1', { wieBetaalt: false }, ['wieBetaalt'])]), true);
  await verwacht('speler sluit ronde af', commit(K, [wijzig('golfRondes/r1', { status: 'klaar' }, ['status'])]), false);
  await verwacht('maker sluit ronde af', commit(S, [wijzig('golfRondes/r1', { status: 'klaar' }, ['status'])]), true);
  await verwacht('flightgenoot zet score na afsluiten', commit(K, [wijzig('golfRondes/r1/scores/j', { holes: { 5: 5 } }, ['holes.`5`'])]), false);
  await verwacht('maker zet score na afsluiten', commit(S, [wijzig('golfRondes/r1/scores/j', { holes: { 5: 5 } }, ['holes.`5`'])]), false);
  await verwacht('speler verwijdert ronde', commit(K, [weg('golfRondes/r1')]), false);
  await verwacht('maker verwijdert ronde met scores', commit(S, [
    weg('golfRondes/r1/scores/j'), weg('golfRondes/r1/scores/k'), weg('golfRondes/r1'),
  ]), true);
  await verwacht('Strokes Gained/Gym: eigen users/{uid}', commit(K, [zet(`users/${K}/gym_sessions/a`, { x: 1 })]), true);
  await verwacht('Strokes Gained/Gym: users van een ander', commit(K, [zet(`users/${J}/gym_sessions/a`, { x: 1 })]), false);

  console.log(fouten === 0 ? '\nAlle regels kloppen.' : `\n${fouten} fout(en).`);
  process.exit(fouten === 0 ? 0 : 1);
})();
