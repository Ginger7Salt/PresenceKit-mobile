import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../models/app_models.dart';

void applyShellSystemUi(YxPalette palette) {
  unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky));
  final effectivePalette = palette;
  final effectiveDark =
      ThemeData.estimateBrightnessForColor(effectivePalette.surface) ==
      Brightness.dark;
  SystemChrome.setSystemUIOverlayStyle(
    SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: effectiveDark
          ? Brightness.light
          : Brightness.dark,
      systemNavigationBarColor: effectivePalette.surface,
      systemNavigationBarIconBrightness: effectiveDark
          ? Brightness.light
          : Brightness.dark,
    ),
  );
}
