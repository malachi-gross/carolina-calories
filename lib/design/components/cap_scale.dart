import 'package:flutter/widgets.dart';

/// Lets [child] follow the system text size only up to [max].
///
/// Body text scales fully (up to the app-wide cap). Hero headlines are already
/// large, so past a point growing them only breaks words across lines; the tab
/// bar has fixed height. Both get a lower cap, the way iOS treats large titles
/// and tab labels.
class CapScale extends StatelessWidget {
  const CapScale({super.key, required this.max, required this.child});

  /// The largest text scale factor [child] sees.
  final double max;
  final Widget child;

  /// For hero and screen titles.
  static const headline = 1.5;

  /// For the tab bar.
  static const tabBar = 1.3;

  /// For everything else.
  static const app = 2.0;

  @override
  Widget build(BuildContext context) =>
      MediaQuery.withClampedTextScaling(maxScaleFactor: max, child: child);
}
