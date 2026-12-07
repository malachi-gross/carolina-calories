import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// What copy calls the device the app is on: "phone", or "iPad" on a
/// tablet-sized screen ("tablet" off iOS).
String deviceNoun(BuildContext context) {
  if (MediaQuery.sizeOf(context).shortestSide < 600) return 'phone';
  return defaultTargetPlatform == TargetPlatform.iOS ? 'iPad' : 'tablet';
}
