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
// Collection group query op `toegang` met een filter op e-mail (zoals de app
// zijn groepen zoekt). Zonder filter: null.
async function zoekGroepen(wie, email) {
  const q = { from: [{ collectionId: 'toegang', allDescendants: true }] };
  if (email !== null) {
    q.where = { fieldFilter: { field: { fieldPath: 'email' }, op: 'EQUAL', value: { stringValue: email } } };
  }
  const r = await fetch(`${BASE}:runQuery`, {
    method: 'POST',
    headers: { Authorization: `Bearer ${jwt(wie)}`, 'Content-Type': 'application/json' },
    body: JSON.stringify({ structuredQuery: q }),
  });
  return r.status === 200;
}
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
  await fetch(`http://127.0.0.1:8080/emulator/v1/projects/${P}/databases/(default)/documents`, { method: 'DELETE' });

  const J = 'jeroen@test.nl', M = 'mark@test.nl', K = 'kees@test.nl', S = 'sanne@test.nl', T = 'tom@test.nl', X = 'vreemd@test.nl';
  const W = 'willem@test.nl'; // alleen lid van groep b
  const G = 'golfGroepen/a', H = 'golfGroepen/b';
  const toeg = (email, o) => ({ email, ...o });
  await commit('owner', [
    zet(G, { naam: 'Vrijdag', maker: J }),
    zet(`${G}/toegang/${J}`, toeg(J, { lidId: 'j', beheerder: true, hoofdbeheerder: true })),
    zet(`${G}/toegang/${M}`, toeg(M, { lidId: 'm', beheerder: true })),
    zet(`${G}/toegang/${K}`, toeg(K, { lidId: 'k', beheerder: false })),
    zet(`${G}/toegang/${S}`, toeg(S, { lidId: 's', beheerder: false })),
    zet(`${G}/toegang/${T}`, toeg(T, { lidId: 't', beheerder: false })),
    zet(`${G}/leden/j`, { naam: 'Jeroen', handicapIndex: 18.4, geslacht: 'm', standaardTee: 'geel' }),
    zet(`${G}/leden/k`, { naam: 'Kees', handicapIndex: 27.5, geslacht: 'm', standaardTee: 'geel' }),
    zet(H, { naam: 'Ierland', maker: W }),
    zet(`${H}/toegang/${W}`, toeg(W, { lidId: 'w', beheerder: true, hoofdbeheerder: true })),
    zet(`${H}/toegang/${J}`, toeg(J, { lidId: 'j2', beheerder: false })),
    zet(`${H}/leden/w`, { naam: 'Willem', handicapIndex: 11, geslacht: 'm', standaardTee: 'geel' }),
    zet(`${H}/rondes/rb`, { datum: 1, maker: W, status: 'open', spelers: {} }),
    zet(`${H}/rondes/rb/scores/w`, { flight: 1, flightEmails: [W], holes: {} }),
    zet('golfBanen/x', { naam: 'X', groep: 'a' }),
  ]);

  console.log('— Toegang en lezen');
  await verwacht('niet-lid leest leden', lees(X, `${G}/leden/j`), false);
  await verwacht('niet-lid leest groep', lees(X, G), false);
  await verwacht('lid leest leden', lees(K, `${G}/leden/j`), true);
  await verwacht('lid leest groepsnaam', lees(K, G), true);
  await verwacht('lid leest toegang van de groep', lees(K, `${G}/toegang/${J}`), true);
  await verwacht('adres met hoofdletters in het token = lid', lees('Kees@Test.NL', `${G}/leden/j`), true);
  await verwacht('eigen groepen zoeken (filter op eigen adres)', zoekGroepen(K, K), true);
  await verwacht('groepen van een ander zoeken', zoekGroepen(K, J), false);
  await verwacht('alle toegang zoeken zonder filter', zoekGroepen(K, null), false);
  await verwacht('niet-lid zoekt eigen groepen (leeg, mag)', zoekGroepen(X, X), true);

  console.log('— Groepen zien elkaar niet');
  await verwacht('lid van a leest leden van b', lees(K, `${H}/leden/w`), false);
  await verwacht('lid van a leest groep b', lees(K, H), false);
  await verwacht('lid van a leest toegang van b', lees(K, `${H}/toegang/${W}`), false);
  await verwacht('lid van a leest ronde van b', lees(K, `${H}/rondes/rb`), false);
  await verwacht('lid van a leest scores van b', lees(K, `${H}/rondes/rb/scores/w`), false);
  await verwacht('beheerder van a zet toegang in b', commit(M, [zet(`${H}/toegang/${X}`, toeg(X, { lidId: 'x', beheerder: false }))]), false);
  await verwacht('beheerder van a maakt lid in b', commit(M, [zet(`${H}/leden/x`, { naam: 'X', handicapIndex: 1 })]), false);
  await verwacht('beheerder van a zet score in b', commit(M, [wijzig(`${H}/rondes/rb/scores/w`, { holes: { 1: 5 } }, ['holes.`1`'])]), false);
  await verwacht('lid van a maakt ronde in b', commit(K, [zet(`${H}/rondes/rx`, { datum: 1, maker: K, status: 'open', spelers: {} })]), false);
  await verwacht('beheerder van a wijzigt naam van b', commit(M, [wijzig(H, { naam: 'Gekaapt' }, ['naam'])]), false);
  await verwacht('lid van twee groepen leest b', lees(J, `${H}/leden/w`), true);
  await verwacht('gewoon lid in b (beheerder in a) voegt lid toe aan b', commit(J, [zet(`${H}/toegang/${X}`, toeg(X, { lidId: 'x', beheerder: false }))]), false);

  // Een open ronde met een scoredocument om op te testen.
  await commit('owner', [
    zet(`${G}/rondes/r9`, { datum: 1, maker: K, status: 'open', spelers: {} }),
    zet(`${G}/rondes/r9/scores/k`, { flight: 1, flightEmails: [K], holes: {} }),
  ]);
  const O = 'onbekend@test.nl';
  for (const [wie, wat] of [['!' + K, 'onbevestigd lid'], [O, 'bevestigd maar onbekend']]) {
    console.log(`— ${wat}: niets`);
    const eigen = wie.replace('!', '');
    for (const pad of [G, `${G}/toegang/${eigen}`, `${G}/toegang/${J}`, `${G}/leden/k`,
      `${G}/instellingen/groep`, `${G}/rondes/r9`, `${G}/rondes/r9/scores/k`]) {
      await verwacht(`${wat} leest ${pad}`, lees(wie, pad), false);
    }
    await verwacht(`${wat} zet eigen toegang`, commit(wie, [zet(`${G}/toegang/${eigen}`, toeg(eigen, { lidId: 'k' }))]), false);
    await verwacht(`${wat} wijzigt eigen HI`, commit(wie, [wijzig(`${G}/leden/k`, { handicapIndex: 1 }, ['handicapIndex'])]), false);
    await verwacht(`${wat} maakt ronde`, commit(wie, [zet(`${G}/rondes/rx`, { datum: 1, maker: eigen, status: 'open', spelers: {} })]), false);
    await verwacht(`${wat} zet score`, commit(wie, [wijzig(`${G}/rondes/r9/scores/k`, { holes: { 1: 5 } }, ['holes.`1`'])]), false);
    await verwacht(`${wat} wijzigt banen`, commit(wie, [zet('golfBanen/x', { naam: 'X', groep: 'a' })]), false);
    await verwacht(`${wat} maakt een groep`, commit(wie, [
      zet('golfGroepen/n1', { naam: 'N', maker: eigen, vanGroep: 'a' }),
      zet(`golfGroepen/n1/toegang/${eigen}`, toeg(eigen, { lidId: 'n', beheerder: true, hoofdbeheerder: true })),
    ]), false);
  }
  await verwacht('onbevestigd leest banen', lees('!' + K, 'golfBanen/x'), false);
  await verwacht('bevestigd maar onbekend leest banen (openbare baangegevens)', lees(O, 'golfBanen/x'), true);
  await verwacht('Strokes Gained/Gym: onbevestigd eigen users/{uid}', commit('!' + O, [zet(`users/${O}/gym_sessions/a`, { x: 1 })]), false);

  console.log('— Nieuwe groep');
  const nieuweGroep = (wie, id, vanGroep, extra = []) => commit(wie, [
    zet(`golfGroepen/${id}`, { naam: 'Toernooi', maker: wie, vanGroep }),
    zet(`golfGroepen/${id}/toegang/${wie}`, toeg(wie, { lidId: 'l1', beheerder: true, hoofdbeheerder: true })),
    zet(`golfGroepen/${id}/leden/l1`, { naam: 'Ik', handicapIndex: 20 }),
    ...extra,
  ]);
  await verwacht('lid maakt nieuwe groep (groep, eigen toegang, eigen lid)', nieuweGroep(K, 'n2', 'a'), true);
  await verwacht('maker is hoofdbeheerder: voegt beheerder toe', commit(K, [zet(`golfGroepen/n2/toegang/${S}`, toeg(S, { lidId: 's', beheerder: true }))]), true);
  await verwacht('groep maken namens een groep waar je geen lid van bent', nieuweGroep(K, 'n3', 'b'), false);
  await verwacht('groep maken met een ander als maker', commit(K, [zet('golfGroepen/n4', { naam: 'N', maker: J, vanGroep: 'a' })]), false);
  await verwacht('bij het maken ook een ander toevoegen', nieuweGroep(K, 'n5', 'a',
    [zet(`golfGroepen/n5/toegang/${T}`, toeg(T, { lidId: 't', beheerder: true }))]), false);
  await verwacht('bestaande groep "opnieuw maken" en jezelf hoofdbeheerder maken', nieuweGroep(K, 'a', 'a'), false);
  await verwacht('jezelf toevoegen aan een bestaande groep', commit(X, [zet(`${H}/toegang/${X}`, toeg(X, { lidId: 'x', beheerder: false }))]), false);
  await verwacht('lege groepsnaam', commit(K, [zet('golfGroepen/n6', { naam: '', maker: K, vanGroep: 'a' })]), false);
  await verwacht('beheerder wijzigt groepsnaam', commit(M, [wijzig(G, { naam: 'Vrijdaggroep' }, ['naam'])]), true);
  await verwacht('lid wijzigt groepsnaam', commit(K, [wijzig(G, { naam: 'K' }, ['naam'])]), false);
  await verwacht('beheerder wijzigt maker van de groep', commit(M, [wijzig(G, { maker: M }, ['maker'])]), false);
  await verwacht('groep verwijderen', commit(J, [weg(G)]), false);

  console.log('— Eigen handicap');
  await verwacht('lid wijzigt eigen HI', commit(K, [wijzig(`${G}/leden/k`, { handicapIndex: 26.1 }, ['handicapIndex'])]), true);
  await verwacht('lid wijzigt eigen naam', commit(K, [wijzig(`${G}/leden/k`, { naam: 'K' }, ['naam'])]), false);
  await verwacht('lid wijzigt HI van een ander', commit(K, [wijzig(`${G}/leden/j`, { handicapIndex: 1 }, ['handicapIndex'])]), false);
  await verwacht('beheerder wijzigt een lid', commit(M, [wijzig(`${G}/leden/k`, { naam: 'Kees B' }, ['naam'])]), true);

  console.log('— Beheerders');
  await verwacht('beheerder voegt gewoon lid toe', commit(M, [zet(`${G}/toegang/${X}`, toeg(X, { lidId: 'x', beheerder: false }))]), true);
  await verwacht('toegang met verkeerd e-mailveld', commit(M, [zet(`${G}/toegang/${O}`, toeg(K, { lidId: 'o', beheerder: false }))]), false);
  await verwacht('beheerder maakt iemand beheerder', commit(M, [wijzig(`${G}/toegang/${X}`, { beheerder: true }, ['beheerder'])]), false);
  await verwacht('beheerder geeft zichzelf hoofdbeheerder', commit(M, [wijzig(`${G}/toegang/${M}`, { hoofdbeheerder: true }, ['hoofdbeheerder'])]), false);
  await verwacht('lid geeft zichzelf beheerder', commit(K, [wijzig(`${G}/toegang/${K}`, { beheerder: true }, ['beheerder'])]), false);
  await verwacht('beheerder verwijdert hoofdbeheerder', commit(M, [weg(`${G}/toegang/${J}`)]), false);
  await verwacht('hoofdbeheerder maakt iemand beheerder', commit(J, [wijzig(`${G}/toegang/${X}`, { beheerder: true }, ['beheerder'])]), true);
  await verwacht('beheerder verwijdert andere beheerder', commit(M, [weg(`${G}/toegang/${X}`)]), false);
  await verwacht('hoofdbeheerder haalt beheerder weg', commit(J, [wijzig(`${G}/toegang/${X}`, { beheerder: false }, ['beheerder'])]), true);
  await verwacht('hoofdbeheerder wijzigt eigen toegang', commit(J, [wijzig(`${G}/toegang/${J}`, { lidId: 'zz' }, ['lidId'])]), false);
  await verwacht('niemand zet hoofdbeheerder', commit(J, [wijzig(`${G}/toegang/${M}`, { hoofdbeheerder: true }, ['hoofdbeheerder'])]), false);
  await verwacht('lid wijzigt banen', commit(K, [zet('golfBanen/b', { naam: 'B', groep: 'a' })]), false);
  await verwacht('beheerder wijzigt banen namens eigen groep', commit(M, [zet('golfBanen/b', { naam: 'B', groep: 'a' })]), true);
  await verwacht('beheerder wijzigt banen namens andere groep', commit(M, [zet('golfBanen/b', { naam: 'B', groep: 'b' })]), false);
  await verwacht('beheerder van b wijzigt gedeelde baan', commit(W, [zet('golfBanen/b', { naam: 'B2', groep: 'b' })]), true);
  await verwacht('beheerder van a verwijdert baan die b het laatst bewaarde', commit(M, [weg('golfBanen/b')]), false);
  await verwacht('… na stempelen namens a wel', commit(M, [wijzig('golfBanen/b', { groep: 'a' }, ['groep'])]).then(() => commit(M, [weg('golfBanen/b')])), true);
  await verwacht('lid wijzigt allowance', commit(K, [zet(`${G}/instellingen/groep`, { allowance: 100 })]), false);
  await verwacht('beheerder wijzigt allowance', commit(M, [zet(`${G}/instellingen/groep`, { allowance: 100 })]), true);

  console.log('— Rondes en scores');
  const R = `${G}/rondes`;
  const ronde = { datum: 1, maker: S, status: 'open', wieBetaalt: true, spelers: {} };
  const sc = { flight: 1, flightEmails: [J, K], holes: {} };
  await verwacht('lid maakt ronde voor een ander als maker', commit(S, [zet(`${R}/r0`, { ...ronde, maker: J })]), false);
  await verwacht('lid maakt ronde met scores (batch)', commit(S, [
    zet(`${R}/r1`, ronde), zet(`${R}/r1/scores/j`, sc), zet(`${R}/r1/scores/k`, sc),
  ]), true);
  await verwacht('flightgenoot zet score per hole', commit(K, [wijzig(`${R}/r1/scores/j`, { holes: { 3: 5 } }, ['holes.`3`'])]), true);
  await verwacht('flightgenoot zet gestopt', commit(K, [wijzig(`${R}/r1/scores/k`, { gestopt: { naHole: 3, inPot: true } }, ['gestopt'])]), true);
  await verwacht('flightgenoot wijzigt flightEmails', commit(K, [wijzig(`${R}/r1/scores/j`, { flightEmails: [K] }, ['flightEmails'])]), false);
  await verwacht('lid uit andere flight zet score', commit(T, [wijzig(`${R}/r1/scores/j`, { holes: { 4: 5 } }, ['holes.`4`'])]), false);
  await verwacht('beheerder (niet in flight) zet score', commit(M, [wijzig(`${R}/r1/scores/j`, { holes: { 4: 6 } }, ['holes.`4`'])]), true);
  await verwacht('beheerder van b (in flightEmails gezet) zet score in a', commit(W, [wijzig(`${R}/r1/scores/j`, { holes: { 4: 7 } }, ['holes.`4`'])]), false);
  await verwacht('beheerder past ronde aan (nieuwe speler, flight)', commit(M, [
    zet(`${R}/r1`, { ...ronde, inleg: 600 }),
    zet(`${R}/r1/scores/t`, { flight: 2, flightEmails: [T], holes: {} }),
    wijzig(`${R}/r1/scores/k`, { flight: 2, flightEmails: [K, T] }, ['flight', 'flightEmails']),
  ]), true);
  await verwacht('speler voegt speler toe', commit(K, [zet(`${R}/r1/scores/x`, { flight: 1, flightEmails: [K], holes: {} })]), false);
  await verwacht('beheerder wijzigt maker', commit(M, [zet(`${R}/r1`, { ...ronde, maker: M })]), false);
  // Slagencorrectie: alleen een beheerder zet of wijzigt `correcties`.
  await verwacht('maker (geen beheerder) maakt ronde met correctie', commit(S, [zet(`${R}/rc`, { ...ronde, correcties: { k: 2 } })]), false);
  await verwacht('beheerder maakt ronde met correctie', commit(M, [zet(`${R}/rc`, { ...ronde, maker: M, correcties: { k: 2 } })]), true);
  await verwacht('maker (geen beheerder) zet correctie', commit(S, [zet(`${R}/r1`, { ...ronde, inleg: 600, correcties: { j: 1 } })]), false);
  await verwacht('beheerder zet correctie', commit(M, [zet(`${R}/r1`, { ...ronde, inleg: 600, correcties: { j: 1 } })]), true);
  await verwacht('maker past ronde aan, correctie ongewijzigd', commit(S, [zet(`${R}/r1`, { ...ronde, inleg: 700, correcties: { j: 1 } })]), true);
  await verwacht('maker past ronde aan zonder de correctie', commit(S, [zet(`${R}/r1`, { ...ronde, inleg: 700 })]), false);
  await verwacht('maker wijzigt correctie met veld-update', commit(S, [wijzig(`${R}/r1`, { correcties: { j: 2 } }, ['correcties'])]), false);
  await verwacht('maker zet wieBetaalt, correctie blijft staan', commit(S, [wijzig(`${R}/r1`, { wieBetaalt: true }, ['wieBetaalt'])]), true);
  await verwacht('beheerder haalt correctie weg', commit(M, [zet(`${R}/r1`, { ...ronde, inleg: 600 })]), true);
  await verwacht('speler zet wieBetaalt', commit(K, [wijzig(`${R}/r1`, { wieBetaalt: false }, ['wieBetaalt'])]), false);
  await verwacht('beheerder zet wieBetaalt', commit(M, [wijzig(`${R}/r1`, { wieBetaalt: false }, ['wieBetaalt'])]), true);
  await verwacht('speler sluit ronde af', commit(K, [wijzig(`${R}/r1`, { status: 'klaar' }, ['status'])]), false);
  await verwacht('maker sluit ronde af', commit(S, [wijzig(`${R}/r1`, { status: 'klaar' }, ['status'])]), true);
  await verwacht('flightgenoot zet score na afsluiten', commit(K, [wijzig(`${R}/r1/scores/j`, { holes: { 5: 5 } }, ['holes.`5`'])]), false);
  await verwacht('maker zet score na afsluiten', commit(S, [wijzig(`${R}/r1/scores/j`, { holes: { 5: 5 } }, ['holes.`5`'])]), false);
  await verwacht('speler verwijdert ronde', commit(K, [weg(`${R}/r1`)]), false);
  await verwacht('maker verwijdert ronde met scores', commit(S, [
    weg(`${R}/r1/scores/j`), weg(`${R}/r1/scores/k`), weg(`${R}/r1`),
  ]), true);
  await verwacht('Strokes Gained/Gym: eigen users/{uid}', commit(K, [zet(`users/${K}/gym_sessions/a`, { x: 1 })]), true);
  await verwacht('Strokes Gained/Gym: users van een ander', commit(K, [zet(`users/${J}/gym_sessions/a`, { x: 1 })]), false);

  console.log('— Oude paden (vóór de groepen) zijn dicht');
  await commit('owner', [
    zet(`golfToegang/${K}`, { lidId: 'k', beheerder: true, hoofdbeheerder: true }),
    zet('golfLeden/k', { naam: 'Kees', handicapIndex: 27.5 }),
  ]);
  await verwacht('oud lid leest oude leden', lees(K, 'golfLeden/k'), false);
  await verwacht('oud lid leest oude toegang', lees(K, `golfToegang/${K}`), false);
  await verwacht('oude "beheerder" bewaart baan zonder groep', commit(K, [zet('golfBanen/c', { naam: 'C' })]), false);
  await verwacht('oud lid maakt oude ronde', commit(K, [zet('golfRondes/rx', { datum: 1, maker: K, status: 'open', spelers: {} })]), false);

  console.log(fouten === 0 ? '\nAlle regels kloppen.' : `\n${fouten} fout(en).`);
  process.exit(fouten === 0 ? 0 : 1);
})();
