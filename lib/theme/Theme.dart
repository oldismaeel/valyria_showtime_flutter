import 'package:flutter/material.dart';

class MyAppThemes {
  static ThemeData lightTheme = ThemeData(
      primaryColorLight: const Color(0x80121212),
      primaryColor: const Color(0x80555555),
      colorScheme: const ColorScheme.light().copyWith(
          primary: const Color(0xff2c2041),
          onPrimary: const Color(0xfffefefe),
          onSecondary: const Color(0xff63366d),
          secondary: Colors.white,
          tertiary: const Color(0xff2c2c2c),
          inversePrimary: const Color(0xff63366d),
          secondaryFixed: const Color(0xff49366d),
          surfaceTint: Colors.grey,
          tertiaryFixed: Colors.white));

  static ThemeData darkTheme = ThemeData(
      primaryColorLight: const Color(0x80121212),
      primaryColor: const Color(0xff121212),
      unselectedWidgetColor: Colors.red,
      colorScheme: const ColorScheme.light().copyWith(
          primary: const Color(0xff1d1d1d),
          onPrimary: const Color(0xff1f0755),
          onSecondary: const Color(0xfffefefe),
          secondary: const Color(0xffd5133a),
          tertiary: const Color(0xff2c2c2c),
          inversePrimary: const Color(0xff1f0755),
          secondaryFixed: Color(0XFF7209DC),
          surfaceTint: Colors.white,
          tertiaryFixed: const Color(0xffDC143C)));
}
