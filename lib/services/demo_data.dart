import 'dart:convert';
import 'dart:math';

import '../data/banen_nl.dart';
import '../models/models.dart';
import 'geheugen_repo.dart';
import 'ronde_bouwer.dart';
import 'scoring.dart';
import 'stand.dart';

/// Demo zonder Firebase (`--dart-define=DEMO=true`): verzonnen leden, één
/// baan (CR/SR echt, SI verzonnen) en rondes. Alleen om de app te bekijken.
const kDemoEmail = 'jeroen@demo.golf';

GeheugenRepo demoRepo() {
  final repo = GeheugenRepo()..groepId = 'g1';
  repo.groepenMap['g1'] = const Groep(id: 'g1', naam: 'Vrijdaggroep');
  repo.groepenMap['g2'] = const Groep(id: 'g2', naam: 'Toernooi Ierland');
  final namen = [
    ('Jeroen', 18.4, 'm'), ('Mark', 14.2, 'm'), ('Peter', 24.0, 'm'),
    ('Kees', 27.5, 'm'), ('Bas', 9.8, 'm'), ('Tom', 21.3, 'm'),
    ('Rob', 31.0, 'm'), ('Hans', 16.7, 'm'), ('Anne', 22.1, 'v'),
    ('Sanne', 12.9, 'v'),
  ];
  for (var i = 0; i < namen.length; i++) {
    final (n, hi, g) = namen[i];
    final id = 'lid$i';
    repo.ledenMap[id] = Lid(id: id, naam: n, handicapIndex: hi, geslacht: g,
        standaardTee: g == 'v' ? 'rood' : 'geel');
    final email = i == 0 ? kDemoEmail : '${n.toLowerCase()}@demo.golf';
    repo.toegangen[email] = Toegang(
        email: email, lidId: id, groepId: 'g1', beheerder: i == 0, hoofdbeheerder: i == 0);
  }
  // Tweede groep (eenmalig toernooi): Jeroen plus drie anderen, geen rondes.
  for (final (i, n, hi) in [(0, 'Jeroen', 18.4), (1, 'Willem', 11.0), (2, 'Joost', 20.5), (3, 'Fleur', 15.2)]) {
    final id = 't$i';
    repo.ledenIn('g2')[id] = Lid(id: id, naam: n, handicapIndex: hi,
        geslacht: n == 'Fleur' ? 'v' : 'm', standaardTee: n == 'Fleur' ? 'rood' : 'geel');
    final email = i == 0 ? kDemoEmail : '${n.toLowerCase()}@demo.golf';
    repo.toegangIn('g2')[email] = Toegang(
        email: email, lidId: id, groepId: 'g2', beheerder: i == 0, hoofdbeheerder: i == 0);
  }

  final lijst = jsonDecode(kBanenNlJson) as List;
  final bron = Map<String, dynamic>.from(
      lijst.firstWhere((b) => (b as Map)['naam'] == 'Almeerderhout Gooimeer-Ijmeer') as Map);
  final par = (bron['par'] as List).cast<int>();
  const si = [7, 11, 15, 1, 9, 3, 17, 13, 5, 8, 2, 14, 16, 4, 12, 18, 6, 10];
  final baan = Baan(
    id: 'baan1',
    naam: 'Almeerderhout',
    holes: [for (var i = 0; i < 18; i++) BaanHole(nr: i + 1, par: par[i], si: si[i])],
    tees: [for (final t in bron['tees'] as List) Tee.fromJson(Map<String, dynamic>.from(t as Map))],
  );
  repo.banenMap[baan.id] = baan;

  final rnd = Random(4);
  final dag = const Duration(days: 1).inMilliseconds;
  final nu = DateTime.now().millisecondsSinceEpoch;

  void ronde(String id, int datum, List<String> spelers, int totHole, bool klaar) {
    final o = RondeOpzet()
      ..spelers.addAll(spelers)
      ..verschillendeTees = true
      ..flights = [
        for (var i = 0; i < spelers.length; i += 4)
          spelers.sublist(i, min(i + 4, spelers.length))
      ];
    final (r, sc) = bouwRonde(
      id: id,
      datum: datum,
      maker: kDemoEmail,
      opzet: o,
      leden: repo.ledenMap,
      baan: baan,
      allowance: 100,
      emailsVan: (lid) => [
        for (final t in repo.toegangen.values) if (t.lidId == lid) t.email
      ],
    );
    final scores = <String, SpelerScores>{};
    for (final s in sc) {
      final sh = SpelerHoles.voor(r, r.spelers[s.lidId]!);
      final flightTot = totHole - (s.flight - 1) * 2;
      final holes = <int, int>{
        for (var h = 1; h <= flightTot && h <= 18; h++)
          h: min(sh.maximum(h), sh.par[h]! + sh.slagen[h]! - 1 + rnd.nextInt(4)),
      };
      scores[s.lidId] = SpelerScores(
          lidId: s.lidId, flight: s.flight, flightEmails: s.flightEmails, holes: holes);
    }
    var rr = r;
    if (klaar) {
      final st = berekenStand(r.copyWith(status: 'klaar'), scores);
      rr = r.copyWith(status: 'klaar', uitslag: Uitslag(winnaars: st.winnaars, gesloten: datum));
    }
    repo.rondesMap[id] = rr;
    repo.scoresMap[id] = scores;
  }

  final alle = [for (var i = 0; i < 8; i++) 'lid$i'];
  ronde('r_oud2', nu - 14 * dag, alle, 18, true);
  ronde('r_oud1', nu - 7 * dag, alle, 18, true);
  ronde('r_nu', nu, alle, 9, false);
  return repo;
}
