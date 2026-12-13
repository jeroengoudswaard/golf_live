import 'dart:async';

import 'package:firebase_core/firebase_core.dart' show FirebaseException;
import 'package:flutter/foundation.dart';

import '../models/models.dart';
import 'repo.dart';
import 'stand.dart';

/// Ingelogde gebruiker: toegang, leden, banen, instellingen en rondes. Eén
/// set listeners voor de hele app (klein: tientallen documenten).
class Sessie extends ChangeNotifier {
  Sessie(this.repo, String email, {this.googleNaam})
      : email = email.trim().toLowerCase();

  final GolfRepo repo;
  final String email;
  final String? googleNaam;

  Toegang? toegang;
  bool toegangGeladen = false;

  /// De server zegt: dit adres heeft geen toegang (geen document, of de rules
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

  final _subs = <StreamSubscription<dynamic>>[];
  StreamSubscription<Toegang?>? _toegangSub;
  bool _lidListeners = false;

  void start() {
    _toegangSub = repo.toegang(email).listen((t) {
      toegang = t;
      toegangGeladen = true;
      geenToegang = t == null;
      if (t != null) _startLid();
      notifyListeners();
    }, onError: (Object e) {
      if (e is FirebaseException && e.code == 'permission-denied') {
        toegang = null;
        geenToegang = true;
        toegangGeladen = true;
        notifyListeners();
      } else {
        _fout(e);
      }
    });
  }

  void _fout(Object e) {
    debugPrint('Sessie: $e');
    fout = e;
    toegangGeladen = true;
    notifyListeners();
  }

  void _startLid() {
    if (_lidListeners) return;
    _lidListeners = true;
    _subs.addAll([
      repo.leden().listen((v) {
        leden = v;
        notifyListeners();
      }, onError: _fout),
      repo.banen().listen((v) {
        banen = v;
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
    _toegangSub?.cancel();
    for (final s in _subs) {
      s.cancel();
    }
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
