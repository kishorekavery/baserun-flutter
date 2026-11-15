import 'package:flutter/foundation.dart';
import 'package:run_to_claim/data/api/api_client.dart';
import 'package:run_to_claim/data/api/api_config.dart';
import 'package:run_to_claim/data/models/full_user_profile_response.dart';
import 'package:run_to_claim/data/services/auth_service.dart';
import 'package:run_to_claim/data/services/notification_center.dart';
import 'package:run_to_claim/data/services/users_service.dart';

/// Holds the signed-in runner for the whole app.
///
/// Login only returns a token, so the profile (and therefore the user id that
/// many endpoints take as `user_id` / `current_user_id`) is loaded from
/// `GET /users/me` after authenticating and whenever stats change.
class SessionService extends ChangeNotifier {
  SessionService._();
  static final SessionService instance = SessionService._();

  AuthService _auth = AuthService();
  UsersService _users = UsersService();

  FullUserProfileResponse? _user;
  FullUserProfileResponse? get user => _user;
  String? get userId => _user?.id.toString();
  bool get isSignedIn => _user != null;

  /// While a run is recording, an expired token must not tear down the run
  /// screen (and its unsaved GPS points); the run screen reports it instead.
  bool runInProgress = false;
  bool _signingOut = false;

  /// Whether the global 401 handler should redirect to login right now.
  bool get shouldRedirectOnExpiry => !runInProgress && !_signingOut;

  @visibleForTesting
  void configure({AuthService? auth, UsersService? users}) {
    if (auth != null) _auth = auth;
    if (users != null) _users = users;
  }

  @visibleForTesting
  void setUser(FullUserProfileResponse? user) {
    _user = user;
    notifyListeners();
  }

  /// Restores a persisted session. Returns true when the stored token is
  /// still accepted by the backend. Network failures keep the token so an
  /// offline launch doesn't log the runner out.
  Future<bool> restore() async {
    if (!await _auth.isAuthenticated()) return false;
    try {
      await refreshProfile();
      return true;
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        await _clearLocal();
        return false;
      }
      rethrow;
    }
  }

  Future<FullUserProfileResponse> refreshProfile() async {
    final profile = await _users.getCurrentUserProfile();
    _user = profile;
    notifyListeners();
    return profile;
  }

  /// Best-effort profile refresh used after runs/claims; never throws.
  Future<void> refreshQuietly() async {
    try {
      await refreshProfile();
    } catch (e) {
      debugPrint('SessionService: profile refresh failed: $e');
    }
  }

  Future<void> signOut() async {
    _signingOut = true;
    try {
      await _auth.logout();
    } finally {
      _signingOut = false;
    }
    _user = null;
    NotificationCenter.instance.stop();
    notifyListeners();
  }

  /// Clears the session without calling the backend (used on HTTP 401).
  Future<void> expire() => _clearLocal();

  Future<void> _clearLocal() async {
    NotificationCenter.instance.stop();
    await ApiConfig.clearToken();
    _user = null;
    notifyListeners();
  }
}
