import 'package:flutter/material.dart';

import 'package:songsetcentral/core/theme.dart';

/// Spacing, radius and motion tokens. Never hardcode these values
/// in feature code — always reference [AppTokens].
class AppTokens {
  AppTokens._();

  // Spacing scale (4pt grid).
  static const double space2 = 2;
  static const double space4 = 4;
  static const double space8 = 8;
  static const double space12 = 12;
  static const double space16 = 16;
  static const double space20 = 20;
  static const double space24 = 24;
  static const double space32 = 32;
  static const double space48 = 48;

  // Radii.
  static const double radiusS = 4;
  static const double radiusM = kAppRadius;
  static const double radiusL = kAppRadius;
  static const double radiusPill = 999;

  static const EdgeInsets pagePadding = EdgeInsets.all(space16);

  static const Duration animFast = Duration(milliseconds: 180);
  static const Duration animMed = Duration(milliseconds: 280);
  static const Duration animSlow = Duration(milliseconds: 450);
}
