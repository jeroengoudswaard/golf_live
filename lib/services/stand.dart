// Leaderboard: stand, gelijke stand en prijzen (pure Dart).
import '../models/models.dart';
import 'prijzen.dart';
import 'scoring.dart';

class StandRegel {
  final RondeSpeler speler;

  /// Holes met een echte score.
  final int gespeeld;

  /// Holes die meetellen (bij een gestopte deelnemer ook de aangevulde).
  final int geteld;
  final int punten;
  final int bruto;
  final int tegenPar;
  final bool nr;
  final Gestopt? gestopt;
  final bool deelnemer;
  /// Waarde per beslisregel (punten op de laatste holes, of de PH).
  final Map<Beslissing, int> beslissers;
  int? plaats;
  bool gedeeld = false;
  int prijs = 0;

  StandRegel({
    required this.speler,
    required this.gespeeld,
    required this.geteld,
    required this.punten,
    required this.bruto,
    required this.tegenPar,
    required this.nr,
    required this.gestopt,
    required this.deelnemer,
    required this.beslissers,
  });

  /// Heeft iets dat meetelt: een score, of gestopt met aangevulde holes.
  /// Wie nog niet begonnen is, staat onderaan zonder plaats, +/− of prijs.
  bool get begonnen => geteld > 0;

  /// Kan winnen: doet mee om de prijzen, heeft geen NR en is begonnen.
  bool get kanWinnen => deelnemer && !nr && begonnen;
}

class GelijkeStand {
  final int plaats;
  final String winnaar;
  final String tweede;
  final Beslissing op;
  final int waardeWinnaar;
  final int waardeTweede;
  const GelijkeStand(this.plaats, this.winnaar, this.tweede, this.op,
      this.waardeWinnaar, this.waardeTweede);
}

class Stand {
  final List<StandRegel> regels;
  final int deelnemers;
  final int pot;
  final List<int>? prijzen; // null = geen automatische verdeling
  final bool alleBinnen;
  final List<GelijkeStand> uitleg;
  const Stand({
    required this.regels,
    required this.deelnemers,
    required this.pot,
    required this.prijzen,
    required this.alleBinnen,
    required this.uitleg,
  });

  /// Nog niemand heeft een score: alleen namen en "Nog geen scores".
  bool get leeg => !regels.any((r) => r.begonnen);

  List<String> get winnaars =>
      [for (final r in regels) if (r.plaats == 1) r.speler.naam];

  /// Saldo per speler (prijs − inleg), alleen deelnemers; som = 0.
  Map<String, int> saldi(int inleg) => {
        for (final r in regels)
          if (r.deelnemer) r.speler.lidId: r.prijs - inleg,
      };
}

Stand berekenStand(Ronde ronde, Map<String, SpelerScores> scores) {
  final nummers = ronde.holeNummers;
  final pureStroke = ronde.vorm == Vorm.strokeplay && !ronde.metMaximum;
  final regels = <StandRegel>[];
  var alleBinnen = true;

  for (final s in ronde.spelers.values) {
    final sc = scores[s.lidId];
    final holes = sc?.holes ?? const <int, int>{};
    final gestopt = sc?.gestopt;
    final sh = SpelerHoles.voor(ronde, s);
    final deelnemer = gestopt == null || gestopt.inPot;
    // Een gestopte deelnemer: niet gespeelde holes tellen als het maximum
    // (0 punten, +2). Niet bij pure strokeplay: daar is het NR.
    final aanvullen = gestopt != null && gestopt.inPot && !pureStroke;

    var gespeeld = 0, geteld = 0, punten = 0, bruto = 0, netPar = 0;
    final puntenPerHole = <int, int>{};
    for (final nr in nummers) {
      var score = holes[nr];
      if (score != null) gespeeld++;
      if (score == null && aanvullen) score = sh.maximum(nr);
      if (score == null) {
        if (gestopt == null) alleBinnen = false;
        continue;
      }
      geteld++;
      final p = sh.punten(nr, score);
      puntenPerHole[nr] = p;
      punten += p;
      bruto += score;
      netPar += sh.par[nr]! + sh.slagen[nr]!;
    }
    final tegenPar =
        ronde.vorm == Vorm.stableford ? 2 * geteld - punten : bruto - netPar;
    final mist = geteld < nummers.length;
    final nr = pureStroke && (gestopt != null || (!ronde.open && mist));

    int laatste(int k) {
      var t = 0;
      for (final h in nummers.sublist(nummers.length - k)) {
        t += puntenPerHole[h] ?? 0;
      }
      return t;
    }

    regels.add(StandRegel(
      speler: s,
      gespeeld: gespeeld,
      geteld: geteld,
      punten: punten,
      bruto: bruto,
      tegenPar: tegenPar,
      nr: nr,
      gestopt: gestopt,
      deelnemer: deelnemer,
      beslissers: {
        Beslissing.laatste3: laatste(3),
        Beslissing.laatste6: laatste(6),
        Beslissing.laatste9: laatste(9),
        Beslissing.laatsteHole: laatste(1),
        Beslissing.handicap: ronde.phVan(s),
      },
    ));
  }

  // Volgorde: wie kan winnen, dan NR (deelnemer), dan niet-deelnemers, dan
  // wie nog niet begonnen is. Meer punten wint; bij de handicap wint de
  // laagste PH.
  int vergelijkOp(Beslissing k, StandRegel a, StandRegel b) =>
      k == Beslissing.handicap
          ? a.beslissers[k]!.compareTo(b.beslissers[k]!)
          : b.beslissers[k]!.compareTo(a.beslissers[k]!);
  int groep(StandRegel r) => !r.begonnen
      ? 3
      : r.kanWinnen
          ? 0
          : (r.deelnemer ? 1 : 2);
  int vergelijkPrestatie(StandRegel a, StandRegel b) {
    var c = a.tegenPar.compareTo(b.tegenPar);
    if (c != 0) return c;
    for (final k in ronde.beslissers) {
      c = vergelijkOp(k, a, b);
      if (c != 0) return c;
    }
    return 0;
  }

  regels.sort((a, b) {
    var c = groep(a).compareTo(groep(b));
    if (c != 0) return c;
    c = vergelijkPrestatie(a, b);
    if (c != 0) return c;
    return a.speler.naam.toLowerCase().compareTo(b.speler.naam.toLowerCase());
  });

  // Plaatsen (gedeeld bij volledig gelijk).
  final winnaars = regels.where((r) => r.kanWinnen).toList();
  for (var i = 0; i < winnaars.length; i++) {
    if (i > 0 && vergelijkPrestatie(winnaars[i - 1], winnaars[i]) == 0) {
      winnaars[i].plaats = winnaars[i - 1].plaats;
      winnaars[i].gedeeld = true;
      winnaars[i - 1].gedeeld = true;
    } else {
      winnaars[i].plaats = i + 1;
    }
  }

  // Prijzen.
  final deelnemers = regels.where((r) => r.deelnemer).length;
  final pot = ronde.inleg * deelnemers;
  final prijzen = prijzenInCenten(deelnemers, ronde.inleg);
  if (prijzen != null) {
    var i = 0;
    var uitgekeerd = 0;
    while (i < winnaars.length && i < prijzen.length) {
      var j = i;
      while (j + 1 < winnaars.length &&
          winnaars[j + 1].plaats == winnaars[i].plaats) {
        j++;
      }
      var samen = 0;
      for (var k = i; k <= j; k++) {
        if (k < prijzen.length) samen += prijzen[k];
      }
      final delen = verdeelCenten(samen, j - i + 1);
      for (var k = i; k <= j; k++) {
        winnaars[k].prijs = delen[k - i];
      }
      uitgekeerd += samen;
      i = j + 1;
    }
    // Niet uit te keren (te weinig spelers zonder NR): terug naar iedereen.
    // Zolang er deelnemers nog niet begonnen zijn, is dat nog niet bekend.
    final rest = pot - uitgekeerd;
    final terug = regels.where((r) => r.deelnemer).toList();
    final wachten = ronde.open && terug.any((r) => !r.begonnen);
    if (rest > 0 && !wachten) {
      final delen = verdeelCenten(rest, terug.length);
      for (var k = 0; k < terug.length; k++) {
        terug[k].prijs += delen[k];
      }
    }
  }

  // Uitleg bij gelijke stand die door de beslisregels is beslecht, alleen
  // waar het om een prijs (of de top 3) gaat.
  final grens = prijzen?.length ?? 3;
  final uitleg = <GelijkeStand>[];
  for (var i = 1; i < winnaars.length; i++) {
    final a = winnaars[i - 1], b = winnaars[i];
    if (a.tegenPar != b.tegenPar || a.plaats == b.plaats) continue;
    // Wie nog niet gespeeld heeft, staat alleen toevallig gelijk.
    if (a.gespeeld == 0 || b.gespeeld == 0) continue;
    if ((a.plaats ?? 99) > grens) break;
    final op = ronde.beslissers.firstWhere((k) => vergelijkOp(k, a, b) != 0);
    uitleg.add(GelijkeStand(a.plaats!, a.speler.naam, b.speler.naam, op,
        a.beslissers[op]!, b.beslissers[op]!));
  }

  return Stand(
    regels: regels,
    deelnemers: deelnemers,
    pot: pot,
    prijzen: prijzen,
    alleBinnen: alleBinnen,
    uitleg: uitleg,
  );
}

/// Huidige hole van een flight: de eerste onvolledige hole na een volledige
/// (ook bij een start op hole 10). Niemand begonnen: de eerste hole.
int huidigeHole(Ronde ronde, Map<String, SpelerScores> scores, int flight) {
  final nummers = ronde.holeNummers;
  final spelers = [
    for (final s in ronde.spelersVanFlight(flight))
      if (scores[s.lidId]?.gestopt == null) s.lidId
  ];
  if (spelers.isEmpty) return nummers.first;
  bool vol(int nr) => spelers.every((id) => scores[id]?.holes[nr] != null);
  bool iets(int nr) => spelers.any((id) => scores[id]?.holes[nr] != null);
  final n = nummers.length;
  if (nummers.every(vol)) return nummers.last;
  for (var i = 0; i < n; i++) {
    final nr = nummers[i];
    final vorige = nummers[(i - 1 + n) % n];
    if (!vol(nr) && vol(vorige)) return nr;
  }
  // Geen volledige hole: de eerste waar iets is ingevuld, anders hole 1.
  for (final nr in nummers) {
    if (iets(nr) && !vol(nr)) return nr;
  }
  return nummers.first;
}
