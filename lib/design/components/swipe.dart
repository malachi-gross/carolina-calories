import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../tokens.dart';
import '../type.dart';
import 'diamond.dart';

/// A row with one swipe action (swipe-to-log, swipe-to-delete). Crossing
/// the threshold "arms" it: a tick of haptics, the background deepens and
/// its label springs up, so the person feels the point of no return before
/// letting go. Backing off disarms it the same way.
class SwipeAction extends StatefulWidget {
  const SwipeAction({
    super.key,
    required this.dismissKey,
    required this.child,
    required this.label,
    required this.color,
    required this.onColor,
    this.direction = DismissDirection.startToEnd,
    this.threshold = 0.3,
    this.confirmDismiss,
    this.onDismissed,
    this.diamond = false,
  });

  final Key dismissKey;
  final Widget child;
  final String label;

  /// Background when armed; it shows at half strength before that.
  final Color color;

  /// Label colour on [color].
  final Color onColor;
  final DismissDirection direction;
  final double threshold;
  final ConfirmDismissCallback? confirmDismiss;
  final VoidCallback? onDismissed;

  /// Lead the label with a diamond (the "log" mark).
  final bool diamond;

  @override
  State<SwipeAction> createState() => _SwipeActionState();
}

class _SwipeActionState extends State<SwipeAction> {
  bool _armed = false;

  /// The confirmation for the current gesture, started the moment the
  /// finger lifts while armed. Dismissible only asks once its slide has
  /// finished, and that slide stops when the tab is switched (its ticker is
  /// muted offstage), so waiting for it would hold the action until the
  /// person came back.
  Future<bool>? _pending;

  Future<bool> _confirm(DismissDirection dir) => _pending ??= () async {
    final ok = await widget.confirmDismiss?.call(dir) ?? true;
    if (mounted) setState(() => _armed = false);
    return ok;
  }();

  void _onUpdate(DismissUpdateDetails d) {
    if (d.reached == d.previousReached) return;
    if (d.reached) HapticFeedback.selectionClick();
    setState(() => _armed = d.reached);
  }

  @override
  Widget build(BuildContext context) {
    final start = widget.direction == DismissDirection.startToEnd;
    final label = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.diamond) ...[
          Diamond(color: widget.onColor, size: 14),
          const SizedBox(width: Space.sm),
        ],
        Text(
          widget.label,
          style: CcType.button.copyWith(color: widget.onColor),
        ),
      ],
    );
    final dismissible = Dismissible(
      key: widget.dismissKey,
      direction: widget.direction,
      dismissThresholds: {widget.direction: widget.threshold},
      onUpdate: _onUpdate,
      confirmDismiss: (dir) async {
        final ok = await _confirm(dir);
        _pending = null;
        return ok;
      },
      onDismissed: (_) => widget.onDismissed?.call(),
      background: AnimatedContainer(
        duration: Motion.of(context, Motion.fast),
        color: widget.color.withValues(alpha: _armed ? 1 : 0.55),
        padding: const EdgeInsets.symmetric(horizontal: Space.xl),
        alignment: start ? Alignment.centerLeft : Alignment.centerRight,
        child: AnimatedScale(
          scale: _armed ? 1.12 : 0.92,
          duration: Motion.of(context, Motion.medium),
          // Overshoots a little and settles: the "spring".
          curve: Motion.spring,
          alignment: start ? Alignment.centerLeft : Alignment.centerRight,
          child: label,
        ),
      ),
      child: widget.child,
    );
    if (widget.confirmDismiss == null) return dismissible;
    return Listener(
      onPointerDown: (_) => _pending = null,
      onPointerUp: (_) {
        if (_armed) _confirm(widget.direction);
      },
      child: dismissible,
    );
  }
}
