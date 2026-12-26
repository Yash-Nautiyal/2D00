import 'package:flutter/material.dart';

enum Presets { blue, green, purple, orange, red, darkBlue }

class AppPallete {
  // Primary Colors
  static const blue = {
    "Lighter": infoLighter,
    "Light": infoLight,
    "Main": infoMain,
    "Dark": infoDark,
    "Darker": infoDarker,
  };
  // Brand green #00A76F (the success scale #22C55E is too light for white text).
  static const green = {
    "Lighter": primaryLighter,
    "Light": primaryLight,
    "Main": primaryMain,
    "Dark": primaryDark,
    "Darker": primaryDarker,
  };
  static const purple = {
    "Lighter": secondaryLighter,
    "Light": secondaryLight,
    "Main": secondaryMain,
    "Dark": secondaryDark,
    "Darker": secondaryDarker,
  };
  static const orange = {
    "Lighter": warningLighter,
    "Light": warningLight,
    "Main": warningMain,
    "Dark": warningDark,
    "Darker": warningDarker,
  };
  static const red = {
    "Lighter": errorLighter,
    "Light": errorLight,
    "Main": errorMain,
    "Dark": errorDark,
    "Darker": errorDarker,
  };

  static const darkBlue = {
    "Lighter": Color(0xFFD6E4FF),
    "Light": Color(0xFF84A9FF),
    "Main": Color(0xFF3366FF),
    "Dark": Color(0xFF1939B7),
    "Darker": Color(0xFF091A7A),
  };

  static const Color primaryLighter = Color(0xFFC8FAD6);
  static const Color primaryLight = Color(0xFF5BE49B);
  static const Color primaryMain = Color(0xFF00A76F);
  static const Color primaryDark = Color(0xFF007867);
  static const Color primaryDarker = Color(0xFF004B50);
  static const Color primaryContrastText = Color(0xFFFFFFFF);

  // Secondary Colors
  static const Color secondaryLighter = Color(0xFFEFD6FF);
  static const Color secondaryLight = Color(0xFFC684FF);
  static const Color secondaryMain = Color(0xFF8E33FF);
  static const Color secondaryDark = Color(0xFF5119B7);
  static const Color secondaryDarker = Color(0xFF27097A);
  static const Color secondaryContrastText = Color(0xFFFFFFFF);

  // Info Colors
  static const Color infoLighter = Color(0xFFCAFDF5);
  static const Color infoLight = Color(0xFF61F3F3);
  static const Color infoMain = Color(0xFF00B8D9);
  static const Color infoDark = Color(0xFF006C9C);
  static const Color infoDarker = Color(0xFF003768);
  static const Color infoContrastText = Color(0xFFFFFFFF);

  // Success Colors
  static const Color successLighter = Color(0xFFD3FCD2);
  static const Color successLight = Color(0xFF77ED8B);
  static const Color successMain = Color(0xFF22C55E);
  static const Color successDark = Color(0xFF118D57);
  static const Color successDarker = Color(0xFF065E49);
  static const Color successContrastText = Color(0xFFFFFFFF);

  // Warning Colors
  static const Color warningLighter = Color(0xFFFFF5CC);
  static const Color warningLight = Color(0xFFFFD666);
  static const Color warningMain = Color(0xFFFFAB00);
  static const Color warningDark = Color(0xFFB76E00);
  static const Color warningDarker = Color(0xFF7A4100);
  static const Color warningContrastText = Color(0xFF1C252E);

  // Error Colors
  static const Color errorLighter = Color(0xFFFFE9D5);
  static const Color errorLight = Color(0xFFFFAC82);
  static const Color errorMain = Color(0xFFFF5630);
  static const Color errorDark = Color(0xFFB71D18);
  static const Color errorDarker = Color(0xFF7A0916);
  static const Color errorContrastText = Color(0xFFFFFFFF);

  // Grey Scale
  static const Color grey50 = Color(0xFFFCFDFD);
  static const Color grey100 = Color(0xFFF9FAFB);
  static const Color grey200 = Color(0xFFF4F6F8);
  static const Color grey300 = Color(0xFFDFE3E8);
  static const Color grey400 = Color(0xFFC4CDD5);
  static const Color grey500 = Color(0xFF919EAB);
  static const Color grey600 = Color(0xFF637381);
  static const Color grey700 = Color(0xFF454F5B);
  static const Color grey800 = Color(0xFF1C252E);
  static const Color grey900 = Color(0xFF141A21);

  // Common Colors
  static const Color black = Color(0xFF000000);
  static const Color white = Color(0xFFFFFFFF);

  static const Color containerColor = Color(0xFF28323D);

  static const Map<Presets, dynamic> primaryPresets = {
    Presets.blue: blue,
    Presets.green: green,
    Presets.orange: orange,
    Presets.purple: purple,
    Presets.red: red,
    Presets.darkBlue: darkBlue,
  };
}
