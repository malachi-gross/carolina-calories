import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../data/providers.dart';
import '../../design/components.dart';
import '../../design/tokens.dart';
import '../../design/type.dart';
import '../auth/save_data_sheet.dart';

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
          if (user?.isAnonymous ?? true)
            CcCard(
              children: [
                Padding(
                  padding: const EdgeInsets.all(Space.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'You’re a guest',
                        style: CcType.subtitle.copyWith(color: c.ink),
                      ),
                      const SizedBox(height: Space.xs),
                      Text(
                        'Save your data with Apple, Google or email to keep '
                        'your log if you change phones.',
                        style: CcType.callout.copyWith(color: c.inkMuted),
                      ),
                      const SizedBox(height: Space.md),
                      FilledButton(
                        key: const Key('save-your-data'),
                        onPressed: () => showSaveDataSheet(context),
                        child: const Text('Save your data'),
                      ),
                    ],
                  ),
                ),
              ],
            )
          else
            CcCard(
              children: [
                ListTile(
                  title: Text(
                    user?.email ?? user?.displayName ?? 'Signed in',
                    style: CcType.subtitle.copyWith(color: c.ink),
                  ),
                  subtitle: Text(
                    'Signed in with ${_providers(user?.providerData)}',
                    style: CcType.caption.copyWith(color: c.inkMuted),
                  ),
                ),
                ListTile(
                  title: Text(
                    'Sign out',
                    style: CcType.subtitle.copyWith(color: c.ink),
                  ),
                  onTap: () => ref.read(authServiceProvider).signOut(),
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

String _providers(List<UserInfo>? data) {
  final names = {
    for (final p in data ?? const <UserInfo>[])
      switch (p.providerId) {
        'apple.com' => 'Apple',
        'google.com' => 'Google',
        _ => 'email',
      },
  };
  return names.isEmpty ? 'email' : names.join(' and ');
}
