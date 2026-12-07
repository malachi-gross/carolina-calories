import 'package:flutter/material.dart';

import '../tokens.dart';
import '../type.dart';
import 'diamond.dart';

enum BadgeTone { favorite, diet, plain }

/// A small reason to open a collapsed section ("Halal option").
typedef SectionBadge = ({String label, BadgeTone tone});

/// A section with a tappable header that shows or hides its rows: a menu
/// station, a closed building. The header is a button that reports its
/// expanded state; opening and closing slide unless Reduce Motion is on.
class CollapsibleSection extends StatelessWidget {
  const CollapsibleSection({
    super.key,
    required this.title,
    required this.expanded,
    required this.onToggle,
    required this.children,
    this.leading,
    this.trailing,
    this.badges = const [],
    this.titleStyle,
  });

  final String title;
  final bool expanded;
  final VoidCallback onToggle;
  final List<Widget> children;

  /// Left of the title; a Carolina diamond when null.
  final Widget? leading;

  /// Right of the title: "5 items", "Opens 5:00 pm".
  final String? trailing;

  /// Shown only while collapsed: the rows say it once open.
  final List<SectionBadge> badges;
  final TextStyle? titleStyle;

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    final showBadges = !expanded && badges.isNotEmpty;
    // At large text sizes the trailing note moves under the title, so the
    // title keeps the width.
    final stacked = MediaQuery.textScalerOf(context).scale(1) > 1.35;
    final note = trailing == null
        ? null
        : Text(trailing!, style: CcType.caption.copyWith(color: c.inkMuted));
    final label = [
      title,
      ?trailing,
      if (showBadges) badges.map((b) => b.label).join(', '),
    ].join(', ');

    final header = Semantics(
      container: true,
      button: true,
      expanded: expanded,
      label: label,
      excludeSemantics: true,
      onTap: onToggle,
      child: InkWell(
        onTap: onToggle,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Space.lg,
              vertical: Space.md,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    leading ?? Diamond(color: c.accent, size: 9),
                    const SizedBox(width: Space.sm + 2),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style:
                                titleStyle ??
                                CcType.subtitle.copyWith(
                                  color: c.ink,
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                          if (stacked && note != null) note,
                        ],
                      ),
                    ),
                    if (!stacked && note != null) ...[
                      const SizedBox(width: Space.sm),
                      note,
                    ],
                    const SizedBox(width: Space.sm),
                    AnimatedRotation(
                      turns: expanded ? 0.5 : 0,
                      duration: Motion.of(context, Motion.fast),
                      curve: Motion.standard,
                      child: Icon(
                        Icons.keyboard_arrow_down,
                        size: 22,
                        color: c.inkMuted,
                      ),
                    ),
                  ],
                ),
                if (showBadges) ...[
                  const SizedBox(height: Space.sm),
                  Padding(
                    padding: const EdgeInsets.only(left: 19),
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [for (final b in badges) _Badge(b)],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );

    final body = expanded
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final child in children) ...[
                Divider(height: 1, color: c.line.withValues(alpha: 0.7)),
                child,
              ],
            ],
          )
        : const SizedBox(width: double.infinity);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header,
        if (Motion.reduced(context))
          body
        else
          ClipRect(
            child: AnimatedSize(
              duration: Motion.fast,
              curve: Motion.standard,
              alignment: Alignment.topCenter,
              child: body,
            ),
          ),
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.badge);
  final SectionBadge badge;

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    final (bg, fg) = switch (badge.tone) {
      BadgeTone.favorite => (c.accent.withValues(alpha: 0.16), c.accentText),
      BadgeTone.diet => (c.carbs.withValues(alpha: 0.16), c.ink),
      BadgeTone.plain => (c.raised, c.ink),
    };
    return Container(
      constraints: const BoxConstraints(minHeight: 24),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (badge.tone == BadgeTone.favorite) ...[
            Diamond(color: c.accent, size: 8),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              badge.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: CcType.caption.copyWith(
                color: fg,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
