import 'package:flutter/material.dart';

enum AdminColorPalette {
  forest(0xFF2F6B4F),
  ocean(0xFF315F9A),
  violet(0xFF684B94),
  terracotta(0xFF965A3B);

  const AdminColorPalette(this.seedValue);

  final int seedValue;

  Color get seedColor => Color(seedValue);
}
