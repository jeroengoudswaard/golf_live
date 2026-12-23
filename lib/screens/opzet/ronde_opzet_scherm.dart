import 'package:material_ui/material_ui.dart';

import '../../app_scope.dart';
import '../../models/models.dart';
import '../../services/prijzen.dart';
import '../../services/ronde_bouwer.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common/buttons.dart';
import '../../widgets/common/card_container.dart';
import '../../widgets/common/dialogs.dart';
import '../../widgets/golf_widgets.dart';
import '../ronde/ronde_scherm.dart';

/// Stap 3: baan, holes, vorm (bij strokeplay ook maximum), tee(s) en
/// playing handicaps, inleg met pot en prijzen. Hoofdactie: Start ronde.
class RondeOpzetScherm extends StatefulWidget {
  const RondeOpzetScherm({super.key, required this.opzet});
  final RondeOpzet opzet;
  @override
  State<RondeOpzetScherm> createState() => _RondeOpzetSchermState();
}

class _RondeOpzetSchermState extends State<RondeOpzetScherm> {
  RondeOpzet get o => widget.opzet;
  bool _init = false;
  bool _geslachtGenegeerd = false;
  bool _bezig = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_init) return;
    _init = true;
    final sessie = context.sessie;
    // Standaard de baan van de vorige ronde in de groep; zonder rondes de
    // baan van de laatste ronde die op deze telefoon is gestart.
    final vorige = sessie.rondes.isEmpty ? null : sessie.rondes.first.baanId;
    o.baanId ??= sessie.baanVan(vorige)?.id ??
        sessie.baanVan(context.config.laatsteBaan)?.id ??
        (sessie.banen.isEmpty ? null : sessie.banen.first.id);
  }

  /// Spelers als lid. Bij aanpassen houden bestaande spelers de HI van de
  /// start (ook als het lid intussen uit de bibliotheek is verdwenen).
  List<Lid> get _leden {
    final r = <Lid>[];
    for (final id in o.spelers) {
      final lid = context.sessie.lidVan(id);
      final sp = o.bestaand?.spelers[id];
      if (sp != null) {
        r.add(lid?.copyWith(handicapIndex: sp.hi) ??
            Lid(id: id, naam: sp.naam, handicapIndex: sp.hi, geslacht: sp.geslacht));
      } else if (lid != null) {
        r.add(lid);
      }
    }
    return r;
  }

  int get _allowance =>
      o.bestaand?.allowance ?? context.sessie.instellingen.allowance;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final d = context.donker;
    final sessie = context.sessie;
    final cfg = context.config;
    return ListenableBuilder(
      listenable: Listenable.merge([sessie, cfg]),
      builder: (context, _) {
        o.verschillendeTees = cfg.verschillendeTees || o.teesVastAan;
        final baan = sessie.baanVan(o.baanId);
        if (baan != null && !o.verschillendeTees) {
          if (o.eenTee == null || !teeBestaat(baan, o.eenTee!)) {
            o.eenTee = groepsTee(_leden, baan);
          }
        }
        final anders = baan == null || o.verschillendeTees || o.eenTee == null
            ? <Lid>[]
            : anderGeslacht(_leden, o.eenTee!);
        final deelnemers = o.spelers.length;
        final prijzen = prijzenInCenten(deelnemers, o.inleg);
        final kanStarten = baan != null && baan.compleet && baan.tees.isNotEmpty && !_bezig;

        Widget tegel(String titel, String waarde, VoidCallback? onTap) => CardContainer(
              donker: d,
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: ListTile(
                title: Text(titel, style: TextStyle(color: AppKleuren.tekstZacht(d))),
                subtitle: Text(waarde,
                    style: TextStyle(
                        color: AppKleuren.tekst(d),
                        fontWeight: FontWeight.w700,
                        fontSize: AppMaten.fsGroot)),
                trailing: onTap == null
                    ? null
                    : Icon(Icons.chevron_right, color: AppKleuren.tekstMos(d)),
                onTap: onTap,
              ),
            );

        return Scaffold(
          appBar: GolfAppBar(title: Text(s.ronde)),
          body: Begrensd(
            child: Column(children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                  children: [
                    tegel(s.baan, baan?.naam ?? s.kiesBaan, () => _kiesBaan(context)),
                    if (sessie.banen.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(s.geenBanen,
                            style: TextStyle(color: AppKleuren.waarschuwing(d))),
                      ),
                    if (baan != null && !baan.compleet)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(s.baanOnvolledig,
                            style: TextStyle(color: AppKleuren.waarschuwing(d))),
                      ),
                    Label(s.holes),
                    SegmentedButton<HolesKeuze>(
                      segments: [
                        for (final h in [HolesKeuze.h18, HolesKeuze.voor9, HolesKeuze.achter9])
                          ButtonSegment(value: h, label: Text(s.holesKeuze(h), maxLines: 1)),
                      ],
                      selected: {o.holes},
                      showSelectedIcon: false,
                      onSelectionChanged: (v) => setState(() => o.holes = v.first),
                    ),
                    Label(s.spelvorm),
                    SegmentedButton<Vorm>(
                      segments: [
                        for (final v in Vorm.values)
                          ButtonSegment(value: v, label: Text(s.vorm(v))),
                      ],
                      selected: {o.vorm},
                      showSelectedIcon: false,
                      onSelectionChanged: (v) => setState(() => o.vorm = v.first),
                    ),
                    if (o.vorm == Vorm.strokeplay) ...[
                      Label(s.maximum),
                      SegmentedButton<MaxScore>(
                        segments: [
                          ButtonSegment(value: MaxScore.whs, label: Text(s.whsMaximum)),
                          ButtonSegment(value: MaxScore.geen, label: Text(s.geenMaximum)),
                        ],
                        selected: {o.maxScore},
                        showSelectedIcon: false,
                        onSelectionChanged: (v) => setState(() => o.maxScore = v.first),
                      ),
                    ],
                    const SizedBox(height: 16),
                    if (anders.isNotEmpty && !_geslachtGenegeerd) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppKleuren.kaart(d),
                          borderRadius: BorderRadius.circular(AppMaten.radiusMiddel),
                          border: Border.all(color: AppKleuren.waarschuwing(d)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(s.anderGeslacht([for (final l in anders) l.naam]),
                                style: TextStyle(color: AppKleuren.tekst(d))),
                            const SizedBox(height: 8),
                            Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                              TextButton(
                                onPressed: () => setState(() => _geslachtGenegeerd = true),
                                child: Text(s.zoLaten),
                              ),
                              FilledButton(
                                onPressed: () => cfg.setVerschillendeTees(true),
                                child: Text(s.aanzetten),
                              ),
                            ]),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    // Eén tegel voor tee en playing handicaps, bv.
                    // "Geel · Heren · PH 8–24".
                    if (baan != null)
                      tegel(s.teesEnPh, _phSamenvatting(baan),
                          () => _toonTees(context, baan)),
                    Label(s.inleg),
                    CardContainer(
                      donker: d,
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(children: [
                            IcoonKnop(
                              icoon: Icons.remove,
                              label: '−',
                              onTap: o.inleg <= 0
                                  ? null
                                  : () => setState(() => o.inleg -= 100),
                            ),
                            Expanded(
                              child: Text(o.inleg == 0 ? s.nietOmGeld : s.euro(o.inleg),
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                      color: AppKleuren.tekst(d),
                                      fontSize: AppMaten.fsTitel,
                                      fontWeight: FontWeight.w700)),
                            ),
                            IcoonKnop(
                              icoon: Icons.add,
                              label: '+',
                              onTap: o.inleg >= 5000
                                  ? null
                                  : () => setState(() => o.inleg += 100),
                            ),
                          ]),
                          if (o.inleg > 0) ...[
                            const SizedBox(height: 8),
                            Text(
                              [
                                s.pot(o.inleg * deelnemers),
                                prijzen == null
                                    ? s.geenVerdeling(deelnemers)
                                    : s.prijzenRegel(prijzen),
                              ].join(' · '),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  color: prijzen == null
                                      ? AppKleuren.waarschuwing(d)
                                      : AppKleuren.tekstZacht(d)),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    tegel(s.gelijkeStandRegels, s.beslisSamenvatting(o.beslissers),
                        () => _toonBeslissers(context)),
                  ],
                ),
              ),
              // Vaste knop onder een lijn: wat erboven staat, scrolt er
              // zichtbaar onder door.
              Container(
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: AppKleuren.kaartRand(d))),
                ),
                padding: const EdgeInsets.all(16),
                child: PrimaryButton(
                  donker: d,
                  breed: true,
                  tekst: o.bestaand == null ? s.startRonde : s.opslaan,
                  onPressed: !kanStarten
                      ? null
                      : () => o.bestaand == null
                          ? _start(context, baan)
                          : _bewaar(context, baan),
                ),
              ),
            ]),
          ),
        );
      },
    );
  }

  String _phSamenvatting(Baan baan) {
    final phs = [
      for (final l in _leden) _ph(l, baan)
    ]..sort();
    if (phs.isEmpty) return '';
    final s = context.s;
    final bereik =
        phs.first == phs.last ? '${phs.first}' : '${phs.first}–${phs.last}';
    // Eén tee voor iedereen: "Geel · Heren · PH 8–24".
    final e = o.eenTee;
    if (!o.verschillendeTees && e != null) {
      return '${s.teeNaam(e.kleur, e.heren)} · PH $bereik';
    }
    if (phs.length == 1) return '${_leden.first.naam} · PH ${phs.first}';
    return '${s.nSpelers(phs.length)} · PH $bereik';
  }

  int _correctie(String lidId) => o.correcties[lidId] ?? 0;

  /// Playing handicap in deze ronde: na de allowance, min de correctie.
  int _ph(Lid l, Baan baan) =>
      bouwSpeler(l, baan, o, _allowance, flight: 1).ph - _correctie(l.id);

  Future<void> _kiesBaan(BuildContext context) async {
    final sessie = context.sessie;
    final id = await toonSheet<String>(
      context,
      (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetKop(titel: ctx.s.kiesBaan),
          Flexible(
            child: ListView(shrinkWrap: true, children: [
              for (final b in sessie.banen)
                ListTile(
                  title: Text(b.naam),
                  subtitle: b.compleet ? null : Text(ctx.s.parEnSiOntbreekt),
                  selected: b.id == o.baanId,
                  onTap: () => Navigator.pop(ctx, b.id),
                ),
            ]),
          ),
        ],
      ),
    );
    if (id != null) {
      setState(() {
        o.baanId = id;
        o.eenTee = null;
        o.perSpeler.clear();
      });
    }
  }

  List<TeeKeuze> _keuzes(Baan baan) => [
        for (final t in baan.tees) TeeKeuze(t.kleur, t.heren),
      ];

  Future<TeeKeuze?> _kiesTee(BuildContext context, Baan baan, TeeKeuze? huidig,
      {String? titel}) {
    return toonSheet<TeeKeuze>(
      context,
      (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetKop(titel: titel ?? ctx.s.tee),
          Flexible(
            child: ListView(shrinkWrap: true, children: [
              for (final k in _keuzes(baan))
                ListTile(
                  title: Text(ctx.s.teeNaam(k.kleur, k.heren)),
                  selected: k == huidig,
                  onTap: () => Navigator.pop(ctx, k),
                ),
            ]),
          ),
        ],
      ),
    );
  }

  /// Eén tee voor iedereen kiezen (vanuit de sheet "Tees en playing
  /// handicaps"); [zet] ververst de sheet.
  Future<void> _kiesEenTee(
      BuildContext context, Baan baan, StateSetter zet) async {
    final k = await _kiesTee(context, baan, o.eenTee);
    if (k == null || !mounted) return;
    setState(() {
      o.eenTee = k;
      _geslachtGenegeerd = false;
    });
    zet(() {});
  }

  /// Gelijke stand: slepen voor de volgorde, vinkje voor aan/uit.
  void _toonBeslissers(BuildContext context) {
    toonSheet(context, (ctx) {
      return StatefulBuilder(builder: (ctx, zet) {
        final s = ctx.s;
        final d = ctx.donker;
        void wijzig(VoidCallback f) {
          zet(f);
          if (mounted) setState(() {});
        }

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SheetKop(titel: s.gelijkeStandRegels),
            Flexible(
              child: ReorderableListView(
                shrinkWrap: true,
                buildDefaultDragHandles: false,
                onReorderItem: (van, naar) => wijzig(() =>
                    o.beslisVolgorde.insert(naar, o.beslisVolgorde.removeAt(van))),
                children: [
                  for (final (i, b) in o.beslisVolgorde.indexed)
                    ListTile(
                      key: ValueKey(b),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                      leading: Checkbox(
                        value: !o.beslissersUit.contains(b),
                        onChanged: (aan) => wijzig(() => aan == true
                            ? o.beslissersUit.remove(b)
                            : o.beslissersUit.add(b)),
                      ),
                      title: Text(s.beslisser(b),
                          style: TextStyle(
                              color: o.beslissersUit.contains(b)
                                  ? AppKleuren.tekstZacht(d)
                                  : AppKleuren.tekst(d))),
                      trailing: ReorderableDragStartListener(
                        index: i,
                        child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: Icon(Icons.drag_handle,
                              color: AppKleuren.tekstMos(d)),
                        ),
                      ),
                      onTap: () => wijzig(() => o.beslissersUit.contains(b)
                          ? o.beslissersUit.remove(b)
                          : o.beslissersUit.add(b)),
                    ),
                ],
              ),
            ),
          ],
        );
      });
    });
  }

  void _toonTees(BuildContext context, Baan baan) {
    toonSheet(context, (ctx) {
      return StatefulBuilder(builder: (ctx, zet) {
        final s = ctx.s;
        final d = ctx.donker;
        final allowance = _allowance;
        // Slagencorrectie: alleen een beheerder (niet de maker als die geen
        // beheerder is); iedereen ziet het resultaat.
        final corrigeren = context.sessie.beheerder;
        void zetCorrectie(String id, int n) {
          zet(() => n == 0 ? o.correcties.remove(id) : o.correcties[id] = n);
          if (mounted) setState(() {});
        }

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SheetKop(titel: s.teesEnPh),
            Flexible(
              child: ListView(shrinkWrap: true, children: [
                // Eén tee voor iedereen: bovenaan te kiezen.
                if (!o.verschillendeTees && o.eenTee != null)
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                    leading: Icon(Icons.golf_course, color: AppKleuren.accent(d)),
                    title: Text(s.teeNaam(o.eenTee!.kleur, o.eenTee!.heren),
                        style: TextStyle(
                            color: AppKleuren.tekst(d), fontWeight: FontWeight.w700)),
                    trailing: Icon(Icons.chevron_right, color: AppKleuren.tekstMos(d)),
                    onTap: () => _kiesEenTee(ctx, baan, zet),
                  ),
                for (final l in _leden)
                  Builder(builder: (_) {
                    final sp = bouwSpeler(l, baan, o, allowance, flight: 1);
                    final k = teeVan(l, baan, o);
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                      title: Text(l.naam,
                          style: TextStyle(
                              color: AppKleuren.tekst(d), fontWeight: FontWeight.w600)),
                      subtitle: Text([
                        s.teeNaam(k.kleur, k.heren),
                        'HI ${l.handicapIndex}',
                        if (sp.benadering) '≈',
                      ].join(' · ')),
                      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                        if (corrigeren)
                          IconButton(
                            tooltip: s.slagMinder,
                            onPressed: _correctie(l.id) >= 2
                                ? null
                                : () => zetCorrectie(l.id, _correctie(l.id) + 1),
                            icon: const Icon(Icons.remove),
                          ),
                        Text(s.phMet(sp.ph - _correctie(l.id), _correctie(l.id)),
                            style: TextStyle(
                                color: AppKleuren.tekst(d),
                                fontWeight: FontWeight.w700,
                                fontSize: AppMaten.fsGroot)),
                        if (corrigeren)
                          IconButton(
                            tooltip: s.slagMeer,
                            onPressed: _correctie(l.id) <= 0
                                ? null
                                : () => zetCorrectie(l.id, _correctie(l.id) - 1),
                            icon: const Icon(Icons.add),
                          ),
                      ]),
                      onTap: !o.verschillendeTees
                          ? null
                          : () async {
                              final nieuw = await _kiesTee(ctx, baan, k, titel: l.naam);
                              if (nieuw != null) {
                                zet(() => o.perSpeler[l.id] = nieuw);
                                if (mounted) setState(() {});
                              }
                            },
                    );
                  }),
                if (o.holes != HolesKeuze.h18)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(s.benadering9,
                        style: TextStyle(
                            color: AppKleuren.tekstMos(d), fontSize: AppMaten.fsBasis)),
                  ),
              ]),
            ),
          ],
        );
      });
    });
  }

  Future<void> _start(BuildContext context, Baan baan) async {
    final sessie = context.sessie;
    setState(() => _bezig = true);
    context.config.setLaatsteBaan(baan.id);
    final id = sessie.repo.nieuwId('golfRondes');
    final (ronde, scores) = bouwRonde(
      id: id,
      datum: DateTime.now().millisecondsSinceEpoch,
      maker: sessie.email,
      opzet: o,
      leden: {for (final l in sessie.leden) l.id: l},
      baan: baan,
      allowance: sessie.instellingen.allowance,
      emailsVan: sessie.emailsVan,
    );
    final nav = Navigator.of(context);
    await sessie.repo.maakRonde(ronde, scores);
    nav.popUntil((r) => r.isFirst);
    nav.push(MaterialPageRoute(builder: (_) => RondeScherm(rondeId: id)));
  }

  /// Ronde aanpassen: zelfde id, datum en maker; scores blijven staan.
  Future<void> _bewaar(BuildContext context, Baan baan) async {
    final s = context.s;
    final sessie = context.sessie;
    final oud = o.bestaand!;
    final live = sessie.repo;
    // Wie eruit gaat en al scores heeft: eerst vragen.
    final weg = [for (final id in oud.spelers.keys) if (!o.spelers.contains(id)) id];
    final scores = await live.scores(oud.id).first;
    final metScores = [
      for (final id in weg)
        if ((scores.scores[id]?.holes.isNotEmpty ?? false)) oud.spelers[id]!.naam
    ];
    if (metScores.isNotEmpty) {
      if (!context.mounted) return;
      final ja = await bevestig(context,
          s: s,
          donker: context.donker,
          titel: s.spelersEruit(metScores),
          tekst: s.scoresVervallen,
          jaTekst: s.opslaan,
          gevaarlijk: true);
      if (!ja) return;
    }
    if (!context.mounted) return;
    setState(() => _bezig = true);
    final (nieuw, docs) = bouwRonde(
      id: oud.id,
      datum: oud.datum,
      maker: oud.maker,
      opzet: o,
      leden: {for (final l in _leden) l.id: l},
      baan: baan,
      allowance: oud.allowance,
      emailsVan: sessie.emailsVan,
    );
    final ronde = nieuw.copyWith(wieBetaalt: oud.wieBetaalt);
    final nav = Navigator.of(context);
    await live.pasRondeAan(
      ronde,
      nieuw: [for (final d in docs) if (!oud.spelers.containsKey(d.lidId)) d],
      bijwerken: [for (final d in docs) if (oud.spelers.containsKey(d.lidId)) d],
      weg: weg,
    );
    // Terug naar de ronde: Spelers, Flights en dit scherm sluiten.
    var n = 0;
    nav.popUntil((_) => n++ >= 3);
  }
}
