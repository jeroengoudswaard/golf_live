import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../models/models.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common/buttons.dart';
import '../widgets/common/dialogs.dart';
import '../widgets/golf_widgets.dart';

class LoginScherm extends StatefulWidget {
  const LoginScherm({super.key});
  @override
  State<LoginScherm> createState() => _LoginSchermState();
}

class _LoginSchermState extends State<LoginScherm> {
  bool _bezig = false;
  final _testEmail = TextEditingController(text: 'jeroen@test.nl');

  Future<void> _login(Future<void> Function() f) async {
    setState(() => _bezig = true);
    try {
      await f();
    } catch (e) {
      debugPrint('Inloggen: $e');
      if (mounted) toonMelding(context, context.s.inloggenMislukt);
    } finally {
      if (mounted) setState(() => _bezig = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = context.donker;
    final s = context.s;
    // Eerste indruk: het verloop van de kopband over het hele scherm, de
    // knoppen op een kaart onderaan.
    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(gradient: AppKleuren.kopVerloop(d)),
        child: Column(
          children: [
            Expanded(
              child: SafeArea(
                bottom: false,
                child: Stack(children: [
                  Center(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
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
                          style: const TextStyle(
                              color: AppKleuren.opKopZacht, fontSize: AppMaten.fsGroot)),
                    ]),
                  ),
                ]),
              ),
            ),
            Container(
              decoration: BoxDecoration(
                color: AppKleuren.achtergrond1(d),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
              ),
              padding: EdgeInsets.fromLTRB(
                  24, 24, 24, 24 + MediaQuery.paddingOf(context).bottom),
              child: Begrensd(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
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
                              _testEmail.text.trim().toLowerCase(),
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
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Ingelogd maar (nog) geen lid: e-mail tonen, toegang vragen, afmelden.
class GeenToegangScherm extends StatefulWidget {
  const GeenToegangScherm({super.key});
  @override
  State<GeenToegangScherm> createState() => _GeenToegangSchermState();
}

class _GeenToegangSchermState extends State<GeenToegangScherm> {
  bool _gevraagd = false;

  @override
  Widget build(BuildContext context) {
    final d = context.donker;
    final s = context.s;
    final sessie = context.sessie;
    return Scaffold(
      body: SafeArea(
        child: Begrensd(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Spacer(),
                Icon(Icons.lock_outline, size: 56, color: AppKleuren.tekstMos(d)),
                const SizedBox(height: 16),
                Text(s.geenToegangTitel,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: AppKleuren.tekst(d),
                        fontSize: AppMaten.fsTitel,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Text(s.geenToegangTekst(sessie.email),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppKleuren.tekstZacht(d))),
                const Spacer(),
                if (_gevraagd)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(s.toegangGevraagd,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppKleuren.succes(d))),
                  )
                else
                  PrimaryButton(
                    donker: d,
                    breed: true,
                    tekst: s.toegangVragen,
                    onPressed: () {
                      sessie.repo.vraagToegang(Aanvraag(
                          email: sessie.email,
                          naam: sessie.googleNaam ?? sessie.email.split('@').first,
                          tijd: DateTime.now().millisecondsSinceEpoch));
                      setState(() => _gevraagd = true);
                    },
                  ),
                const SizedBox(height: 12),
                SecondaryButton(
                  donker: d,
                  breed: true,
                  tekst: s.anderAccount,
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
