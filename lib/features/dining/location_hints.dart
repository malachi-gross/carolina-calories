import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../design/components.dart';
import '../../design/tokens.dart';
import '../../design/type.dart';
import '../../domain/dining/places.dart';
import 'dining_providers.dart';

/// Asks for while-in-use location and turns the pin on. When the phone says
/// no, offers the Settings screen that fixes it instead.
Future<void> enableLocationHints(BuildContext context, WidgetRef ref) async {
  final messenger = ScaffoldMessenger.of(context);
  final service = ref.read(locationServiceProvider);
  final repo = ref.read(profileRepositoryProvider);
  final access = await service.request();
  if (access == LocationAccess.granted || access == LocationAccess.reduced) {
    // Applied locally at once; never wait on the server for a toggle. With
    // only approximate location, Dining explains what's missing.
    unawaited(
      repo.patch({'prefs.location_hints': true}).catchError((Object e) {
        messenger.showSnackBar(
          SnackBar(content: Text(failedText('save that setting', e))),
        );
      }),
    );
    return;
  }
  messenger.showSnackBar(
    SnackBar(
      persist: false,
      content: Text(blockedCopy(access).title),
      action: SnackBarAction(
        label: 'Settings',
        onPressed: () => unawaited(service.openSettings(access)),
      ),
    ),
  );
}

/// What to say when a phone setting stops the pin, and what fixes it.
({String title, String body}) blockedCopy(LocationAccess access) =>
    switch (access) {
      LocationAccess.servicesOff => (
        title: 'Location Services are off',
        body: 'Turn them on in Settings to pin the hall you’re in.',
      ),
      LocationAccess.reduced => (
        title: 'Precise Location is off',
        body: 'The pin needs it to tell one hall from the next.',
      ),
      _ => (
        title: 'Location is off for Carolina Calories',
        body: 'Allow it while using the app to pin the hall you’re in.',
      ),
    };

LocationAccess? _accessOf(HereStatus s) => switch (s) {
  HereStatus.denied => LocationAccess.denied,
  HereStatus.servicesOff => LocationAccess.servicesOff,
  HereStatus.reduced => LocationAccess.reduced,
  _ => null,
};

/// The Me toggle's subtitle: what the pin is doing right now.
String hereSubtitle(HereState here, {String device = 'phone'}) {
  final stays = 'Location stays on your $device.';
  if (_accessOf(here.status) case final access?) {
    return '${blockedCopy(access).title}. ${blockedCopy(access).body}';
  }
  return switch (here.status) {
    HereStatus.at => 'You’re at ${here.place!.name} now. $stays',
    HereStatus.away => 'Not at a dining hall right now. $stays',
    _ => 'Pin the hall you’re in to the top of Dining. $stays',
  };
}

/// A quiet offer to pin the hall you're standing in. Location is only used
/// while the app is open, and only to recognise a dining building.
class LocationOptIn extends ConsumerStatefulWidget {
  const LocationOptIn({super.key});

  @override
  ConsumerState<LocationOptIn> createState() => _LocationOptInState();
}

class _LocationOptInState extends ConsumerState<LocationOptIn> {
  bool _busy = false;

  Future<void> _enable() async {
    setState(() => _busy = true);
    await enableLocationHints(context, ref);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => _HintCard(
    key: const Key('location-opt-in'),
    icon: Icons.near_me_outlined,
    title: 'Pin the hall you’re in',
    body: 'Uses your location only while the app is open.',
    onTap: _busy ? null : _enable,
  );
}

/// The pin is on but a phone setting stops it: say which, and open it.
class LocationBlocked extends ConsumerWidget {
  const LocationBlocked(this.status, {super.key});

  final HereStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final access = _accessOf(status) ?? LocationAccess.denied;
    final copy = blockedCopy(access);
    return _HintCard(
      key: const Key('location-blocked'),
      icon: Icons.location_disabled_outlined,
      title: copy.title,
      body: copy.body,
      action: 'Open Settings',
      onTap: () => unawaited(_fix(ref)),
    );
  }
}

/// The pin syncs with the account, so a new phone may never have been asked:
/// ask first, and send the person to Settings only if that can't help.
Future<void> _fix(WidgetRef ref) async {
  final service = ref.read(locationServiceProvider);
  final access = await service.request();
  if (access == LocationAccess.granted) {
    ref.invalidate(hereProvider);
  } else {
    await service.openSettings(access);
  }
}

class _HintCard extends StatelessWidget {
  const _HintCard({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    required this.onTap,
    this.action,
  });

  final IconData icon;
  final String title, body;
  final String? action;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    return Padding(
      padding: const EdgeInsets.only(top: Space.xl),
      child: Semantics(
        button: onTap != null,
        child: CcCard(
          dashed: true,
          onTap: onTap,
          children: [
            Padding(
              padding: const EdgeInsets.all(Space.lg),
              child: Row(
                children: [
                  Icon(icon, color: c.accentText),
                  const SizedBox(width: Space.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: CcType.subtitle.copyWith(
                            fontSize: 15,
                            color: c.ink,
                          ),
                        ),
                        Text(
                          body,
                          style: CcType.caption.copyWith(color: c.inkMuted),
                        ),
                        if (action != null) ...[
                          const SizedBox(height: Space.xs),
                          Text(
                            action!,
                            style: CcType.caption.copyWith(
                              color: c.accentText,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
