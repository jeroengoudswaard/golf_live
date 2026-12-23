import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

/// Kleurenpalet: overgenomen van Gym Tracker (koel leisteen-grijs), met een
/// blauw accent voor Golf Live. Helpers nemen `donker` mee zodat elk scherm
/// met één bool de juiste kleur pakt. Geen losse hexwaarden buiten dit bestand.
class AppKleuren {
  AppKleuren._();

  // ─── DONKERE MODUS ───────────────────────────────────────
  static const donkerAchtergrond1 = Color(0xFF0F1216);
  static const donkerAchtergrond2 = Color(0xFF151A20);
  static const donkerKaart        = Color(0xFF1B2129);
  static const donkerKaartRand    = Color(0xFF2A323D);
  static const donkerKaart2       = Color(0xFF222A34);
  static const donkerTekst        = Color(0xFFF3F5F7);
  static const donkerTekstZacht   = Color(0xFFB4BEC9);
  static const donkerTekstMos     = Color(0xFF8994A1);
  static const donkerAccent       = Color(0xFF4DA3FF);
  static const donkerAccent2      = Color(0xFF38BDF8);
  static const donkerAccentVlak   = Color(0xFF1D3149);
  static const donkerSucces       = Color(0xFF4ADE80);
  static const donkerGevaar       = Color(0xFFFF6B6B);
  static const donkerWaarschuwing = Color(0xFFFFB648);
  static const donkerScrim        = Color(0xCC05070A);
  static const donkerParToets     = Color(0xFF7DD3FC);

  // ─── LICHTE MODUS ────────────────────────────────────────
  static const lichtAchtergrond1  = Color(0xFFEEF2F7); // zweem blauw
  static const lichtAchtergrond2  = Color(0xFFECEEF1);
  static const lichtKaart         = Color(0xFFFFFFFF);
  static const lichtKaartRand     = Color(0xFFE1E5EA);
  static const lichtKaart2        = Color(0xFFF1F3F6);
  static const lichtTekst         = Color(0xFF161B22);
  static const lichtTekstZacht    = Color(0xFF424C58);
  static const lichtTekstMos      = Color(0xFF66717E);
  static const lichtAccent        = Color(0xFF1B66C9);
  static const lichtAccentVlak    = Color(0xFFDCE8F8);
  static const lichtSucces        = Color(0xFF15803D);
  static const lichtGevaar        = Color(0xFFDC2626);
  static const lichtWaarschuwing  = Color(0xFFB45309);
  static const lichtScrim         = Color(0x99161B22);
  static const lichtParToets      = Color(0xFF93CFFF);

  // ─── KOPBAND, MEDAILLES ──────────────────────────────────
  // Kopband: blauw is de hoofdkleur, van diep naar helder blauw.
  static const donkerKop1 = Color(0xFF173A66);
  static const donkerKop2 = Color(0xFF1D5C96);
  static const lichtKop1  = Color(0xFF1B66C9);
  static const lichtKop2  = Color(0xFF2E8BEA);
  static const opKop      = Color(0xFFFFFFFF);
  static const opKopZacht = Color(0xD9FFFFFF);
  static const opKopVlak  = Color(0x26FFFFFF);
  static const goud  = Color(0xFFF5B301);
  static const zilver = Color(0xFFC3CAD3);
  static const brons = Color(0xFFD08A4E);
  static const opMedaille = Color(0xFF161B22);
  static const donkerPrijsVlak = Color(0xFF16351F);
  static const lichtPrijsVlak  = Color(0xFFDCF5E5);

  static Color kop(bool d) => d ? donkerKop1 : lichtKop1;
  static LinearGradient kopVerloop(bool d) => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: d ? const [donkerKop1, donkerKop2] : const [lichtKop1, lichtKop2],
      );
  static Color prijsVlak(bool d) => d ? donkerPrijsVlak : lichtPrijsVlak;
  static Color? medaille(int? plaats) => switch (plaats) {
        1 => goud,
        2 => zilver,
        3 => brons,
        _ => null,
      };

  // ─── HELPERS ─────────────────────────────────────────────
  static Color achtergrond1(bool d) => d ? donkerAchtergrond1 : lichtAchtergrond1;
  static Color achtergrond2(bool d) => d ? donkerAchtergrond2 : lichtAchtergrond2;
  static Color kaart(bool d)        => d ? donkerKaart        : lichtKaart;
  static Color kaartRand(bool d)    => d ? donkerKaartRand    : lichtKaartRand;
  static Color kaart2(bool d)       => d ? donkerKaart2       : lichtKaart2;
  static Color tekst(bool d)        => d ? donkerTekst        : lichtTekst;
  static Color tekstZacht(bool d)   => d ? donkerTekstZacht   : lichtTekstZacht;
  static Color tekstMos(bool d)     => d ? donkerTekstMos     : lichtTekstMos;
  static Color accent(bool d)       => d ? donkerAccent       : lichtAccent;
  static Color accentVlak(bool d)   => d ? donkerAccentVlak   : lichtAccentVlak;
  static Color succes(bool d)       => d ? donkerSucces       : lichtSucces;
  static Color gevaar(bool d)       => d ? donkerGevaar       : lichtGevaar;
  static Color waarschuwing(bool d) => d ? donkerWaarschuwing : lichtWaarschuwing;
  static Color scrim(bool d)        => d ? donkerScrim        : lichtScrim;

  /// Toets met de par van de hole in de invoer: lichtblauw met zwart cijfer.
  static Color parToets(bool d) => d ? donkerParToets : lichtParToets;
  static Color opParToets(bool d) => d ? donkerAchtergrond1 : lichtTekst;

  /// Leesbare tekst-/icoonkleur bovenop het accent.
  static Color opAccent(bool d) => d ? donkerAchtergrond1 : Colors.white;

  /// Donker: verloop; licht: effen blauw (witte tekst blijft leesbaar).
  static Gradient? accentGradient(bool d) => d
      ? const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [donkerAccent, donkerAccent2],
        )
      : null;
}

/// Maten-schaal (overgenomen van Gym Tracker / Strokes Gained).
class AppMaten {
  AppMaten._();

  static const double radiusKlein  = 8;
  static const double radiusMiddel = 12;
  static const double radiusGroot  = 16;
  static const double radiusSheet  = 18;

  // Vaste schaal, één rol per grootte:
  static const double fsKlein  = 12; // alleen tabbalk en badges
  static const double fsBasis  = 14; // bijtekst: subregels, labels, uitleg
  static const double fsGroot  = 16; // hoofdtekst: namen, regels
  static const double fsCijfer = 20; // cijfers: toetsen, scorevak, +/−
  static const double fsTitel  = 22; // titels: kopband en balk
  static const double fsLogo   = 32; // alleen het inlogscherm

  /// Maximale breedte van de inhoud op tablet/desktop.
  static const double maxBreedte = 560;
}

InputBorder _veldRand(Color kleur, double dikte) => UnderlineInputBorder(
      borderRadius: BorderRadius.circular(AppMaten.radiusMiddel),
      borderSide: dikte == 0
          ? BorderSide.none
          : BorderSide(color: kleur, width: dikte),
    );

ThemeData bouwThema(bool donker) {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppKleuren.accent(donker),
    brightness: donker ? Brightness.dark : Brightness.light,
  ).copyWith(
    primary: AppKleuren.accent(donker),
    onPrimary: AppKleuren.opAccent(donker),
    surface: AppKleuren.achtergrond1(donker),
    onSurface: AppKleuren.tekst(donker),
    error: AppKleuren.gevaar(donker),
  );
  return ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    fontFamily: 'Roboto',
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppKleuren.kaart(donker),
      surfaceTintColor: Colors.transparent,
      indicatorColor: AppKleuren.accent(donker),
      iconTheme: WidgetStateProperty.resolveWith((st) => IconThemeData(
            color: st.contains(WidgetState.selected)
                ? AppKleuren.opAccent(donker)
                : AppKleuren.tekstZacht(donker))),
      labelTextStyle: WidgetStateProperty.resolveWith((st) => TextStyle(
            fontFamily: 'Roboto',
            fontSize: AppMaten.fsKlein,
            letterSpacing: 0,
            fontWeight: st.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
            color: st.contains(WidgetState.selected)
                ? AppKleuren.accent(donker)
                : AppKleuren.tekstZacht(donker),
          )),
    ),
    listTileTheme: ListTileThemeData(
      titleTextStyle: TextStyle(
          fontFamily: 'Roboto',
          fontSize: AppMaten.fsGroot,
          fontWeight: FontWeight.w600,
          color: AppKleuren.tekst(donker)),
      subtitleTextStyle: TextStyle(
          fontFamily: 'Roboto',
          fontSize: AppMaten.fsBasis,
          color: AppKleuren.tekstZacht(donker)),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        textStyle: const WidgetStatePropertyAll(TextStyle(
            fontFamily: 'Roboto',
            fontSize: AppMaten.fsBasis,
            fontWeight: FontWeight.w600,
            letterSpacing: 0)),
        padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 8)),
      ),
    ),
    scaffoldBackgroundColor: AppKleuren.achtergrond1(donker),
    // Subschermen: balk in de kleur van de kopband.
    appBarTheme: AppBarTheme(
      backgroundColor: AppKleuren.kop(donker),
      foregroundColor: AppKleuren.opKop,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      systemOverlayStyle: SystemUiOverlayStyle.light,
      titleTextStyle: const TextStyle(
        fontFamily: 'Roboto',
        color: AppKleuren.opKop,
        fontSize: AppMaten.fsTitel,
        fontWeight: FontWeight.w700,
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: AppKleuren.kaart(donker),
      modalBackgroundColor: AppKleuren.kaart(donker),
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(AppMaten.radiusSheet)),
      ),
      showDragHandle: false,
    ),
    dialogTheme: DialogThemeData(backgroundColor: AppKleuren.kaart(donker)),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppKleuren.tekst(donker),
      contentTextStyle: TextStyle(color: AppKleuren.achtergrond1(donker)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppKleuren.kaart2(donker),
      floatingLabelStyle: TextStyle(color: AppKleuren.tekstZacht(donker)),
      labelStyle: TextStyle(color: AppKleuren.tekstZacht(donker)),
      border: _veldRand(AppKleuren.kaartRand(donker), 1),
      enabledBorder: _veldRand(AppKleuren.kaartRand(donker), 1),
      focusedBorder: _veldRand(AppKleuren.accent(donker), 2),
      disabledBorder: _veldRand(AppKleuren.kaartRand(donker), 1),
      errorBorder: _veldRand(AppKleuren.gevaar(donker), 1),
      focusedErrorBorder: _veldRand(AppKleuren.gevaar(donker), 2),
    ),
    dividerColor: AppKleuren.kaartRand(donker),
    dividerTheme: DividerThemeData(color: AppKleuren.kaartRand(donker), space: 1),
  );
}
