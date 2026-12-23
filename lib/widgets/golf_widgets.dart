import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../theme/app_theme.dart';

/// Inhoud niet breder dan [AppMaten.maxBreedte] (tablet, desktop, web).
class Begrensd extends StatelessWidget {
  const Begrensd({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppMaten.maxBreedte),
          child: child,
        ),
      );
}

/// Kop zoals in de schermvoorbeelden: titel, regel eronder, rechts een actie.
/// Markeert dat iets op de gekleurde kopband staat (witte tekst).
class OpBand extends InheritedWidget {
  const OpBand({super.key, required super.child});
  static bool van(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<OpBand>() != null;
  @override
  bool updateShouldNotify(OpBand oldWidget) => false;
}

/// Gekleurde kopband bovenaan een hoofdscherm: blauw verloop, afgeronde
/// onderkant. Loopt door onder de statusbalk.
class KopBand extends StatelessWidget {
  const KopBand({super.key, required this.child, this.onder});
  final Widget child;
  final Widget? onder;

  @override
  Widget build(BuildContext context) {
    final d = context.donker;
    final boven = MediaQuery.paddingOf(context).top;
    return Container(
      decoration: BoxDecoration(
        gradient: AppKleuren.kopVerloop(d),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: d ? 0.35 : 0.15),
              blurRadius: 14,
              offset: const Offset(0, 4)),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(children: [
        Padding(
          padding: EdgeInsets.fromLTRB(16, boven + 14, 16, onder == null ? 18 : 12),
          child: OpBand(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [child, ?onder],
            ),
          ),
        ),
      ]),
    );
  }
}

class Kop extends StatelessWidget {
  const Kop({super.key, required this.titel, this.sub, this.rechts, this.terug});
  final String titel;
  final Widget? sub;
  final Widget? rechts;

  /// Terugpijl links van de titel (schermen binnen een ronde).
  final VoidCallback? terug;

  @override
  Widget build(BuildContext context) {
    final d = context.donker;
    final band = OpBand.van(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (terug != null)
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: IconButton(
              tooltip: context.s.terug,
              onPressed: terug,
              visualDensity: VisualDensity.compact,
              icon: Icon(Icons.arrow_back,
                  color: band ? AppKleuren.opKop : AppKleuren.tekst(d)),
            ),
          ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(titel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      color: band ? AppKleuren.opKop : AppKleuren.tekst(d),
                      fontSize: AppMaten.fsTitel,
                      fontWeight: FontWeight.w700)),
              if (sub != null)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: DefaultTextStyle.merge(
                      style: TextStyle(
                          color: band ? AppKleuren.opKopZacht : AppKleuren.tekstZacht(d),
                          fontSize: AppMaten.fsBasis),
                      child: sub!),
                ),
            ],
          ),
        ),
        ?rechts,
      ],
    );
  }
}

/// Vierkante icoonknop (44×44) op kaart2.
class IcoonKnop extends StatelessWidget {
  const IcoonKnop(
      {super.key,
      required this.icoon,
      required this.label,
      required this.onTap,
      this.omlijnd = false});
  final IconData icoon;
  final String label;
  final VoidCallback? onTap;
  final bool omlijnd;

  @override
  Widget build(BuildContext context) {
    final d = context.donker;
    final band = OpBand.van(context);
    final accent = band ? AppKleuren.opKop : AppKleuren.accent(d);
    final vlak = band ? AppKleuren.opKopVlak : AppKleuren.kaart2(d);
    return Tooltip(
      message: label,
      child: Material(
        color: omlijnd ? Colors.transparent : vlak,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppMaten.radiusMiddel),
          side: omlijnd ? BorderSide(color: accent, width: 1.5) : BorderSide.none,
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppMaten.radiusMiddel),
          onTap: onTap,
          child: Semantics(
            button: true,
            label: label,
            child: SizedBox(
              width: 44,
              height: 44,
              child: Icon(icoon,
                  size: 22,
                  color: omlijnd || band ? accent : AppKleuren.tekst(d)),
            ),
          ),
        ),
      ),
    );
  }
}

/// Stipjes voor handicapslagen op een hole (negatief = plus: holle stip).
class SlagStipjes extends StatelessWidget {
  const SlagStipjes(this.aantal, {super.key});
  final int aantal;

  @override
  Widget build(BuildContext context) {
    if (aantal == 0) return const SizedBox(height: 6);
    final d = context.donker;
    final kleur = AppKleuren.tekstZacht(d);
    return Semantics(
      label: context.s.slagenSem(aantal),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < aantal.abs(); i++)
            Container(
              width: 6,
              height: 6,
              margin: EdgeInsets.only(right: i == aantal.abs() - 1 ? 0 : 3),
              decoration: BoxDecoration(
                color: aantal > 0 ? kleur : null,
                border: aantal < 0 ? Border.all(color: kleur, width: 1) : null,
                shape: BoxShape.circle,
              ),
            ),
        ],
      ),
    );
  }
}

/// Score met teken volgens bruto t.o.v. par: birdie 1 cirkel, eagle of beter
/// 2, par niets, bogey 1 vierkant, dubbel bogey of slechter 2.
class ScoreTeken extends StatelessWidget {
  const ScoreTeken({super.key, required this.score, required this.par});
  final int score;
  final int par;

  @override
  Widget build(BuildContext context) {
    final d = context.donker;
    final kleur = AppKleuren.tekst(d);
    final verschil = score - par;
    final tekst = Text('$score',
        style: TextStyle(
            color: kleur, fontWeight: FontWeight.w700, fontSize: AppMaten.fsBasis));
    if (verschil == 0) {
      return SizedBox(width: 26, height: 26, child: Center(child: tekst));
    }
    final rond = verschil < 0;
    final dubbel = verschil <= -2 || verschil >= 2;
    BoxDecoration deco() => BoxDecoration(
          border: Border.all(color: kleur, width: 1.3),
          shape: rond ? BoxShape.circle : BoxShape.rectangle,
          borderRadius: rond ? null : BorderRadius.circular(2),
        );
    final binnen = Container(
      width: dubbel ? 20 : 22,
      height: dubbel ? 20 : 22,
      alignment: Alignment.center,
      decoration: deco(),
      child: tekst,
    );
    return SizedBox(
      width: 26,
      height: 26,
      child: Center(
        child: dubbel
            ? Container(
                padding: const EdgeInsets.all(1.5),
                decoration: deco(),
                child: binnen,
              )
            : binnen,
      ),
    );
  }
}

/// Keuzekaart (radio zonder bolletje): titel, uitleg, rand bij selectie.
class KeuzeKaart extends StatelessWidget {
  const KeuzeKaart({
    super.key,
    required this.titel,
    required this.uitleg,
    required this.gekozen,
    required this.onTap,
  });
  final String titel;
  final String uitleg;
  final bool gekozen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final d = context.donker;
    return Semantics(
      selected: gekozen,
      button: true,
      child: Material(
        color: AppKleuren.kaart2(d),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppMaten.radiusMiddel),
          side: BorderSide(
              color: gekozen ? AppKleuren.accent(d) : AppKleuren.kaartRand(d),
              width: 2),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppMaten.radiusMiddel),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titel,
                    style: TextStyle(
                        color: AppKleuren.tekst(d),
                        fontWeight: FontWeight.w700,
                        fontSize: AppMaten.fsGroot)),
                const SizedBox(height: 4),
                Text(uitleg, style: TextStyle(color: AppKleuren.tekstZacht(d))),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Kop van een bottom sheet: titel, regel, ✕.
class SheetKop extends StatelessWidget {
  const SheetKop({super.key, required this.titel, this.sub});
  final String titel;
  final String? sub;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Kop(
          titel: titel,
          sub: sub == null ? null : Text(sub!),
          rechts: IcoonKnop(
              icoon: Icons.close,
              label: context.s.sluiten,
              onTap: () => Navigator.pop(context)),
        ),
      );
}

/// Bottom sheet met de standaardvorm; hoogstens 90 % van het scherm.
Future<T?> toonSheet<T>(BuildContext context, WidgetBuilder builder) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    constraints: const BoxConstraints(maxWidth: AppMaten.maxBreedte),
    builder: (ctx) => ConstrainedBox(
      constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(ctx).height * 0.9),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
            16, 16, 16, 16 + MediaQuery.viewInsetsOf(ctx).bottom),
        child: builder(ctx),
      ),
    ),
  );
}

/// Klein grijs label boven een groep.
class Label extends StatelessWidget {
  const Label(this.tekst, {super.key});
  final String tekst;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(2, 14, 2, 8),
        child: Text(tekst,
            style: TextStyle(
                color: AppKleuren.tekstZacht(context.donker),
                fontWeight: FontWeight.w600)),
      );
}

/// Uit een ronde terug naar het startscherm.
void naarStart(BuildContext context) =>
    Navigator.of(context).popUntil((r) => r.isFirst);

/// Balk van een subscherm: hetzelfde blauwe verloop als de kopband.
class GolfAppBar extends AppBar {
  GolfAppBar({super.key, super.title, super.actions})
      : super(
            flexibleSpace: const _KopVerloop(),
            backgroundColor: Colors.transparent);
}

class _KopVerloop extends StatelessWidget {
  const _KopVerloop();
  @override
  Widget build(BuildContext context) => SizedBox.expand(
      child: DecoratedBox(
          decoration: BoxDecoration(gradient: AppKleuren.kopVerloop(context.donker))));
}
