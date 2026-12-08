/// Face ID / fingerprint check.
abstract class BiometricService {
  Future<bool> isAvailable();

  /// True if the user passed the check.
  Future<bool> authenticate(String reason);
}

/// Stand-in until `local_auth` and its native setup are added: always
/// available, always succeeds.
class FakeBiometricService implements BiometricService {
  FakeBiometricService({this.available = true, this.succeeds = true});

  bool available;
  bool succeeds;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<bool> authenticate(String reason) async => succeeds;
}
