import 'package:flutter/material.dart';

import '../app_config.dart';
import '../app_scope.dart';
import '../app_versie.dart';
import '../models/models.dart';
import '../services/auth_service.dart';
import '../services/sessie.dart';
import '../theme/app_theme.dart';
import '../widgets/common/card_container.dart';
import '../widgets/common/dialogs.dart';
import '../widgets/golf_widgets.dart';
import 'beheer/banen_scherm.dart';
import 'beheer/leden_scherm.dart';
import 'opzet/spelers_kiezen.dart';

/// Meer: in een ronde eerst "Deze ronde"; dan taal, thema, verschillende
/// tees, eigen handicap, account; voor de beheerder ook playing handicap,
/// leden en banen.
class MeerScherm extends StatelessWidget {
  const MeerScherm({super.key, this.live});

  /// Gezet als Meer een tab van een ronde is.
  final RondeLive? live;
  bool get inRonde => live != null;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final d = context.donker;
    final cfg = context.config;
    final sessie = context.sessie;

    Widget navTegel(IconData icoon, String titel, VoidCallback onTap, {String? sub}) =>
        ListTile(
          leading: Icon(icoon, color: AppKleuren.accent(d)),
          title: Text(titel,
              style: TextStyle(color: AppKleuren.tekst(d), fontWeight: FontWeight.w600)),
          subtitle: sub == null ? null : Text(sub),
          trailing: Icon(Icons.chevron_right, color: AppKleuren.tekstMos(d)),
          onTap: onTap,
        );

    final inhoud = ListenableBuilder(
      listenable: sessie,
      builder: (context, _) {
        final lid = sessie.lid;
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
          children: [
            Label(s.taalLabel),
            SegmentedButton<TaalKeuze>(
              segments: [
                ButtonSegment(value: TaalKeuze.telefoon, label: Text(s.telefoon, maxLines: 1)),
                const ButtonSegment(value: TaalKeuze.nederlands, label: Text('Nederlands', maxLines: 1)),
                const ButtonSegment(value: TaalKeuze.engels, label: Text('English', maxLines: 1)),
              ],
              selected: {cfg.taalKeuze},
              showSelectedIcon: false,
              onSelectionChanged: (v) => cfg.setTaal(v.first),
            ),
            Label(s.thema),
            SegmentedButton<AppModus>(
              segments: [
                ButtonSegment(value: AppModus.systeem, label: Text(s.telefoon, maxLines: 1)),
                ButtonSegment(value: AppModus.licht, label: Text(s.licht, maxLines: 1)),
                ButtonSegment(value: AppModus.donker, label: Text(s.donker, maxLines: 1)),
              ],
              selected: {cfg.modus},
              showSelectedIcon: false,
              onSelectionChanged: (v) => cfg.setModus(v.first),
            ),
            if (live != null) _DezeRonde(live: live!),
            const SizedBox(height: 16),
            CardContainer(
              donker: d,
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(children: [
                SwitchListTile(
                  secondary: Icon(Icons.golf_course, color: AppKleuren.accent(d)),
                  title: Text(s.verschillendeTees),
                  value: cfg.verschillendeTees,
                  onChanged: cfg.setVerschillendeTees,
                ),
                if (lid != null)
                  navTegel(Icons.person_outline, s.mijnHandicap,
                      () => toonMijnHandicap(context, lid),
                      sub: _hi(lid.handicapIndex)),
              ]),
            ),
            if (sessie.beheerder) ...[
              Label(s.beheer),
              CardContainer(
                donker: d,
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                      child: Text(s.playingHandicap,
                          style: TextStyle(
                              color: AppKleuren.tekst(d), fontWeight: FontWeight.w600)),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                      child: SegmentedButton<int>(
                        segments: const [
                          ButtonSegment(value: 95, label: Text('95%')),
                          ButtonSegment(value: 100, label: Text('100%')),
                        ],
                        selected: {sessie.instellingen.allowance},
                        showSelectedIcon: false,
                        onSelectionChanged: (v) =>
                            sessie.repo.bewaarInstellingen(Instellingen(allowance: v.first)),
                      ),
                    ),
                    navTegel(Icons.group_outlined, s.leden, () {
                      Navigator.push(context,
                          MaterialPageRoute(builder: (_) => const LedenScherm()));
                    }, sub: sessie.aanvragen.isEmpty ? null : s.aanvragenN(sessie.aanvragen.length)),
                    navTegel(Icons.flag_outlined, s.banen, () {
                      Navigator.push(context,
                          MaterialPageRoute(builder: (_) => const BanenScherm()));
                    }),
                  ],
                ),
              ),
            ],
            Label(s.account),
            CardContainer(
              donker: d,
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: ListTile(
                leading: Icon(Icons.account_circle_outlined, color: AppKleuren.accent(d)),
                title: Text(sessie.email),
                trailing: kDemo ? null : Text(s.afmelden),
                onTap: kDemo
                    ? null
                    : () async {
                        Navigator.of(context).popUntil((r) => r.isFirst);
                        await AuthService.instance.meldAf();
                      },
              ),
            ),
            const SizedBox(height: 24),
            Center(
              child: Text(s.versie(kAppVersie),
                  style: TextStyle(color: AppKleuren.tekstMos(d), fontSize: AppMaten.fsBasis)),
            ),
          ],
        );
      },
    );

    if (inRonde) {
      return Begrensd(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          KopBand(child: Kop(titel: s.meer)),
          Expanded(child: inhoud),
        ]),
      );
    }
    return Scaffold(
      appBar: GolfAppBar(title: Text(s.meer)),
      body: Begrensd(child: inhoud),
    );
  }
}

String _hi(double hi) =>
    hi < 0 ? '+${(-hi).toStringAsFixed(1)}' : hi.toStringAsFixed(1);

String hiTekst(double hi) => _hi(hi);

/// HI als invoer: "+2.1" of "-2.1" = plus-handicap; komma mag.
double? leesHi(String t) {
  var v = t.trim().replaceAll(',', '.');
  var plus = false;
  if (v.startsWith('+')) {
    plus = true;
    v = v.substring(1);
  }
  final d = double.tryParse(v);
  if (d == null) return null;
  final hi = plus ? -d : d;
  if (hi < -10 || hi > 54) return null;
  return (hi * 10).round() / 10;
}

/// Eigen handicap index bijwerken (elk lid voor zichzelf, niets anders).
/// Telt vanaf de volgende ronde: rondes kopiëren de HI bij het aanmaken.
Future<void> toonMijnHandicap(BuildContext context, Lid lid) {
  final hi = TextEditingController(text: _hi(lid.handicapIndex));
  return toonSheet(context, (ctx) {
    final s = ctx.s;
    void bewaar() {
      final v = leesHi(hi.text);
      if (v == null) {
        toonMelding(ctx, s.ongeldigeHi);
        return;
      }
      ctx.sessie.repo.bewaarLid(lid.copyWith(handicapIndex: v));
      Navigator.pop(ctx);
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetKop(titel: s.mijnHandicap, sub: s.vanafVolgendeRonde),
        TextField(
          controller: hi,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
          decoration: InputDecoration(labelText: s.handicapIndex),
          onSubmitted: (_) => bewaar(),
        ),
        const SizedBox(height: 16),
        FilledButton(onPressed: bewaar, child: Text(s.opslaan)),
      ],
    );
  });
}

/// "Deze ronde": instellingen die voor de hele ronde gelden. Iedereen ziet
/// ze; alleen de maker of een beheerder kan ze omzetten.
class _DezeRonde extends StatelessWidget {
  const _DezeRonde({required this.live});
  final RondeLive live;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final d = context.donker;
    final sessie = context.sessie;
    return ListenableBuilder(
      listenable: live,
      builder: (context, _) {
        final r = live.ronde;
        if (r == null) return const SizedBox.shrink();
        final mag = sessie.magBeheren(r);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Label(s.dezeRonde),
            CardContainer(
              donker: d,
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(children: [
                SwitchListTile(
                  secondary: Icon(Icons.euro, color: AppKleuren.accent(d)),
                  title: Text(s.wieBetaaltWie),
                  subtitle: mag ? null : Text(s.alleenMakerOfBeheerder),
                  value: r.wieBetaalt,
                  onChanged: mag ? (v) => live.repo.zetWieBetaalt(r.id, v) : null,
                ),
                if (mag && r.open)
                  ListTile(
                    leading: Icon(Icons.tune, color: AppKleuren.accent(d)),
                    title: Text(s.rondeAanpassen),
                    trailing: Icon(Icons.chevron_right, color: AppKleuren.tekstMos(d)),
                    onTap: () => openAanpassen(context, r),
                  ),
              ]),
            ),
          ],
        );
      },
    );
  }
}
