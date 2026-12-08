import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/auth_controller.dart';
import '../data/fake_auth_repository.dart';
import 'widgets.dart';

/// Profile, photo and delete account.
class AccountProfileScreen extends ConsumerStatefulWidget {
  const AccountProfileScreen({super.key});

  @override
  ConsumerState<AccountProfileScreen> createState() =>
      _AccountProfileScreenState();
}

class _AccountProfileScreenState extends ConsumerState<AccountProfileScreen> {
  late final TextEditingController _name;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(
      text: ref.read(authControllerProvider).user?.displayName ?? '',
    );
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action, {String? done}) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
      if (done != null && mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(done)));
      }
    } catch (e) {
      if (mounted) setState(() => _error = messageFor(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickPhoto() async {
    final index = await showModalBottomSheet<int>(
      context: context,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              for (var i = 0; i < avatarColors.length; i++)
                InkWell(
                  key: Key('avatar-$i'),
                  onTap: () => Navigator.pop(context, i),
                  child: Avatar(index: i, name: _name.text, radius: 28),
                ),
            ],
          ),
        ),
      ),
    );
    if (index == null) return;
    await _run(
      () => ref
          .read(authControllerProvider.notifier)
          .updateProfile(avatarIndex: index),
    );
  }

  Future<void> _delete() async {
    final auth = ref.read(authControllerProvider.notifier);
    await _run(auth.requestAccountDeletion);
    if (!mounted || _error != null) return;
    final code = await showDialog<String>(
      context: context,
      builder: (context) {
        final controller = TextEditingController();
        return AlertDialog(
          title: const Text('Delete account'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'We emailed you a code. Enter it to delete your account for good.',
              ),
              const Text(
                'Demo code: ${FakeAuthRepository.demoCode}',
                style: TextStyle(fontSize: 12),
              ),
              TextField(
                controller: controller,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Code'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, controller.text),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
    if (code == null || code.trim().isEmpty) return;
    // Success clears local data and the router moves to Sign In.
    await _run(() => auth.deleteAccount(code));
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).user;
    if (user == null) return const SizedBox.shrink();
    final shownName = user.displayName.isEmpty ? user.email : user.displayName;
    return Scaffold(
      appBar: AppBar(title: const Text('Account profile')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          if (_error != null) ...[
            ErrorBanner(_error!),
            const SizedBox(height: 12),
          ],
          Center(
            child: Avatar(index: user.avatarIndex, name: shownName, radius: 48),
          ),
          TextButton(
            onPressed: _busy ? null : _pickPhoto,
            child: const Text('Change photo'),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _name,
            decoration: const InputDecoration(
              labelText: 'Name',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          InputDecorator(
            decoration: const InputDecoration(
              labelText: 'Email',
              border: OutlineInputBorder(),
            ),
            child: Text(user.email),
          ),
          const SizedBox(height: 16),
          BusyButton(
            label: 'Save',
            busy: _busy,
            onPressed: () => _run(
              () => ref
                  .read(authControllerProvider.notifier)
                  .updateProfile(displayName: _name.text.trim()),
              done: 'Profile saved.',
            ),
          ),
          const SizedBox(height: 48),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: _busy ? null : _delete,
            child: const Text('Delete account'),
          ),
        ],
      ),
    );
  }
}
