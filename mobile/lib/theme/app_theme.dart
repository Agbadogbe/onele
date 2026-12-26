import 'package:flutter/material.dart';

/// Palette d'Onélé, la même que sur l'espace web.
///
/// Des gris neutres et une seule couleur, le bleu de l'encre, pour l'action
/// principale, la sélection et les absences du planning. Le vert, l'ocre et le
/// rouge ne servent qu'à dire un statut.
class AppColors {
  static const fond = Color(0xFFF6F6F5);
  static const surface = Color(0xFFFFFFFF);
  static const relief = Color(0xFFF1F1F0);

  static const texte = Color(0xFF1A1A19);
  static const texte2 = Color(0xFF52524F);
  static const texte3 = Color(0xFF6B6B67);

  static const trait = Color(0x1A1A1A19);
  static const traitFort = Color(0x331A1A19);

  static const encre = Color(0xFF17506E);
  static const encreVoile = Color(0xFFE8EEF1);
  static const serie2 = Color(0xFF8C8C88);

  static const ok = Color(0xFF23714A);
  static const attente = Color(0xFF8A5A0B);
  static const non = Color(0xFFB0352C);
}

/// Rayons partagés : les contrôles, puis les blocs qui les contiennent.
class AppRadius {
  static const controle = 8.0;
  static const bloc = 12.0;
}

const familleTexte = 'IBM Plex Sans';

/// Quatre tailles suffisent à toute l'application.
class AppText {
  static const titre = TextStyle(
    fontSize: 26,
    height: 1.25,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.2,
    color: AppColors.texte,
  );
  static const section = TextStyle(
    fontSize: 16,
    height: 1.35,
    fontWeight: FontWeight.w600,
    color: AppColors.texte,
  );
  static const corps = TextStyle(
    fontSize: 15,
    height: 1.4,
    color: AppColors.texte,
  );
  static const fort = TextStyle(
    fontSize: 15,
    height: 1.4,
    fontWeight: FontWeight.w500,
    color: AppColors.texte,
  );
  static const petit = TextStyle(
    fontSize: 13.5,
    height: 1.4,
    color: AppColors.texte2,
  );
  static const discret = TextStyle(
    fontSize: 13.5,
    height: 1.4,
    color: AppColors.texte3,
  );
}

/// Material écarte les lettres pour Roboto ; Plex est déjà assez ouverte.
TextTheme _sansApproche(TextTheme t) {
  TextStyle? serre(TextStyle? s) => s?.copyWith(letterSpacing: 0);
  return t.copyWith(
    titleLarge: serre(t.titleLarge),
    titleMedium: serre(t.titleMedium),
    titleSmall: serre(t.titleSmall),
    bodyLarge: serre(t.bodyLarge),
    bodyMedium: serre(t.bodyMedium),
    bodySmall: serre(t.bodySmall),
    labelLarge: serre(t.labelLarge),
    labelMedium: serre(t.labelMedium),
    labelSmall: serre(t.labelSmall),
  );
}

ThemeData buildAppTheme() {
  final base = ThemeData(useMaterial3: true, fontFamily: familleTexte);

  return base.copyWith(
    scaffoldBackgroundColor: AppColors.fond,
    colorScheme: base.colorScheme.copyWith(
      primary: AppColors.encre,
      onPrimary: Colors.white,
      secondary: AppColors.encre,
      surface: AppColors.surface,
      onSurface: AppColors.texte,
      error: AppColors.non,
      outline: AppColors.traitFort,
      outlineVariant: AppColors.trait,
      onSurfaceVariant: AppColors.texte2,
      // Sans ces rôles, Material complète avec son violet d'origine, visible
      // dans les sélecteurs de date et d'heure.
      primaryContainer: AppColors.encreVoile,
      onPrimaryContainer: AppColors.encre,
      secondaryContainer: AppColors.encreVoile,
      onSecondaryContainer: AppColors.encre,
      tertiary: AppColors.encre,
      onTertiary: Colors.white,
      tertiaryContainer: AppColors.encreVoile,
      onTertiaryContainer: AppColors.encre,
      surfaceContainerLowest: AppColors.surface,
      surfaceContainerLow: AppColors.surface,
      surfaceContainer: AppColors.surface,
      surfaceContainerHigh: AppColors.surface,
      surfaceContainerHighest: AppColors.relief,
      surfaceTint: Colors.transparent,
    ),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: AppColors.surface,
      headerHeadlineStyle: AppText.titre,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.bloc),
      ),
    ),
    timePickerTheme: TimePickerThemeData(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.bloc),
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.fond,
      foregroundColor: AppColors.texte,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: familleTexte,
        color: AppColors.texte,
        fontSize: 17,
        fontWeight: FontWeight.w600,
      ),
    ),
    cardTheme: CardThemeData(
      color: AppColors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.bloc),
        side: const BorderSide(color: AppColors.trait),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      hintStyle: const TextStyle(color: AppColors.texte3),
      labelStyle: const TextStyle(color: AppColors.texte3, fontSize: 14),
      floatingLabelStyle: const TextStyle(
        color: AppColors.encre,
        fontWeight: FontWeight.w500,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.controle),
        borderSide: const BorderSide(color: AppColors.traitFort),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.controle),
        borderSide: const BorderSide(color: AppColors.traitFort),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.controle),
        borderSide: const BorderSide(color: AppColors.encre, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.controle),
        borderSide: const BorderSide(color: AppColors.non),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.controle),
        borderSide: const BorderSide(color: AppColors.non, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.encre,
        foregroundColor: Colors.white,
        disabledBackgroundColor: AppColors.traitFort,
        disabledForegroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(vertical: 16),
        textStyle: const TextStyle(
          fontFamily: familleTexte,
          fontSize: 15,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.controle),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.texte,
        side: const BorderSide(color: AppColors.traitFort),
        padding: const EdgeInsets.symmetric(vertical: 15),
        textStyle: const TextStyle(
          fontFamily: familleTexte,
          fontSize: 15,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.controle),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.encre,
        textStyle: const TextStyle(
          fontFamily: familleTexte,
          fontSize: 15,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.controle),
        ),
      ),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: AppColors.encre,
      foregroundColor: Colors.white,
      elevation: 2,
      focusElevation: 2,
      hoverElevation: 2,
      highlightElevation: 1,
      extendedTextStyle: TextStyle(
        fontFamily: familleTexte,
        fontSize: 15,
        fontWeight: FontWeight.w500,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(AppRadius.bloc)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.texte,
      contentTextStyle: const TextStyle(
        fontFamily: familleTexte,
        fontSize: 15,
        color: Colors.white,
      ),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.controle),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.bloc),
      ),
      titleTextStyle: const TextStyle(
        fontFamily: familleTexte,
        color: AppColors.texte,
        fontSize: 17,
        fontWeight: FontWeight.w600,
      ),
      contentTextStyle: AppText.corps.copyWith(
        fontFamily: familleTexte,
        color: AppColors.texte2,
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.bloc),
        ),
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.trait,
      thickness: 1,
      space: 1,
    ),
    textTheme: _sansApproche(
      base.textTheme.apply(
        fontFamily: familleTexte,
        bodyColor: AppColors.texte,
        displayColor: AppColors.texte,
      ),
    ),
  );
}

Color statutColor(String statut) {
  switch (statut) {
    case 'validee':
      return AppColors.ok;
    case 'refusee':
      return AppColors.non;
    default:
      return AppColors.attente;
  }
}

String statutLabel(String statut) {
  switch (statut) {
    case 'validee':
      return 'Validée';
    case 'refusee':
      return 'Refusée';
    default:
      return 'En attente';
  }
}

String typeLabel(String type) {
  switch (type) {
    case 'conge':
      return 'Congé';
    case 'permission':
      return 'Permission';
    case 'materiel':
      return 'Matériel';
    default:
      return type;
  }
}

IconData typeIcon(String type) {
  switch (type) {
    case 'conge':
      return Icons.wb_sunny_outlined;
    case 'permission':
      return Icons.schedule_outlined;
    case 'materiel':
      return Icons.inventory_2_outlined;
    default:
      return Icons.description_outlined;
  }
}

String roleLabel(String role) {
  switch (role) {
    case 'admin':
      return 'Administrateur';
    case 'rh':
      return 'Ressources humaines';
    default:
      return 'Employé';
  }
}
