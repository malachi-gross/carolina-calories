import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../data/providers.dart';
import '../../design/components.dart';
import '../../design/tokens.dart';
import '../../design/type.dart';

class MeScreen extends ConsumerWidget {
  const MeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.cc;
    final user = ref.watch(authStateProvider).valueOrNull;
    return Scaffold(
      appBar: AppBar(title: const Text('Me')),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: Space.gutter),
        children: [
          const SectionLabel('Account'),
          CcCard(
            children: [
              ListTile(
                title: Text(
                  user?.isAnonymous ?? true
                      ? 'Guest'
                      : (user?.email ?? 'Signed in'),
                  style: CcType.subtitle.copyWith(color: c.ink),
                ),
                subtitle: Text(
                  'Saving your data with Apple, Google or email comes next.',
                  style: CcType.caption.copyWith(color: c.inkMuted),
                ),
              ),
            ],
          ),
          const SectionLabel('Design'),
          CcCard(
            children: [
              ListTile(
                title: Text(
                  'Component gallery',
                  style: CcType.subtitle.copyWith(color: c.ink),
                ),
                trailing: Icon(Icons.chevron_right, color: c.inkMuted),
                onTap: () => context.go(Routes.gallery),
              ),
            ],
          ),
          const SizedBox(height: Space.xxl),
          Text(
            'Not affiliated with UNC-Chapel Hill. Menus and nutrition from '
            'Carolina Dining Services and each chain’s published data.',
            style: CcType.caption.copyWith(color: c.inkFaint),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
