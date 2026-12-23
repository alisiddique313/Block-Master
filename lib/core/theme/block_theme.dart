// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

const palette = [
  Color(0xFFE85A62),
  Color(0xFFF0A03A),
  Color(0xFF5CBF4A),
  Color(0xFF3E8FE0),
  Color(0xFFA45AD4),
  Color(0xFFF2C93A),
];

const stoneGray = Color(0xFF9AA3B2);
const stoneGrayDeep = Color(0xFF6E7788);
const navyBg = Color(0xFF3D4C9A);
const navyDeep = Color(0xFF33448C);
const navyEmpty = Color(0xFF2B3676);
const navyPanel = Color(0xFF31428A);
const navyInk = Color(0xFF243066);
const mutedText = Color(0xFFD5DCF5);

ThemeData buildBlockMasterTheme() {
  return ThemeData(
    brightness: Brightness.dark,
    colorScheme: ColorScheme.fromSeed(
      seedColor: palette[3],
      brightness: Brightness.dark,
    ),
    useMaterial3: true,
    scaffoldBackgroundColor: navyBg,
    canvasColor: navyBg,
  );
}
