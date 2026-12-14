import '../models/models.dart';
import 'scoring.dart';

/// Tee-keuze: kleur plus heren- of damesrating.
class TeeKeuze {
  final String kleur;
  final bool heren;
  const TeeKeuze(this.kleur, this.heren);
  @override
  bool operator ==(Object other) =>
      other is TeeKeuze && other.kleur == kleur && other.heren == heren;
  @override
  int get hashCode => Object.hash(kleur, heren);
}

/// Alles wat bij "Nieuwe ronde" gekozen wordt.
class RondeOpzet {
  final List<String> spelers = []; // lidIds
  List<List<String>> flights = [];
  String? baanId;
  HolesKeuze holes = HolesKeuze.h18;
  Vorm vorm = Vorm.stableford;
  MaxScore maxScore = MaxScore.whs;
  int inleg = 500;

  /// Gelijke stand: alle regels in volgorde; [beslissersUit] staan uit.
  List<Beslissing> beslisVolgorde = [...kBeslissersStandaard];
  final Set<Beslissing> beslissersUit = {};
  List<Beslissing> get beslissers =>
      [for (final b in beslisVolgorde) if (!beslissersUit.contains(b)) b];

  /// Slagencorrectie per deelnemer (lidId → 1 of 2), alleen beheerder.
  /// Vermeldingen van spelers die eruit gaan blijven staan: dan verandert de
  /// map niet voor wie geen beheerder is (de rules eisen dat).
  final Map<String, int> correcties = {};

  /// "Verschillende tees" (Meer, per telefoon). Uit: [eenTee] voor iedereen.
  bool verschillendeTees = false;
  TeeKeuze? eenTee;

  /// Aan: afwijkende keuze per speler (standaard: tee en geslacht van het lid).
  final Map<String, TeeKeuze> perSpeler = {};

  /// Bij "Ronde aanpassen": de ronde zoals hij nu is. Dan blijven HI en
  /// allowance zoals ze bij de start gekopieerd zijn (een nieuwe speler krijgt
  /// zijn huidige HI).
  Ronde? bestaand;

  RondeOpzet();

  RondeOpzet.uitRonde(Ronde r) : bestaand = r {
    final perFlight = <int, List<String>>{};
    for (final sp in r.spelers.values) {
      (perFlight[sp.flight] ??= []).add(sp.lidId);
    }
    flights = [for (final f in perFlight.keys.toList()..sort()) perFlight[f]!];
    spelers.addAll([for (final f in flights) ...f]);
    baanId = r.baanId;
    holes = r.holes;
    vorm = r.vorm;
    maxScore = r.maxScore;
    inleg = r.inleg;
    correcties.addAll(r.correcties);
    beslisVolgorde = [
      ...r.beslissers,
      for (final b in kBeslissersStandaard) if (!r.beslissers.contains(b)) b
    ];
    beslissersUit.addAll(beslisVolgorde.where((b) => !r.beslissers.contains(b)));
    for (final sp in r.spelers.values) {
      perSpeler[sp.lidId] = TeeKeuze(sp.tee, !sp.dame);
    }
    final kleuren = perSpeler.values.toSet();
    if (kleuren.length == 1) eenTee = kleuren.first;
    verschillendeTees = kleuren.length > 1;
  }

  /// Had de ronde al verschillende tees? Dan blijft die stand aan.
  bool get teesVastAan => bestaand != null && perSpeler.values.toSet().length > 1;
}

/// Bestaat deze tee (kleur + geslacht) op de baan?
bool teeBestaat(Baan baan, TeeKeuze k) =>
    baan.tees.any((t) => t.kleur == k.kleur && t.heren == k.heren);

/// Standaardkeuze voor een lid: zijn eigen tee en geslacht, of iets dat lijkt.
TeeKeuze standaardTee(Lid lid, Baan baan) {
  final heren = !lid.dame;
  final eigen = TeeKeuze(lid.standaardTee, heren);
  if (teeBestaat(baan, eigen)) return eigen;
  final zelfdeGeslacht = baan.tees.where((t) => t.heren == heren);
  final t = zelfdeGeslacht.isNotEmpty ? zelfdeGeslacht.first : baan.tees.first;
  return TeeKeuze(t.kleur, t.heren);
}

/// Eén tee voor de hele groep: de meest gekozen standaardtee (heren, tenzij
/// iedereen dame is).
TeeKeuze groepsTee(List<Lid> leden, Baan baan) {
  final heren = leden.isEmpty || leden.any((l) => !l.dame);
  final telling = <String, int>{};
  for (final l in leden) {
    telling[l.standaardTee] = (telling[l.standaardTee] ?? 0) + 1;
  }
  final kleuren = telling.keys.toList()
    ..sort((a, b) => telling[b]!.compareTo(telling[a]!));
  for (final k in kleuren) {
    if (teeBestaat(baan, TeeKeuze(k, heren))) return TeeKeuze(k, heren);
  }
  final t = baan.tees.firstWhere((t) => t.heren == heren, orElse: () => baan.tees.first);
  return TeeKeuze(t.kleur, t.heren);
}

/// Tee die een lid in deze ronde speelt.
TeeKeuze teeVan(Lid lid, Baan baan, RondeOpzet o) {
  if (!o.verschillendeTees) {
    final e = o.eenTee;
    if (e != null && teeBestaat(baan, e)) return e;
    return groepsTee([lid], baan);
  }
  final k = o.perSpeler[lid.id];
  if (k != null && teeBestaat(baan, k)) return k;
  return standaardTee(lid, baan);
}

/// Spelers van wie het geslacht niet past bij de ene groepstee.
List<Lid> anderGeslacht(List<Lid> leden, TeeKeuze tee) =>
    [for (final l in leden) if (l.dame == tee.heren) l];

/// Speler met gekopieerde HI, rating en playing handicap.
RondeSpeler bouwSpeler(Lid lid, Baan baan, RondeOpzet o, int allowance,
    {required int flight}) {
  final k = teeVan(lid, baan, o);
  final tee = baan.teeVoor(k.kleur, !k.heren)!;
  final r = ratingVoor(tee, o.holes);
  return RondeSpeler(
    lidId: lid.id,
    naam: lid.naam,
    hi: lid.handicapIndex,
    tee: k.kleur,
    cr: r.rating.cr,
    sr: r.rating.sr,
    par: r.rating.par,
    ph: phVoor(
        hi: lid.handicapIndex,
        rating: r.rating,
        holes: o.holes,
        allowance: allowance),
    flight: flight,
    // Par en SI volgen de gekozen rating (dames-tee = dames-par/SI).
    geslacht: tee.heren ? 'm' : 'v',
    benadering: r.benadering,
  );
}

/// Ronde plus scoredocumenten. [emailsVan] geeft de e-mailadressen van een
/// lid (golfToegang); die komen in `flightEmails` voor de rechten.
(Ronde, List<SpelerScores>) bouwRonde({
  required String id,
  required int datum,
  required String maker,
  required RondeOpzet opzet,
  required Map<String, Lid> leden,
  required Baan baan,
  required int allowance,
  required List<String> Function(String lidId) emailsVan,
}) {
  final spelers = <String, RondeSpeler>{};
  for (var f = 0; f < opzet.flights.length; f++) {
    for (final lidId in opzet.flights[f]) {
      final lid = leden[lidId];
      if (lid == null) continue;
      spelers[lidId] = bouwSpeler(lid, baan, opzet, allowance, flight: f + 1);
    }
  }
  final ronde = Ronde(
    id: id,
    datum: datum,
    maker: maker,
    baanId: baan.id,
    baanNaam: baan.naam,
    baanHoles: baan.holes,
    holes: opzet.holes,
    vorm: opzet.vorm,
    allowance: allowance,
    maxScore: opzet.vorm == Vorm.stableford ? MaxScore.whs : opzet.maxScore,
    inleg: opzet.inleg,
    status: 'open',
    spelers: spelers,
    beslissers: opzet.beslissers,
    correcties: {
      for (final e in opzet.correcties.entries)
        if (e.value > 0) e.key: e.value
    },
  );
  final scores = <SpelerScores>[];
  for (var f = 0; f < opzet.flights.length; f++) {
    final emails = <String>{
      for (final lidId in opzet.flights[f]) ...emailsVan(lidId),
    }.toList()
      ..sort();
    for (final lidId in opzet.flights[f]) {
      if (!spelers.containsKey(lidId)) continue;
      scores.add(SpelerScores(lidId: lidId, flight: f + 1, flightEmails: emails));
    }
  }
  return (ronde, scores);
}
