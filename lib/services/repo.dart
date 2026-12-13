import '../models/models.dart';

/// Scores van een ronde plus de synchronisatiestatus.
class ScoresStand {
  final Map<String, SpelerScores> scores;

  /// Er staan lokale wijzigingen klaar die de server nog niet heeft.
  final bool wachtend;

  /// Gegevens komen uit de cache (geen verbinding).
  final bool vanCache;
  const ScoresStand(this.scores, {this.wachtend = false, this.vanCache = false});
}

/// Alle opslag. Eén Firestore-implementatie en één in het geheugen (tests en
/// demo). Schrijfacties wachten NIET op de server: Firestore zet ze lokaal
/// klaar en de listeners tonen ze meteen, ook zonder bereik.
abstract class GolfRepo {
  Stream<Toegang?> toegang(String email);
  Stream<List<Toegang>> alleToegang();
  Stream<List<Aanvraag>> aanvragen();
  Stream<List<Lid>> leden();
  Stream<List<Baan>> banen();
  Stream<Instellingen> instellingen();

  /// Recente rondes, nieuwste eerst.
  Stream<List<Ronde>> rondes({int max = 30});
  Stream<Ronde?> ronde(String id);
  Stream<ScoresStand> scores(String rondeId);

  Future<void> vraagToegang(Aanvraag a);
  Future<void> verwijderAanvraag(String email);
  Future<void> bewaarToegang(Toegang t);
  Future<void> verwijderToegang(String email);
  Future<void> bewaarLid(Lid l);
  Future<void> verwijderLid(String id);
  Future<void> bewaarBaan(Baan b);
  Future<void> verwijderBaan(String id);
  Future<void> bewaarInstellingen(Instellingen i);

  String nieuwId(String collectie);

  /// Ronde plus alle scoredocumenten in één keer.
  Future<void> maakRonde(Ronde r, List<SpelerScores> scores);

  /// Ronde aanpassen (maker of beheerder): rondedocument vervangen, nieuwe
  /// spelers erbij, van bestaande alleen flight en flightEmails bijwerken
  /// (scores blijven staan), verwijderde spelers weg.
  Future<void> pasRondeAan(Ronde r,
      {required List<SpelerScores> nieuw,
      required List<SpelerScores> bijwerken,
      required List<String> weg});
  Future<void> zetScore(String rondeId, String lidId, int hole, int? score);
  Future<void> zetGestopt(String rondeId, String lidId, Gestopt? gestopt);
  Future<void> sluitRonde(String rondeId, Uitslag uitslag);
  Future<void> heropenRonde(String rondeId);
  Future<void> zetWieBetaalt(String rondeId, bool aan);
  Future<void> verwijderRonde(String rondeId, List<String> lidIds);
}
