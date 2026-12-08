import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/app_lock_controller.dart';
import '../application/auth_controller.dart';
import 'widgets.dart';

/// Shown first when biometric lock is on.
class AppLockScreen extends ConsumerStatefulWidget {
  const AppLockScreen({super.key});

  @override
  ConsumerState<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends ConsumerState<AppLockScreen> {
  bool _failed = false;

  Future<void> _unlock() async {
    final ok = await ref.read(appLockControllerProvider.notifier).unlock();
    if (!ok && mounted) setState(() => _failed = true);
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'App locked',
      children: [
        const Icon(Icons.lock_outline, size: 64),
        const SizedBox(height: 16),
        const Text(
          'Use Face ID or your fingerprint to open the app.',
          textAlign: TextAlign.center,
        ),
        if (_failed) ...[
          const SizedBox(height: 12),
          const ErrorBanner('Could not verify you. Try again.'),
        ],
        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: _unlock,
          icon: const Icon(Icons.fingerprint),
          label: const Text('Unlock'),
        ),
        TextButton(
          onPressed: () => ref.read(authControllerProvider.notifier).logout(),
          child: const Text('Sign out instead'),
        ),
      ],
    );
  }
}
