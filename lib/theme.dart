import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  static const Color darkGrey = Color(0xFF4A4A4A);
  static const Color lightGrey = Color(0xFFCBCBCB);
  static const Color softYellow = Color(0xFFFFFFE3);
  static const Color slateBlue = Color(0xFF6D8196);
}

ThemeData buildAppTheme() {
  final base = ThemeData.light();

  return base.copyWith(
    primaryColor: AppColors.slateBlue,
    scaffoldBackgroundColor: AppColors.softYellow,
    colorScheme: base.colorScheme.copyWith(
      primary: AppColors.slateBlue,
      secondary: AppColors.darkGrey,
      surface: Colors.white,
      background: AppColors.softYellow,
    ),
    textTheme: GoogleFonts.interTextTheme(
      base.textTheme,
    ).apply(
      bodyColor: AppColors.darkGrey,
      displayColor: AppColors.darkGrey,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.softYellow,
      elevation: 0,
      foregroundColor: AppColors.darkGrey,
      centerTitle: true,
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: Colors.white,
      selectedItemColor: AppColors.slateBlue,
      unselectedItemColor: AppColors.lightGrey,
      selectedIconTheme: IconThemeData(size: 26),
      unselectedIconTheme: IconThemeData(size: 22),
      type: BottomNavigationBarType.fixed,
      showUnselectedLabels: true,
    ),

    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    ),
  );
}
