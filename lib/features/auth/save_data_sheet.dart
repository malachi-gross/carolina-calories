import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../data/auth_service.dart';
import '../../data/providers.dart';
import '../../design/components.dart';
import '../../design/components/cap_scale.dart';
import '../../design/device.dart';
import '../../design/tokens.dart';
import '../../design/type.dart';

/// "Save your data" (link the guest to Apple, Google or email) or, with
/// [signIn], "I already have an account".
Future<void> showSaveDataSheet(BuildContext context, {bool signIn = false}) {
  return showModalBottomSheet<void>(
    context: context,
    // Above the tab bar, not inside the shell.
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => SaveDataSheet(signIn: signIn),
  );
}

class SaveDataSheet extends ConsumerStatefulWidget {
  const SaveDataSheet({super.key, this.signIn = false});
  final bool signIn;

  @override
  ConsumerState<SaveDataSheet> createState() => _SaveDataSheetState();
}

class _SaveDataSheetState extends ConsumerState<SaveDataSheet> {
  bool _email = false;
  late bool _existing = widget.signIn;
  bool _busy = false;
  String? _error;
  final _address = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _address.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function(AuthService) action) async {
    final auth = ref.read(authServiceProvider);
    final nav = Navigator.of(context);
    final sheet = ModalRoute.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action(auth);
      // Close this sheet only. If it already went (dragged away mid-sign-in),
      // a bare pop would take the page under it, which the router is
      // replacing at the same moment.
      if (sheet != null && sheet.isActive) {
        sheet.isCurrent ? nav.pop() : nav.removeRoute(sheet);
      }
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            widget.signIn || _existing ? 'Signed in.' : 'Your data is saved.',
          ),
        ),
      );
    } on AuthCancelled {
      if (mounted) setState(() => _busy = false);
    } on AccountExists catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      final ok = await _confirmSwitch(e);
      if (ok && mounted) await _run((a) => a.switchTo(e));
    } on Object catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e is AuthFailure ? e.message : '$e';
        });
      }
    }
  }

  Future<bool> _confirmSwitch(AccountExists e) async {
    final who = switch (e.method) {
      AuthMethod.apple => 'That Apple ID',
      AuthMethod.google => 'That Google account',
      AuthMethod.email => e.email ?? 'That email',
    };
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('You already have an account'),
        content: Text(
          '$who is already signed up. Switch to that account? What you’ve '
          'logged as a guest on this ${deviceNoun(context)} won’t come with you.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Switch'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  void _submitEmail() {
    final email = _address.text.trim();
    final pw = _password.text;
    if (email.isEmpty || pw.isEmpty) {
      setState(() => _error = 'Enter your email and a password.');
      return;
    }
    _run(
      (a) => _existing
          ? a.signInWithEmail(email, pw)
          : a.createWithEmail(email, pw),
    );
  }

  Future<void> _reset() async {
    final email = _address.text.trim();
    if (email.isEmpty) {
      setState(() => _error = 'Enter your email first.');
      return;
    }
    try {
      await ref.read(authServiceProvider).sendPasswordReset(email);
      if (mounted) {
        setState(() => _error = null);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Reset link sent to $email.')));
      }
    } on Object catch (e) {
      if (mounted) setState(() => _error = '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    final link = !widget.signIn;
    // Stays up while a sign-in is in flight: a tap outside or a back swipe
    // then would close it under the person.
    return PopScope(
      canPop: !_busy,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            Space.gutter,
            0,
            Space.gutter,
            Space.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CapScale(
                max: CapScale.headline,
                child: Text(
                  widget.signIn ? 'Welcome back' : 'Save your data',
                  style: CcType.headline.copyWith(color: c.ink),
                ),
              ),
              const SizedBox(height: Space.sm),
              Text(
                widget.signIn
                    ? 'Sign in to pick up where you left off.'
                    : 'Keep your log, goals and favorites if you change phones. '
                          'Everything you’ve done so far comes with you.',
                style: CcType.callout.copyWith(color: c.inkMuted),
              ),
              const SizedBox(height: Space.xl),
              if (!_email) ...[
                if (AuthService.appleAvailable)
                  _ProviderButton(
                    label: 'Continue with Apple',
                    icon: Icons.apple,
                    onPressed: _busy
                        ? null
                        : () => _run(
                            (a) => a.continueWith(AuthMethod.apple, link: link),
                          ),
                  ),
                GoogleButton(
                  onPressed: _busy
                      ? null
                      : () => _run(
                          (a) => a.continueWith(AuthMethod.google, link: link),
                        ),
                ),
                _ProviderButton(
                  key: const Key('continue-email'),
                  label: 'Continue with email',
                  icon: Icons.mail_outline,
                  onPressed: _busy ? null : () => setState(() => _email = true),
                ),
              ] else ...[
                if (link)
                  MealTabs(
                    meals: const ['New account', 'I have one'],
                    selected: _existing ? 1 : 0,
                    onSelected: (i) => setState(() => _existing = i == 1),
                  ),
                const SizedBox(height: Space.lg),
                TextField(
                  key: const Key('email'),
                  controller: _address,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  autocorrect: false,
                  decoration: const InputDecoration(labelText: 'Email'),
                ),
                const SizedBox(height: Space.md),
                TextField(
                  key: const Key('password'),
                  controller: _password,
                  obscureText: true,
                  autofillHints: [
                    if (_existing)
                      AutofillHints.password
                    else
                      AutofillHints.newPassword,
                  ],
                  decoration: InputDecoration(
                    labelText: 'Password',
                    helperText: _existing ? null : 'At least 6 characters',
                  ),
                  onSubmitted: (_) => _submitEmail(),
                ),
                const SizedBox(height: Space.lg),
                FilledButton(
                  key: const Key('email-submit'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                  ),
                  onPressed: _busy ? null : _submitEmail,
                  child: _busy
                      ? const DiamondLoader(size: 22)
                      : Text(_existing ? 'Sign in' : 'Create account'),
                ),
                if (_existing)
                  TextButton(
                    onPressed: _busy ? null : _reset,
                    child: const Text('Forgot password?'),
                  ),
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => setState(() => _email = false),
                  child: const Text('Other ways to sign in'),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: Space.md),
                Text(
                  _error!,
                  style: CcType.callout.copyWith(color: c.warning),
                  textAlign: TextAlign.center,
                ),
              ],
              if (link && _existing && _email) ...[
                const SizedBox(height: Space.sm),
                Text(
                  'Signing in to another account leaves this guest session’s '
                  'data behind.',
                  style: CcType.caption.copyWith(color: c.inkMuted),
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ProviderButton extends StatelessWidget {
  const _ProviderButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.cc;
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.md),
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          foregroundColor: c.ink,
          side: BorderSide(color: c.line),
          shape: const RoundedRectangleBorder(borderRadius: Corners.mdAll),
        ),
        onPressed: onPressed,
        icon: Icon(icon, size: 24),
        label: Text(label),
      ),
    );
  }
}

/// "Continue with Google" per Google's sign-in branding guidelines: the
/// standard-colour "G" from Google's own button artwork, Roboto Medium, and
/// the light (white) or dark (#131314) button. In dark mode the G sits on a
/// white disc, as in Google's dark button; its size and colours never change.
class GoogleButton extends StatelessWidget {
  const GoogleButton({super.key, required this.onPressed});

  final VoidCallback? onPressed;

  static const _asset = 'assets/brand/google_g.svg';

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fill = dark ? const Color(0xFF131314) : Colors.white;
    final stroke = dark ? const Color(0xFF8E918F) : const Color(0xFF747775);
    final ink = dark ? const Color(0xFFE3E3E3) : const Color(0xFF1F1F1F);
    Widget g = SvgPicture.asset(_asset, width: 20, height: 20);
    if (dark) {
      g = Container(
        padding: const EdgeInsets.all(5),
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
        ),
        child: SvgPicture.asset(_asset, width: 18, height: 18),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.md),
      child: OutlinedButton(
        key: const Key('continue-google'),
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          backgroundColor: fill,
          foregroundColor: ink,
          disabledForegroundColor: ink.withValues(alpha: 0.38),
          side: BorderSide(color: stroke),
          shape: const RoundedRectangleBorder(borderRadius: Corners.mdAll),
          padding: const EdgeInsets.symmetric(horizontal: 16),
        ),
        onPressed: onPressed,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            ExcludeSemantics(child: g),
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                'Continue with Google',
                style: TextStyle(
                  fontFamily: 'Roboto',
                  fontWeight: FontWeight.w500,
                  fontSize: 16,
                  color: onPressed == null ? ink.withValues(alpha: 0.38) : ink,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
