import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:ticket_to_mr/app/app.dart';
import 'package:ticket_to_mr/features/auth/application/auth_controller.dart';
import 'package:ticket_to_mr/features/auth/application/providers.dart';
import 'package:ticket_to_mr/features/auth/data/biometric_service.dart';
import 'package:ticket_to_mr/features/auth/data/fake_auth_repository.dart';
import 'package:ticket_to_mr/features/auth/data/local_store.dart';
import 'package:ticket_to_mr/features/auth/domain/user.dart';

class Harness {
  Harness()
    : repo = FakeAuthRepository(delay: Duration.zero),
      store = MemoryLocalStore(),
      biometrics = FakeBiometricService();

  final FakeAuthRepository repo;
  final MemoryLocalStore store;
  final FakeBiometricService biometrics;

  List<Override> get overrides => [
    authRepositoryProvider.overrideWithValue(repo),
    localStoreProvider.overrideWithValue(store),
    biometricServiceProvider.overrideWithValue(biometrics),
  ];

  ProviderContainer container() {
    final c = ProviderContainer(overrides: overrides);
    addTearDown(c.dispose);
    return c;
  }

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(overrides: overrides, child: const App()),
    );
    await tester.pumpAndSettle();
  }

  /// Saves a login the way a previous run would have.
  Future<AuthSession> saveSession({bool signedInOnServer = true}) async {
    final session = signedInOnServer
        ? await repo.signIn('demo@example.com', 'password123')
        : const AuthSession(
            user: AuthUser(id: 'u-x', email: 'ghost@example.com'),
            token: 'fake-token-x',
          );
    await store.write(sessionKey, jsonEncode(session.toJson()));
    return session;
  }

  /// Types into the form field with this label.
  Future<void> enter(WidgetTester tester, String label, String text) async {
    await tester.enterText(find.widgetWithText(TextFormField, label), text);
  }
}
