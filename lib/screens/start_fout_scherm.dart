import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../theme/app_theme.dart';

/// Getoond als de app niet kon starten (bv. Firebase of de offline-opslag
/// faalt in Safari). Zonder dit scherm blijft het scherm wit. De melding is
/// selecteerbaar, zodat iemand hem kan kopiëren of er een screenshot van
/// kan sturen.
class StartFoutApp extends StatelessWidget {
  const StartFoutApp({super.key, required this.fout, required this.stack});
  final Object fout;
  final StackTrace? stack;

  @override
  Widget build(BuildContext context) {
    final taal = WidgetsBinding.instance.platformDispatcher.locale.languageCode;
    final s = AppStrings(taal == 'nl' ? AppTaal.nederlands : AppTaal.engels);
    final donker = WidgetsBinding.instance.platformDispatcher.platformBrightness ==
        Brightness.dark;
    final regels = '$stack'.split('\n').where((r) => r.trim().isNotEmpty);
    final melding = [
      '$fout',
      if (stack != null) ...regels.take(12),
    ].join('\n');
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: bouwThema(donker),
      home: Scaffold(
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(s.startMislukt,
                  style: TextStyle(
                      color: AppKleuren.tekst(donker),
                      fontSize: AppMaten.fsTitel,
                      fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text(s.startMisluktUitleg,
                  style: TextStyle(color: AppKleuren.tekstZacht(donker))),
              const SizedBox(height: 16),
              SelectableText(melding,
                  style: TextStyle(
                      color: AppKleuren.tekst(donker),
                      fontSize: AppMaten.fsBasis,
                      fontFamily: 'monospace')),
            ],
          ),
        ),
      ),
    );
  }
}
