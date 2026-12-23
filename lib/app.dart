import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import 'app_config.dart';
import 'app_scope.dart';
import 'screens/login_scherm.dart';
import 'screens/start_scherm.dart';
import 'services/auth_service.dart';
import 'services/firestore_repo.dart';
import 'services/repo.dart';
import 'services/sessie.dart';
import 'theme/app_theme.dart';

final scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

/// Root: config, inloggen en de sessie van de ingelogde gebruiker.
class GolfLiveApp extends StatefulWidget {
  const GolfLiveApp({super.key, required this.repo, this.demoEmail});
  final GolfRepo repo;

  /// Demo zonder Firebase: meteen "ingelogd" met dit adres.
  final String? demoEmail;

  @override
  State<GolfLiveApp> createState() => _GolfLiveAppState();
}

class _GolfLiveAppState extends State<GolfLiveApp> with WidgetsBindingObserver {
  final AppConfig _config = AppConfig();
  late final Future<void> _configGeladen;
  Sessie? _sessie;
  bool _authBekend = false;
  StreamSubscription<User?>? _authSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final pd = WidgetsBinding.instance.platformDispatcher;
    _config.zetSysteemHelderheid(pd.platformBrightness);
    _config.zetSysteemTaal(pd.locales);
    _configGeladen = _config.laad();
    FirestoreRepo.opFout = _toonFout;
    if (widget.demoEmail != null) {
      _zetGebruiker(widget.demoEmail, 'Jeroen');
      _authBekend = true;
    } else {
      _authSub = AuthService.instance.wijzigingen.listen((u) {
        // Alleen een bevestigd adres telt als ingelogd (Google is dat altijd).
        final ok = u != null && u.emailVerified;
        _zetGebruiker(ok ? u.email : null, u?.displayName);
        setState(() => _authBekend = true);
      });
    }
  }

  void _zetGebruiker(String? email, String? naam) {
    if (email?.toLowerCase() == _sessie?.email) return;
    _sessie?.dispose();
    _sessie = email == null
        ? null
        : (Sessie(widget.repo, email,
            googleNaam: naam,
            laatsteGroep: () async {
              await _configGeladen;
              return _config.laatsteGroep;
            },
            onthoudGroep: _config.setLaatsteGroep)
          ..start());
  }

  void _toonFout(Object e) {
    final s = _config.strings;
    final geenRecht = e is FirebaseException && e.code == 'permission-denied';
    scaffoldMessengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(geenRecht ? s.geenRechten : s.mislukt)));
  }

  @override
  void didChangePlatformBrightness() {
    _config.zetSysteemHelderheid(
        WidgetsBinding.instance.platformDispatcher.platformBrightness);
  }

  @override
  void didChangeLocales(List<Locale>? locales) {
    if (locales != null) _config.zetSysteemTaal(locales);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _authSub?.cancel();
    _sessie?.dispose();
    _config.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_config, ?_sessie?.groepKeuze]),
      builder: (context, _) {
        final d = _config.isDonker;
        final sessie = _sessie;
        return MaterialApp(
          // Nieuwe gebruiker of andere groep = schone navigatiestapel.
          key: ValueKey('${sessie?.email}/${sessie?.groepId}'),
          title: 'Golf Live',
          debugShowCheckedModeBanner: false,
          theme: bouwThema(d),
          scaffoldMessengerKey: scaffoldMessengerKey,
          builder: (context, child) => AppScope(
            config: _config,
            sessie: sessie,
            donker: d,
            taal: _config.taal,
            child: MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: MediaQuery.of(context)
                    .textScaler
                    .clamp(minScaleFactor: 1.0, maxScaleFactor: 1.3),
              ),
              child: child!,
            ),
          ),
          home: !_authBekend
              ? const _Laden()
              : sessie == null
                  ? const LoginScherm()
                  : const ThuisPoort(),
        );
      },
    );
  }
}

class _Laden extends StatelessWidget {
  const _Laden();
  @override
  Widget build(BuildContext context) => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
}

/// Na inloggen: wachten op toegang, dan lid → start. Geen toegang: melding op
/// het inlogscherm en uitloggen.
class ThuisPoort extends StatelessWidget {
  const ThuisPoort({super.key});

  @override
  Widget build(BuildContext context) {
    final sessie = context.sessie;
    return ListenableBuilder(
      listenable: sessie,
      builder: (context, _) {
        if (!sessie.toegangGeladen) return const _Laden();
        if (sessie.geenToegang) {
          final tekst = context.s.geenToegang(sessie.email);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            AuthService.instance.melding.value = tekst;
            AuthService.instance.meldAf();
          });
          return const _Laden();
        }
        if (!sessie.isLid) return const ToegangFoutScherm();
        return const StartScherm();
      },
    );
  }
}

