import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../l10n/app_strings.dart';
import '../services/auth_fouten.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common/buttons.dart';
import '../widgets/golf_widgets.dart';

/// Inloggen: met Google, of met e-mail en wachtwoord. Wie zijn wachtwoord
/// niet (meer) heeft, vraagt een mail met een link om er een te kiezen.
class LoginScherm extends StatefulWidget {
  const LoginScherm({super.key});
  @override
  State<LoginScherm> createState() => _LoginSchermState();
}

class _LoginSchermState extends State<LoginScherm> {
  bool _bezig = false;
  final _testEmail = TextEditingController(text: 'jeroen@test.nl');
  final _email = TextEditingController();
  final _wachtwoord = TextEditingController();
  bool _toon = false;

  /// Bericht in het paneel: fout (oranje) of info (groen).
  String? _fout;
  String? _info;

  @override
  void initState() {
    super.initState();
    // Bijvoorbeeld "geen toegang" na het automatisch uitloggen.
    final m = AuthService.instance.melding.value;
    if (m != null) {
      _fout = m;
      AuthService.instance.melding.value = null;
    }
  }

  @override
  void dispose() {
    _testEmail.dispose();
    _email.dispose();
    _wachtwoord.dispose();
    super.dispose();
  }

  Future<void> _login(Future<void> Function() f) async {
    setState(() {
      _bezig = true;
      _fout = null;
      _info = null;
    });
    try {
      await f();
    } catch (e) {
      debugPrint('Inloggen: $e');
      if (mounted) {
        setState(() =>
            _fout = context.s.authFout(e is AuthFoutMelding ? e.fout : AuthFout.overig));
      }
    } finally {
      if (mounted) setState(() => _bezig = false);
    }
  }

  Future<void> _metWachtwoord() => _login(() async {
        final email = schoonAdres(_email.text);
        final ok = await AuthService.instance
            .meldAanMetWachtwoord(email, _wachtwoord.text);
        if (!ok && mounted) setState(() => _info = context.s.bevestigMailVerstuurd(email));
      });

  Future<void> _eersteKeer() async {
    final verstuurd = await showDialog<String>(
      context: context,
      builder: (_) => _WachtwoordMailDialoog(email: _email.text),
    );
    if (verstuurd == null || !mounted) return;
    _email.text = verstuurd;
    setState(() {
      _fout = null;
      _info = context.s.wachtwoordMailVerstuurd(verstuurd);
    });
  }

  @override
  Widget build(BuildContext context) {
    final d = context.donker;
    final s = context.s;
    // Eerste indruk: het verloop van de kopband over het hele scherm, de
    // knoppen op een kaart onderaan. Scrollt mee als het toetsenbord opent.
    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(gradient: AppKleuren.kopVerloop(d)),
        child: CustomScrollView(slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: Column(
              children: [
                Expanded(
                  child: SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Center(child: _logo(s)),
                    ),
                  ),
                ),
                _paneel(context, d, s),
              ],
            ),
          ),
        ]),
      ),
    );
  }

  Widget _logo(AppStrings s) => Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withValues(alpha: 0.3),
                  blurRadius: 20,
                  offset: const Offset(0, 8)),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(26),
            child: Image.asset('assets/app_icon.png', width: 112, height: 112),
          ),
        ),
        const SizedBox(height: 22),
        Text(s.appNaam,
            style: const TextStyle(
                color: AppKleuren.opKop,
                fontSize: AppMaten.fsLogo,
                fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text(s.tagline,
            style: const TextStyle(color: AppKleuren.opKopZacht, fontSize: AppMaten.fsGroot)),
      ]);

  Widget _paneel(BuildContext context, bool d, AppStrings s) {
    final bericht = _fout ?? _info;
    final lijn = AppKleuren.tekstMos(d).withValues(alpha: 0.4);
    return Container(
      decoration: BoxDecoration(
        color: AppKleuren.achtergrond1(d),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(24, 24, 24, 12 + MediaQuery.paddingOf(context).bottom),
      child: Begrensd(
        child: AutofillGroup(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (bericht != null) ...[
                Text(bericht,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: _fout != null
                            ? AppKleuren.waarschuwing(d)
                            : AppKleuren.succes(d))),
                const SizedBox(height: 16),
              ],
              if (kEmulator) ...[
                TextField(
                  controller: _testEmail,
                  decoration: InputDecoration(labelText: s.testInloggen),
                ),
                const SizedBox(height: 8),
                SecondaryButton(
                  donker: d,
                  breed: true,
                  tekst: s.testInloggen,
                  onPressed: _bezig
                      ? null
                      : () => _login(() => AuthService.instance.meldAanTest(
                          schoonAdres(_testEmail.text),
                          _testEmail.text.split('@').first)),
                ),
                const SizedBox(height: 12),
              ],
              PrimaryButton(
                donker: d,
                breed: true,
                icoon: Icons.login,
                tekst: s.inloggenMetGoogle,
                onPressed: _bezig ? null : () => _login(AuthService.instance.meldAan),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(children: [
                  Expanded(child: Divider(color: lijn)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(s.of, style: TextStyle(color: AppKleuren.tekstZacht(d))),
                  ),
                  Expanded(child: Divider(color: lijn)),
                ]),
              ),
              TextField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email, AutofillHints.username],
                autocorrect: false,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(labelText: s.email),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _wachtwoord,
                obscureText: !_toon,
                autofillHints: const [AutofillHints.password],
                textInputAction: TextInputAction.go,
                onSubmitted: (_) {
                  if (!_bezig) _metWachtwoord();
                },
                decoration: InputDecoration(
                  labelText: s.wachtwoord,
                  suffixIcon: IconButton(
                    icon: Icon(_toon ? Icons.visibility_off : Icons.visibility),
                    onPressed: () => setState(() => _toon = !_toon),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SecondaryButton(
                donker: d,
                breed: true,
                tekst: s.inloggen,
                onPressed: _bezig ? null : _metWachtwoord,
              ),
              TextButton(
                onPressed: _bezig ? null : _eersteKeer,
                child: Text(s.eersteKeer),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Eerste keer of wachtwoord kwijt?": adres invullen, mail laten sturen.
/// Geeft het adres terug als de mail is verstuurd.
class _WachtwoordMailDialoog extends StatefulWidget {
  const _WachtwoordMailDialoog({required this.email});
  final String email;
  @override
  State<_WachtwoordMailDialoog> createState() => _WachtwoordMailDialoogState();
}

class _WachtwoordMailDialoogState extends State<_WachtwoordMailDialoog> {
  late final _email = TextEditingController(text: widget.email.trim());
  bool _bezig = false;
  String? _fout;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _stuur() async {
    final email = schoonAdres(_email.text);
    setState(() {
      _bezig = true;
      _fout = null;
    });
    try {
      await AuthService.instance.stuurWachtwoordMail(email);
      if (mounted) Navigator.pop(context, email);
    } catch (e) {
      debugPrint('Wachtwoordmail: $e');
      if (mounted) {
        setState(() =>
            _fout = context.s.authFout(e is AuthFoutMelding ? e.fout : AuthFout.overig));
      }
    } finally {
      if (mounted) setState(() => _bezig = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return AlertDialog(
      title: Text(s.wachtwoordMailTitel),
      content: TextField(
        controller: _email,
        autofocus: true,
        keyboardType: TextInputType.emailAddress,
        autocorrect: false,
        onSubmitted: (_) {
          if (!_bezig) _stuur();
        },
        decoration: InputDecoration(labelText: s.email, errorText: _fout, errorMaxLines: 3),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(s.annuleren),
        ),
        FilledButton(
          onPressed: _bezig ? null : _stuur,
          child: Text(s.stuurMail),
        ),
      ],
    );
  }
}

/// Ingelogd, maar de toegang kon niet worden gecontroleerd (geen verbinding
/// bij de eerste start of een andere fout dan "geen recht").
class ToegangFoutScherm extends StatelessWidget {
  const ToegangFoutScherm({super.key});

  @override
  Widget build(BuildContext context) {
    final d = context.donker;
    final s = context.s;
    return Scaffold(
      body: SafeArea(
        child: Begrensd(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Spacer(),
                Icon(Icons.cloud_off_outlined, size: 56, color: AppKleuren.tekstMos(d)),
                const SizedBox(height: 16),
                Text(s.toegangOnbekend,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppKleuren.tekst(d), fontSize: AppMaten.fsGroot)),
                const Spacer(),
                SecondaryButton(
                  donker: d,
                  breed: true,
                  tekst: s.afmelden,
                  onPressed: () => AuthService.instance.meldAf(),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
