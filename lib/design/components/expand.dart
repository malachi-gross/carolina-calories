import 'package:flutter/material.dart';

import '../tokens.dart';

/// Grows a card from [origin] (a tapped row) to where a bottom sheet of
/// [sheetFraction] of the screen will sit, then fades as the real sheet
/// arrives under it: the row "expands into" its sheet. Call it right after
/// pushing the sheet. Does nothing under Reduce Motion.
void expandIntoSheet(BuildContext origin, {double sheetFraction = 0.72}) {
  if (Motion.reduced(origin)) return;
  final box = origin.findRenderObject();
  final overlay = Navigator.of(origin, rootNavigator: true).overlay;
  final overlayBox = overlay?.context.findRenderObject();
  if (box is! RenderBox ||
      !box.attached ||
      overlay == null ||
      overlayBox is! RenderBox) {
    return;
  }
  final from = box.localToGlobal(Offset.zero, ancestor: overlayBox) & box.size;
  final screen = overlayBox.size;
  final to = Rect.fromLTRB(
    0,
    screen.height * (1 - sheetFraction),
    screen.width,
    screen.height,
  );
  final theme = Theme.of(origin);
  final color =
      theme.bottomSheetTheme.modalBackgroundColor ??
      theme.bottomSheetTheme.backgroundColor ??
      theme.colorScheme.surfaceContainerLow;

  final controller = AnimationController(
    vsync: overlay,
    duration: Motion.medium,
  );
  final entry = OverlayEntry(
    builder: (_) => IgnorePointer(
      child: AnimatedBuilder(
        animation: controller,
        builder: (_, _) {
          final v = controller.value;
          final t = Motion.standard.transform(v);
          final radius = Radius.circular(8 + 20 * t);
          return Stack(
            children: [
              Positioned.fromRect(
                rect: Rect.lerp(from, to, t)!,
                child: Opacity(
                  // Solid while it grows, then hands over to the sheet.
                  opacity: v < 0.65 ? 1 : (1 - (v - 0.65) / 0.35),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.vertical(
                        top: radius,
                        bottom: Radius.circular(8 * (1 - t)),
                      ),
                      boxShadow: const [
                        BoxShadow(blurRadius: 24, color: Color(0x33000000)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
  overlay.insert(entry);
  controller.forward().whenComplete(() {
    entry.remove();
    controller.dispose();
  });
}
