import 'dart:async';

import 'package:firebase_core/firebase_core.dart' show FirebaseException;
import 'package:flutter/foundation.dart';

import '../models/models.dart';
import 'repo.dart';
import 'stand.dart';

/// Ingelogde gebruiker: groepen, toegang, leden, banen, instellingen en
/// rondes van de gekozen groep. Eén set listeners voor de hele app (klein:
/// tientallen documenten).
///
/// Lid van één groep: die groep, zonder keuze. Lid van meer groepen: de
/// laatst gebruikte groep van deze telefoon; wisselen kan in Meer.
class Sessie extends ChangeNotifier {
  Sessie(this.repo, String email,
      {this.googleNaam, this.laatsteGroep, this.onthoudGroep})
      : email = email.trim().toLowerCase();

  final GolfRepo repo;
  final String email;
  final String? googleNaam;

  /// Laatst gebruikte groep op deze telefoon (wacht tot de instellingen
  /// geladen zijn) en het bewaren daarvan.
  final Future<String?> Function()? laatsteGroep;
  final void Function(String groepId)? onthoudGroep;

  /// Eén toegang per groep waarvan je lid bent, op groepsnaam gesorteerd.
  List<Toegang> mijnGroepen = const [];
  final Map<String, String> groepNamen = {};

  /// De gekozen groep. Verandert alleen bij [kiesGroep]; de app begint dan
  /// met een schone navigatiestapel.
  final groepKeuze = ValueNotifier<String?>(null);
  String? get groepId => groepKeuze.value;
  String get groepNaam => groepNamen[groepId] ?? '';

  Toegang? get toegang {
    for (final t in mijnGroepen) {
      if (t.groepId == groepId) return t;
    }
    return null;
  }

  bool toegangGeladen = false;

  /// De server zegt: dit adres heeft geen toegang (geen groep, of de rules
  /// weigeren het lezen). De app meldt dat en logt uit.
  bool geenToegang = false;
  List<Lid> leden = const [];
  List<Baan> banen = const [];
  Instellingen instellingen = const Instellingen();
  List<Ronde> rondes = const [];
  bool rondesGeladen = false;
  List<Toegang> toegangLijst = const [];

  /// Laatste fout van een listener (bv. geen verbinding bij de eerste start).
  Object? fout;

  final _groepSubs = <StreamSubscription<dynamic>>[];
  final _naamSubs = <String, StreamSubscription<Groep?>>{};
  StreamSubscription<List<Toegang>>? _toegangSub;
  StreamSubscription<List<Baan>>? _banenSub;
  bool _weg = false;

  void start() {
    _toegangSub = repo.mijnGroepen(email).listen(_groepenBinnen, onError: (Object e) {
      if (e is FirebaseException && e.code == 'permission-denied') {
        mijnGroepen = const [];
        geenToegang = true;
        toegangGeladen = true;
        notifyListeners();
      } else {
        _fout(e);
      }
    });
  }

  Future<void> _groepenBinnen(List<Toegang> lijst) async {
    mijnGroepen = lijst;
    for (final t in lijst) {
      _naamSubs[t.groepId] ??= repo.groep(t.groepId).listen((g) {
        if (g != null) groepNamen[g.id] = g.naam;
        _sorteer();
        notifyListeners();
      }, onError: (Object e) => debugPrint('Groep: $e'));
    }
    _sorteer();
    if (lijst.isEmpty) {
      geenToegang = true;
      toegangGeladen = true;
      notifyListeners();
      return;
    }
    geenToegang = false;
    final huidig = groepId;
    if (huidig == null || !lijst.any((t) => t.groepId == huidig)) {
      final voorkeur = await laatsteGroep?.call();
      if (_weg) return;
      final g = lijst.any((t) => t.groepId == voorkeur)
          ? voorkeur!
          : mijnGroepen.first.groepId;
      // Intussen al gekozen (tweede snapshot)? Dan niet opnieuw.
      if (groepId == null || !mijnGroepen.any((t) => t.groepId == groepId)) {
        kiesGroep(g);
        return;
      }
    }
    toegangGeladen = true;
    notifyListeners();
  }

  void _sorteer() {
    mijnGroepen = [...mijnGroepen]..sort((a, b) => (groepNamen[a.groepId] ?? '')
        .toLowerCase()
        .compareTo((groepNamen[b.groepId] ?? '').toLowerCase()));
  }

  /// Naar een andere groep (of de eerste keer kiezen): alle gegevens van de
  /// groep opnieuw laden.
  void kiesGroep(String id) {
    for (final s in _groepSubs) {
      s.cancel();
    }
    _groepSubs.clear();
    repo.groepId = id;
    leden = const [];
    instellingen = const Instellingen();
    rondes = const [];
    rondesGeladen = false;
    toegangLijst = const [];
    toegangGeladen = true;
    onthoudGroep?.call(id);
    _startGroep();
    groepKeuze.value = id;
    notifyListeners();
  }

  void _fout(Object e) {
    debugPrint('Sessie: $e');
    fout = e;
    toegangGeladen = true;
    notifyListeners();
  }

  void _startGroep() {
    _banenSub ??= repo.banen().listen((v) {
      banen = v;
      notifyListeners();
    }, onError: _fout);
    _groepSubs.addAll([
      repo.leden().listen((v) {
        leden = v;
        notifyListeners();
      }, onError: _fout),
      repo.instellingen().listen((v) {
        instellingen = v;
        notifyListeners();
      }, onError: _fout),
      repo.rondes().listen((v) {
        rondes = v;
        rondesGeladen = true;
        notifyListeners();
      }, onError: _fout),
      repo.alleToegang().listen((v) {
        toegangLijst = v;
        notifyListeners();
      }, onError: _fout),
    ]);
  }

  /// Nieuwe groep met jou als hoofdbeheerder en jouw gegevens als eerste lid;
  /// daarna meteen naar die groep.
  Future<void> maakGroep(String naam) async {
    final van = groepId!;
    final id = repo.nieuwId('golfGroepen');
    final ik = lid;
    final nieuwLid = Lid(
      id: repo.nieuwId('leden'),
      naam: ik?.naam ?? googleNaam ?? email.split('@').first,
      handicapIndex: ik?.handicapIndex ?? 54,
      geslacht: ik?.geslacht ?? 'm',
      standaardTee: ik?.standaardTee ?? 'geel',
    );
    groepNamen[id] = naam;
    await repo.maakGroep(Groep(id: id, naam: naam),
        maker: email, vanGroep: van, lid: nieuwLid);
    // De listener op mijnGroepen ziet de nieuwe groep; alvast wisselen kan
    // pas als hij er is.
    if (!mijnGroepen.any((t) => t.groepId == id)) {
      mijnGroepen = [
        ...mijnGroepen,
        Toegang(email: email, lidId: nieuwLid.id, groepId: id, beheerder: true, hoofdbeheerder: true),
      ];
      _sorteer();
    }
    kiesGroep(id);
  }

  bool get isLid => toegang != null;
  bool get beheerder => toegang?.beheerder == true;
  bool get hoofdbeheerder => toegang?.hoofdbeheerder == true;
  String? get lidId => toegang?.lidId;

  Lid? get lid => lidVan(lidId);
  Lid? lidVan(String? id) {
    for (final l in leden) {
      if (l.id == id) return l;
    }
    return null;
  }

  Baan? baanVan(String? id) {
    for (final b in banen) {
      if (b.id == id) return b;
    }
    return null;
  }

  List<String> emailsVan(String lidId) =>
      [for (final t in toegangLijst) if (t.lidId == lidId) t.email];

  List<Ronde> get lopend => rondes.where((r) => r.open).toList();
  List<Ronde> get eerder => rondes.where((r) => !r.open).toList();

  /// De lopende ronde die de app opent: eerst een waarin je meespeelt.
  Ronde? get lopendeRonde {
    final open = lopend;
    for (final r in open) {
      if (r.spelers.containsKey(lidId)) return r;
    }
    return open.isEmpty ? null : open.first;
  }

  bool speeltMee(Ronde r) => r.spelers.containsKey(lidId);
  bool magBeheren(Ronde r) => beheerder || r.maker == email;

  @override
  void dispose() {
    _weg = true;
    _toegangSub?.cancel();
    _banenSub?.cancel();
    for (final s in [..._groepSubs, ..._naamSubs.values]) {
      s.cancel();
    }
    groepKeuze.dispose();
    super.dispose();
  }
}

/// Eén ronde live: rondedocument + scores. De stand wordt pas berekend als
/// iemand hem vraagt en daarna bewaard tot de volgende wijziging.
class RondeLive extends ChangeNotifier {
  RondeLive(this.repo, this.rondeId, {this.mijnLidId}) {
    _subs.add(repo.ronde(rondeId).listen((r) {
      ronde = r;
      rondeGeladen = true;
      _stand = null;
      notifyListeners();
    }, onError: (Object e) => debugPrint('Ronde: $e')));
    _subs.add(repo.scores(rondeId).listen((s) {
      scoresStand = s;
      scoresGeladen = true;
      _stand = null;
      notifyListeners();
    }, onError: (Object e) => debugPrint('Scores: $e')));
  }

  final GolfRepo repo;
  final String rondeId;
  final String? mijnLidId;
  final _subs = <StreamSubscription<dynamic>>[];

  Ronde? ronde;
  bool rondeGeladen = false;
  ScoresStand scoresStand = const ScoresStand({});
  bool scoresGeladen = false;
  Stand? _stand;

  bool get geladen => rondeGeladen && scoresGeladen;
  Map<String, SpelerScores> get scores => scoresStand.scores;

  Stand get stand => _stand ??= berekenStand(ronde!, scores);

  int? get mijnFlight => ronde?.spelers[mijnLidId]?.flight;

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    super.dispose();
  }
}
