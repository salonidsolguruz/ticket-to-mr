import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../application/auth_controller.dart';
import 'widgets.dart';

/// Opened by the emailed link.
class VerifyEmailScreen extends ConsumerStatefulWidget {
  const VerifyEmailScreen({super.key, required this.token});

  final String token;

  @override
  ConsumerState<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends ConsumerState<VerifyEmailScreen> {
  late final Future<void> _verify;

  @override
  void initState() {
    super.initState();
    _verify = ref
        .read(authControllerProvider.notifier)
        .verifyEmail(widget.token);
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Verify email',
      children: [
        FutureBuilder<void>(
          future: _verify,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            final error = snapshot.error;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Icon(
                  error == null ? Icons.verified_outlined : Icons.error_outline,
                  size: 64,
                ),
                const SizedBox(height: 16),
                Text(
                  error == null
                      ? 'Your email is verified. You can sign in now.'
                      : messageFor(error),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: () => context.go(
                    ref.read(authControllerProvider).isAuthenticated
                        ? Routes.home
                        : Routes.signIn,
                  ),
                  child: Text(
                    ref.read(authControllerProvider).isAuthenticated
                        ? 'Continue'
                        : 'Go to Sign In',
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}
