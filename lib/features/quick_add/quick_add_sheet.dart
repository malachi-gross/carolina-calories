import 'package:flutter/material.dart';

import '../../design/components.dart';
import '../../design/components/cap_scale.dart';
import '../../design/tokens.dart';
import '../../design/type.dart';

/// The diamond "+" sheet. The entry points are listed now; each one is
/// built in the quick-add step.
Future<void> showQuickAdd(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    // Above the tab bar, not inside the shell.
    useRootNavigator: true,
    builder: (context) {
      final c = context.cc;
      const options = [
        (Icons.search, 'Search all food', 'Every hall, chain and custom food'),
        (Icons.favorite_border, 'Favorites', 'Your saved dishes'),
        (Icons.history, 'Recent', 'Things you log a lot'),
        (Icons.photo_camera_outlined, 'Scan a meal', 'Estimate from a photo'),
        (Icons.edit_outlined, 'Custom food', 'Enter it yourself'),
        (Icons.storefront_outlined, 'Chains', 'Subway, Bojangles, Chick-fil-A'),
      ];
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            Space.gutter,
            0,
            Space.gutter,
            Space.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CapScale(
                max: CapScale.headline,
                child: Text(
                  'Add food',
                  style: CcType.headline.copyWith(color: c.ink),
                ),
              ),
              const SizedBox(height: Space.md),
              CcCard(
                children: [
                  for (final (icon, title, sub) in options)
                    ListTile(
                      leading: Icon(icon, color: c.ink),
                      title: Text(
                        title,
                        style: CcType.subtitle.copyWith(color: c.ink),
                      ),
                      subtitle: Text(
                        sub,
                        style: CcType.caption.copyWith(color: c.inkMuted),
                      ),
                      trailing: Text(
                        'Soon',
                        style: CcType.caption.copyWith(color: c.inkFaint),
                      ),
                      enabled: false,
                    ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}
