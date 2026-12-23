import 'package:material_ui/material_ui.dart';

import '../../app_scope.dart';
import '../../models/models.dart';
import '../../services/scoring.dart';
import '../../services/sessie.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common/buttons.dart';
import '../../widgets/golf_widgets.dart';

/// Scorekaart van één speler (ook voor toeschouwers). Sluiten met ✕, omlaag
/// vegen of ernaast tikken.
Future<void> toonScorekaart(BuildContext context, RondeLive live, String lidId) =>
    toonSheet(context, (_) => _Scorekaart(live: live, lidId: lidId));

class _Scorekaart extends StatelessWidget {
  const _Scorekaart({required this.live, required this.lidId});
  final RondeLive live;
  final String lidId;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: live,
      builder: (context, _) {
        final r = live.ronde;
        final sp = r?.spelers[lidId];
        if (r == null || sp == null) return const SizedBox.shrink();
        final s = context.s;
        final d = context.donker;
        final sc = live.scores[lidId];
        final holes = sc?.holes ?? const <int, int>{};
        final sh = SpelerHoles.voor(r, sp);
        final stableford = r.vorm == Vorm.stableford;
        final regel = live.stand.regels.firstWhere((x) => x.speler.lidId == lidId);
        final sessie = context.sessie;
        final magStoppen = r.open &&
            (sessie.magBeheren(r) || live.mijnFlight == sp.flight && live.mijnFlight != null);

        final kolommen = [s.holeKop, s.par, s.si, s.score, if (stableford) s.punten];
        TextStyle kopStijl() => TextStyle(color: AppKleuren.tekstZacht(d));

        Widget rij(List<Widget> cellen, {bool totaal = false}) => Container(
              decoration: BoxDecoration(
                color: totaal ? AppKleuren.kaart2(d) : null,
                border: Border(bottom: BorderSide(color: AppKleuren.kaartRand(d))),
              ),
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(children: [
                for (final c in cellen) Expanded(child: Center(child: c)),
              ]),
            );

        Widget holeRij(int nr) {
          final score = holes[nr];
          final par = sh.par[nr]!;
          return rij([
            Text('$nr', style: TextStyle(color: AppKleuren.tekst(d))),
            Row(mainAxisSize: MainAxisSize.min, children: [
              Text('$par', style: TextStyle(color: AppKleuren.tekst(d))),
              const SizedBox(width: 5),
              SlagStipjes(sh.slagen[nr]!),
            ]),
            Text('${sh.si[nr]}', style: TextStyle(color: AppKleuren.tekstMos(d))),
            score == null
                ? const SizedBox(height: 26)
                : ScoreTeken(score: score, par: par),
            if (stableford)
              Text(score == null ? '' : '${sh.punten(nr, score)}',
                  style: TextStyle(
                      color: AppKleuren.accent(d), fontWeight: FontWeight.w700)),
          ]);
        }

        Widget somRij(String label, List<int> nrs) {
          var par = 0, bruto = 0, punten = 0;
          for (final nr in nrs) {
            par += sh.par[nr]!;
            final sc = holes[nr];
            if (sc != null) {
              bruto += sc;
              punten += sh.punten(nr, sc);
            }
          }
          final st = TextStyle(color: AppKleuren.tekst(d), fontWeight: FontWeight.w700);
          return rij([
            Text(label, style: st),
            Text('$par', style: st),
            const SizedBox(),
            Text(bruto == 0 ? '' : '$bruto', style: st),
            if (stableford)
              Text('$punten',
                  style: st.copyWith(color: AppKleuren.accent(d))),
          ], totaal: true);
        }

        final nrs = r.holeNummers;
        final achttien = nrs.length == 18;
        final uit = nrs.take(9).toList();
        final inn = achttien ? nrs.skip(9).toList() : <int>[];
        final achterBegonnen = inn.any((h) => holes[h] != null);
        final rijen = <Widget>[
          rij([for (final k in kolommen) Text(k, style: kopStijl())]),
          for (final nr in uit) holeRij(nr),
          somRij(achttien ? s.uit : s.totaal, uit),
          if (achttien && achterBegonnen) ...[
            for (final nr in inn) holeRij(nr),
            somRij(s.inn, inn),
            somRij(s.totaal, nrs),
          ],
        ];

        final tp = plusMin(regel.tegenPar);
        final samenvatting = regel.gespeeld == 0
            ? null
            : stableford
                ? s.puntenNa(regel.punten, regel.gespeeld, tp)
                : s.slagenNa(regel.bruto, regel.gespeeld, tp);
        final sub = [
          s.phMet(r.phVan(sp), r.correctieVan(sp.lidId)),
          sp.tee,
          if (sc?.gestopt != null) s.gestoptNa(sc!.gestopt!.naHole)
          else s.naHole1(regel.gespeeld),
        ].join(' · ');

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SheetKop(titel: sp.naam, sub: sub),
            Flexible(
              child: SingleChildScrollView(
                child: Column(children: [
                  ...rijen,
                  if (samenvatting != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(samenvatting,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppKleuren.tekstZacht(d))),
                    ),
                ]),
              ),
            ),
            if (magStoppen) ...[
              const SizedBox(height: 12),
              // Uitzondering, dus geen grote knop: een tekstlink.
              if (sc?.gestopt == null)
                Center(
                  child: TextButton(
                      onPressed: () => toonStoppen(context, live, sp),
                      child: Text(s.spelerStopt)),
                )
              else
                Row(children: [
                  Expanded(
                    child: SecondaryButton(
                        donker: d,
                        tekst: s.speeltTochDoor,
                        onPressed: () => live.repo.zetGestopt(r.id, lidId, null)),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: SecondaryButton(
                        donker: d,
                        tekst: s.keuzeWijzigen,
                        onPressed: () => toonStoppen(context, live, sp)),
                  ),
                ]),
            ],
          ],
        );
      },
    );
  }
}

/// "Speler stopt": verplichte keuze, niets voorgeselecteerd.
Future<void> toonStoppen(BuildContext context, RondeLive live, RondeSpeler sp) =>
    toonSheet(context, (_) => _Stoppen(live: live, speler: sp));

class _Stoppen extends StatefulWidget {
  const _Stoppen({required this.live, required this.speler});
  final RondeLive live;
  final RondeSpeler speler;
  @override
  State<_Stoppen> createState() => _StoppenState();
}

class _StoppenState extends State<_Stoppen> {
  bool? _inPot;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final d = context.donker;
    final r = widget.live.ronde!;
    final sc = widget.live.scores[widget.speler.lidId];
    final gespeeld = sc?.holes.length ?? 0;
    final naHole = sc?.gestopt?.naHole ?? gespeeld;
    final pureStroke = !r.metMaximum;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetKop(titel: s.stoptNa(widget.speler.naam, naHole)),
        const SizedBox(height: 4),
        KeuzeKaart(
          titel: s.doetMee,
          uitleg: s.doetMeeUitleg(pureStroke, r.vorm),
          gekozen: _inPot == true,
          onTap: () => setState(() => _inPot = true),
        ),
        const SizedBox(height: 10),
        KeuzeKaart(
          titel: s.doetNietMee,
          uitleg: s.doetNietMeeUitleg,
          gekozen: _inPot == false,
          onTap: () => setState(() => _inPot = false),
        ),
        const SizedBox(height: 16),
        PrimaryButton(
          donker: d,
          breed: true,
          tekst: s.bevestigen,
          onPressed: _inPot == null
              ? null
              : () {
                  widget.live.repo.zetGestopt(r.id, widget.speler.lidId,
                      Gestopt(naHole: naHole, inPot: _inPot!));
                  Navigator.pop(context);
                },
        ),
      ],
    );
  }
}
