import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/models.dart';
import 'repo.dart';

/// Firestore-opslag. Alle collecties beginnen met `golf` (zelfde project als
/// Strokes Gained en Gym Tracker). Per groep: `golfGroepen/{groep}/toegang`,
/// `/leden`, `/instellingen` en `/rondes`; de banen staan in `golfBanen`.
///
/// Snelheid en stabiliteit met een groep van 30:
/// - Scores staan per speler in een eigen document en worden per hole met
///   een veld-update geschreven (`holes.7`): geen overschrijven van elkaars
///   invoer, geen "hot" rondedocument.
/// - Schrijven wacht niet op de server (offline persistence): invoer werkt
///   zonder bereik en de listener toont hem meteen.
/// - Startpagina leest alleen de rondedocumenten (met `uitslag`), niet de
///   scores van oude rondes.
class FirestoreRepo implements GolfRepo {
  FirestoreRepo(this._db);
  final FirebaseFirestore _db;

  @override
  String groepId = '';

  CollectionReference<Map<String, dynamic>> get _groepen =>
      _db.collection('golfGroepen');
  DocumentReference<Map<String, dynamic>> get _groep {
    // Een lege id zou een ongeldig pad geven; de sessie kiest eerst een groep.
    assert(groepId.isNotEmpty, 'groepId niet gezet');
    return _groepen.doc(groepId);
  }

  CollectionReference<Map<String, dynamic>> get _toegang =>
      _groep.collection('toegang');
  CollectionReference<Map<String, dynamic>> get _leden =>
      _groep.collection('leden');
  CollectionReference<Map<String, dynamic>> get _banen =>
      _db.collection('golfBanen');
  CollectionReference<Map<String, dynamic>> get _rondes =>
      _groep.collection('rondes');
  DocumentReference<Map<String, dynamic>> get _instellingen =>
      _groep.collection('instellingen').doc('groep');
  CollectionReference<Map<String, dynamic>> _scores(String rondeId) =>
      _rondes.doc(rondeId).collection('scores');

  /// Schrijven zonder te wachten: de Future van Firestore loopt pas af als
  /// de server bevestigt, en dat kan offline lang duren. Fouten (bv. geen
  /// rechten) wel loggen en doorgeven aan [opFout].
  static void Function(Object fout)? opFout;
  Future<void> _vuur(Future<void> f) {
    f.catchError((Object e) {
      debugPrint('Firestore: $e');
      opFout?.call(e);
    });
    return Future.value();
  }

  @override
  Stream<List<Toegang>> mijnGroepen(String email) => _db
      .collectionGroup('toegang')
      .where('email', isEqualTo: email)
      .snapshots()
      // "Geen groepen" uit de lokale cache zegt niets: wacht op de server.
      .where((q) => q.docs.isNotEmpty || !q.metadata.isFromCache)
      .map((q) => [
            for (final d in q.docs)
              // Alleen golfGroepen/{groep}/toegang/{email}.
              if (d.reference.parent.parent?.parent.id == 'golfGroepen')
                Toegang.fromJson(d.id, d.data(),
                    groepId: d.reference.parent.parent!.id)
          ]);

  @override
  Stream<Groep?> groep(String id) => _groepen.doc(id).snapshots().map((d) =>
      d.exists ? Groep(id: d.id, naam: '${d.data()!['naam'] ?? ''}') : null);

  @override
  Future<void> maakGroep(Groep g,
      {required String maker, required String vanGroep, required Lid lid}) {
    final doc = _groepen.doc(g.id);
    final b = _db.batch()
      ..set(doc, {'naam': g.naam, 'maker': maker, 'vanGroep': vanGroep})
      ..set(
          doc.collection('toegang').doc(maker),
          Toegang(email: maker, lidId: lid.id, beheerder: true, hoofdbeheerder: true)
              .toJson())
      ..set(doc.collection('leden').doc(lid.id), lid.toJson());
    return _vuur(b.commit());
  }

  @override
  Future<void> hernoemGroep(String id, String naam) =>
      _vuur(_groepen.doc(id).update({'naam': naam}));

  @override
  Stream<List<Toegang>> alleToegang() => _toegang.snapshots().map((q) =>
      [for (final d in q.docs) Toegang.fromJson(d.id, d.data(), groepId: groepId)]);


  @override
  Stream<List<Lid>> leden() => _leden.snapshots().map((q) =>
      [for (final d in q.docs) Lid.fromJson(d.id, d.data())]
        ..sort((a, b) => a.naam.toLowerCase().compareTo(b.naam.toLowerCase())));

  @override
  Stream<List<Baan>> banen() => _banen.snapshots().map((q) =>
      [for (final d in q.docs) Baan.fromJson(d.id, d.data())]
        ..sort((a, b) => a.naam.toLowerCase().compareTo(b.naam.toLowerCase())));

  @override
  Stream<Instellingen> instellingen() => _instellingen.snapshots().map(
      (d) => d.exists ? Instellingen.fromJson(d.data()!) : const Instellingen());

  @override
  Stream<List<Ronde>> rondes({int max = 30}) => _rondes
      .orderBy('datum', descending: true)
      .limit(max)
      .snapshots()
      .map((q) => [for (final d in q.docs) Ronde.fromJson(d.id, d.data())]);

  @override
  Stream<Ronde?> ronde(String id) => _rondes.doc(id).snapshots().map(
      (d) => d.exists ? Ronde.fromJson(d.id, d.data()!) : null);

  @override
  Stream<ScoresStand> scores(String rondeId) => _scores(rondeId)
      .snapshots(includeMetadataChanges: true)
      .map((q) => ScoresStand(
            {for (final d in q.docs) d.id: SpelerScores.fromJson(d.id, d.data())},
            wachtend: q.metadata.hasPendingWrites,
            vanCache: q.metadata.isFromCache,
          ));

  @override
  Future<void> bewaarToegang(Toegang t) =>
      _vuur(_toegang.doc(t.email).set(t.toJson()));
  @override
  Future<void> verwijderToegang(String email) =>
      _vuur(_toegang.doc(email).delete());
  @override
  Future<void> bewaarLid(Lid l) => _vuur(_leden.doc(l.id).set(l.toJson()));
  @override
  Future<void> verwijderLid(String id) => _vuur(_leden.doc(id).delete());
  @override
  // De banen zijn gedeeld; `groep` zegt namens welke groep (beheerder) er
  // geschreven wordt, zodat de rules dat kunnen controleren.
  Future<void> bewaarBaan(Baan b) =>
      _vuur(_banen.doc(b.id).set({...b.toJson(), 'groep': groepId}));
  @override
  // Eerst namens de eigen groep stempelen: de rules laten alleen een
  // beheerder van de groep in het document verwijderen.
  Future<void> verwijderBaan(String id) {
    final doc = _banen.doc(id);
    doc.update({'groep': groepId}).catchError((Object _) {});
    return _vuur(doc.delete());
  }
  @override
  Future<void> bewaarInstellingen(Instellingen i) =>
      _vuur(_instellingen.set(i.toJson()));

  @override
  String nieuwId(String collectie) => _db.collection(collectie).doc().id;

  @override
  Future<void> maakRonde(Ronde r, List<SpelerScores> scores) {
    final b = _db.batch();
    b.set(_rondes.doc(r.id), r.toJson());
    for (final s in scores) {
      b.set(_scores(r.id).doc(s.lidId), s.toJson());
    }
    return _vuur(b.commit());
  }

  @override
  Future<void> pasRondeAan(Ronde r,
      {required List<SpelerScores> nieuw,
      required List<SpelerScores> bijwerken,
      required List<String> weg}) {
    final b = _db.batch();
    b.set(_rondes.doc(r.id), r.toJson());
    for (final s in nieuw) {
      b.set(_scores(r.id).doc(s.lidId), s.toJson());
    }
    for (final s in bijwerken) {
      b.update(_scores(r.id).doc(s.lidId),
          {'flight': s.flight, 'flightEmails': s.flightEmails});
    }
    for (final id in weg) {
      b.delete(_scores(r.id).doc(id));
    }
    return _vuur(b.commit());
  }

  @override
  Future<void> zetScore(String rondeId, String lidId, int hole, int? score) =>
      _vuur(_scores(rondeId).doc(lidId).update(
          {'holes.$hole': score ?? FieldValue.delete()}));

  @override
  Future<void> zetGestopt(String rondeId, String lidId, Gestopt? g) =>
      _vuur(_scores(rondeId).doc(lidId).update(
          {'gestopt': g?.toJson() ?? FieldValue.delete()}));

  @override
  Future<void> sluitRonde(String rondeId, Uitslag uitslag) => _vuur(_rondes
      .doc(rondeId)
      .update({'status': 'klaar', 'uitslag': uitslag.toJson()}));

  @override
  Future<void> heropenRonde(String rondeId) => _vuur(_rondes
      .doc(rondeId)
      .update({'status': 'open', 'uitslag': FieldValue.delete()}));

  @override
  Future<void> zetWieBetaalt(String rondeId, bool aan) =>
      _vuur(_rondes.doc(rondeId).update({'wieBetaalt': aan}));

  @override
  Future<void> verwijderRonde(String rondeId, List<String> lidIds) {
    final b = _db.batch();
    for (final id in lidIds) {
      b.delete(_scores(rondeId).doc(id));
    }
    b.delete(_rondes.doc(rondeId));
    return _vuur(b.commit());
  }
}
