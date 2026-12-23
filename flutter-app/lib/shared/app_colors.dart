import 'package:material_ui/material_ui.dart';

class AppColors {
  static const Color background = Color.fromRGBO(7, 15, 31, 1);
  static const Color paper = Color.fromRGBO(255, 255, 255, 0.04);
  static const Color primary = Color.fromRGBO(93, 162, 255, 1);
  static const Color secondary = Color.fromRGBO(52, 211, 153, 1);
  static const Color textPrimary = Color.fromRGBO(229, 237, 255, 1);
  static const Color textSecondary = Color.fromRGBO(198, 212, 245, 1);

  static const Color snow = Color.fromRGBO(255, 255, 255, 0.6);
  static const Color snowLowChance = Color.fromRGBO(255, 255, 255, 0.3);
  static const Color snowHighChance = Color.fromRGBO(255, 255, 255, 1);
  static const Color rain = Color.fromRGBO(248, 113, 113, 1);
  static const Color temperature = Color.fromRGBO(255, 211, 122, 1);
  static const Color wind = Color.fromRGBO(110, 231, 183, 1);
  static const Color cloud = Color.fromRGBO(208, 166, 255, 1);

  static const Color divider = Color.fromRGBO(255, 255, 255, 0.08);
}

LinearGradient surfaceGradient = const LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: <Color>[
    Color.fromRGBO(127, 183, 255, 0.25),
    Color.fromRGBO(127, 183, 255, 0.1),
  ],
);
