import 'package:flutter_test/flutter_test.dart';
import 'package:golf_live/models/models.dart';
import 'package:golf_live/services/ronde_bouwer.dart';
import 'package:golf_live/services/scoring.dart';
import 'package:golf_live/services/stand.dart';

import 'helpers.dart';

/// Slagencorrectie per deelnemer: 0, 1 of 2 slagen van de playing handicap,
/// na de allowance, alleen voor die ronde.
void main() {
  test('PH na correctie: slagen per hole, punten en maximum', () {
    // PH 18, 2 slagen eraf → 16: geen slag op SI 17 en 18.
    final r = testRonde([testSpeler('a')]).copyWith(correcties: {'a': 2});
    final sp = r.spelers['a']!;
    expect(sp.ph, 18, reason: 'de gekopieerde PH blijft staan');
    expect(r.phVan(sp), 16);
    final sh = SpelerHoles.voor(r, sp);
    expect(sh.slagen[1], 1);
    expect(sh.slagen[16], 1);
    expect(sh.slagen[17], 0);
    expect(sh.slagen[18], 0);
    // Par 4, score 5: met slag 2 punten, zonder slag 1.
    expect(sh.punten(1, 5), 2);
    expect(sh.punten(18, 5), 1);
    // WHS-maximum zonder slag: par + 2.
    expect(sh.maximum(18), 6);
    expect(sh.maximum(1), 7);
  });

  test('stand: de correctie kost punten', () {
    final r = testRonde([testSpeler('a'), testSpeler('b'), testSpeler('c')])
        .copyWith(correcties: {'a': 1});
    // Allemaal 5 op elke par 4 (PH 18 = 36 punten); a mist de slag op SI 18.
    final s = berekenStand(r, {'a': vol('a', 5), 'b': vol('b', 5), 'c': vol('c', 6)});
    final a = s.regels.firstWhere((x) => x.speler.lidId == 'a');
    expect(a.punten, 35);
    expect(a.tegenPar, 1);
    expect(s.regels.first.speler.lidId, 'b');
  });

  test('gelijke stand op handicap gebruikt de gecorrigeerde PH', () {
    // a PH 18 − 1 = 17, b PH 17. Gelijk op alles tot de handicap.
    final r = testRonde([testSpeler('a', ph: 18), testSpeler('b', ph: 17)])
        .copyWith(beslissers: [Beslissing.handicap], correcties: {'a': 1});
    final s = berekenStand(r, {'a': vol('a', 5), 'b': vol('b', 5)});
    expect(s.regels[0].plaats, 1);
    expect(s.regels[1].plaats, 1, reason: 'beide PH 17: plaats delen');
  });

  test('opgeslagen en gelezen; 0 wordt niet opgeslagen; oud document = geen', () {
    final r = testRonde([testSpeler('a'), testSpeler('b')])
        .copyWith(correcties: {'a': 2});
    final j = r.toJson();
    expect(j['correcties'], {'a': 2});
    expect(Ronde.fromJson(r.id, j).correcties, {'a': 2});
    expect(testRonde([testSpeler('a')]).toJson().containsKey('correcties'), isFalse);
    expect(Ronde.fromJson(r.id, {...j}..remove('correcties')).correcties, isEmpty);
    // Een speler die niet meer meedoet: vermelding telt niet.
    expect(r.correctieVan('x'), 0);
  });

  group('opzet', () {
    const baan = Baan(id: 'b', naam: 'Baan', holes: [], tees: [
      Tee(kleur: 'geel', heren: true, r18: Rating(cr: 72, sr: 113, par: 72)),
    ]);
    final leden = {
      'a': const Lid(id: 'a', naam: 'A', handicapIndex: 18),
      'b': const Lid(id: 'b', naam: 'B', handicapIndex: 10),
    };

    (Ronde, List<SpelerScores>) bouw(RondeOpzet o) => bouwRonde(
          id: 'r',
          datum: 0,
          maker: 'm@x.nl',
          opzet: o,
          leden: leden,
          baan: baan,
          allowance: 100,
          emailsVan: (_) => const [],
        );

    test('in de ronde gezet, HI en gekopieerde PH ongewijzigd', () {
      final o = RondeOpzet()
        ..flights = [
          ['a', 'b']
        ]
        ..correcties['a'] = 2
        ..correcties['b'] = 0;
      final (r, _) = bouw(o);
      expect(r.correcties, {'a': 2});
      expect(r.spelers['a']!.hi, 18);
      expect(r.spelers['a']!.ph, 18);
      expect(r.phVan(r.spelers['a']!), 16);
      expect(leden['a']!.handicapIndex, 18);
    });

    test('ronde aanpassen: correcties blijven, ook van wie eruit gaat', () {
      final oud = testRonde([testSpeler('a'), testSpeler('b')])
          .copyWith(correcties: {'a': 1, 'b': 2});
      final o = RondeOpzet.uitRonde(oud)
        ..flights = [
          ['a']
        ];
      o.spelers.remove('b');
      final (r, _) = bouw(o);
      // Ongewijzigde map: ook wie geen beheerder is mag zo opslaan (rules).
      expect(r.correcties, {'a': 1, 'b': 2});
      expect(r.spelers.containsKey('b'), isFalse);
    });
  });
}
