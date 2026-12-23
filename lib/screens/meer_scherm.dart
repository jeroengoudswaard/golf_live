import 'package:material_ui/material_ui.dart';

import '../app.dart' show scaffoldMessengerKey;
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
      listenable: Listenable.merge([sessie, cfg]),
      builder: (context, _) {
        final lid = sessie.lid;
        final meerGroepen = sessie.mijnGroepen.length > 1;
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
          children: [
            // Wat je het vaakst nodig hebt bovenaan; taal en thema onderaan.
            if (lid != null) ...[
              const SizedBox(height: 14),
              CardContainer(
                donker: d,
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: navTegel(Icons.person_outline, s.mijnHandicap,
                    () => toonMijnHandicap(context, lid),
                    sub: _hi(lid.handicapIndex)),
              ),
            ],
            if (live != null) _DezeRonde(live: live!),
            // Groep: wisselen alleen als je lid bent van meer groepen; een
            // nieuwe groep maken kan elk lid.
            Label(s.groep),
            CardContainer(
              donker: d,
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(children: [
                if (meerGroepen)
                  navTegel(Icons.groups_outlined, sessie.groepNaam,
                      () => _kiesGroep(context)),
                ListTile(
                  leading: Icon(Icons.group_add_outlined, color: AppKleuren.accent(d)),
                  title: Text(s.nieuweGroep,
                      style: TextStyle(
                          color: AppKleuren.tekst(d), fontWeight: FontWeight.w600)),
                  subtitle: Text(s.nieuweGroepSub),
                  trailing: Icon(Icons.chevron_right, color: AppKleuren.tekstMos(d)),
                  onTap: () => _nieuweGroep(context),
                ),
              ]),
            ),
            const SizedBox(height: 16),
            CardContainer(
              donker: d,
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: SwitchListTile(
                secondary: Icon(Icons.golf_course, color: AppKleuren.accent(d)),
                title: Text(s.verschillendeTees),
                value: cfg.verschillendeTees,
                onChanged: cfg.setVerschillendeTees,
              ),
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
                    navTegel(Icons.edit_outlined, s.groepsnaam,
                        () => _hernoem(context),
                        sub: sessie.groepNaam),
                    navTegel(Icons.group_outlined, s.leden, () {
                      Navigator.push(context,
                          MaterialPageRoute(builder: (_) => const LedenScherm()));
                    }),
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
                // Adres op één regel, kleiner; nooit midden in een woord
                // afbreken (zo nodig nog kleiner).
                title: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(sessie.email,
                      maxLines: 1,
                      softWrap: false,
                      style: TextStyle(
                          color: AppKleuren.tekst(d), fontSize: AppMaten.fsBasis)),
                ),
                trailing: kDemo ? null : Text(s.afmelden),
                onTap: kDemo
                    ? null
                    : () async {
                        Navigator.of(context).popUntil((r) => r.isFirst);
                        await AuthService.instance.meldAf();
                      },
              ),
            ),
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
          KopBand(
              child: Kop(titel: s.meer, terug: () => naarStart(context))),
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

/// Groep kiezen (alleen als je lid bent van meer groepen). De app begint
/// daarna opnieuw op het startscherm van die groep.
Future<void> _kiesGroep(BuildContext context) {
  final sessie = context.sessie;
  return toonSheet(context, (ctx) {
    final s = ctx.s;
    final d = ctx.donker;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetKop(titel: s.groepKiezen),
        for (final t in sessie.mijnGroepen)
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 4),
            title: Text(sessie.groepNamen[t.groepId] ?? '',
                style: TextStyle(color: AppKleuren.tekst(d), fontWeight: FontWeight.w600)),
            trailing: t.groepId == sessie.groepId
                ? Icon(Icons.check, color: AppKleuren.accent(d))
                : null,
            onTap: () {
              Navigator.pop(ctx);
              if (t.groepId != sessie.groepId) sessie.kiesGroep(t.groepId);
            },
          ),
      ],
    );
  });
}

/// Naam invullen in een sheet; geeft de naam terug of null.
Future<String?> _vraagNaam(BuildContext context,
    {required String titel, String? sub, String begin = '', required String knop}) {
  final c = TextEditingController(text: begin);
  return toonSheet<String>(context, (ctx) {
    final s = ctx.s;
    void klaar() {
      final v = c.text.trim();
      if (v.isEmpty) return;
      Navigator.pop(ctx, v.length > 40 ? v.substring(0, 40) : v);
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetKop(titel: titel, sub: sub),
        TextField(
          controller: c,
          autofocus: true,
          maxLength: 40,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(labelText: s.groepsnaam),
          onSubmitted: (_) => klaar(),
        ),
        const SizedBox(height: 8),
        FilledButton(onPressed: klaar, child: Text(knop)),
      ],
    );
  });
}

Future<void> _nieuweGroep(BuildContext context) async {
  final s = context.s;
  final sessie = context.sessie;
  final naam = await _vraagNaam(context,
      titel: s.nieuweGroep, sub: s.nieuweGroepUitleg, knop: s.maken);
  if (naam == null) return;
  await sessie.maakGroep(naam);
  // De app begint opnieuw (andere groep); de melding komt in de nieuwe.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    scaffoldMessengerKey.currentState?.showSnackBar(
        SnackBar(content: Text(s.groepGemaakt(naam))));
  });
}

Future<void> _hernoem(BuildContext context) async {
  final s = context.s;
  final sessie = context.sessie;
  final id = sessie.groepId;
  if (id == null) return;
  final naam = await _vraagNaam(context,
      titel: s.groepsnaam, begin: sessie.groepNaam, knop: s.opslaan);
  if (naam == null || naam == sessie.groepNaam) return;
  sessie.groepNamen[id] = naam;
  await sessie.repo.hernoemGroep(id, naam);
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
