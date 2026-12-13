import 'dart:async';

import '../models/models.dart';
import 'repo.dart';

/// Opslag in het geheugen: voor tests en de demo (`--dart-define=DEMO=true`).
/// Gedraagt zich als Firestore: streams geven meteen de huidige stand en
/// daarna elke wijziging.
class GeheugenRepo implements GolfRepo {
  final toegangen = <String, Toegang>{};
  final aanvraagLijst = <String, Aanvraag>{};
  final ledenMap = <String, Lid>{};
  final banenMap = <String, Baan>{};
  Instellingen inst = const Instellingen();
  final rondesMap = <String, Ronde>{};
  final scoresMap = <String, Map<String, SpelerScores>>{};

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
  Stream<Toegang?> toegang(String email) => _volg(() => toegangen[email]);
  @override
  Stream<List<Toegang>> alleToegang() =>
      _volg(() => toegangen.values.toList());
  @override
  Stream<List<Aanvraag>> aanvragen() =>
      _volg(() => aanvraagLijst.values.toList());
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
  Future<void> vraagToegang(Aanvraag a) async {
    aanvraagLijst[a.email] = a;
    _klaar();
  }

  @override
  Future<void> verwijderAanvraag(String email) async {
    aanvraagLijst.remove(email);
    _klaar();
  }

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
