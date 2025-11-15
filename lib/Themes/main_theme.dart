import 'package:flutter/material.dart';

final setColors = [
  Colors.teal,
  Colors.deepPurple,
  Colors.indigo
];


class Maintheme {

  ThemeData themeapp({required int themeapp}){
    return ThemeData(
      colorSchemeSeed: setColors[themeapp],
      brightness: Brightness.dark
    );
  }
}