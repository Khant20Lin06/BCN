import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'theme_customization.dart';

@immutable
class BcnThemePalette extends ThemeExtension<BcnThemePalette> {
  const BcnThemePalette({
    required this.primary,
    required this.background,
    required this.surface,
    required this.onSurface,
    required this.border,
    required this.mutedText,
    required this.active,
    required this.onActive,
    required this.inputFill,
    required this.success,
    required this.onSuccess,
    required this.warning,
    required this.onWarning,
    required this.errorTone,
    required this.onErrorTone,
    required this.tableHeader,
    required this.onTableHeader,
    required this.inactive,
    required this.iconAccent,
    required this.overlay,
    required this.navigation,
    required this.onNavigation,
    required this.button,
    required this.onButton,
    required this.authPageBackground,
    required this.authCardBackground,
    required this.authCardBorder,
    required this.authInputBorder,
    required this.authMutedAction,
    required this.authHeadingColor,
    required this.authTextMuted,
  });

  factory BcnThemePalette.light(ThemeCustomization? customization) {
    final Color primary = colorFromHex(
      customization?.primaryHex ?? AppTheme.defaultPrimaryHex,
    );
    final Color background = colorFromHex(
      customization?.backgroundHex ?? AppTheme.defaultBackgroundHex,
    );
    final Color surface = colorFromHex(
      customization?.surfaceHex ?? AppTheme.defaultSurfaceHex,
    );
    final Color border = colorFromHex(
      customization?.borderHex ?? AppTheme.defaultBorderHex,
    );
    final Color mutedText = colorFromHex(
      customization?.mutedTextHex ?? AppTheme.defaultMutedTextHex,
    );
    final Color active = colorFromHex(
      customization?.activeHex ?? AppTheme.defaultActiveHex,
    );
    final Color inputFill = colorFromHex(
      customization?.inputFillHex ?? AppTheme.defaultInputFillHex,
    );
    final Color success = colorFromHex(
      customization?.successHex ?? AppTheme.defaultSuccessHex,
    );
    final Color warning = colorFromHex(
      customization?.warningHex ?? AppTheme.defaultWarningHex,
    );
    final Color errorTone = colorFromHex(
      customization?.errorHex ?? AppTheme.defaultErrorHex,
    );
    final Color tableHeader = colorFromHex(
      customization?.tableHeaderHex ?? AppTheme.defaultTableHeaderHex,
    );
    final Color inactive = colorFromHex(
      customization?.inactiveHex ?? AppTheme.defaultInactiveHex,
    );
    final Color iconAccent = colorFromHex(
      customization?.iconAccentHex ?? AppTheme.defaultIconAccentHex,
    );
    final Color overlay = colorFromHex(
      customization?.overlayHex ?? AppTheme.defaultOverlayHex,
    );
    final Color navigation = colorFromHex(
      customization?.navigationHex ?? AppTheme.defaultNavigationHex,
    );
    final Color button = colorFromHex(
      customization?.buttonHex ?? AppTheme.defaultButtonHex,
    );
    final Color authCardBackground = _mix(surface, background, 0.12);
    final Color authHeadingColor = _mix(primary, Colors.black, 0.18);
    final Color authTextMuted = mutedText;

    return BcnThemePalette(
      primary: primary,
      background: background,
      surface: surface,
      onSurface: _foregroundFor(surface),
      border: border,
      mutedText: mutedText,
      active: active,
      onActive: _foregroundFor(active),
      inputFill: inputFill,
      success: success,
      onSuccess: _foregroundFor(success),
      warning: warning,
      onWarning: _foregroundFor(warning),
      errorTone: errorTone,
      onErrorTone: _foregroundFor(errorTone),
      tableHeader: tableHeader,
      onTableHeader: _foregroundFor(tableHeader),
      inactive: inactive,
      iconAccent: iconAccent,
      overlay: overlay,
      navigation: navigation,
      onNavigation: _foregroundFor(navigation),
      button: button,
      onButton: _foregroundFor(button),
      authPageBackground: background,
      authCardBackground: authCardBackground,
      authCardBorder: border,
      authInputBorder: border,
      authMutedAction: _mix(button, authCardBackground, 0.88),
      authHeadingColor: authHeadingColor,
      authTextMuted: authTextMuted,
    );
  }

  factory BcnThemePalette.dark(ThemeCustomization? customization) {
    final Color primary = _mix(
      colorFromHex(customization?.primaryHex ?? AppTheme.defaultPrimaryHex),
      Colors.white,
      0.2,
    );
    final Color background = _mix(
      colorFromHex(
        customization?.backgroundHex ?? AppTheme.defaultBackgroundHex,
      ),
      Colors.black,
      0.78,
    );
    final Color surface = _mix(
      colorFromHex(customization?.surfaceHex ?? AppTheme.defaultSurfaceHex),
      Colors.black,
      0.72,
    );
    final Color border = _mix(
      colorFromHex(customization?.borderHex ?? AppTheme.defaultBorderHex),
      background,
      0.42,
    );
    final Color mutedText = _mix(
      colorFromHex(
        customization?.mutedTextHex ?? AppTheme.defaultMutedTextHex,
      ),
      Colors.white,
      0.18,
    );
    final Color active = _mix(
      colorFromHex(customization?.activeHex ?? AppTheme.defaultActiveHex),
      Colors.white,
      0.14,
    );
    final Color inputFill = _mix(
      colorFromHex(
        customization?.inputFillHex ?? AppTheme.defaultInputFillHex,
      ),
      Colors.black,
      0.38,
    );
    final Color success = _mix(
      colorFromHex(customization?.successHex ?? AppTheme.defaultSuccessHex),
      Colors.white,
      0.12,
    );
    final Color warning = _mix(
      colorFromHex(customization?.warningHex ?? AppTheme.defaultWarningHex),
      Colors.white,
      0.08,
    );
    final Color errorTone = _mix(
      colorFromHex(customization?.errorHex ?? AppTheme.defaultErrorHex),
      Colors.white,
      0.08,
    );
    final Color tableHeader = _mix(
      colorFromHex(
        customization?.tableHeaderHex ?? AppTheme.defaultTableHeaderHex,
      ),
      background,
      0.26,
    );
    final Color inactive = _mix(
      colorFromHex(customization?.inactiveHex ?? AppTheme.defaultInactiveHex),
      Colors.white,
      0.1,
    );
    final Color iconAccent = _mix(
      colorFromHex(
        customization?.iconAccentHex ?? AppTheme.defaultIconAccentHex,
      ),
      Colors.white,
      0.12,
    );
    final Color overlay = _mix(
      colorFromHex(customization?.overlayHex ?? AppTheme.defaultOverlayHex),
      Colors.black,
      0.16,
    );
    final Color navigation = _mix(
      colorFromHex(
        customization?.navigationHex ?? AppTheme.defaultNavigationHex,
      ),
      Colors.black,
      0.38,
    );
    final Color button = _mix(
      colorFromHex(customization?.buttonHex ?? AppTheme.defaultButtonHex),
      Colors.black,
      0.1,
    );
    final Color authCardBackground = _mix(surface, background, 0.18);
    final Color authHeadingColor = _mix(primary, Colors.white, 0.15);
    final Color authTextMuted = mutedText;

    return BcnThemePalette(
      primary: primary,
      background: background,
      surface: surface,
      onSurface: _foregroundFor(surface),
      border: border,
      mutedText: mutedText,
      active: active,
      onActive: _foregroundFor(active),
      inputFill: inputFill,
      success: success,
      onSuccess: _foregroundFor(success),
      warning: warning,
      onWarning: _foregroundFor(warning),
      errorTone: errorTone,
      onErrorTone: _foregroundFor(errorTone),
      tableHeader: tableHeader,
      onTableHeader: _foregroundFor(tableHeader),
      inactive: inactive,
      iconAccent: iconAccent,
      overlay: overlay,
      navigation: navigation,
      onNavigation: _foregroundFor(navigation),
      button: button,
      onButton: _foregroundFor(button),
      authPageBackground: background,
      authCardBackground: authCardBackground,
      authCardBorder: border,
      authInputBorder: border,
      authMutedAction: _mix(button, authCardBackground, 0.72),
      authHeadingColor: authHeadingColor,
      authTextMuted: authTextMuted,
    );
  }

  final Color primary;
  final Color background;
  final Color surface;
  final Color onSurface;
  final Color border;
  final Color mutedText;
  final Color active;
  final Color onActive;
  final Color inputFill;
  final Color success;
  final Color onSuccess;
  final Color warning;
  final Color onWarning;
  final Color errorTone;
  final Color onErrorTone;
  final Color tableHeader;
  final Color onTableHeader;
  final Color inactive;
  final Color iconAccent;
  final Color overlay;
  final Color navigation;
  final Color onNavigation;
  final Color button;
  final Color onButton;
  final Color authPageBackground;
  final Color authCardBackground;
  final Color authCardBorder;
  final Color authInputBorder;
  final Color authMutedAction;
  final Color authHeadingColor;
  final Color authTextMuted;

  @override
  ThemeExtension<BcnThemePalette> copyWith({
    Color? primary,
    Color? background,
    Color? surface,
    Color? onSurface,
    Color? border,
    Color? mutedText,
    Color? active,
    Color? onActive,
    Color? inputFill,
    Color? success,
    Color? onSuccess,
    Color? warning,
    Color? onWarning,
    Color? errorTone,
    Color? onErrorTone,
    Color? tableHeader,
    Color? onTableHeader,
    Color? inactive,
    Color? iconAccent,
    Color? overlay,
    Color? navigation,
    Color? onNavigation,
    Color? button,
    Color? onButton,
    Color? authPageBackground,
    Color? authCardBackground,
    Color? authCardBorder,
    Color? authInputBorder,
    Color? authMutedAction,
    Color? authHeadingColor,
    Color? authTextMuted,
  }) {
    return BcnThemePalette(
      primary: primary ?? this.primary,
      background: background ?? this.background,
      surface: surface ?? this.surface,
      onSurface: onSurface ?? this.onSurface,
      border: border ?? this.border,
      mutedText: mutedText ?? this.mutedText,
      active: active ?? this.active,
      onActive: onActive ?? this.onActive,
      inputFill: inputFill ?? this.inputFill,
      success: success ?? this.success,
      onSuccess: onSuccess ?? this.onSuccess,
      warning: warning ?? this.warning,
      onWarning: onWarning ?? this.onWarning,
      errorTone: errorTone ?? this.errorTone,
      onErrorTone: onErrorTone ?? this.onErrorTone,
      tableHeader: tableHeader ?? this.tableHeader,
      onTableHeader: onTableHeader ?? this.onTableHeader,
      inactive: inactive ?? this.inactive,
      iconAccent: iconAccent ?? this.iconAccent,
      overlay: overlay ?? this.overlay,
      navigation: navigation ?? this.navigation,
      onNavigation: onNavigation ?? this.onNavigation,
      button: button ?? this.button,
      onButton: onButton ?? this.onButton,
      authPageBackground: authPageBackground ?? this.authPageBackground,
      authCardBackground: authCardBackground ?? this.authCardBackground,
      authCardBorder: authCardBorder ?? this.authCardBorder,
      authInputBorder: authInputBorder ?? this.authInputBorder,
      authMutedAction: authMutedAction ?? this.authMutedAction,
      authHeadingColor: authHeadingColor ?? this.authHeadingColor,
      authTextMuted: authTextMuted ?? this.authTextMuted,
    );
  }

  @override
  ThemeExtension<BcnThemePalette> lerp(
    covariant ThemeExtension<BcnThemePalette>? other,
    double t,
  ) {
    if (other is! BcnThemePalette) {
      return this;
    }
    return BcnThemePalette(
      primary: Color.lerp(primary, other.primary, t)!,
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      onSurface: Color.lerp(onSurface, other.onSurface, t)!,
      border: Color.lerp(border, other.border, t)!,
      mutedText: Color.lerp(mutedText, other.mutedText, t)!,
      active: Color.lerp(active, other.active, t)!,
      onActive: Color.lerp(onActive, other.onActive, t)!,
      inputFill: Color.lerp(inputFill, other.inputFill, t)!,
      success: Color.lerp(success, other.success, t)!,
      onSuccess: Color.lerp(onSuccess, other.onSuccess, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      onWarning: Color.lerp(onWarning, other.onWarning, t)!,
      errorTone: Color.lerp(errorTone, other.errorTone, t)!,
      onErrorTone: Color.lerp(onErrorTone, other.onErrorTone, t)!,
      tableHeader: Color.lerp(tableHeader, other.tableHeader, t)!,
      onTableHeader: Color.lerp(onTableHeader, other.onTableHeader, t)!,
      inactive: Color.lerp(inactive, other.inactive, t)!,
      iconAccent: Color.lerp(iconAccent, other.iconAccent, t)!,
      overlay: Color.lerp(overlay, other.overlay, t)!,
      navigation: Color.lerp(navigation, other.navigation, t)!,
      onNavigation: Color.lerp(onNavigation, other.onNavigation, t)!,
      button: Color.lerp(button, other.button, t)!,
      onButton: Color.lerp(onButton, other.onButton, t)!,
      authPageBackground: Color.lerp(
        authPageBackground,
        other.authPageBackground,
        t,
      )!,
      authCardBackground: Color.lerp(
        authCardBackground,
        other.authCardBackground,
        t,
      )!,
      authCardBorder: Color.lerp(authCardBorder, other.authCardBorder, t)!,
      authInputBorder: Color.lerp(authInputBorder, other.authInputBorder, t)!,
      authMutedAction: Color.lerp(
        authMutedAction,
        other.authMutedAction,
        t,
      )!,
      authHeadingColor: Color.lerp(
        authHeadingColor,
        other.authHeadingColor,
        t,
      )!,
      authTextMuted: Color.lerp(authTextMuted, other.authTextMuted, t)!,
    );
  }
}

extension BcnThemePaletteBuildContextX on BuildContext {
  BcnThemePalette get bcnPalette =>
      Theme.of(this).extension<BcnThemePalette>() ??
      BcnThemePalette.light(null);
}

extension BcnThemePaletteThemeDataX on ThemeData {
  BcnThemePalette get bcnPalette =>
      extension<BcnThemePalette>() ?? BcnThemePalette.light(null);
}

class AppTheme {
  AppTheme._();

  static const String defaultPrimaryHex = '#173A63';
  static const String defaultBackgroundHex = '#F3F6FB';
  static const String defaultSurfaceHex = '#FFFFFF';
  static const String defaultBorderHex = '#C9D4E3';
  static const String defaultMutedTextHex = '#6C7C90';
  static const String defaultActiveHex = '#173A63';
  static const String defaultInputFillHex = '#EDF3FA';
  static const String defaultSuccessHex = '#2EAD61';
  static const String defaultWarningHex = '#E39A22';
  static const String defaultErrorHex = '#D84B4B';
  static const String defaultTableHeaderHex = '#DDE8F5';
  static const String defaultInactiveHex = '#8FA0B5';
  static const String defaultIconAccentHex = '#58779A';
  static const String defaultOverlayHex = '#8010233B';
  static const String defaultNavigationHex = '#173A63';
  static const String defaultButtonHex = '#173A63';

  static ThemeData light([ThemeCustomization? customization]) {
    return _buildTheme(Brightness.light, customization);
  }

  static ThemeData dark([ThemeCustomization? customization]) {
    return _buildTheme(Brightness.dark, customization);
  }

  static ThemeData _buildTheme(
    Brightness brightness,
    ThemeCustomization? customization,
  ) {
    final BcnThemePalette palette = brightness == Brightness.dark
        ? BcnThemePalette.dark(customization)
        : BcnThemePalette.light(customization);
    final Color primary = palette.primary;
    final Color background = palette.background;
    final Color surface = palette.surface;
    final Color surfaceHigh = brightness == Brightness.dark
        ? _mix(surface, Colors.white, 0.08)
        : _mix(surface, background, 0.32);
    final Color surfaceHighest = brightness == Brightness.dark
        ? _mix(palette.active, surface, 0.72)
        : _mix(palette.active, surface, 0.18);
    final Color onSurface = palette.onSurface;
    final Color onSurfaceVariant = palette.mutedText;
    final Color secondary = _mix(primary, palette.active, 0.35);
    final Color outline = palette.border;
    final Color outlineVariant = _mix(outline, surface, 0.38);
    final Color primaryContainer = brightness == Brightness.dark
        ? _mix(palette.active, Colors.black, 0.18)
        : _mix(palette.active, Colors.white, 0.76);
    final Color secondaryContainer = brightness == Brightness.dark
        ? _mix(secondary, Colors.black, 0.28)
        : _mix(secondary, background, 0.82);
    final Color errorContainer = brightness == Brightness.dark
        ? _mix(palette.errorTone, surface, 0.72)
        : _mix(palette.errorTone, Colors.white, 0.84);

    final ColorScheme scheme = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: brightness,
    ).copyWith(
      primary: primary,
      onPrimary: _foregroundFor(primary),
      primaryContainer: primaryContainer,
      onPrimaryContainer: _foregroundFor(primaryContainer),
      secondary: secondary,
      onSecondary: _foregroundFor(secondary),
      secondaryContainer: secondaryContainer,
      onSecondaryContainer: _foregroundFor(secondaryContainer),
      error: palette.errorTone,
      onError: palette.onErrorTone,
      errorContainer: errorContainer,
      onErrorContainer: _foregroundFor(errorContainer),
      surface: surface,
      onSurface: onSurface,
      surfaceContainer: background,
      surfaceContainerHigh: surfaceHigh,
      surfaceContainerHighest: surfaceHighest,
      onSurfaceVariant: onSurfaceVariant,
      outline: outline,
      outlineVariant: outlineVariant,
      shadow: brightness == Brightness.dark
          ? const Color(0x33000000)
          : const Color(0x12000000),
    );

    final TextTheme textTheme = GoogleFonts.manropeTextTheme().apply(
      bodyColor: scheme.onSurface,
      displayColor: scheme.onSurface,
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: GoogleFonts.manrope().fontFamily,
      fontFamilyFallback: const <String>['NotoSansMyanmar'],
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      canvasColor: surface,
      textTheme: textTheme,
      iconTheme: IconThemeData(color: palette.iconAccent),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        modalBarrierColor: palette.overlay,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      drawerTheme: DrawerThemeData(
        backgroundColor: surface,
        scrimColor: palette.overlay,
      ),
      disabledColor: palette.inactive,
      appBarTheme: AppBarTheme(
        backgroundColor: palette.navigation,
        foregroundColor: palette.onNavigation,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w800,
          color: palette.onNavigation,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.inputFill,
        hintStyle: TextStyle(
          color: scheme.onSurfaceVariant,
          fontWeight: FontWeight.w500,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: primary, width: 1.3),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        backgroundColor: surface,
        side: BorderSide(color: outlineVariant),
        selectedColor: palette.active,
        labelStyle: TextStyle(
          color: scheme.onSurface,
          fontWeight: FontWeight.w600,
        ),
        secondaryLabelStyle: TextStyle(
          color: palette.onActive,
          fontWeight: FontWeight.w700,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: palette.button,
          foregroundColor: palette.onButton,
          disabledBackgroundColor: palette.inactive.withValues(alpha: 0.22),
          disabledForegroundColor: palette.inactive,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          minimumSize: const Size(0, 46),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: palette.button,
          foregroundColor: palette.onButton,
          disabledBackgroundColor: palette.inactive.withValues(alpha: 0.22),
          disabledForegroundColor: palette.inactive,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          minimumSize: const Size(0, 46),
          elevation: 0,
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primary,
          disabledForegroundColor: palette.inactive,
          side: BorderSide(color: outline),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          minimumSize: const Size(0, 46),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primary,
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: palette.navigation,
        selectedItemColor: palette.onNavigation,
        unselectedItemColor: palette.inactive,
        selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w700),
        unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500),
        elevation: 0,
        type: BottomNavigationBarType.fixed,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
          if (states.contains(WidgetState.selected)) {
            return palette.onActive;
          }
          return surface;
        }),
        trackColor: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
          if (states.contains(WidgetState.selected)) {
            return palette.active;
          }
          return surfaceHighest;
        }),
        trackOutlineColor: WidgetStatePropertyAll<Color>(outline),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
          if (states.contains(WidgetState.selected)) {
            return palette.active;
          }
          return surface;
        }),
        side: BorderSide(color: outline),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStatePropertyAll<Color>(palette.active),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: palette.active,
      ),
      cardTheme: CardThemeData(
        color: surface,
        shadowColor: scheme.shadow,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        margin: EdgeInsets.zero,
      ),
      dividerColor: outlineVariant,
      extensions: <ThemeExtension<dynamic>>[palette],
    );
  }
}

Color _mix(Color first, Color second, double amount) {
  return Color.lerp(first, second, amount)!;
}

Color _foregroundFor(Color color) {
  return ThemeData.estimateBrightnessForColor(color) == Brightness.dark
      ? Colors.white
      : const Color(0xFF10233B);
}
