import 'auth_exceptions.dart';
import 'user.dart';

enum SocialProvider {
  google('Google'),
  apple('Apple'),
  facebook('Facebook');

  const SocialProvider(this.label);
  final String label;
}

/// The account a user picked in a provider's window.
class SocialAccount {
  const SocialAccount({required this.email, required this.name});

  final String email;
  final String name;
}

/// What the app needs from the server. [FakeAuthRepository] implements it in
/// memory until the real API contract exists.
///
/// Methods throw [AuthFailure] (or a subclass) with a user-facing message.
abstract class AuthRepository {
  Future<AuthSession> signIn(String email, String password);

  /// Creates an unverified account and "emails" a link. Returns the link's
  /// token so the demo UI can open it. The user is not logged in.
  Future<String> register(String email, String password);

  Future<void> verifyEmail(String token);

  /// Logs in with a provider account, creating the account if it is new.
  Future<AuthSession> signInWithSocial(
    SocialProvider provider,
    SocialAccount account,
  );

  /// Emails a reset code. Completes the same way for unknown emails.
  Future<void> requestPasswordReset(String email);

  Future<void> resetPassword(String email, String code, String newPassword);

  /// Checks a saved login. Throws [SessionRejectedFailure] if the server no
  /// longer accepts it, or [UnreachableFailure] if it cannot be asked.
  Future<AuthUser> validateSession(AuthSession session);

  /// [currentPassword] is required only when the account already has one.
  Future<void> changePassword(
    String token, {
    String? currentPassword,
    required String newPassword,
  });

  Future<AuthUser> updateProfile(
    String token, {
    String? displayName,
    int? avatarIndex,
  });

  Future<List<DeviceSession>> devices(String token);

  Future<void> signOutDevice(String token, String deviceId);

  /// Emails a code that [deleteAccount] needs.
  Future<void> requestAccountDeletion(String token);

  Future<void> deleteAccount(String token, String code);

  Future<void> signOut(String token);
}
