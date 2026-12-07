import 'dart:async';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../data/models/user.dart';
import '../../data/providers.dart';
import '../../design/components.dart';
import '../../design/components/cap_scale.dart';
import '../../design/device.dart';
import '../../design/tokens.dart';
import '../../design/type.dart';
import '../../domain/dining/places.dart';
import '../../domain/food/dietary.dart';
import '../../domain/nutrition/goals.dart';
import '../auth/save_data_sheet.dart';
import '../dining/dining_providers.dart';
import '../dining/location_hints.dart';

/// Writes a profile patch without waiting for the server; reports rejection.
void _patch(BuildContext context, WidgetRef ref, Map<String, Object?> fields) {
  final messenger = ScaffoldMessenger.of(context);
  unawaited(
    ref.read(profileRepositoryProvider).patch(fields).catchError((Object e) {
      messenger.showSnackBar(
        SnackBar(content: Text(failedText('save that setting', e))),
      );
    }),
  );
}

class MeScreen extends ConsumerWidget {
  const MeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.cc;
    final user = ref.watch(authStateProvider).valueOrNull;
    final profileAsync = ref.watch(profileProvider);
    final profile = profileAsync.valueOrNull;
    final prefs = ref.watch(prefsProvider);
    final guest = user?.isAnonymous ?? true;

    Widget toggle(
      String key,
      String title,
      String subtitle,
      bool value,
      ValueChanged<bool> onChanged,
    ) => SwitchListTile.adaptive(
      key: Key(key),
      title: Text(title, style: CcType.subtitle.copyWith(color: c.ink)),
      subtitle: Text(
        subtitle,
        style: CcType.caption.copyWith(color: c.inkMuted),
      ),
      value: value,
      onChanged: onChanged,
    );

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            Space.gutter,
            Space.md,
            Space.gutter,
            Space.xxxl * 2,
          ),
          children: [
            CapScale(
              max: CapScale.headline,
              child: Text('Me', style: CcType.headline.copyWith(color: c.ink)),
            ),
            // Settings below would show defaults, not the person's own.
            if (profileAsync.hasError && profile == null)
              LoadError(
                what: 'your settings',
                error: profileAsync.error,
                onRetry: () => ref.invalidate(profileProvider),
              ),
            const SectionLabel('Account'),
            if (guest)
              _GuestCard()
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
                    key: const Key('sign-out'),
                    title: Text(
                      'Sign out',
                      style: CcType.subtitle.copyWith(color: c.ink),
                    ),
                    onTap: () => _signOut(ref),
                  ),
                ],
              ),
            const SectionLabel('Body and goal'),
            CcCard(
              children: [
                ListTile(
                  key: const Key('edit-goals'),
                  title: Text(
                    _goalTitle(profile),
                    style: CcType.subtitle.copyWith(color: c.ink),
                  ),
                  subtitle: Text(
                    _goalSubtitle(profile, prefs),
                    style: CcType.caption.copyWith(color: c.inkMuted),
                  ),
                  trailing: Icon(Icons.chevron_right, color: c.inkMuted),
                  onTap: () => context.go(Routes.goals),
                ),
              ],
            ),
            const SectionLabel('Units'),
            SegmentedButton<String>(
              key: const Key('units'),
              segments: const [
                ButtonSegment(value: 'imperial', label: Text('lb · ft')),
                ButtonSegment(value: 'metric', label: Text('kg · cm')),
              ],
              selected: {prefs.metric ? 'metric' : 'imperial'},
              showSelectedIcon: false,
              onSelectionChanged: (s) =>
                  _patch(context, ref, {'prefs.units': s.first}),
            ),
            const SectionLabel('I eat'),
            Wrap(
              spacing: Space.sm,
              runSpacing: Space.sm,
              children: [
                for (final d in Diet.requirable)
                  FilterPill(
                    label: d.label,
                    selected: prefs.diet.contains(d.key),
                    onTap: () => _patch(context, ref, {
                      'prefs.diet': _toggled(prefs.diet, d.key),
                    }),
                  ),
              ],
            ),
            for (final d in prefs.diets)
              if (d.note case final note?)
                Padding(
                  padding: const EdgeInsets.only(top: Space.sm),
                  child: Text(
                    note,
                    style: CcType.caption.copyWith(color: c.inkMuted),
                  ),
                ),
            const SectionLabel('I avoid'),
            Wrap(
              spacing: Space.sm,
              runSpacing: Space.sm,
              children: [
                for (final a in Allergen.values)
                  FilterPill(
                    label: a.label,
                    selected: prefs.allergens.contains(a.key),
                    onTap: () => _patch(context, ref, {
                      'prefs.allergens': _toggled(prefs.allergens, a.key),
                    }),
                  ),
              ],
            ),
            const SectionLabel('Picks lean toward'),
            Wrap(
              key: const Key('emphasis'),
              spacing: Space.sm,
              runSpacing: Space.sm,
              children: [
                for (final e in Emphasis.values)
                  FilterPill(
                    label: e.label,
                    selected: prefs.emphasis.contains(e.key),
                    onTap: () => _patch(context, ref, {
                      'prefs.emphasis': Emphasis.toggle(prefs.emphasis, e),
                    }),
                  ),
              ],
            ),
            const SizedBox(height: Space.sm),
            Text(
              'Smart picks rank these higher. Nothing is hidden.',
              style: CcType.caption.copyWith(color: c.inkMuted),
            ),
            const SectionLabel('Privacy'),
            CcCard(
              children: [
                toggle(
                  'hide-calories',
                  'Hide calories',
                  'Show protein and balance instead of calories.',
                  prefs.hideCalories,
                  (v) => _patch(context, ref, {'prefs.hide_calories': v}),
                ),
                toggle(
                  'hide-weight',
                  'Hide weight',
                  'No weigh-ins or trend on Progress.',
                  prefs.hideWeight,
                  (v) => _patch(context, ref, {'prefs.hide_weight': v}),
                ),
                toggle(
                  'hide-goals',
                  'Hide goals',
                  'Totals without targets or what’s left.',
                  prefs.hideGoals,
                  (v) => _patch(context, ref, {'prefs.hide_goals': v}),
                ),
              ],
            ),
            SectionLabel('On this ${deviceNoun(context)}'),
            CcCard(
              children: [
                toggle(
                  'location-hints',
                  'You’re at…',
                  hereSubtitle(
                    ref.watch(hereProvider).valueOrNull ??
                        const HereState.checking(),
                    device: deviceNoun(context),
                  ),
                  prefs.locationHints,
                  (v) => v
                      ? unawaited(enableLocationHints(context, ref))
                      : _patch(context, ref, {'prefs.location_hints': false}),
                ),
                toggle(
                  'notify-favorites',
                  'Favorite alerts',
                  'A heads-up the evening before a favorite is served.',
                  prefs.notifyFavorites,
                  (v) => _setNotifications(context, ref, v),
                ),
              ],
            ),
            const SectionLabel('Data'),
            CcCard(
              children: [
                ListTile(
                  key: const Key('delete-account'),
                  title: Text(
                    'Delete all data',
                    style: CcType.subtitle.copyWith(color: c.warning),
                  ),
                  subtitle: Text(
                    'Your log, weigh-ins, favorites and account. This can’t '
                    'be undone.',
                    style: CcType.caption.copyWith(color: c.inkMuted),
                  ),
                  onTap: () => _deleteAll(context, ref),
                ),
              ],
            ),
            const SectionLabel('About'),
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
            const SizedBox(height: Space.xl),
            Text(
              'Not affiliated with UNC-Chapel Hill. Menus and nutrition from '
              'Carolina Dining Services and each chain’s published data. '
              'Estimates, not medical advice.',
              key: const Key('about'),
              style: CcType.caption.copyWith(color: c.inkFaint),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _GuestCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    return CcCard(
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
                'Save your data with Apple, Google or email to keep your log '
                'if you change phones.',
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
    );
  }
}

List<String> _toggled(List<String> list, String key) =>
    list.contains(key) ? [...list.where((k) => k != key)] : [...list, key];

String _goalTitle(UserProfile? p) {
  final g = p?.goals;
  if (g == null || g.calories == null) return 'Set up targets';
  return switch (g.goalMode) {
    GoalMode.lose => 'Losing weight',
    GoalMode.gain => 'Gaining weight',
    _ => 'Maintaining',
  };
}

String _goalSubtitle(UserProfile? p, Prefs prefs) {
  final g = p?.goals;
  if (g == null || g.calories == null) {
    return 'Add your body stats for calorie and protein targets.';
  }
  if (prefs.hideCalories) return '${g.proteinG?.round() ?? '—'}g protein a day';
  return '${formatKcal(g.calories!)} kcal · '
      '${g.proteinG?.round() ?? '—'}g protein a day';
}

/// Takes this phone off the account's alerts first: once signed out, the
/// rules no longer let it remove itself.
Future<void> _signOut(WidgetRef ref) async {
  final uid = ref.read(uidProvider);
  final notifications = ref.read(notificationsServiceProvider);
  final auth = ref.read(authServiceProvider);
  if (uid != null) {
    await notifications
        .disable(uid)
        .timeout(const Duration(seconds: 3))
        .catchError((Object _) {});
  }
  await auth.signOut();
}

void _setNotifications(BuildContext context, WidgetRef ref, bool on) {
  final uid = ref.read(uidProvider);
  if (uid == null) return;
  if (!on) {
    unawaited(
      ref.read(notificationsServiceProvider).disable(uid).catchError((_) {}),
    );
    _patch(context, ref, {'prefs.notify_favorites': false});
    return;
  }
  final messenger = ScaffoldMessenger.of(context);
  final service = ref.read(notificationsServiceProvider);
  final repo = ref.read(profileRepositoryProvider);
  unawaited(
    () async {
      final ok = await service.enable(uid);
      if (!ok) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text(
              'Notifications are off for Carolina Calories in Settings.',
            ),
          ),
        );
        return;
      }
      await repo.patch({'prefs.notify_favorites': true});
    }().catchError((Object e) {
      messenger.showSnackBar(SnackBar(content: Text(failedText('save', e))));
    }),
  );
}

Future<void> _deleteAll(BuildContext context, WidgetRef ref) async {
  final messenger = ScaffoldMessenger.of(context);
  final account = ref.read(accountRepositoryProvider);
  final auth = ref.read(authServiceProvider);
  final confirmed = await showDialog<bool>(
    context: context,
    useRootNavigator: true,
    builder: (_) => const _DeleteDialog(),
  );
  if (confirmed != true) return;
  messenger.showSnackBar(const SnackBar(content: Text('Deleting your data…')));
  try {
    await account.deleteAccount();
  } on FirebaseFunctionsException catch (e) {
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          e.message == 'requires-recent-login'
              ? 'For your security, sign out and back in, then try again.'
              : 'Couldn’t delete your data. Try again in a moment.',
        ),
      ),
    );
    return;
  } on Object {
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Couldn’t delete your data. Try again in a moment.'),
      ),
    );
    return;
  }
  messenger.hideCurrentSnackBar();
  // Start over as a fresh guest; the router sends them to the welcome screen.
  await auth.signOut();
  messenger.showSnackBar(
    const SnackBar(content: Text('All your data was deleted.')),
  );
}

class _DeleteDialog extends StatefulWidget {
  const _DeleteDialog();

  @override
  State<_DeleteDialog> createState() => _DeleteDialogState();
}

class _DeleteDialogState extends State<_DeleteDialog> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  bool get _ok => _text.text.trim().toUpperCase() == 'DELETE';

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    return AlertDialog(
      title: const Text('Delete all data?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'This erases your log, weigh-ins, favorites and account from our '
            'servers. Type DELETE to confirm.',
            style: CcType.callout.copyWith(color: c.inkMuted),
          ),
          const SizedBox(height: Space.md),
          TextField(
            key: const Key('delete-confirm-input'),
            controller: _text,
            autocorrect: false,
            textCapitalization: TextCapitalization.characters,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(hintText: 'DELETE'),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('delete-confirm'),
          style: FilledButton.styleFrom(backgroundColor: c.warning),
          onPressed: _ok ? () => Navigator.of(context).pop(true) : null,
          child: const Text('Delete'),
        ),
      ],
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
