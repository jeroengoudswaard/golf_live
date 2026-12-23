import 'package:material_ui/material_ui.dart';

import '../../app_scope.dart';
import '../../models/models.dart';
import '../../services/scoring.dart';
import '../../services/sessie.dart';
import '../../services/stand.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common/buttons.dart';
import '../../widgets/common/dialogs.dart';
import '../../widgets/golf_widgets.dart';
import 'betalen_sheet.dart';
import 'scorekaart_sheet.dart';
import '../opzet/spelers_kiezen.dart';

/// Leaderboard: plaats, naam, punten (of bruto), +/−, prijs. Eén klassement
/// voor de hele groep.
class LeaderboardScherm extends StatelessWidget {
  const LeaderboardScherm({super.key, required this.live});
  final RondeLive live;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: live,
      builder: (context, _) {
        final r = live.ronde;
        if (r == null) return const SizedBox.shrink();
        final s = context.s;
        final d = context.donker;
        final sessie = context.sessie;
        final stand = live.stand;
        final beheer = sessie.magBeheren(r);
        final betalen = betalenBeschikbaar(r, stand);

        // Eindstand: welke ronde het was ("Eindstand · Leeuwenbergh · 14 dec").
        final sub = (r.open
                ? [
                    s.voorlopig,
                    s.vorm(r.vorm),
                    if (r.inleg > 0) s.pot(stand.pot).toLowerCase(),
                  ]
                : [s.eindstand, r.baanNaam, s.datumKort(r.datum)])
            .join(' · ');

        final gedeeld = stand.regels.any((x) =>
            x.gedeeld && x.plaats != null && x.plaats! <= (stand.prijzen?.length ?? 3));
        final afsluiten = r.open && beheer && stand.alleBinnen;
        final geenVerdeling = r.inleg > 0 && stand.prijzen == null;

        return Begrensd(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              KopBand(
                child: Kop(
                  titel: s.leaderboard,
                  terug: () => naarStart(context),
                  sub: Text(sub),
                  rechts: Row(mainAxisSize: MainAxisSize.min, children: [
                    if (betalen)
                      IcoonKnop(
                          icoon: Icons.euro,
                          label: s.wieBetaaltWie,
                          omlijnd: true,
                          onTap: () => toonBetalen(context, live)),
                    if (beheer) _Menu(live: live),
                  ]),
                ),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: stand.leeg
                    ? Text(s.nogGeenScores,
                        style: TextStyle(color: AppKleuren.tekstMos(d)))
                    : Row(children: [
                        Expanded(
                            child: Text(s.speler,
                                style: TextStyle(color: AppKleuren.tekstMos(d)))),
                        Text(r.inleg > 0 ? s.plusMinPrijs : s.plusMin,
                            style: TextStyle(color: AppKleuren.tekstMos(d))),
                      ]),
              ),
              const SizedBox(height: 6),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  children: [
                    for (final regel in stand.regels) ...[
                      _Regel(live: live, regel: regel, toonPrijs: r.inleg > 0),
                      const SizedBox(height: 6),
                    ],
                    for (final g in stand.uitleg)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(s.gelijkeStand(g),
                            style: TextStyle(
                                color: AppKleuren.tekstZacht(d),
                                fontSize: AppMaten.fsBasis)),
                      ),
                    if (gedeeld)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(s.gedeeldePlaats,
                            style: TextStyle(
                                color: AppKleuren.tekstZacht(d),
                                fontSize: AppMaten.fsBasis)),
                      ),
                    if (geenVerdeling)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(s.geenVerdeling(stand.deelnemers),
                            style: TextStyle(
                                color: AppKleuren.waarschuwing(d),
                                fontSize: AppMaten.fsBasis)),
                      ),
                  ],
                ),
              ),
              if (afsluiten)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: Column(children: [
                    PrimaryButton(
                      donker: d,
                      breed: true,
                      tekst: s.rondeAfsluiten,
                      onPressed: () => _sluitAf(context, r),
                    ),
                    const SizedBox(height: 6),
                    Text(s.afsluitenUitleg,
                        style: TextStyle(
                            color: AppKleuren.tekstZacht(d),
                            fontSize: AppMaten.fsBasis)),
                  ]),
                ),
              if (!r.open)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: PrimaryButton(
                    donker: d,
                    breed: true,
                    tekst: s.klaar,
                    onPressed: () => naarStart(context),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  void _sluitAf(BuildContext context, Ronde r) {
    // Stand zoals hij na afsluiten is (bij pure strokeplay: NR voor wie een
    // hole mist).
    final klaar = r.copyWith(status: 'klaar');
    final stand = berekenStand(klaar, live.scores);
    // De popup "Wie betaalt wie" komt van het rondescherm zodra de ronde
    // als afgesloten binnenkomt.
    live.repo.sluitRonde(r.id,
        Uitslag(winnaars: stand.winnaars, gesloten: DateTime.now().millisecondsSinceEpoch));
  }
}

class _Menu extends StatelessWidget {
  const _Menu({required this.live});
  final RondeLive live;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final r = live.ronde!;
    return PopupMenuButton<String>(
      tooltip: s.opties,
      icon: const Icon(Icons.more_vert, color: AppKleuren.opKop),
      onSelected: (k) async {
        if (k == 'aanpassen') {
          openAanpassen(context, r);
        } else if (k == 'heropen') {
          live.repo.heropenRonde(r.id);
        } else if (k == 'weg') {
          final ja = await bevestig(context,
              s: s,
              donker: context.donker,
              titel: s.rondeVerwijderenVraag,
              tekst: s.rondeVerwijderenUitleg,
              jaTekst: s.verwijderen,
              gevaarlijk: true);
          if (!ja || !context.mounted) return;
          live.repo.verwijderRonde(r.id, r.spelers.keys.toList());
          Navigator.of(context).popUntil((route) => route.isFirst);
        }
      },
      itemBuilder: (_) => [
        if (r.open) PopupMenuItem(value: 'aanpassen', child: Text(s.rondeAanpassen)),
        if (!r.open) PopupMenuItem(value: 'heropen', child: Text(s.heropenen)),
        PopupMenuItem(value: 'weg', child: Text(s.rondeVerwijderen)),
      ],
    );
  }
}

class _Regel extends StatelessWidget {
  const _Regel({required this.live, required this.regel, required this.toonPrijs});
  final RondeLive live;
  final StandRegel regel;
  final bool toonPrijs;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final d = context.donker;
    final r = live.ronde!;
    final aantal = r.holeNummers.length;
    // Nog niet begonnen: alleen de naam (en eventueel "gestopt").
    final begonnen = regel.begonnen;
    final delen = <String>[
      if (begonnen)
        r.vorm == Vorm.stableford ? s.puntenN(regel.punten) : s.slagenN(regel.bruto),
      if (regel.gestopt != null)
        s.gestoptNa(regel.gestopt!.naHole)
      else if (begonnen && r.open && regel.gespeeld < aantal)
        s.naHole1(regel.gespeeld),
      if (!regel.deelnemer) s.geenPrijs,
    ];
    final ik = regel.speler.lidId == live.mijnLidId;
    final tp = !begonnen
        ? ''
        : regel.nr
            ? s.nr
            : plusMin(regel.tegenPar);
    return Material(
      color: AppKleuren.kaart(d),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppMaten.radiusMiddel),
        side: BorderSide(
            color: ik ? AppKleuren.accent(d).withValues(alpha: 0.5) : AppKleuren.kaartRand(d)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppMaten.radiusMiddel),
        onTap: () => toonScorekaart(context, live, regel.speler.lidId),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Row(
            children: [
              // Plaats 1–3 (wie kan winnen): medaille.
              SizedBox(
                width: 36,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: () {
                    final m = regel.kanWinnen ? AppKleuren.medaille(regel.plaats) : null;
                    final t = Text(regel.plaats?.toString() ?? '',
                        style: TextStyle(
                            color: m != null ? AppKleuren.opMedaille : AppKleuren.tekstMos(d),
                            fontWeight: m != null ? FontWeight.w800 : FontWeight.w500));
                    if (m == null) return Padding(padding: const EdgeInsets.only(left: 8), child: t);
                    return Container(
                      width: 26,
                      height: 26,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: m, shape: BoxShape.circle),
                      child: t,
                    );
                  }(),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(regel.speler.naam,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: regel.deelnemer
                                ? AppKleuren.tekst(d)
                                : AppKleuren.tekstZacht(d),
                            fontSize: AppMaten.fsGroot,
                            fontWeight: FontWeight.w700)),
                    if (delen.isNotEmpty)
                      Text(delen.join(' · '),
                          style: TextStyle(
                              color: AppKleuren.tekstMos(d),
                              fontSize: AppMaten.fsBasis)),
                  ],
                ),
              ),
              SizedBox(
                width: 44,
                child: Text(tp,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                        fontSize: AppMaten.fsCijfer,
                        fontWeight: FontWeight.w700,
                        color: !regel.nr && regel.tegenPar < 0
                            ? AppKleuren.accent(d)
                            : AppKleuren.tekst(d))),
              ),
              if (toonPrijs)
                SizedBox(
                  width: 68,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: regel.prijs <= 0
                        ? null
                        : Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                                color: AppKleuren.prijsVlak(d),
                                borderRadius: BorderRadius.circular(20)),
                            child: Text(s.euro(regel.prijs),
                                style: TextStyle(
                                    color: AppKleuren.succes(d),
                                    fontWeight: FontWeight.w700)),
                          ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
