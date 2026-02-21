import 'dart:async';
import 'package:flutter/material.dart';

/// Mixin that provides tiered cooldown functionality for resend buttons.
///
/// Cooldown tiers:
/// - 1st attempt: 20 seconds
/// - 2nd attempt: 30 seconds
/// - 3rd attempt: 60 seconds
/// - 4th+ attempts: 120 seconds (capped)
mixin ResendCooldownMixin<T extends StatefulWidget> on State<T> {
  Timer? _cooldownTimer;
  int _cooldownSeconds = 0;
  int _attemptCount = 0;

  static const List<int> _cooldownTiers = [20, 30, 60, 120];

  /// Whether the cooldown is currently active
  bool get isCooldownActive => _cooldownSeconds > 0;

  /// Remaining seconds in the cooldown
  int get cooldownSeconds => _cooldownSeconds;

  /// Returns the appropriate cooldown duration based on attempt count
  int _getCooldownDuration() {
    if (_attemptCount >= _cooldownTiers.length) {
      return _cooldownTiers.last;
    }
    return _cooldownTiers[_attemptCount];
  }

  /// Formats button text with countdown when active
  /// Example: "Resend Verification Email (45s)"
  String formatCooldownText(String baseText) {
    if (isCooldownActive) {
      return '$baseText (${_cooldownSeconds}s)';
    }
    return baseText;
  }

  /// Call after auto-send on screen load to start initial cooldown
  void initCooldown() {
    _startCooldown();
  }

  /// Wraps resend action and starts cooldown after execution
  Future<void> handleResend(Future<void> Function() action) async {
    if (isCooldownActive) return;

    await action();
    _startCooldown();
  }

  void _startCooldown() {
    final duration = _getCooldownDuration();
    _attemptCount++;

    setState(() {
      _cooldownSeconds = duration;
    });

    _cooldownTimer?.cancel();
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      setState(() {
        _cooldownSeconds--;
      });

      if (_cooldownSeconds <= 0) {
        timer.cancel();
      }
    });
  }

  /// Call in dispose() to cleanup the timer
  void disposeCooldown() {
    _cooldownTimer?.cancel();
  }
}
