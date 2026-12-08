import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import 'widgets.dart';

/// Shown after registering: the user is not logged in until they open the
/// emailed link.
class CheckEmailScreen extends StatelessWidget {
  const CheckEmailScreen({super.key, required this.email, required this.token});

  final String email;
  final String token;

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Check your email',
      children: [
        const Icon(Icons.mark_email_unread_outlined, size: 64),
        const SizedBox(height: 16),
        Text(
          'We sent a link to $email. Tap it to verify your email, then sign in.',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        OutlinedButton(
          // Demo stand-in for tapping the link in the email app.
          onPressed: () => context.go(
            Uri(
              path: Routes.verifyEmail,
              queryParameters: {'token': token},
            ).toString(),
          ),
          child: const Text('Demo: open the link from the email'),
        ),
        TextButton(
          onPressed: () => context.go(Routes.signIn),
          child: const Text('Back to Sign In'),
        ),
      ],
    );
  }
}
