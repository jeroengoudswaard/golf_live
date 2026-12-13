import 'package:flutter_test/flutter_test.dart';
import 'package:golf_live/models/models.dart';
import 'package:golf_live/services/stand.dart';

import 'helpers.dart';

void main() {
  test('stableford: lager is beter, 2 per hole = E', () {
    // PH 18: 1 slag per hole; score 5 op par 4 = 2 punten.
    final r = testRonde([testSpeler('a'), testSpeler('b'), testSpeler('c')]);
    final s = berekenStand(r, {
      'a': vol('a', 5), // 36 punten → E
      'b': vol('b', 4), // 54 punten → −18
      'c': vol('c', 6), // 18 punten → +18
    });
    expect([for (final x in s.regels) x.speler.lidId], ['b', 'a', 'c']);
    expect(s.regels.first.tegenPar, -18);
    expect(s.regels[1].tegenPar, 0);
    expect(s.regels[1].punten, 36);
    expect(s.alleBinnen, isTrue);
    // 3 spelers: 10 en 5
    expect(s.regels.first.prijs, 1000);
    expect(s.regels[1].prijs, 500);
    expect(s.pot, 1500);
  });

  test('tijdens de ronde: alleen gespeelde holes', () {
    final r = testRonde([testSpeler('a'), testSpeler('b')]);
    final s = berekenStand(r, {
      'a': vol('a', 5, holes: [1, 2, 3]),
      'b': vol('b', 4, holes: [1, 2]),
    });
    expect(s.alleBinnen, isFalse);
    final a = s.regels.firstWhere((x) => x.speler.lidId == 'a');
    expect(a.gespeeld, 3);
    expect(a.tegenPar, 0);
    final b = s.regels.firstWhere((x) => x.speler.lidId == 'b');
    expect(b.tegenPar, -2);
  });

  test('strokeplay: bruto − (par + slagen)', () {
    final r = testRonde([testSpeler('a', ph: 0), testSpeler('b', ph: 18)],
        vorm: Vorm.strokeplay);
    final s = berekenStand(r, {'a': vol('a', 4), 'b': vol('b', 5)});
    expect(s.regels.every((x) => x.tegenPar == 0), isTrue);
    expect(s.regels.first.bruto, anyOf(72, 90));
  });

  test('gelijke stand: laatste 3 holes beslissen', () {
    final r = testRonde([testSpeler('a'), testSpeler('b'), testSpeler('c')]);
    final s = berekenStand(r, {
      // Beide 36 punten; a beter op 16–18.
      'a': vol('a', 5, anders: {1: 6, 18: 4}),
      'b': vol('b', 5),
      'c': vol('c', 7),
    });
    expect(s.regels[0].speler.lidId, 'a');
    expect(s.regels[1].speler.lidId, 'b');
    expect(s.regels[0].plaats, 1);
    expect(s.regels[1].plaats, 2);
    expect(s.uitleg, hasLength(1));
    expect(s.uitleg.first.op, Beslissing.laatste3);
    expect(s.uitleg.first.waardeWinnaar, 7);
    expect(s.uitleg.first.waardeTweede, 6);
  });

  test('gelijke stand: daarna laagste playing handicap', () {
    final r = testRonde([testSpeler('a', ph: 18), testSpeler('b', ph: 18), testSpeler('c')]);
    // Gelijk in alles: gedeelde plaats, prijzen samen verdeeld.
    final s = berekenStand(r, {'a': vol('a', 5), 'b': vol('b', 5), 'c': vol('c', 6)});
    expect(s.regels[0].plaats, 1);
    expect(s.regels[1].plaats, 1);
    expect(s.regels[0].gedeeld, isTrue);
    // 10 + 5 samen: 7,50 elk
    expect(s.regels[0].prijs, 750);
    expect(s.regels[1].prijs, 750);
    expect(s.regels[2].prijs, 0);
  });

  group('volgorde gelijke stand per ronde', () {
    // Beide 36 punten. a: laatste 3 = 7, laatste hole 3.
    // b: laatste 3 = 8, laatste hole 2.
    Stand stand(List<Beslissing> beslissers) {
      final r = testRonde([testSpeler('a'), testSpeler('b'), testSpeler('c')])
          .copyWith(beslissers: beslissers);
      return berekenStand(r, {
        'a': vol('a', 5, anders: {1: 6, 18: 4}),
        'b': vol('b', 5, anders: {1: 6, 2: 6, 16: 3, 18: 5}),
        'c': vol('c', 7),
      });
    }

    test('standaard: laatste 3 eerst', () {
      final s = stand(Beslissing.values);
      expect(s.regels.first.speler.lidId, 'b');
      expect(s.uitleg.first.op, Beslissing.laatste3);
    });

    test('laatste hole vooraan', () {
      final s = stand([Beslissing.laatsteHole, Beslissing.laatste3]);
      expect(s.regels.first.speler.lidId, 'a');
      expect(s.uitleg.first.op, Beslissing.laatsteHole);
      expect(s.uitleg.first.waardeWinnaar, 3);
      expect(s.uitleg.first.waardeTweede, 2);
    });

    test('alles uit: plaats delen', () {
      final s = stand(const []);
      expect(s.regels[0].plaats, 1);
      expect(s.regels[1].plaats, 1);
      expect(s.uitleg, isEmpty);
      expect(s.regels[0].prijs, 750);
    });

    test('handicap vooraan: laagste PH wint', () {
      final r = testRonde([testSpeler('a', ph: 18), testSpeler('b', ph: 17)])
          .copyWith(beslissers: [Beslissing.handicap, Beslissing.laatste3]);
      // Gelijk op punten (36), a beter op de laatste 3.
      final s = berekenStand(r, {
        'a': vol('a', 5, anders: {1: 6, 18: 4}),
        'b': vol('b', 5, anders: {18: 4}), // geen slag op SI 18
      });
      expect(s.regels[0].punten, s.regels[1].punten);
      expect(s.regels.first.speler.lidId, 'b');
      expect(s.uitleg.first.op, Beslissing.handicap);
    });

    test('opgeslagen en weer gelezen; oud document = standaard', () {
      final r = testRonde([testSpeler('a')]).copyWith(
          beslissers: [Beslissing.laatste9, Beslissing.handicap]);
      expect(Ronde.fromJson(r.id, r.toJson()).beslissers,
          [Beslissing.laatste9, Beslissing.handicap]);
      final oud = r.toJson()..remove('beslissers');
      expect(Ronde.fromJson(r.id, oud).beslissers, Beslissing.values);
    });
  });

  test('gestopt en doet mee: niet gespeelde holes 0 punten', () {
    final r = testRonde([testSpeler('a'), testSpeler('b'), testSpeler('c')]);
    final s = berekenStand(r, {
      'a': vol('a', 5, holes: [1, 2, 3, 4, 5, 6, 7, 8, 9],
          gestopt: const Gestopt(naHole: 9, inPot: true)),
      'b': vol('b', 5),
      'c': vol('c', 5),
    });
    final a = s.regels.firstWhere((x) => x.speler.lidId == 'a');
    expect(a.gespeeld, 9);
    expect(a.punten, 18);
    expect(a.tegenPar, 18); // +2 per niet gespeelde hole
    expect(a.deelnemer, isTrue);
    expect(s.deelnemers, 3);
    expect(s.alleBinnen, isTrue);
  });

  test('gestopt en doet niet mee: onderaan, geen inleg', () {
    final r = testRonde([
      testSpeler('a'), testSpeler('b'), testSpeler('c'), testSpeler('d')
    ]);
    final s = berekenStand(r, {
      'a': vol('a', 4, holes: [1, 2], gestopt: const Gestopt(naHole: 2, inPot: false)),
      'b': vol('b', 5),
      'c': vol('c', 6),
      'd': vol('d', 7),
    });
    expect(s.regels.last.speler.lidId, 'a');
    expect(s.regels.last.plaats, isNull);
    expect(s.deelnemers, 3);
    expect(s.pot, 1500);
    final saldi = s.saldi(500);
    expect(saldi.containsKey('a'), isFalse);
    expect(saldi.values.reduce((x, y) => x + y), 0);
  });

  test('pure strokeplay: gestopt of ontbrekende hole bij afsluiten = NR', () {
    final spelers = [testSpeler('a'), testSpeler('b'), testSpeler('c'), testSpeler('d')];
    final scores = {
      'a': vol('a', 3, holes: [1, 2], gestopt: const Gestopt(naHole: 2, inPot: true)),
      'b': vol('b', 5),
      'c': vol('c', 6),
      'd': vol('d', 4, holes: [for (var i = 1; i <= 17; i++) i]),
    };
    final open = berekenStand(
        testRonde(spelers, vorm: Vorm.strokeplay, max: MaxScore.geen), scores);
    expect(open.regels.firstWhere((x) => x.speler.lidId == 'a').nr, isTrue);
    expect(open.regels.firstWhere((x) => x.speler.lidId == 'd').nr, isFalse);

    final klaar = berekenStand(
        testRonde(spelers,
            vorm: Vorm.strokeplay, max: MaxScore.geen, status: 'klaar'),
        scores);
    final d = klaar.regels.firstWhere((x) => x.speler.lidId == 'd');
    expect(d.nr, isTrue);
    expect(d.plaats, isNull);
    // a betaalt wel inleg (doet mee), kan niet winnen.
    expect(klaar.deelnemers, 4);
    expect(klaar.regels.first.speler.lidId, 'b');
    expect(klaar.saldi(500).values.reduce((x, y) => x + y), 0);
  });

  test('te weinig spelers zonder NR: rest van de pot gaat terug', () {
    final spelers = [testSpeler('a'), testSpeler('b'), testSpeler('c')];
    final s = berekenStand(
        testRonde(spelers,
            vorm: Vorm.strokeplay, max: MaxScore.geen, status: 'klaar'),
        {
          'a': vol('a', 5),
          'b': vol('b', 5, holes: [1]),
          'c': vol('c', 5, holes: [1]),
        });
    expect(s.saldi(500).values.reduce((x, y) => x + y), 0);
  });

  group('huidige hole', () {
    final r = testRonde([testSpeler('a'), testSpeler('b')]);
    test('begin', () => expect(huidigeHole(r, {}, 1), 1));
    test('na hole 3', () {
      expect(
          huidigeHole(r, {
            'a': vol('a', 5, holes: [1, 2, 3]),
            'b': vol('b', 5, holes: [1, 2, 3]),
          }, 1),
          4);
    });
    test('half ingevuld blijft staan', () {
      expect(
          huidigeHole(r, {
            'a': vol('a', 5, holes: [1, 2, 3]),
            'b': vol('b', 5, holes: [1, 2]),
          }, 1),
          3);
    });
    test('start op hole 10', () {
      expect(
          huidigeHole(r, {
            'a': vol('a', 5, holes: [10, 11]),
            'b': vol('b', 5, holes: [10, 11]),
          }, 1),
          12);
      expect(
          huidigeHole(r, {
            'a': vol('a', 5, holes: [for (var i = 10; i <= 18; i++) i]),
            'b': vol('b', 5, holes: [for (var i = 10; i <= 18; i++) i]),
          }, 1),
          1);
    });
  });
}
