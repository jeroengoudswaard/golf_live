import 'package:golf_live/models/models.dart';

/// Baan met par 4 en SI = holenummer (tenzij anders opgegeven).
List<BaanHole> testHoles({List<int>? par, List<int>? si}) => [
      for (var i = 1; i <= 18; i++)
        BaanHole(nr: i, par: par?[i - 1] ?? 4, si: si?[i - 1] ?? i),
    ];

RondeSpeler testSpeler(String id, {int ph = 18, int flight = 1, String g = 'm'}) =>
    RondeSpeler(
      lidId: id,
      naam: id,
      hi: 18,
      tee: 'geel',
      cr: 72,
      sr: 113,
      par: 72,
      ph: ph,
      flight: flight,
      geslacht: g,
    );

Ronde testRonde(
  List<RondeSpeler> spelers, {
  Vorm vorm = Vorm.stableford,
  MaxScore max = MaxScore.whs,
  HolesKeuze holes = HolesKeuze.h18,
  int inleg = 500,
  String status = 'open',
  List<BaanHole>? baanHoles,
}) =>
    Ronde(
      id: 'r1',
      datum: 0,
      maker: 'maker@x.nl',
      baanId: 'b1',
      baanNaam: 'Testbaan',
      baanHoles: baanHoles ?? testHoles(),
      holes: holes,
      vorm: vorm,
      allowance: 100,
      maxScore: max,
      inleg: inleg,
      status: status,
      spelers: {for (final s in spelers) s.lidId: s},
    );

/// Alle holes dezelfde score.
SpelerScores vol(String id, int score,
        {Map<int, int> anders = const {},
        Gestopt? gestopt,
        List<int>? holes}) =>
    SpelerScores(
      lidId: id,
      flight: 1,
      flightEmails: const [],
      gestopt: gestopt,
      holes: {
        for (final h in holes ?? [for (var i = 1; i <= 18; i++) i]) h: score,
        ...anders,
      },
    );
