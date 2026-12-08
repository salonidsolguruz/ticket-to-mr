import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'providers.dart';

class AppLockState {
  const AppLockState({this.enabled = false, this.locked = false});

  /// The user turned biometric lock on.
  final bool enabled;

  /// The lock screen must be passed before Home opens.
  final bool locked;

  AppLockState copyWith({bool? enabled, bool? locked}) => AppLockState(
    enabled: enabled ?? this.enabled,
    locked: locked ?? this.locked,
  );
}

const lockEnabledKey = 'biometric_lock';
const lockOfferedKey = 'biometric_offered';

final appLockControllerProvider =
    NotifierProvider<AppLockController, AppLockState>(AppLockController.new);

class AppLockController extends Notifier<AppLockState> {
  @override
  AppLockState build() => const AppLockState();

  /// Reads the saved setting at app start; the lock screen shows first when on.
  Future<void> loadAtStart() async {
    final enabled = await ref.read(localStoreProvider).read(lockEnabledKey);
    final on = enabled == 'true';
    state = AppLockState(enabled: on, locked: on);
  }

  /// Passes the lock screen. Returns false if the check failed or was cancelled.
  Future<bool> unlock() async {
    final ok = await ref
        .read(biometricServiceProvider)
        .authenticate('Unlock the app');
    if (ok) state = state.copyWith(locked: false);
    return ok;
  }

  /// Turns the lock on (after a successful check) or off.
  Future<bool> setEnabled(bool value) async {
    final bio = ref.read(biometricServiceProvider);
    if (value) {
      if (!await bio.isAvailable()) return false;
      if (!await bio.authenticate('Turn on app lock')) return false;
    }
    await ref
        .read(localStoreProvider)
        .write(lockEnabledKey, value ? 'true' : 'false');
    state = state.copyWith(enabled: value);
    return true;
  }

  /// True once: biometrics exist, lock is off, and we never asked before.
  Future<bool> shouldOffer() async {
    if (state.enabled) return false;
    final store = ref.read(localStoreProvider);
    if (await store.read(lockOfferedKey) != null) return false;
    return ref.read(biometricServiceProvider).isAvailable();
  }

  Future<void> markOffered() =>
      ref.read(localStoreProvider).write(lockOfferedKey, 'true');

  /// Called on logout, after local data was wiped.
  void reset() => state = const AppLockState();
}
