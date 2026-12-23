import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:golf_live/services/flights.dart';
import 'package:golf_live/services/prijzen.dart';
import 'package:golf_live/services/verrekenen.dart';

/// Referentie: klassieke bitmask-DP over spelers (alleen kleine groepen).
int minimaalAantal(List<int> saldi) {
  final v = saldi.where((s) => s != 0).toList();
  final n = v.length;
  final dp = List<int>.filled(1 << n, 0);
  final som = List<int>.filled(1 << n, 0);
  for (var m = 1; m < (1 << n); m++) {
    final laag = m & -m;
    final i = laag.bitLength - 1;
    som[m] = som[m ^ laag] + v[i];
    var beste = 0;
    for (var j = 0; j < n; j++) {
      if (m & (1 << j) != 0 && dp[m ^ (1 << j)] > beste) beste = dp[m ^ (1 << j)];
    }
    dp[m] = beste + (som[m] == 0 ? 1 : 0);
  }
  return n - dp[(1 << n) - 1];
}

void controleer(Map<String, int> saldo) {
  final b = verreken(saldo);
  final rest = Map<String, int>.of(saldo);
  for (final x in b) {
    expect(x.bedrag, greaterThan(0));
    rest[x.van] = rest[x.van]! + x.bedrag;
    rest[x.naar] = rest[x.naar]! - x.bedrag;
  }
  expect(rest.values.every((v) => v == 0), isTrue, reason: 'ieders saldo 0');
  if (saldo.length <= 14) {
    expect(b.length, minimaalAantal(saldo.values.toList()), reason: '$saldo');
  }
}

void main() {
  group('prijzen', () {
    test('elke rij is gelijk aan de pot (3–40 spelers)', () {
      for (var n = 3; n <= 40; n++) {
        final e = verdelingInEuro(n)!;
        expect(e.reduce((a, b) => a + b), n * 5, reason: 'n=$n');
        expect(e.every((x) => x > 0 && x % 5 == 0), isTrue, reason: 'n=$n');
        // Hogere plaats nooit minder dan een lagere.
        for (var i = 1; i < e.length; i++) {
          expect(e[i - 1] >= e[i], isTrue, reason: 'n=$n');
        }
      }
    });

    test('tabel uit CLAUDE.md', () {
      expect(verdelingInEuro(3), [10, 5]);
      expect(verdelingInEuro(4), [15, 5]);
      expect(verdelingInEuro(8), [25, 10, 5]);
      expect(verdelingInEuro(20), [60, 35, 5]);
    });

    test('groep van 30', () {
      expect(verdelingInEuro(30), [90, 50, 10]);
    });

    test('buiten bereik: geen verdeling', () {
      expect(verdelingInEuro(2), isNull);
      expect(verdelingInEuro(41), isNull);
      expect(prijzenInCenten(8, 0), isNull);
    });

    test('andere inleg schaalt mee, in centen', () {
      expect(prijzenInCenten(8, 500), [2500, 1000, 500]);
      expect(prijzenInCenten(8, 1000), [5000, 2000, 1000]);
      expect(prijzenInCenten(8, 250), [1250, 500, 250]);
      for (var n = 3; n <= 40; n++) {
        for (final inleg in [100, 250, 300, 500, 750, 1000]) {
          expect(prijzenInCenten(n, inleg)!.reduce((a, b) => a + b), n * inleg);
        }
      }
    });

    test('centen verdelen', () {
      expect(verdeelCenten(1000, 3), [334, 333, 333]);
      expect(verdeelCenten(1500, 2), [750, 750]);
    });
  });

  group('verrekenen', () {
    test('eenvoudig: 8 spelers, 3 prijzen', () {
      // 25, 10, 5 bij inleg 5
      final saldo = {
        'a': 2000, 'b': 500, 'c': 0,
        'd': -500, 'e': -500, 'f': -500, 'g': -500, 'h': -500,
      };
      controleer(saldo);
      expect(verreken(saldo).length, 5); // b krijgt van één, a van vier
    });

    test('gedeelde prijs met oneven centen', () {
      controleer({'a': 1667, 'b': 1667, 'c': -334, 'd': -500, 'e': -500,
        'f': -500, 'g': -500, 'h': -500, 'i': -500});
    });

    test('willekeurige kleine groepen zijn minimaal', () {
      final rnd = Random(7);
      for (var t = 0; t < 300; t++) {
        final n = 2 + rnd.nextInt(10);
        final saldo = <String, int>{};
        var som = 0;
        for (var i = 0; i < n - 1; i++) {
          final v = (rnd.nextInt(9) - 4) * 250;
          saldo['p$i'] = v;
          som += v;
        }
        saldo['p${n - 1}'] = -som;
        controleer(saldo);
      }
    });

    test('groep van 30 is snel en klopt', () {
      // 30 × € 5 = 150: 90, 50, 10
      final saldo = <String, int>{
        'w1': 9000 - 500, 'w2': 5000 - 500, 'w3': 1000 - 500,
        for (var i = 0; i < 27; i++) 'v$i': -500,
      };
      final sw = Stopwatch()..start();
      final b = verreken(saldo);
      expect(sw.elapsedMilliseconds, lessThan(500));
      controleer(saldo);
      // Iedereen die verliest betaalt één keer: 27 betalingen.
      expect(b.length, 27);
    });

    test('stopper die niet meedoet staat er niet in', () {
      controleer({'a': 1000, 'b': -500, 'c': -500});
    });

    test('som ongelijk aan 0 is een fout', () {
      expect(() => verreken({'a': 1}), throwsArgumentError);
    });
  });

  group('flights', () {
    test('max 4, zo gelijk mogelijk', () {
      expect(flightGroottes(4), [4]);
      expect(flightGroottes(5), [3, 2]);
      expect(flightGroottes(10), [4, 3, 3]);
      expect(flightGroottes(30), [4, 4, 4, 4, 4, 4, 3, 3]);
    });

    test('husselen houdt alle spelers', () {
      final f = husselFlights(List.generate(13, (i) => i), random: Random(1));
      expect(f.expand((x) => x).toSet().length, 13);
      expect(f.every((x) => x.length <= 4), isTrue);
    });
  });

  group('wie betaalt wie: indeling van de sheet', () {
    // 8 spelers, € 5: 1e 25, 2e 10, 3e 5. Saldi in centen.
    final saldi = {
      'a': 2000, 'b': 500, 'c': 0, 'd': -500,
      'e': -500, 'f': -500, 'g': -500, 'h': -500,
    };
    final betalingen = verreken(saldi);

    test('elke betaling precies één keer; jouw betalingen bovenaan', () {
      for (final ik in [...saldi.keys, null, 'toeschouwer']) {
        final v = splitsBetalingen(betalingen, ik);
        final alle = [
          ...v.mijn,
          for (final (_, l) in v.anderen) ...l,
        ];
        expect(alle.length, betalingen.length, reason: '$ik');
        expect(alle.toSet().length, betalingen.length, reason: '$ik');
        expect(v.mijn.every((b) => b.van == ik || b.naar == ik), isTrue);
        for (final (o, l) in v.anderen) {
          expect(l.every((b) => b.naar == o && b.van != ik && b.naar != ik),
              isTrue);
        }
      }
    });

    test('ontvanger: zijn eigen geld staat alleen bovenaan', () {
      final v = splitsBetalingen(betalingen, 'a');
      expect(v.mijn, isNotEmpty);
      expect(v.mijn.every((b) => b.naar == 'a'), isTrue);
      expect(v.anderen.any((x) => x.$1 == 'a'), isFalse);
    });

    test('betaler en ontvanger tegelijk: eerst wat je betaalt', () {
      final v = splitsBetalingen(const [
        Betaling('x', 'ik', 300),
        Betaling('ik', 'y', 500),
      ], 'ik');
      expect(v.mijn.first.van, 'ik');
      expect(v.anderen, isEmpty);
    });
  });
}
