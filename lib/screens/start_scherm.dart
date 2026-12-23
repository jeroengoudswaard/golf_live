import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../models/models.dart';
import '../services/sessie.dart';
import '../services/stand.dart';
import '../theme/app_theme.dart';
import '../widgets/common/buttons.dart';
import '../widgets/common/card_container.dart';
import '../widgets/golf_widgets.dart';
import 'meer_scherm.dart';
import 'opzet/spelers_kiezen.dart';
import 'ronde/ronde_scherm.dart';

/// Start: "Nu bezig" met de hoofdknop, eerdere rondes met winnaar, "Nieuwe
/// ronde" en een tandwiel naar Meer.
class StartScherm extends StatelessWidget {
  const StartScherm({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final d = context.donker;
    final sessie = context.sessie;
    return Scaffold(
      body: SafeArea(
        top: false,
        child: ListenableBuilder(
          listenable: sessie,
          builder: (context, _) {
            final lopend = sessie.lopend
              ..sort((a, b) {
                // Eerst rondes waarin je meespeelt.
                final x = sessie.speeltMee(a) ? 0 : 1;
                final y = sessie.speeltMee(b) ? 0 : 1;
                return x != y ? x - y : b.datum.compareTo(a.datum);
              });
            final eerder = sessie.eerder;
            final naam = [
              sessie.lid?.naam ?? sessie.googleNaam ?? '',
              // Lid van meer groepen: laat zien in welke je zit.
              if (sessie.mijnGroepen.length > 1) sessie.groepNaam,
            ].where((t) => t.isNotEmpty).join(' · ');
            return Begrensd(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  KopBand(
                    child: Kop(
                      titel: s.appNaam,
                      sub: naam.isEmpty ? null : Text(naam),
                      rechts: IcoonKnop(
                        icoon: Icons.settings_outlined,
                        label: s.instellingen,
                        onTap: () => Navigator.push(context,
                            MaterialPageRoute(builder: (_) => const MeerScherm())),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: !sessie.rondesGeladen
                        ? const Center(child: CircularProgressIndicator())
                        : ListView(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                            children: [
                              if (lopend.isNotEmpty) Label(s.nuBezig),
                              for (final r in lopend) ...[
                                _NuBezigKaart(ronde: r, hoofd: r == lopend.first),
                                const SizedBox(height: 10),
                              ],
                              if (eerder.isNotEmpty) Label(s.eerder),
                              for (final r in eerder) ...[
                                CardContainer(
                                  donker: d,
                                  padding: const EdgeInsets.all(12),
                                  onTap: () => openRonde(context, r.id, leaderboard: true),
                                  child: Row(children: [
                                    _DatumTegel(datum: r.datum),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(r.baanNaam,
                                              style: TextStyle(
                                                  color: AppKleuren.tekst(d),
                                                  fontWeight: FontWeight.w700)),
                                          if (r.uitslag != null &&
                                              r.uitslag!.winnaars.isNotEmpty) ...[
                                            const SizedBox(height: 3),
                                            Row(children: [
                                              const Icon(Icons.emoji_events,
                                                  size: 16, color: AppKleuren.goud),
                                              const SizedBox(width: 4),
                                              Expanded(
                                                child: Text(
                                                    s.gewonnen(r.uitslag!.winnaars),
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                        color: AppKleuren.tekstZacht(d))),
                                              ),
                                            ]),
                                          ],
                                        ],
                                      ),
                                    ),
                                    Icon(Icons.chevron_right,
                                        color: AppKleuren.tekstMos(d)),
                                  ]),
                                ),
                                const SizedBox(height: 8),
                              ],
                              if (lopend.isEmpty && eerder.isEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 80),
                                  child: Column(children: [
                                    Icon(Icons.flag_outlined,
                                        size: 56, color: AppKleuren.tekstMos(d)),
                                    const SizedBox(height: 12),
                                    Text(s.geenRondesTitel,
                                        style: TextStyle(
                                            color: AppKleuren.tekstZacht(d),
                                            fontSize: AppMaten.fsGroot)),
                                  ]),
                                ),
                            ],
                          ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: lopend.isEmpty
                        ? PrimaryButton(
                            donker: d,
                            breed: true,
                            tekst: s.nieuweRonde,
                            icoon: Icons.add,
                            onPressed: () => _nieuw(context))
                        : SecondaryButton(
                            donker: d,
                            breed: true,
                            tekst: s.nieuweRonde,
                            onPressed: () => _nieuw(context)),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  void _nieuw(BuildContext context) => Navigator.push(
      context, MaterialPageRoute(builder: (_) => const SpelersKiezenScherm()));
}

void openRonde(BuildContext context, String rondeId, {bool leaderboard = false}) {
  Navigator.push(
    context,
    MaterialPageRoute(
        builder: (_) => RondeScherm(rondeId: rondeId, startOpLeaderboard: leaderboard)),
  );
}

/// Kaart van een lopende ronde, met de hole van jouw flight.
class _NuBezigKaart extends StatefulWidget {
  const _NuBezigKaart({required this.ronde, required this.hoofd});
  final Ronde ronde;
  final bool hoofd;
  @override
  State<_NuBezigKaart> createState() => _NuBezigKaartState();
}

class _NuBezigKaartState extends State<_NuBezigKaart> {
  RondeLive? _live;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final sessie = context.sessie;
    // Alleen voor je eigen ronde de scores volgen (voor "hole n").
    if (_live == null && sessie.speeltMee(widget.ronde)) {
      _live = RondeLive(sessie.repo, widget.ronde.id, mijnLidId: sessie.lidId);
    }
  }

  @override
  void dispose() {
    _live?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final d = context.donker;
    final r = widget.ronde;
    final sessie = context.sessie;
    final meespeler = sessie.speeltMee(r);
    Widget regel() {
      final delen = [s.vorm(r.vorm), s.nSpelers(r.spelers.length)];
      final live = _live;
      if (live != null && live.geladen && live.ronde != null) {
        delen.add(s.jouwFlightHole(
            huidigeHole(live.ronde!, live.scores, live.mijnFlight ?? 1)));
      }
      return Text(delen.join(' · '),
          style: TextStyle(color: AppKleuren.tekstZacht(d)));
    }

    final tekst = meespeler ? s.scoreInvoeren : s.bekijkLeaderboard;
    void open() => openRonde(context, r.id, leaderboard: !meespeler);
    return CardContainer(
      donker: d,
      padding: const EdgeInsets.all(14),
      randKleur: widget.hoofd ? AppKleuren.accent(d) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                  gradient: AppKleuren.kopVerloop(d),
                  borderRadius: BorderRadius.circular(AppMaten.radiusMiddel)),
              child: const Icon(Icons.flag, color: AppKleuren.opKop, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(r.baanNaam,
                      style: TextStyle(
                          color: AppKleuren.tekst(d),
                          fontSize: AppMaten.fsGroot,
                          fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  _live == null
                      ? regel()
                      : ListenableBuilder(listenable: _live!, builder: (_, _) => regel()),
                ],
              ),
            ),
          ]),
          const SizedBox(height: 12),
          widget.hoofd
              ? PrimaryButton(donker: d, breed: true, tekst: tekst, onPressed: open)
              : SecondaryButton(donker: d, breed: true, tekst: tekst, onPressed: open),
        ],
      ),
    );
  }
}

/// Dag en maand in een tegeltje, voor de lijst met eerdere rondes.
class _DatumTegel extends StatelessWidget {
  const _DatumTegel({required this.datum});
  final int datum;
  @override
  Widget build(BuildContext context) {
    final d = context.donker;
    final dt = DateTime.fromMillisecondsSinceEpoch(datum);
    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        color: AppKleuren.accentVlak(d),
        borderRadius: BorderRadius.circular(AppMaten.radiusMiddel),
      ),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Text('${dt.day}',
            style: TextStyle(
                color: AppKleuren.accent(d),
                fontSize: AppMaten.fsGroot,
                fontWeight: FontWeight.w800,
                height: 1.1)),
        Text(context.s.maandKort(dt.month),
            style: TextStyle(
                color: AppKleuren.accent(d),
                fontSize: AppMaten.fsKlein,
                fontWeight: FontWeight.w600,
                height: 1.1)),
      ]),
    );
  }
}
