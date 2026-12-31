import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

@immutable
class UwitKuColors extends ThemeExtension<UwitKuColors> {
  final Color bgCanvas;
  final Color bgSurface;
  final Color bgSurfaceCream;
  final Color bgElevated;
  final Color bgInput;
  final Color bgTopbar;
  final Color borderSubtle;
  final Color borderStrong;
  final Color accentPrimary;
  final Color accentPrimaryText;
  final Color accentPrimarySoft;
  final Color textPrimary;
  final Color textSecondary;
  final Color income;
  final Color incomeText;
  final Color incomeSoft;
  final Color expense;
  final Color expenseText;
  final Color expenseSoft;
  final Color warning;
  final Color warningSoft;
  final Color progressTrack;
  final List<Color> railGradient;
  final Color railText;
  final Color railTextMuted;
  final Color railLabel;
  final Color railBorder;
  final Color railCardBg;
  final Color railActiveBg;
  final Color railActiveBorder;
  final Color railActiveText;
  final Color canvasGradTop;
  final Color canvasGradMid;
  final Color canvasGradBot;
  final Color canvasGlow;
  final Color iconCircleIncomeBg;
  final Color iconCircleIncomeFg;
  final Color iconCircleExpenseBg;
  final Color iconCircleExpenseFg;
  final Color iconCircleCreamBg;
  final Color iconCircleCreamFg;
  final Color iconCircleSakuraBg;
  final Color iconCircleSakuraFg;
  final double motifOpacity;

  const UwitKuColors({
    required this.bgCanvas,
    required this.bgSurface,
    required this.bgSurfaceCream,
    required this.bgElevated,
    required this.bgInput,
    required this.bgTopbar,
    required this.borderSubtle,
    required this.borderStrong,
    required this.accentPrimary,
    required this.accentPrimaryText,
    required this.accentPrimarySoft,
    required this.textPrimary,
    required this.textSecondary,
    required this.income,
    required this.incomeText,
    required this.incomeSoft,
    required this.expense,
    required this.expenseText,
    required this.expenseSoft,
    required this.warning,
    required this.warningSoft,
    required this.progressTrack,
    required this.railGradient,
    required this.railText,
    required this.railTextMuted,
    required this.railLabel,
    required this.railBorder,
    required this.railCardBg,
    required this.railActiveBg,
    required this.railActiveBorder,
    required this.railActiveText,
    required this.canvasGradTop,
    required this.canvasGradMid,
    required this.canvasGradBot,
    required this.canvasGlow,
    required this.iconCircleIncomeBg,
    required this.iconCircleIncomeFg,
    required this.iconCircleExpenseBg,
    required this.iconCircleExpenseFg,
    required this.iconCircleCreamBg,
    required this.iconCircleCreamFg,
    required this.iconCircleSakuraBg,
    required this.iconCircleSakuraFg,
    required this.motifOpacity,
  });

  static const light = UwitKuColors(
    bgCanvas: Color(0xFFFDF0F4),
    bgSurface: Color(0xFFFFF9FB),
    bgSurfaceCream: Color(0xFFFCE9F0),
    bgElevated: Color(0xFFFBE3EC),
    bgInput: Color(0xFFFFFFFF),
    bgTopbar: Color(0xF5FBDEE9),
    borderSubtle: Color(0xFFF2C4D2),
    borderStrong: Color(0xFFE6A8BC),
    accentPrimary: Color(0xFFF49BB2),
    accentPrimaryText: Color(0xFF2C3E37),
    accentPrimarySoft: Color(0x40F49BB2),
    textPrimary: Color(0xFF241C21),
    textSecondary: Color(0xFF5C4E55),
    income: Color(0xFFA7CE99),
    incomeText: Color(0xFF3B5E38),
    incomeSoft: Color(0xFFE5F3DC),
    expense: Color(0xFFEB85A0),
    expenseText: Color(0xFFB03F5F),
    expenseSoft: Color(0xFFFCE4EC),
    warning: Color(0xFFA66A2B),
    warningSoft: Color(0x24A66A2B),
    progressTrack: Color(0xFFF9DCE6),
    railGradient: [
      Color(0xFFF4B3C8),
      Color(0xFFF1BBC9),
      Color(0xFFE4CCA8),
      Color(0xFFC7DBA8),
      Color(0xFFBBD5A2),
    ],
    railText: Color(0xFF241C21),
    railTextMuted: Color(0xFF2F252B),
    railLabel: Color(0xFF3D3037),
    railBorder: Color(0x242D262B),
    railCardBg: Color(0xDBFFF5F9),
    railActiveBg: Color(0xF0FFF5F9),
    railActiveBorder: Color(0x73D4849E),
    railActiveText: Color(0xFF4A2535),
    canvasGradTop: Color(0xFFFBDCE7),
    canvasGradMid: Color(0xFFFDF0F4),
    canvasGradBot: Color(0xFFFFF6F9),
    canvasGlow: Color(0x57F49BB2),
    iconCircleIncomeBg: Color(0xFFCBE2BC),
    iconCircleIncomeFg: Color(0xFF355432),
    iconCircleExpenseBg: Color(0xFFF4A6B8),
    iconCircleExpenseFg: Color(0xFF3A222C),
    iconCircleCreamBg: Color(0xFFF6B9C9),
    iconCircleCreamFg: Color(0xFF3A222C),
    iconCircleSakuraBg: Color(0xFFF49BB2),
    iconCircleSakuraFg: Color(0xFF3A222C),
    motifOpacity: 0.36,
  );

  static const dark = UwitKuColors(
    bgCanvas: Color(0xFF1D161B),
    bgSurface: Color(0xFF271E24),
    bgSurfaceCream: Color(0xFF2E222A),
    bgElevated: Color(0xFF352731),
    bgInput: Color(0xFF1A1418),
    bgTopbar: Color(0xF51D161B),
    borderSubtle: Color(0xFF4A3442),
    borderStrong: Color(0xFF644659),
    accentPrimary: Color(0xFFF4A6B8),
    accentPrimaryText: Color(0xFF241820),
    accentPrimarySoft: Color(0x38F4A6B8),
    textPrimary: Color(0xFFFBF2F5),
    textSecondary: Color(0xFFCBBAC2),
    income: Color(0xFFB8DBA9),
    incomeText: Color(0xFFB8DBA9),
    incomeSoft: Color(0x29B8DBA9),
    expense: Color(0xFFF4A6B8),
    expenseText: Color(0xFFF4A6B8),
    expenseSoft: Color(0x2EF4A6B8),
    warning: Color(0xFFE5B36E),
    warningSoft: Color(0x29E5B36E),
    progressTrack: Color(0xFF352731),
    railGradient: [
      Color(0xFF3A2430),
      Color(0xFF33222B),
      Color(0xFF2C2926),
      Color(0xFF253629),
      Color(0xFF213226),
    ],
    railText: Color(0xFFFBF2F5),
    railTextMuted: Color(0xDBFBF2F5),
    railLabel: Color(0xD1F4A6B8),
    railBorder: Color(0x2EF4A6B8),
    railCardBg: Color(0xD11D161B),
    railActiveBg: Color(0xFFF4A6B8),
    railActiveBorder: Color(0x4DFFDCDE),
    railActiveText: Color(0xFF241820),
    canvasGradTop: Color(0xFF231920),
    canvasGradMid: Color(0xFF1D161B),
    canvasGradBot: Color(0xFF181217),
    canvasGlow: Color(0x29F4A6B8),
    iconCircleIncomeBg: Color(0x38B8DBA9),
    iconCircleIncomeFg: Color(0xFFB8DBA9),
    iconCircleExpenseBg: Color(0x3DF4A6B8),
    iconCircleExpenseFg: Color(0xFFF4A6B8),
    iconCircleCreamBg: Color(0x38F4A6B8),
    iconCircleCreamFg: Color(0xFFF4A6B8),
    iconCircleSakuraBg: Color(0x47F4A6B8),
    iconCircleSakuraFg: Color(0xFFF4A6B8),
    motifOpacity: 0.28,
  );

  @override
  UwitKuColors copyWith({
    Color? bgCanvas,
    Color? bgSurface,
    Color? bgSurfaceCream,
    Color? bgElevated,
    Color? bgInput,
    Color? bgTopbar,
    Color? borderSubtle,
    Color? borderStrong,
    Color? accentPrimary,
    Color? accentPrimaryText,
    Color? accentPrimarySoft,
    Color? textPrimary,
    Color? textSecondary,
    Color? income,
    Color? incomeText,
    Color? incomeSoft,
    Color? expense,
    Color? expenseText,
    Color? expenseSoft,
    Color? warning,
    Color? warningSoft,
    Color? progressTrack,
    List<Color>? railGradient,
    Color? railText,
    Color? railTextMuted,
    Color? railLabel,
    Color? railBorder,
    Color? railCardBg,
    Color? railActiveBg,
    Color? railActiveBorder,
    Color? railActiveText,
    Color? canvasGradTop,
    Color? canvasGradMid,
    Color? canvasGradBot,
    Color? canvasGlow,
    Color? iconCircleIncomeBg,
    Color? iconCircleIncomeFg,
    Color? iconCircleExpenseBg,
    Color? iconCircleExpenseFg,
    Color? iconCircleCreamBg,
    Color? iconCircleCreamFg,
    Color? iconCircleSakuraBg,
    Color? iconCircleSakuraFg,
    double? motifOpacity,
  }) {
    return UwitKuColors(
      bgCanvas: bgCanvas ?? this.bgCanvas,
      bgSurface: bgSurface ?? this.bgSurface,
      bgSurfaceCream: bgSurfaceCream ?? this.bgSurfaceCream,
      bgElevated: bgElevated ?? this.bgElevated,
      bgInput: bgInput ?? this.bgInput,
      bgTopbar: bgTopbar ?? this.bgTopbar,
      borderSubtle: borderSubtle ?? this.borderSubtle,
      borderStrong: borderStrong ?? this.borderStrong,
      accentPrimary: accentPrimary ?? this.accentPrimary,
      accentPrimaryText: accentPrimaryText ?? this.accentPrimaryText,
      accentPrimarySoft: accentPrimarySoft ?? this.accentPrimarySoft,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      income: income ?? this.income,
      incomeText: incomeText ?? this.incomeText,
      incomeSoft: incomeSoft ?? this.incomeSoft,
      expense: expense ?? this.expense,
      expenseText: expenseText ?? this.expenseText,
      expenseSoft: expenseSoft ?? this.expenseSoft,
      warning: warning ?? this.warning,
      warningSoft: warningSoft ?? this.warningSoft,
      progressTrack: progressTrack ?? this.progressTrack,
      railGradient: railGradient ?? this.railGradient,
      railText: railText ?? this.railText,
      railTextMuted: railTextMuted ?? this.railTextMuted,
      railLabel: railLabel ?? this.railLabel,
      railBorder: railBorder ?? this.railBorder,
      railCardBg: railCardBg ?? this.railCardBg,
      railActiveBg: railActiveBg ?? this.railActiveBg,
      railActiveBorder: railActiveBorder ?? this.railActiveBorder,
      railActiveText: railActiveText ?? this.railActiveText,
      canvasGradTop: canvasGradTop ?? this.canvasGradTop,
      canvasGradMid: canvasGradMid ?? this.canvasGradMid,
      canvasGradBot: canvasGradBot ?? this.canvasGradBot,
      canvasGlow: canvasGlow ?? this.canvasGlow,
      iconCircleIncomeBg: iconCircleIncomeBg ?? this.iconCircleIncomeBg,
      iconCircleIncomeFg: iconCircleIncomeFg ?? this.iconCircleIncomeFg,
      iconCircleExpenseBg: iconCircleExpenseBg ?? this.iconCircleExpenseBg,
      iconCircleExpenseFg: iconCircleExpenseFg ?? this.iconCircleExpenseFg,
      iconCircleCreamBg: iconCircleCreamBg ?? this.iconCircleCreamBg,
      iconCircleCreamFg: iconCircleCreamFg ?? this.iconCircleCreamFg,
      iconCircleSakuraBg: iconCircleSakuraBg ?? this.iconCircleSakuraBg,
      iconCircleSakuraFg: iconCircleSakuraFg ?? this.iconCircleSakuraFg,
      motifOpacity: motifOpacity ?? this.motifOpacity,
    );
  }

  @override
  UwitKuColors lerp(ThemeExtension<UwitKuColors>? other, double t) {
    if (other is! UwitKuColors) return this;
    return UwitKuColors(
      bgCanvas: Color.lerp(bgCanvas, other.bgCanvas, t)!,
      bgSurface: Color.lerp(bgSurface, other.bgSurface, t)!,
      bgSurfaceCream: Color.lerp(bgSurfaceCream, other.bgSurfaceCream, t)!,
      bgElevated: Color.lerp(bgElevated, other.bgElevated, t)!,
      bgInput: Color.lerp(bgInput, other.bgInput, t)!,
      bgTopbar: Color.lerp(bgTopbar, other.bgTopbar, t)!,
      borderSubtle: Color.lerp(borderSubtle, other.borderSubtle, t)!,
      borderStrong: Color.lerp(borderStrong, other.borderStrong, t)!,
      accentPrimary: Color.lerp(accentPrimary, other.accentPrimary, t)!,
      accentPrimaryText: Color.lerp(accentPrimaryText, other.accentPrimaryText, t)!,
      accentPrimarySoft: Color.lerp(accentPrimarySoft, other.accentPrimarySoft, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      income: Color.lerp(income, other.income, t)!,
      incomeText: Color.lerp(incomeText, other.incomeText, t)!,
      incomeSoft: Color.lerp(incomeSoft, other.incomeSoft, t)!,
      expense: Color.lerp(expense, other.expense, t)!,
      expenseText: Color.lerp(expenseText, other.expenseText, t)!,
      expenseSoft: Color.lerp(expenseSoft, other.expenseSoft, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningSoft: Color.lerp(warningSoft, other.warningSoft, t)!,
      progressTrack: Color.lerp(progressTrack, other.progressTrack, t)!,
      railGradient: railGradient,
      railText: Color.lerp(railText, other.railText, t)!,
      railTextMuted: Color.lerp(railTextMuted, other.railTextMuted, t)!,
      railLabel: Color.lerp(railLabel, other.railLabel, t)!,
      railBorder: Color.lerp(railBorder, other.railBorder, t)!,
      railCardBg: Color.lerp(railCardBg, other.railCardBg, t)!,
      railActiveBg: Color.lerp(railActiveBg, other.railActiveBg, t)!,
      railActiveBorder: Color.lerp(railActiveBorder, other.railActiveBorder, t)!,
      railActiveText: Color.lerp(railActiveText, other.railActiveText, t)!,
      canvasGradTop: Color.lerp(canvasGradTop, other.canvasGradTop, t)!,
      canvasGradMid: Color.lerp(canvasGradMid, other.canvasGradMid, t)!,
      canvasGradBot: Color.lerp(canvasGradBot, other.canvasGradBot, t)!,
      canvasGlow: Color.lerp(canvasGlow, other.canvasGlow, t)!,
      iconCircleIncomeBg: Color.lerp(iconCircleIncomeBg, other.iconCircleIncomeBg, t)!,
      iconCircleIncomeFg: Color.lerp(iconCircleIncomeFg, other.iconCircleIncomeFg, t)!,
      iconCircleExpenseBg: Color.lerp(iconCircleExpenseBg, other.iconCircleExpenseBg, t)!,
      iconCircleExpenseFg: Color.lerp(iconCircleExpenseFg, other.iconCircleExpenseFg, t)!,
      iconCircleCreamBg: Color.lerp(iconCircleCreamBg, other.iconCircleCreamBg, t)!,
      iconCircleCreamFg: Color.lerp(iconCircleCreamFg, other.iconCircleCreamFg, t)!,
      iconCircleSakuraBg: Color.lerp(iconCircleSakuraBg, other.iconCircleSakuraBg, t)!,
      iconCircleSakuraFg: Color.lerp(iconCircleSakuraFg, other.iconCircleSakuraFg, t)!,
      motifOpacity: motifOpacity,
    );
  }
}

extension UwitKuThemeContext on BuildContext {
  UwitKuColors get uwit => Theme.of(this).extension<UwitKuColors>() ?? UwitKuColors.light;
}

TextStyle tabularStyle(TextStyle? base, {bool mono = false}) {
  final target = mono ? GoogleFonts.jetBrainsMono(textStyle: base) : (base ?? const TextStyle());
  return target.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
}

ThemeData buildUwitKuTheme(Brightness brightness) {
  final isDark = brightness == Brightness.dark;
  final tokens = isDark ? UwitKuColors.dark : UwitKuColors.light;
  final base = ThemeData(
    useMaterial3: true,
    brightness: brightness,
    visualDensity: const VisualDensity(horizontal: -1, vertical: -1),
    scaffoldBackgroundColor: tokens.bgCanvas,
    colorScheme: ColorScheme(
      brightness: brightness,
      primary: tokens.accentPrimary,
      onPrimary: tokens.accentPrimaryText,
      secondary: tokens.income,
      onSecondary: tokens.incomeText,
      error: tokens.expenseText,
      onError: Colors.white,
      surface: tokens.bgSurface,
      onSurface: tokens.textPrimary,
    ),
  );

  final textTheme = GoogleFonts.plusJakartaSansTextTheme(base.textTheme).copyWith(
    titleLarge: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.w700, letterSpacing: -0.2, height: 1.3),
    titleMedium: GoogleFonts.plusJakartaSans(fontSize: 15, fontWeight: FontWeight.w700, letterSpacing: -0.1, height: 1.3),
    titleSmall: GoogleFonts.plusJakartaSans(fontSize: 13.5, fontWeight: FontWeight.w600, letterSpacing: 0.0, height: 1.3),
    bodyLarge: GoogleFonts.plusJakartaSans(fontSize: 13.5, fontWeight: FontWeight.w400, letterSpacing: 0.1, height: 1.4),
    bodyMedium: GoogleFonts.plusJakartaSans(fontSize: 13, fontWeight: FontWeight.w400, letterSpacing: 0.1, height: 1.4),
    bodySmall: GoogleFonts.plusJakartaSans(fontSize: 11.5, fontWeight: FontWeight.w400, letterSpacing: 0.15, height: 1.35),
    labelLarge: GoogleFonts.plusJakartaSans(fontSize: 12.5, fontWeight: FontWeight.w600, letterSpacing: 0.15),
    labelMedium: GoogleFonts.plusJakartaSans(fontSize: 11.5, fontWeight: FontWeight.w600, letterSpacing: 0.15),
    labelSmall: GoogleFonts.plusJakartaSans(fontSize: 10.5, fontWeight: FontWeight.w600, letterSpacing: 0.2),
  ).apply(
    bodyColor: tokens.textPrimary,
    displayColor: tokens.textPrimary,
  );

  final menuSurface = isDark ? tokens.bgElevated : tokens.bgSurface;
  final menuShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(12),
    side: BorderSide(color: tokens.borderStrong),
  );

  return base.copyWith(
    textTheme: textTheme,
    canvasColor: menuSurface,
    popupMenuTheme: PopupMenuThemeData(
      color: menuSurface,
      elevation: 6,
      surfaceTintColor: Colors.transparent,
      shape: menuShape,
      textStyle: textTheme.bodyMedium,
    ),
    menuTheme: MenuThemeData(
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(menuSurface),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        elevation: const WidgetStatePropertyAll(6),
        shape: WidgetStatePropertyAll(menuShape),
      ),
    ),
    cardTheme: CardThemeData(
      color: tokens.bgSurface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: tokens.borderSubtle),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: tokens.bgInput,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      labelStyle: TextStyle(fontSize: 12.5, letterSpacing: 0.1, color: tokens.textSecondary),
      hintStyle: TextStyle(fontSize: 12.5, color: tokens.textSecondary.withValues(alpha: 0.72)),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: BorderSide(color: tokens.borderSubtle),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: BorderSide(color: tokens.borderSubtle),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: BorderSide(color: tokens.accentPrimary, width: 1.5),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: tokens.accentPrimary,
        foregroundColor: tokens.accentPrimaryText,
        disabledBackgroundColor: tokens.bgElevated,
        disabledForegroundColor: tokens.textSecondary.withValues(alpha: 0.68),
        minimumSize: const Size(40, 38),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
        textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, letterSpacing: 0.15),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: tokens.textPrimary,
        side: BorderSide(color: tokens.borderStrong),
        minimumSize: const Size(40, 38),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
        textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, letterSpacing: 0.15),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: tokens.expenseText,
        minimumSize: const Size(40, 38),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
        textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, letterSpacing: 0.15),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return tokens.accentPrimaryText;
        return tokens.textSecondary;
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return tokens.accentPrimary;
        return tokens.bgElevated;
      }),
      trackOutlineColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return Colors.transparent;
        return tokens.borderStrong;
      }),
      trackOutlineWidth: const WidgetStatePropertyAll(1.0),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: tokens.bgSurface,
      selectedColor: tokens.accentPrimarySoft,
      side: BorderSide(color: tokens.borderSubtle),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      showCheckmark: false,
      labelStyle: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, letterSpacing: 0.1, color: tokens.textPrimary),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: tokens.bgSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: tokens.borderSubtle),
      ),
    ),
    extensions: [tokens],
  );
}
