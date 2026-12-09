import 'package:flutter/painting.dart';

/// App surface colors, matched to VS Code's "Dark Modern" theme.
class AppColors {
  AppColors._();

  /// Screen background — VS Code editor background.
  static const background = Color(0xFF1F1F1F);

  /// Cards, app bars and bottom navigation — VS Code terminal/panel background.
  static const surface = Color(0xFF181818);

  /// Background of the selected bottom-navigation tab, same for every tab.
  static const navSelected = Color(0xFF2B2B2B);
}
