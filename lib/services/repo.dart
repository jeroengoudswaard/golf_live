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
///
/// Alles behalve de banen hoort bij één groep: [groepId] kiest welke. De
/// sessie zet hem voordat er iets van een groep gelezen wordt.
abstract class GolfRepo {
  /// De groep waar leden, toegang, instellingen en rondes bij horen.
  String groepId = '';

  /// Alle groepen waarvan [email] lid is (één toegang per groep).
  Stream<List<Toegang>> mijnGroepen(String email);
  Stream<Groep?> groep(String id);

  /// Nieuwe groep: groepsdocument, jouw toegang (hoofdbeheerder) en jouw
  /// lid in één keer. [vanGroep] is een groep waar je al lid van bent: alleen
  /// leden maken groepen (ook in de rules afgedwongen).
  Future<void> maakGroep(Groep g,
      {required String maker, required String vanGroep, required Lid lid});
  Future<void> hernoemGroep(String id, String naam);

  Stream<List<Toegang>> alleToegang();
  Stream<List<Lid>> leden();
  Stream<List<Baan>> banen();
  Stream<Instellingen> instellingen();

  /// Recente rondes, nieuwste eerst.
  Stream<List<Ronde>> rondes({int max = 30});
  Stream<Ronde?> ronde(String id);
  Stream<ScoresStand> scores(String rondeId);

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
