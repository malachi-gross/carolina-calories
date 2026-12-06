import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../design/components.dart';
import '../../design/components/cap_scale.dart';
import '../../design/tokens.dart';
import '../../design/type.dart';
import '../auth/save_data_sheet.dart';

/// The brand moment. "Get started" begins onboarding as a guest; "I already
/// have an account" signs in.
class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen> {
  @override
  Widget build(BuildContext context) {
    const ground = Color(0xFF0E2042);
    // Navy in both themes, so the status bar reads light on it.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: ground,
        body: Column(
          children: [
            // The one argyle moment: a faint band across the top edge,
            // reaching just below the status bar.
            ArgyleBand(
              height: MediaQuery.paddingOf(context).top + 18,
              ground: ground,
            ),
            Expanded(
              child: SafeArea(
                top: false,
                // Scrolls only when very large text needs it.
                child: CustomScrollView(
                  slivers: [
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Spacer(),
                            const Center(child: _Hero()),
                            const Spacer(),
                            Text(
                              'CAROLINA CALORIES',
                              style: CcType.label.copyWith(
                                fontSize: 13,
                                letterSpacing: 2,
                                color: const Color(0xFF9FC4E2),
                              ),
                            ),
                            const SizedBox(height: 14),
                            CapScale(
                              max: CapScale.headline,
                              child: Text(
                                'Eat well\nat Carolina.',
                                style: CcType.display.copyWith(
                                  fontSize: 44,
                                  height: 0.98,
                                  letterSpacing: -0.5,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              'Every dining hall menu, what’s open right now, '
                              'and picks that fit how you want to eat.',
                              style: CcType.body.copyWith(
                                color: const Color(0xFFC9D5E3),
                              ),
                            ),
                            const SizedBox(height: 24),
                            FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: Brand.carolina,
                                foregroundColor: const Color(0xFF0B1B33),
                                minimumSize: const Size.fromHeight(56),
                              ),
                              onPressed: () => context.go(Routes.onboarding),
                              child: const Text('Get started'),
                            ),
                            const SizedBox(height: 4),
                            TextButton(
                              style: TextButton.styleFrom(
                                foregroundColor: Colors.white,
                                minimumSize: const Size.fromHeight(48),
                              ),
                              onPressed: () =>
                                  showSaveDataSheet(context, signIn: true),
                              child: const Text('I already have an account'),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Try it first, no account needed. Not affiliated '
                              'with UNC-Chapel Hill.',
                              textAlign: TextAlign.center,
                              style: CcType.caption.copyWith(
                                color: const Color(0xFF9FB2C8),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The mark on a soft Carolina Blue glow, sized to the screen.
class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) {
    final side = (MediaQuery.sizeOf(context).shortestSide * 0.56).clamp(
      140.0,
      240.0,
    );
    return ExcludeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              Brand.carolina.withValues(alpha: 0.22),
              Brand.carolina.withValues(alpha: 0),
            ],
          ),
        ),
        child: Padding(
          padding: EdgeInsets.all(side * 0.12),
          child: BrandMark(size: side, tile: false),
        ),
      ),
    );
  }
}
