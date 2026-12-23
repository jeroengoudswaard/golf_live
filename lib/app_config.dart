import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'l10n/app_strings.dart';

enum AppModus { licht, donker, systeem }

enum TaalKeuze { telefoon, nederlands, engels }

/// Instellingen per telefoon (thema, taal, "Verschillende tees"). Elke setter
/// bewaart direct in SharedPreferences, zoals in Gym Tracker.
class AppConfig extends ChangeNotifier {
  AppModus _modus = AppModus.systeem;
  TaalKeuze _taal = TaalKeuze.telefoon;
  bool _verschillendeTees = false;
  String? _laatsteGroep;
  String? _laatsteBaan;
  Set<String> _betalenGezien = {};
  Brightness _systeemHelderheid = Brightness.dark;
  String _systeemTaal = 'nl';

  AppModus get modus => _modus;
  TaalKeuze get taalKeuze => _taal;
  bool get verschillendeTees => _verschillendeTees;

  /// De groep die deze telefoon het laatst gebruikte (lid van meer groepen).
  String? get laatsteGroep => _laatsteGroep;

  /// De baan van de laatste ronde die op deze telefoon is gestart: standaard
  /// voor een nieuwe ronde als de groep nog geen rondes heeft.
  String? get laatsteBaan => _laatsteBaan;

  bool get isDonker => switch (_modus) {
        AppModus.donker => true,
        AppModus.licht => false,
        AppModus.systeem => _systeemHelderheid == Brightness.dark,
      };

  AppTaal get taal => switch (_taal) {
        TaalKeuze.nederlands => AppTaal.nederlands,
        TaalKeuze.engels => AppTaal.engels,
        TaalKeuze.telefoon =>
          _systeemTaal == 'nl' ? AppTaal.nederlands : AppTaal.engels,
      };

  AppStrings get strings => AppStrings(taal);

  void zetSysteemHelderheid(Brightness b) {
    if (_systeemHelderheid == b) return;
    _systeemHelderheid = b;
    if (_modus == AppModus.systeem) notifyListeners();
  }

  void zetSysteemTaal(List<Locale> locales) {
    final code = locales.isNotEmpty ? locales.first.languageCode : 'nl';
    if (code == _systeemTaal) return;
    _systeemTaal = code;
    if (_taal == TaalKeuze.telefoon) notifyListeners();
  }

  Future<void> laad() async {
    try {
      final p = await SharedPreferences.getInstance();
      _modus = AppModus.values.firstWhere(
          (m) => m.name == p.getString('golf_modus'),
          orElse: () => AppModus.systeem);
      _taal = TaalKeuze.values.firstWhere(
          (t) => t.name == p.getString('golf_taal'),
          orElse: () => TaalKeuze.telefoon);
      _verschillendeTees = p.getBool('golf_verschillende_tees') ?? false;
      _laatsteGroep = p.getString('golf_laatste_groep');
      _laatsteBaan = p.getString('golf_laatste_baan');
      _betalenGezien = (p.getStringList('golf_betalen_gezien') ?? []).toSet();
    } catch (e) {
      debugPrint('AppConfig.laad: $e');
    }
    notifyListeners();
  }

  Future<void> _bewaar(Future<bool> Function(SharedPreferences p) f) async {
    try {
      await f(await SharedPreferences.getInstance());
    } catch (e) {
      debugPrint('AppConfig bewaren: $e');
    }
  }

  Future<void> setModus(AppModus m) async {
    _modus = m;
    notifyListeners();
    await _bewaar((p) => p.setString('golf_modus', m.name));
  }

  Future<void> setTaal(TaalKeuze t) async {
    _taal = t;
    notifyListeners();
    await _bewaar((p) => p.setString('golf_taal', t.name));
  }

  Future<void> setVerschillendeTees(bool v) async {
    _verschillendeTees = v;
    notifyListeners();
    await _bewaar((p) => p.setBool('golf_verschillende_tees', v));
  }

  Future<void> setLaatsteGroep(String id) async {
    if (_laatsteGroep == id) return;
    _laatsteGroep = id;
    await _bewaar((p) => p.setString('golf_laatste_groep', id));
  }

  Future<void> setLaatsteBaan(String id) async {
    if (_laatsteBaan == id) return;
    _laatsteBaan = id;
    await _bewaar((p) => p.setString('golf_laatste_baan', id));
  }

  bool betalenGezien(String rondeId) => _betalenGezien.contains(rondeId);

  Future<void> markeerBetalenGezien(String rondeId) async {
    if (!_betalenGezien.add(rondeId)) return;
    // Alleen de laatste 50 onthouden.
    final lijst = _betalenGezien.toList();
    if (lijst.length > 50) {
      _betalenGezien = lijst.sublist(lijst.length - 50).toSet();
    }
    await _bewaar(
        (p) => p.setStringList('golf_betalen_gezien', _betalenGezien.toList()));
  }
}
