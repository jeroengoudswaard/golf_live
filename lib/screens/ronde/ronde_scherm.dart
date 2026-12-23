import 'package:material_ui/material_ui.dart';

import '../../app_scope.dart';
import '../../services/sessie.dart';
import '../../theme/app_theme.dart';
import '../../widgets/golf_widgets.dart';
import '../meer_scherm.dart';
import 'betalen_sheet.dart';
import 'invoer_scherm.dart';
import 'leaderboard_scherm.dart';

/// Lopende of afgesloten ronde: Invoeren / Leaderboard / Meer.
/// Meespeler (en maker of beheerder bij een open ronde) ziet de invoer;
/// een toeschouwer alleen het leaderboard.
class RondeScherm extends StatefulWidget {
  const RondeScherm(
      {super.key, required this.rondeId, this.startOpLeaderboard = false});
  final String rondeId;
  final bool startOpLeaderboard;

  @override
  State<RondeScherm> createState() => _RondeSchermState();
}

class _RondeSchermState extends State<RondeScherm> {
  late final RondeLive _live;
  /// Gekozen tab op naam: als Invoeren verdwijnt (ronde afgesloten) blijft
  /// de gebruiker op dezelfde tab.
  String? _tab;
  bool _tabGezet = false;
  bool _betalenGecontroleerd = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final sessie = context.sessie;
    if (!_tabGezet) {
      _live = RondeLive(sessie.repo, widget.rondeId, mijnLidId: sessie.lidId);
      _live.addListener(_controleerBetalen);
      _tabGezet = true;
    }
  }

  /// Bij andere leden verschijnt "Wie betaalt wie" de eerste keer dat ze de
  /// afgesloten ronde openen.
  void _controleerBetalen() {
    if (_betalenGecontroleerd || !_live.geladen || _live.ronde == null) return;
    final r = _live.ronde!;
    // Nog open: blijven kijken (ook als hij wordt afgesloten terwijl je kijkt).
    if (r.open) return;
    _betalenGecontroleerd = true;
    final cfg = context.config;
    if (cfg.betalenGezien(r.id)) return;
    if (!betalenBeschikbaar(r, _live.stand)) return;
    cfg.markeerBetalenGezien(r.id);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) toonBetalen(context, _live);
    });
  }

  @override
  void dispose() {
    _live.removeListener(_controleerBetalen);
    _live.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final d = context.donker;
    final sessie = context.sessie;
    return ListenableBuilder(
      listenable: _live,
      builder: (context, _) {
        final r = _live.ronde;
        if (!_live.geladen) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        if (r == null) {
          return Scaffold(appBar: GolfAppBar(), body: Center(child: Text(s.rondeWeg)));
        }
        final invoer = r.open && (sessie.speeltMee(r) || sessie.magBeheren(r));
        final tabs = <(String, IconData, String, Widget)>[
          if (invoer)
            ('invoer', Icons.edit_outlined, s.invoeren,
                InvoerScherm(key: const ValueKey('invoer'), live: _live)),
          ('lb', Icons.leaderboard_outlined, s.leaderboard,
              LeaderboardScherm(key: const ValueKey('lb'), live: _live)),
          ('meer', Icons.more_horiz, s.meer,
              MeerScherm(key: const ValueKey('meer'), live: _live)),
        ];
        _tab ??= widget.startOpLeaderboard ? 'lb' : tabs.first.$1;
        var index = tabs.indexWhere((t) => t.$1 == _tab);
        if (index < 0) index = tabs.indexWhere((t) => t.$1 == 'lb');
        return Scaffold(
          // Boven geen SafeArea: de kopband loopt door onder de statusbalk.
          body: SafeArea(
            top: false,
            child: IndexedStack(
              index: index,
              children: [for (final t in tabs) t.$4],
            ),
          ),
          // Onderbalk: verhoogde kaart met afgeronde bovenkant.
          bottomNavigationBar: DecoratedBox(
            decoration: BoxDecoration(
              color: AppKleuren.kaart(d),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
              border: Border(top: BorderSide(color: AppKleuren.kaartRand(d))),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withValues(alpha: d ? 0.4 : 0.08),
                    blurRadius: 16,
                    offset: const Offset(0, -3)),
              ],
            ),
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
              child: NavigationBar(
                selectedIndex: index,
                height: 66,
                labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                onDestinationSelected: (i) => setState(() => _tab = tabs[i].$1),
                backgroundColor: Colors.transparent,
                destinations: [
                  for (final t in tabs)
                    NavigationDestination(icon: Icon(t.$2), label: t.$3),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

}
