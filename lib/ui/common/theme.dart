// Bo giao dien dung chung: mau, chu, bo goc, kieu card/nut.
// Moi man hinh doc tu day de giao dien dong nhat va de chinh sua.

import 'package:flutter/material.dart';

/// Dinh nghia theme sang/toi cho toan bo ung dung.
class TtxTheme {
  const TtxTheme._();

  /// Mau chu dao (xanh ngoi).
  static const Color seed = Color(0xFF12A87A);

  /// Bo goc card/nut chinh.
  static const double radius = 20;

  /// Khoang cach chung giua cac khoi.
  static const double gap = 14;

  static ThemeData dark() {
    final ColorScheme s = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.dark,
    ).copyWith(
      primary: const Color(0xFF4BE0B2),
      onPrimary: const Color(0xFF00281C),
      surface: const Color(0xFF0E1316),
    );
    return _base(s, card: const Color(0xFF171E22));
  }

  static ThemeData light() {
    final ColorScheme s = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.light,
    ).copyWith(
      surface: const Color(0xFFF4F7F6),
    );
    return _base(s, card: Colors.white);
  }

  static ThemeData _base(ColorScheme s, {required Color card}) {
    final ThemeData b = ThemeData(useMaterial3: true, colorScheme: s);
    final TextTheme tt = b.textTheme.copyWith(
      displayLarge: b.textTheme.displayLarge?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -2,
        height: 1.05,
      ),
      displaySmall: b.textTheme.displaySmall?.copyWith(fontWeight: FontWeight.w800),
      headlineSmall: b.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w600),
      titleLarge: b.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      titleMedium: b.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      labelSmall: b.textTheme.labelSmall?.copyWith(letterSpacing: 0.8),
      bodySmall: b.textTheme.bodySmall?.copyWith(height: 1.35),
    );
    final RoundedRectangleBorder r = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
    );
    return b.copyWith(
      scaffoldBackgroundColor: s.surface,
      textTheme: tt,
      appBarTheme: AppBarTheme(
        backgroundColor: s.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
        titleTextStyle: tt.titleLarge,
        toolbarHeight: 62,
      ),
      cardTheme: CardTheme(
        color: card,
        margin: EdgeInsets.zero,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: BorderSide(color: s.outlineVariant.withOpacity(0.4)),
        ),
      ),
      dialogTheme: DialogTheme(
        backgroundColor: card,
        surfaceTintColor: Colors.transparent,
        shape: r,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: card,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, letterSpacing: 0.2),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: s.surfaceContainerHighest.withOpacity(0.5),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: s.outlineVariant.withOpacity(0.5)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: s.primary, width: 1.6),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        side: BorderSide(color: s.outlineVariant.withOpacity(0.5)),
        labelStyle: tt.labelMedium,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: s.onSurfaceVariant,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      dividerTheme: DividerThemeData(
        color: s.outlineVariant.withOpacity(0.35),
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: r,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: s.primary),
    );
  }
}
