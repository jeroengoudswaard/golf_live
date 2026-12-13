import 'package:flutter/widgets.dart';

import 'app_config.dart';
import 'l10n/app_strings.dart';
import 'services/sessie.dart';

/// Geeft config, sessie, thema en taal door aan alle schermen (ook routes die
/// later gepusht worden). Widgets die `AppScope.of` gebruiken worden opnieuw
/// gebouwd als thema of taal wijzigt; voor sessiedata gebruik je een
/// ListenableBuilder op [sessie].
class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.config,
    required this.sessie,
    required this.donker,
    required this.taal,
    required super.child,
  });

  final AppConfig config;
  final Sessie? sessie;
  final bool donker;
  final AppTaal taal;

  AppStrings get s => AppStrings(taal);

  static AppScope of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!;

  @override
  bool updateShouldNotify(AppScope old) =>
      old.donker != donker ||
      old.taal != taal ||
      old.sessie != sessie ||
      old.config != config;
}

extension ScopeContext on BuildContext {
  AppScope get scope => AppScope.of(this);
  bool get donker => scope.donker;
  AppStrings get s => scope.s;
  Sessie get sessie => scope.sessie!;
  AppConfig get config => scope.config;
}
