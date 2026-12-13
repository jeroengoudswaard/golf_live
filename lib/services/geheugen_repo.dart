import 'dart:async';

import '../models/models.dart';
import 'repo.dart';

/// Opslag in het geheugen: voor tests en de demo (`--dart-define=DEMO=true`).
/// Gedraagt zich als Firestore: streams geven meteen de huidige stand en
/// daarna elke wijziging.
class GeheugenRepo implements GolfRepo {
  @override
  String groepId = 'g1';

  final groepenMap = <String, Groep>{};

  /// Per groep: toegang, leden, instellingen, rondes en scores.
  final _toegang = <String, Map<String, Toegang>>{};
  final _leden = <String, Map<String, Lid>>{};
  final _inst = <String, Instellingen>{};
  final _rondes = <String, Map<String, Ronde>>{};
  final _scores = <String, Map<String, Map<String, SpelerScores>>>{};
  final banenMap = <String, Baan>{};

  Map<String, Toegang> get toegangen => _toegang.putIfAbsent(groepId, () => {});
  Map<String, Lid> get ledenMap => _leden.putIfAbsent(groepId, () => {});
  Instellingen get inst => _inst[groepId] ?? const Instellingen();
  set inst(Instellingen i) => _inst[groepId] = i;
  Map<String, Ronde> get rondesMap => _rondes.putIfAbsent(groepId, () => {});
  Map<String, Map<String, SpelerScores>> get scoresMap =>
      _scores.putIfAbsent(groepId, () => {});

  /// Toegang direct in een bepaalde groep zetten (demo en tests).
  Map<String, Toegang> toegangIn(String groep) => _toegang.putIfAbsent(groep, () => {});
  Map<String, Lid> ledenIn(String groep) => _leden.putIfAbsent(groep, () => {});

  final _wijziging = StreamController<void>.broadcast();
  int _teller = 0;

  void _klaar() => _wijziging.add(null);

  Stream<T> _volg<T>(T Function() lees) async* {
    yield lees();
    await for (final _ in _wijziging.stream) {
      yield lees();
    }
  }

  @override
  Stream<List<Toegang>> mijnGroepen(String email) => _volg(() => [
        for (final e in _toegang.entries)
          if (e.value[email] case final t?)
            Toegang(
                email: t.email,
                lidId: t.lidId,
                groepId: e.key,
                beheerder: t.beheerder,
                hoofdbeheerder: t.hoofdbeheerder),
      ]);
  @override
  Stream<Groep?> groep(String id) => _volg(() => groepenMap[id]);

  @override
  Future<void> maakGroep(Groep g,
      {required String maker, required String vanGroep, required Lid lid}) async {
    groepenMap[g.id] = g;
    toegangIn(g.id)[maker] = Toegang(
        email: maker, lidId: lid.id, groepId: g.id, beheerder: true, hoofdbeheerder: true);
    ledenIn(g.id)[lid.id] = lid;
    _klaar();
  }

  @override
  Future<void> hernoemGroep(String id, String naam) async {
    groepenMap[id] = Groep(id: id, naam: naam);
    _klaar();
  }

  @override
  Stream<List<Toegang>> alleToegang() =>
      _volg(() => toegangen.values.toList());
  @override
  Stream<List<Lid>> leden() => _volg(() => ledenMap.values.toList()
    ..sort((a, b) => a.naam.toLowerCase().compareTo(b.naam.toLowerCase())));
  @override
  Stream<List<Baan>> banen() => _volg(() => banenMap.values.toList()
    ..sort((a, b) => a.naam.compareTo(b.naam)));
  @override
  Stream<Instellingen> instellingen() => _volg(() => inst);
  @override
  Stream<List<Ronde>> rondes({int max = 30}) => _volg(() =>
      (rondesMap.values.toList()..sort((a, b) => b.datum.compareTo(a.datum)))
          .take(max)
          .toList());
  @override
  Stream<Ronde?> ronde(String id) => _volg(() => rondesMap[id]);
  @override
  Stream<ScoresStand> scores(String rondeId) =>
      _volg(() => ScoresStand(Map.of(scoresMap[rondeId] ?? {})));

  @override
  Future<void> bewaarToegang(Toegang t) async {
    toegangen[t.email] = t;
    _klaar();
  }

  @override
  Future<void> verwijderToegang(String email) async {
    toegangen.remove(email);
    _klaar();
  }

  @override
  Future<void> bewaarLid(Lid l) async {
    ledenMap[l.id] = l;
    _klaar();
  }

  @override
  Future<void> verwijderLid(String id) async {
    ledenMap.remove(id);
    _klaar();
  }

  @override
  Future<void> bewaarBaan(Baan b) async {
    banenMap[b.id] = b;
    _klaar();
  }

  @override
  Future<void> verwijderBaan(String id) async {
    banenMap.remove(id);
    _klaar();
  }

  @override
  Future<void> bewaarInstellingen(Instellingen i) async {
    inst = i;
    _klaar();
  }

  @override
  String nieuwId(String collectie) => '${collectie}_${++_teller}';

  @override
  Future<void> maakRonde(Ronde r, List<SpelerScores> scores) async {
    rondesMap[r.id] = r;
    scoresMap[r.id] = {for (final s in scores) s.lidId: s};
    _klaar();
  }

  @override
  Future<void> pasRondeAan(Ronde r,
      {required List<SpelerScores> nieuw,
      required List<SpelerScores> bijwerken,
      required List<String> weg}) async {
    rondesMap[r.id] = r;
    final m = scoresMap[r.id] ??= {};
    for (final s in nieuw) {
      m[s.lidId] = s;
    }
    for (final s in bijwerken) {
      final oud = m[s.lidId];
      m[s.lidId] = SpelerScores(
        lidId: s.lidId,
        flight: s.flight,
        flightEmails: s.flightEmails,
        gestopt: oud?.gestopt,
        holes: oud?.holes ?? const {},
      );
    }
    for (final id in weg) {
      m.remove(id);
    }
    _klaar();
  }

  SpelerScores _met(SpelerScores s,
          {Map<int, int>? holes, Gestopt? gestopt, bool wisGestopt = false}) =>
      SpelerScores(
        lidId: s.lidId,
        flight: s.flight,
        flightEmails: s.flightEmails,
        gestopt: wisGestopt ? null : (gestopt ?? s.gestopt),
        holes: holes ?? s.holes,
      );

  @override
  Future<void> zetScore(String rondeId, String lidId, int hole, int? score) async {
    final s = scoresMap[rondeId]?[lidId];
    if (s == null) return;
    final h = Map<int, int>.of(s.holes);
    if (score == null) {
      h.remove(hole);
    } else {
      h[hole] = score;
    }
    scoresMap[rondeId]![lidId] = _met(s, holes: h);
    _klaar();
  }

  @override
  Future<void> zetGestopt(String rondeId, String lidId, Gestopt? g) async {
    final s = scoresMap[rondeId]?[lidId];
    if (s == null) return;
    scoresMap[rondeId]![lidId] = _met(s, gestopt: g, wisGestopt: g == null);
    _klaar();
  }

  @override
  Future<void> sluitRonde(String rondeId, Uitslag uitslag) async {
    final r = rondesMap[rondeId];
    if (r == null) return;
    rondesMap[rondeId] = r.copyWith(status: 'klaar', uitslag: uitslag);
    _klaar();
  }

  @override
  Future<void> heropenRonde(String rondeId) async {
    final r = rondesMap[rondeId];
    if (r == null) return;
    rondesMap[rondeId] = Ronde.fromJson(
        rondeId, r.toJson()..['status'] = 'open'..remove('uitslag'));
    _klaar();
  }

  @override
  Future<void> zetWieBetaalt(String rondeId, bool aan) async {
    final r = rondesMap[rondeId];
    if (r == null) return;
    rondesMap[rondeId] = r.copyWith(wieBetaalt: aan);
    _klaar();
  }

  @override
  Future<void> verwijderRonde(String rondeId, List<String> lidIds) async {
    rondesMap.remove(rondeId);
    scoresMap.remove(rondeId);
    _klaar();
  }
}
