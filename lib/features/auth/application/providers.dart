import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/biometric_service.dart';
import '../data/fake_auth_repository.dart';
import '../data/local_store.dart';
import '../domain/auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => FakeAuthRepository(),
);

final localStoreProvider = Provider<LocalStore>((ref) => SecureLocalStore());

final biometricServiceProvider = Provider<BiometricService>(
  (ref) => FakeBiometricService(),
);
