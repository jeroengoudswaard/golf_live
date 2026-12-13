import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../models/models.dart';
import '../../services/sessie.dart';
import '../../services/stand.dart';
import '../../services/verrekenen.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common/card_container.dart';
import '../../widgets/golf_widgets.dart';

/// "Wie betaalt wie" kan alleen bij een afgesloten ronde met inleg en een
/// prijsverdeling, en als "Wie betaalt wie" voor deze ronde aan staat.
bool betalenBeschikbaar(Ronde r, Stand stand) =>
    r.wieBetaalt && !r.open && r.inleg > 0 && stand.prijzen != null;

Future<void> toonBetalen(BuildContext context, RondeLive live) =>
    toonSheet(context, (_) => _Betalen(live: live));

class _Betalen extends StatelessWidget {
  const _Betalen({required this.live});
  final RondeLive live;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final d = context.donker;
    final r = live.ronde!;
    final stand = live.stand;
    final betalingen = verreken(stand.saldi(r.inleg));
    String naam(String id) => r.spelers[id]?.naam ?? id;
    final ik = context.sessie.lidId;

    // Per ontvanger, grootste bedrag eerst.
    final perOntvanger = <String, List<Betaling>>{};
    for (final b in betalingen) {
      perOntvanger.putIfAbsent(b.naar, () => []).add(b);
    }
    final ontvangers = perOntvanger.keys.toList()
      ..sort((a, b) {
        int som(String x) => perOntvanger[x]!.fold(0, (t, b) => t + b.bedrag);
        return som(b).compareTo(som(a));
      });

    final mijn = <String>[
      for (final b in betalingen)
        if (b.van == ik) s.jijBetaalt(naam(b.naar), b.bedrag),
      for (final b in betalingen)
        if (b.naar == ik) s.jijKrijgt(naam(b.van), b.bedrag),
    ];
    final speeltMee = stand.saldi(r.inleg).containsKey(ik);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetKop(titel: s.wieBetaaltWie, sub: s.pot(stand.pot)),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            children: [
              if (betalingen.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Text(s.geenBetalingen,
                      style: TextStyle(color: AppKleuren.tekstZacht(d))),
                ),
              for (final o in ontvangers) ...[
                CardContainer(
                  donker: d,
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                          s.krijgt(naam(o),
                              perOntvanger[o]!.fold(0, (t, b) => t + b.bedrag)),
                          style: TextStyle(
                              color: AppKleuren.tekst(d),
                              fontWeight: FontWeight.w700,
                              fontSize: AppMaten.fsGroot)),
                      const SizedBox(height: 4),
                      for (final b in perOntvanger[o]!)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(s.van(naam(b.van), b.bedrag),
                              style: TextStyle(
                                  color: b.van == ik
                                      ? AppKleuren.tekst(d)
                                      : AppKleuren.tekstZacht(d),
                                  fontWeight: b.van == ik
                                      ? FontWeight.w700
                                      : FontWeight.w400)),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ],
          ),
        ),
        if (speeltMee) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppKleuren.accentVlak(d),
              borderRadius: BorderRadius.circular(AppMaten.radiusMiddel),
            ),
            child: Text(mijn.isEmpty ? s.jijQuitte : mijn.join('\n'),
                style: TextStyle(
                    color: AppKleuren.tekst(d),
                    fontWeight: FontWeight.w700,
                    fontSize: AppMaten.fsGroot)),
          ),
        ],
      ],
    );
  }
}
