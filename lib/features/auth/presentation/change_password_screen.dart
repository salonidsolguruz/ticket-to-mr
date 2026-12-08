import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../application/auth_controller.dart';
import 'validators.dart';
import 'widgets.dart';

/// Change password. Accounts made with Google, Apple or Facebook have none
/// yet, so they only choose a first one.
class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() =>
      _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit(bool hasPassword) async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(authControllerProvider.notifier)
          .changePassword(
            currentPassword: hasPassword ? _current.text : null,
            newPassword: _password.text,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Password saved.')));
      context.pop();
    } catch (e) {
      if (mounted) setState(() => _error = messageFor(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasPassword =
        ref.watch(authControllerProvider).user?.hasPassword ?? true;
    return AuthScaffold(
      title: hasPassword ? 'Change password' : 'Set a password',
      showBack: true,
      children: [
        if (!hasPassword) ...[
          const Text(
            'You signed in with a provider. Set a password to also sign in with your email.',
          ),
          const SizedBox(height: 16),
        ],
        Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_error != null) ...[
                ErrorBanner(_error!),
                const SizedBox(height: 12),
              ],
              if (hasPassword) ...[
                PasswordField(
                  controller: _current,
                  label: 'Current password',
                  validator: (v) =>
                      (v ?? '').isEmpty ? 'Enter your current password' : null,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: 16),
              ],
              PasswordField(
                controller: _password,
                label: 'New password',
                validator: validatePassword,
                textInputAction: TextInputAction.done,
              ),
              const SizedBox(height: 24),
              BusyButton(
                label: 'Save password',
                busy: _busy,
                onPressed: () => _submit(hasPassword),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
