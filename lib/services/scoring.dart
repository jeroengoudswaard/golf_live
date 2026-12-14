// Rekenregels (pure Dart, zie CLAUDE.md "Rekenregels"). Getest in
// test/scoring_test.dart.
import '../models/models.dart';

/// Course handicap (niet afgerond): `HI × SR/113 + (CR − par)`.
double courseHandicap(
        {required double hi,
        required double cr,
        required int sr,
        required int par}) =>
    hi * sr / 113 + (cr - par);

/// HI voor 9 holes: de helft, op 1 decimaal.
double hi9(double hi) => (hi / 2 * 10).round() / 10;

/// Playing handicap: `round(course handicap × allowance)`.
int playingHandicap(double ch, int allowance) =>
    (ch * allowance / 100 + 1e-9).round();

/// Rating die een speler in een ronde gebruikt. Bij 9 holes zonder eigen
/// rating: helft van CR en par, zelfde SR ([benadering] = true).
({Rating rating, bool benadering}) ratingVoor(Tee tee, HolesKeuze holes) {
  switch (holes) {
    case HolesKeuze.h18:
      return (rating: tee.r18, benadering: false);
    case HolesKeuze.voor9:
    case HolesKeuze.achter9:
      final eigen = holes == HolesKeuze.voor9 ? tee.voor9 : tee.achter9;
      if (eigen != null) return (rating: eigen, benadering: false);
      return (
        rating: Rating(
            cr: (tee.r18.cr / 2 * 10).round() / 10,
            sr: tee.r18.sr,
            par: (tee.r18.par / 2).round()),
        benadering: true
      );
  }
}

/// Playing handicap voor een speler op een tee.
int phVoor(
    {required double hi,
    required Rating rating,
    required HolesKeuze holes,
    required int allowance}) {
  final h = holes == HolesKeuze.h18 ? hi : hi9(hi);
  return playingHandicap(
      courseHandicap(hi: h, cr: rating.cr, sr: rating.sr, par: rating.par),
      allowance);
}

/// Slagen per hole: `PH ~/ n` plus 1 voor de `PH % n` holes met de laagste
/// SI van de gespeelde holes. Plus-handicap (PH < 0): slagen terug vanaf de
/// hoogste SI. [siPerHole]: holenummer → SI van de gespeelde holes.
Map<int, int> slagenPerHole(int ph, Map<int, int> siPerHole) {
  final n = siPerHole.length;
  if (n == 0) return {};
  final opSi = siPerHole.keys.toList()
    ..sort((a, b) {
      final c = siPerHole[a]!.compareTo(siPerHole[b]!);
      return c != 0 ? c : a.compareTo(b);
    });
  final m = ph.abs();
  final basis = m ~/ n;
  final extra = m % n;
  final teken = ph < 0 ? -1 : 1;
  // Positief: laagste SI eerst; plus: hoogste SI eerst.
  final volgorde = ph < 0 ? opSi.reversed.toList() : opSi;
  return {
    for (var i = 0; i < volgorde.length; i++)
      volgorde[i]: teken * (basis + (i < extra ? 1 : 0)),
  };
}

/// Stablefordpunten op een hole: `max(0, 2 + par + slagen − score)`.
int stablefordPunten(
        {required int par, required int slagen, required int score}) =>
    (2 + par + slagen - score).clamp(0, 99);

/// WHS-maximum (netto dubbel bogey): `par + 2 + slagen`.
int whsMaximum({required int par, required int slagen}) => par + 2 + slagen;

/// Per speler per hole alles wat het scherm nodig heeft.
class SpelerHoles {
  final RondeSpeler speler;
  final List<int> nummers; // volgorde van de ronde
  final Map<int, int> par;
  final Map<int, int> si;
  final Map<int, int> slagen;
  SpelerHoles._(this.speler, this.nummers, this.par, this.si, this.slagen);

  factory SpelerHoles.voor(Ronde r, RondeSpeler s) {
    final nummers = r.holeNummers;
    final par = <int, int>{};
    final si = <int, int>{};
    for (final nr in nummers) {
      final h = r.hole(nr);
      par[nr] = h.parVoor(s.dame);
      si[nr] = h.siVoor(s.dame);
    }
    return SpelerHoles._(s, nummers, par, si, slagenPerHole(r.phVan(s), si));
  }

  int maximum(int nr) => whsMaximum(par: par[nr]!, slagen: slagen[nr]!);
  int punten(int nr, int score) =>
      stablefordPunten(par: par[nr]!, slagen: slagen[nr]!, score: score);
}

/// Tekst voor het leaderboard: lager is beter, 0 = E.
String plusMin(int v) => v == 0 ? 'E' : (v > 0 ? '+$v' : '−${-v}');
