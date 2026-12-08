import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/auth_controller.dart';
import '../domain/auth_repository.dart';
import 'widgets.dart';

/// Google / Apple / Facebook buttons. The provider "window" is a demo account
/// chooser until the real SDKs and their native setup are added; closing it
/// shows nothing.
class SocialSignInButtons extends ConsumerStatefulWidget {
  const SocialSignInButtons({super.key});

  @override
  ConsumerState<SocialSignInButtons> createState() =>
      _SocialSignInButtonsState();
}

class _SocialSignInButtonsState extends ConsumerState<SocialSignInButtons> {
  bool _busy = false;
  String? _error;

  static const _icons = {
    SocialProvider.google: Icons.g_mobiledata,
    SocialProvider.apple: Icons.apple,
    SocialProvider.facebook: Icons.facebook,
  };

  Future<void> _signIn(SocialProvider provider) async {
    final account = await showDialog<SocialAccount>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text('Continue with ${provider.label}'),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(
              context,
              SocialAccount(
                email: '${provider.name}.user@example.com',
                name: '${provider.label} User',
              ),
            ),
            child: Text(
              '${provider.label} User\n${provider.name}.user@example.com',
            ),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    // Closed the provider window: nothing is shown.
    if (account == null || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(authControllerProvider.notifier)
          .signInWithSocial(provider, account);
    } catch (e) {
      if (mounted) setState(() => _error = messageFor(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_error != null) ...[
          ErrorBanner(_error!),
          const SizedBox(height: 12),
        ],
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (final p in SocialProvider.values)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: IconButton.outlined(
                  tooltip: 'Continue with ${p.label}',
                  iconSize: 32,
                  onPressed: _busy ? null : () => _signIn(p),
                  icon: Icon(_icons[p]),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
