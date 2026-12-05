import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/user.dart';
import '../../data/providers.dart';
import '../../design/components.dart';
import '../../design/tokens.dart';
import '../../design/type.dart';

/// The brand moment. "Get started" begins as a guest; full onboarding
/// (intent, body stats, diet, notifications) and Apple/Google/email sign-in
/// arrive in the onboarding step.
class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen> {
  bool _busy = false;

  Future<void> _start() async {
    setState(() => _busy = true);
    try {
      await ref
          .read(profileRepositoryProvider)
          .save(const UserProfile(intent: 'browse', onboarded: true));
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Couldn't save. Check your connection. ($e)")),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const ground = Color(0xFF0E2042);
    return Scaffold(
      backgroundColor: ground,
      body: Stack(
        children: [
          const Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: 460,
            child: _WelcomeArt(),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    'CAROLINA CALORIES',
                    style: CcType.label.copyWith(
                      fontSize: 13,
                      letterSpacing: 2,
                      color: const Color(0xFF9FC4E2),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Eat well\nat Carolina.',
                    style: CcType.display.copyWith(
                      fontSize: 44,
                      height: 0.98,
                      letterSpacing: -0.5,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Every dining hall menu, what’s open right now, and picks '
                    'that fit how you want to eat.',
                    style: CcType.body.copyWith(color: const Color(0xFFC9D5E3)),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: Brand.carolina,
                      foregroundColor: const Color(0xFF0B1B33),
                      minimumSize: const Size.fromHeight(56),
                    ),
                    onPressed: _busy ? null : _start,
                    child: _busy
                        ? const SizedBox(
                            height: 22,
                            child: DiamondLoader(size: 22),
                          )
                        : const Text('Get started'),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Try it first, no account needed. Not affiliated with '
                    'UNC-Chapel Hill.',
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
    );
  }
}

class _WelcomeArt extends StatelessWidget {
  const _WelcomeArt();

  @override
  Widget build(BuildContext context) {
    return const ExcludeSemantics(
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(painter: _TallArgyle()),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0.55, 1],
                colors: [Color(0x000E2042), Color(0xFF0E2042)],
              ),
            ),
          ),
          Align(
            alignment: Alignment(0, -0.05),
            child: BrandMark(size: 184, sides: Colors.white),
          ),
        ],
      ),
    );
  }
}

class _TallArgyle extends CustomPainter {
  const _TallArgyle();

  @override
  void paint(Canvas canvas, Size size) {
    const w = 78.0, h = 104.0;
    final fill = Paint()..color = Brand.navy;
    final line = Paint()
      ..color = Brand.carolina.withValues(alpha: 0.25)
      ..strokeWidth = 1;
    final start = (size.width / 2) % w - w;
    for (var y = -20.0; y < size.height; y += h) {
      for (var x = start; x < size.width; x += w) {
        final r = Rect.fromLTWH(x, y, w, h);
        canvas.drawPath(diamondPath(r), fill);
        _dashed(canvas, r.topLeft, r.bottomRight, line);
        _dashed(canvas, r.topRight, r.bottomLeft, line);
      }
    }
  }

  void _dashed(Canvas canvas, Offset a, Offset b, Paint p) {
    final d = b - a;
    final len = d.distance;
    final u = d / len;
    for (var t = 0.0; t < len; t += 9) {
      canvas.drawLine(a + u * t, a + u * (t + 4).clamp(0, len), p);
    }
  }

  @override
  bool shouldRepaint(_TallArgyle old) => false;
}
