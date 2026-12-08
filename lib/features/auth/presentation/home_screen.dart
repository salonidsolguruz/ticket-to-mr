import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../application/app_lock_controller.dart';
import '../application/auth_controller.dart';
import 'widgets.dart';

/// Placeholder Home: the signed-in user and links to the account screens.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeOffer());
  }

  /// After sign-in the app may offer Face ID / fingerprint, once.
  Future<void> _maybeOffer() async {
    if (!mounted || !ref.read(authControllerProvider).offerBiometric) return;
    final auth = ref.read(authControllerProvider.notifier);
    final lock = ref.read(appLockControllerProvider.notifier);
    await lock.markOffered();
    if (!mounted) return;
    final accept = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Use Face ID or fingerprint?'),
        content: const Text('Lock the app so only you can open it.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Not now'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Turn on'),
          ),
        ],
      ),
    );
    if (accept == true) await lock.setEnabled(true);
    auth.biometricOfferHandled();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).user;
    final lock = ref.watch(appLockControllerProvider);
    if (user == null) return const SizedBox.shrink();
    return Scaffold(
      appBar: AppBar(title: const Text('Home')),
      body: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Avatar(
                  index: user.avatarIndex,
                  name: user.displayName.isEmpty
                      ? user.email
                      : user.displayName,
                  radius: 40,
                ),
                const SizedBox(height: 12),
                if (user.displayName.isNotEmpty)
                  Text(
                    user.displayName,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                Text(user.email, key: const Key('home-email')),
              ],
            ),
          ),
          ListTile(
            leading: const Icon(Icons.person_outline),
            title: const Text('Account profile'),
            onTap: () => context.push(Routes.profile),
          ),
          ListTile(
            leading: const Icon(Icons.password),
            title: Text(
              user.hasPassword ? 'Change password' : 'Set a password',
            ),
            onTap: () => context.push(Routes.changePassword),
          ),
          ListTile(
            leading: const Icon(Icons.devices),
            title: const Text('Active devices'),
            onTap: () => context.push(Routes.devices),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.fingerprint),
            title: const Text('Face ID / fingerprint lock'),
            value: lock.enabled,
            onChanged: (v) async {
              final ok = await ref
                  .read(appLockControllerProvider.notifier)
                  .setEnabled(v);
              if (!ok && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Could not change the lock.')),
                );
              }
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Log out'),
            onTap: () => ref.read(authControllerProvider.notifier).logout(),
          ),
        ],
      ),
    );
  }
}
