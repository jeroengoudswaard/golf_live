import 'package:flutter_test/flutter_test.dart';
import 'package:golf_live/models/models.dart';
import 'package:golf_live/services/scoring.dart';

import 'helpers.dart';

void main() {
  group('handicap', () {
    test('course handicap 18 holes', () {
      // 18 × 132/113 + (72.2 − 72) = 21.027 + 0.2
      expect(courseHandicap(hi: 18, cr: 72.2, sr: 132, par: 72),
          closeTo(21.227, 0.001));
    });

    test('playing handicap met allowance', () {
      expect(playingHandicap(21.227, 100), 21);
      expect(playingHandicap(21.227, 95), 20); // 20.166
      expect(playingHandicap(21.5, 100), 22); // .5 naar boven
    });

    test('9 holes: HI/2 op 1 decimaal', () {
      expect(hi9(18.3), 9.2); // 9.15 → 9.2
      expect(hi9(5.0), 2.5);
    });

    test('9 holes zonder rating: helft CR en par, zelfde SR', () {
      const tee = Tee(
          kleur: 'geel', heren: true, r18: Rating(cr: 72.2, sr: 132, par: 72));
      final r = ratingVoor(tee, HolesKeuze.voor9);
      expect(r.benadering, isTrue);
      expect(r.rating.cr, 36.1);
      expect(r.rating.sr, 132);
      expect(r.rating.par, 36);
      // HI 18 → 9.0 × 132/113 + 0.1 = 10.61 → 11
      expect(
          phVoor(
              hi: 18, rating: r.rating, holes: HolesKeuze.voor9, allowance: 100),
          11);
    });

    test('9 holes met eigen rating', () {
      const tee = Tee(
          kleur: 'geel',
          heren: true,
          r18: Rating(cr: 72.2, sr: 132, par: 72),
          achter9: Rating(cr: 35.8, sr: 128, par: 36));
      final r = ratingVoor(tee, HolesKeuze.achter9);
      expect(r.benadering, isFalse);
      expect(r.rating.cr, 35.8);
    });
  });

  group('slagen per hole', () {
    final si18 = {for (var i = 1; i <= 18; i++) i: i};

    test('PH 22: 1 per hole en 1 extra op SI 1–4', () {
      final s = slagenPerHole(22, si18);
      expect(s[1], 2);
      expect(s[4], 2);
      expect(s[5], 1);
      expect(s[18], 1);
      expect(s.values.reduce((a, b) => a + b), 22);
    });

    test('PH 40: 2 per hole, 3 op SI 1–4', () {
      final s = slagenPerHole(40, si18);
      expect(s[4], 3);
      expect(s[5], 2);
    });

    test('plus-handicap geeft terug vanaf de hoogste SI', () {
      final s = slagenPerHole(-2, si18);
      expect(s[18], -1);
      expect(s[17], -1);
      expect(s[16], 0);
      expect(s.values.reduce((a, b) => a + b), -2);
    });

    test('9 holes: laagste SI van de gespeelde holes', () {
      final si = {10: 2, 11: 18, 12: 6, 13: 10, 14: 14, 15: 4, 16: 16, 17: 8, 18: 12};
      final s = slagenPerHole(11, si);
      // 11 = 9 + 2: extra op SI 2 (hole 10) en SI 4 (hole 15)
      expect(s[10], 2);
      expect(s[15], 2);
      expect(s[12], 1);
      expect(s.values.reduce((a, b) => a + b), 11);
    });
  });

  test('stableford en WHS-maximum', () {
    expect(stablefordPunten(par: 4, slagen: 1, score: 5), 2);
    expect(stablefordPunten(par: 4, slagen: 1, score: 3), 4);
    expect(stablefordPunten(par: 4, slagen: 1, score: 9), 0);
    // Voorbeeld CLAUDE.md: PH 18, par 4 → 7
    expect(whsMaximum(par: 4, slagen: 1), 7);
  });

  test('dames gebruiken eigen par en SI als die er zijn', () {
    final holes = [
      for (var i = 1; i <= 18; i++)
        BaanHole(nr: i, par: 4, si: i, parDames: i == 1 ? 5 : null, siDames: 19 - i),
    ];
    final r = testRonde([testSpeler('a', ph: 1, g: 'v')], baanHoles: holes);
    final sh = SpelerHoles.voor(r, r.spelers['a']!);
    expect(sh.par[1], 5);
    expect(sh.si[18], 1);
    expect(sh.slagen[18], 1);
    expect(sh.slagen[1], 0);
  });

  test('plusMin', () {
    expect(plusMin(0), 'E');
    expect(plusMin(3), '+3');
    expect(plusMin(-2), '−2');
  });
}
