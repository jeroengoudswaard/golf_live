import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../services/flights.dart';
import '../../services/ronde_bouwer.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common/buttons.dart';
import '../../widgets/common/card_container.dart';
import '../../widgets/golf_widgets.dart';
import 'ronde_opzet_scherm.dart';

/// Stap 2: flights. Begint random, slepen om te wisselen, één knop
/// "Husselen". Max 4 per flight, zo gelijk mogelijk. Geen starttijden.
class FlightsScherm extends StatefulWidget {
  const FlightsScherm({super.key, required this.opzet});
  final RondeOpzet opzet;
  @override
  State<FlightsScherm> createState() => _FlightsSchermState();
}

class _FlightsSchermState extends State<FlightsScherm> {
  RondeOpzet get o => widget.opzet;

  void _wissel(String a, String b) {
    if (a == b) return;
    setState(() {
      for (final f in o.flights) {
        for (var i = 0; i < f.length; i++) {
          if (f[i] == a) {
            f[i] = b;
          } else if (f[i] == b) {
            f[i] = a;
          }
        }
      }
    });
  }

  /// Naar een andere flight slepen (max 4), of naar een nieuwe flight
  /// ([f] == aantal flights). Lege flights vallen weg.
  void _verplaats(String id, int f) {
    setState(() {
      if (f == o.flights.length) o.flights.add([]);
      for (final fl in o.flights) {
        fl.remove(id);
      }
      o.flights[f].add(id);
      o.flights.removeWhere((fl) => fl.isEmpty);
    });
  }

  bool _magNaar(String id, int f) =>
      f == o.flights.length ||
      (o.flights[f].length < 4 && !o.flights[f].contains(id));

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final d = context.donker;
    final sessie = context.sessie;
    String naam(String id) => sessie.lidVan(id)?.naam ?? id;

    Widget chip(String id, {bool zwevend = false}) => Material(
          color: zwevend ? AppKleuren.accentVlak(d) : AppKleuren.kaart2(d),
          borderRadius: BorderRadius.circular(AppMaten.radiusMiddel),
          elevation: zwevend ? 6 : 0,
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.centerLeft,
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.drag_indicator, size: 18, color: AppKleuren.tekstMos(d)),
              const SizedBox(width: 6),
              Flexible(
                child: Text(naam(id),
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: AppKleuren.tekst(d), fontWeight: FontWeight.w600)),
              ),
            ]),
          ),
        );

    return Scaffold(
      appBar: GolfAppBar(title: Text(s.flights)),
      body: Begrensd(
        child: Column(children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [
                for (var f = 0; f < o.flights.length; f++) ...[
                  Label(s.flight(f + 1)),
                  DragTarget<String>(
                   onWillAcceptWithDetails: (det) => _magNaar(det.data, f),
                   onAcceptWithDetails: (det) => _verplaats(det.data, f),
                   builder: (context, kandidaat, _) => CardContainer(
                    donker: d,
                    padding: const EdgeInsets.all(8),
                    randKleur: kandidaat.isNotEmpty ? AppKleuren.accent(d) : null,
                    child: LayoutBuilder(builder: (context, c) {
                      final breedte = (c.maxWidth - 8) / 2;
                      return Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final id in o.flights[f])
                            SizedBox(
                              width: breedte,
                              child: DragTarget<String>(
                                onWillAcceptWithDetails: (det) => det.data != id,
                                onAcceptWithDetails: (det) => _wissel(det.data, id),
                                builder: (context, kandidaat, _) => LongPressDraggable<String>(
                                  data: id,
                                  delay: const Duration(milliseconds: 150),
                                  feedback: SizedBox(width: breedte, child: chip(id, zwevend: true)),
                                  childWhenDragging: Opacity(opacity: 0.3, child: chip(id)),
                                  child: Container(
                                    decoration: kandidaat.isNotEmpty
                                        ? BoxDecoration(
                                            border: Border.all(color: AppKleuren.accent(d), width: 2),
                                            borderRadius:
                                                BorderRadius.circular(AppMaten.radiusMiddel))
                                        : null,
                                    child: chip(id),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      );
                    }),
                   ),
                  ),
                ],
                // Sleep een speler hierheen voor een extra flight.
                const SizedBox(height: 12),
                DragTarget<String>(
                  onAcceptWithDetails: (det) => _verplaats(det.data, o.flights.length),
                  builder: (context, kandidaat, _) => Container(
                    height: 52,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(AppMaten.radiusMiddel),
                      border: Border.all(
                          color: kandidaat.isNotEmpty
                              ? AppKleuren.accent(d)
                              : AppKleuren.kaartRand(d),
                          width: kandidaat.isNotEmpty ? 2 : 1),
                    ),
                    child: Text(s.nieuweFlight,
                        style: TextStyle(color: AppKleuren.tekstMos(d))),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              Expanded(
                child: SecondaryButton(
                  donker: d,
                  tekst: s.husselen,
                  icoon: Icons.shuffle,
                  onPressed: () =>
                      setState(() => o.flights = husselFlights(o.spelers)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: PrimaryButton(
                  donker: d,
                  tekst: s.volgende,
                  onPressed: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => RondeOpzetScherm(opzet: o))),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
