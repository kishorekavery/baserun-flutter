import 'dart:async';

import 'package:flutter/material.dart';
import 'package:run_to_claim/data/api/api_client.dart';
import 'package:run_to_claim/data/models/color_palette_item.dart';
import 'package:run_to_claim/data/models/full_user_profile_response.dart';
import 'package:run_to_claim/data/services/auth_service.dart';
import 'package:run_to_claim/data/services/preferences_service.dart';
import 'package:run_to_claim/data/services/session_service.dart';

enum UsernameStatus { idle, checking, available, taken }

/// The fields that wait for Save, in the form they're sent to the API.
class ProfileDraft {
  const ProfileDraft({
    required this.username,
    required this.firstName,
    required this.lastName,
    required this.city,
    required this.bio,
    required this.colorHex,
  });

  factory ProfileDraft.fromProfile(FullUserProfileResponse p) => ProfileDraft(
        username: p.username.trim(),
        firstName: p.firstName.trim(),
        lastName: (p.lastName ?? '').trim(),
        city: p.city.trim(),
        bio: (p.bio ?? '').trim(),
        colorHex: p.territoryColor.toUpperCase(),
      );

  final String username;
  final String firstName;
  final String lastName;
  final String city;
  final String bio;
  final String colorHex;

  @override
  bool operator ==(Object other) =>
      other is ProfileDraft &&
      username == other.username &&
      firstName == other.firstName &&
      lastName == other.lastName &&
      city == other.city &&
      bio == other.bio &&
      colorHex == other.colorHex;

  @override
  int get hashCode =>
      Object.hash(username, firstName, lastName, city, bio, colorHex);
}

/// Form state for Edit Profile: compares the current fields with the last
/// saved [ProfileDraft], so undoing an edit also clears the unsaved state.
///
/// Photos and preferences aren't here: both apply immediately.
class EditProfileController extends ChangeNotifier {
  EditProfileController({
    AuthService? authService,
    this.debounce = const Duration(milliseconds: 350),
  }) : _auth = authService ?? AuthService() {
    for (final field in [firstName, lastName, city, bio]) {
      field.addListener(notifyListeners);
    }
    username.addListener(_onUsernameEdited);
  }

  static const int bioLimit = 150;
  static const String usernameHint = '3 to 32 letters, numbers, _ . or -';
  static final RegExp _usernamePattern = RegExp(r'^[a-zA-Z0-9_.-]{3,32}$');

  final AuthService _auth;
  final Duration debounce;

  final username = TextEditingController();
  final firstName = TextEditingController();
  final lastName = TextEditingController();
  final city = TextEditingController();
  final bio = TextEditingController();

  FullUserProfileResponse? _profile;
  FullUserProfileResponse? get profile => _profile;

  ProfileDraft? _saved;
  String _colorHex = '#00E5FF';
  String get colorHex => _colorHex;

  List<ColorPaletteItem> _palette = ColorPaletteItem.defaults;
  List<ColorPaletteItem> get palette => _palette;

  bool _loading = true;
  bool get loading => _loading;
  String? _loadError;
  String? get loadError => _loadError;

  bool _saving = false;
  bool get saving => _saving;
  String? _saveError;
  String? get saveError => _saveError;

  Timer? _debounceTimer;
  String _lastUsername = '';
  UsernameStatus _usernameStatus = UsernameStatus.idle;
  UsernameStatus get usernameStatus => _usernameStatus;
  String? _usernameMessage;
  String? get usernameMessage => _usernameMessage;

  /// Set when the server rejects a username the live check had accepted.
  String? _usernameRejection;
  String? get usernameRejection => _usernameRejection;

  bool _disposed = false;

  ProfileDraft get _draft => ProfileDraft(
        username: username.text.trim(),
        firstName: firstName.text.trim(),
        lastName: lastName.text.trim(),
        city: city.text.trim(),
        bio: bio.text.trim(),
        colorHex: _colorHex,
      );

  bool get isDirty => _saved != null && _draft != _saved;

  bool get canSave =>
      isDirty &&
      !_saving &&
      _usernameStatus != UsernameStatus.checking &&
      _usernameStatus != UsernameStatus.taken;

  /// Name for the avatar's initials, updated as the runner types.
  String get displayName {
    final full = '${firstName.text} ${lastName.text}'.trim();
    return full.isNotEmpty ? full : username.text.trim();
  }

  bool isLocked(ColorPaletteItem item) {
    final hex = item.hex.toUpperCase();
    // A runner who already owns a premium color can always go back to it.
    return item.isPremium && hex != _colorHex && hex != _saved?.colorHex;
  }

  /// Non-null when [hex] is a premium color this runner can't pick, so the
  /// custom picker can't be used to get around the lock.
  String? premiumNameFor(String hex) {
    for (final item in _palette) {
      if (item.hex.toUpperCase() == hex.toUpperCase() && isLocked(item)) {
        return item.name;
      }
    }
    return null;
  }

  Future<void> load() async {
    _loading = true;
    _loadError = null;
    _notify();
    await PreferencesService.instance.load();
    unawaited(_loadPalette());
    try {
      _apply(SessionService.instance.user ?? await _auth.getProfile());
    } catch (e) {
      _loadError = friendlyError(e);
    }
    _loading = false;
    _notify();
  }

  Future<void> _loadPalette() async {
    try {
      final res = await _auth.getColorPalette();
      if (res.colors.isNotEmpty) {
        _palette = res.colors;
        _notify();
      }
    } catch (_) {
      // Keep the built-in palette.
    }
  }

  void _apply(FullUserProfileResponse profile) {
    final saved = ProfileDraft.fromProfile(profile);
    _profile = profile;
    _saved = saved;
    _lastUsername = saved.username;
    username.text = saved.username;
    firstName.text = saved.firstName;
    lastName.text = saved.lastName;
    city.text = saved.city;
    bio.text = saved.bio;
    if (saved.colorHex.isNotEmpty) _colorHex = saved.colorHex;
  }

  void selectColor(String hex) {
    final next = hex.toUpperCase();
    if (next == _colorHex) return;
    _colorHex = next;
    _notify();
  }

  void _onUsernameEdited() {
    // Also fires for cursor moves, which must not restart the check.
    final clean = username.text.trim();
    if (clean == _lastUsername) return;
    _lastUsername = clean;

    _debounceTimer?.cancel();
    _usernameRejection = null;
    _usernameMessage = null;

    // The server check is case-insensitive, so it would report the runner's
    // own name as taken if they only changed its case.
    final isCurrent = clean.toLowerCase() == _saved?.username.toLowerCase();
    if (isCurrent || !_usernamePattern.hasMatch(clean)) {
      _usernameStatus = UsernameStatus.idle;
      _notify();
      return;
    }

    _usernameStatus = UsernameStatus.checking;
    _notify();
    _debounceTimer = Timer(debounce, () => _checkUsername(clean));
  }

  Future<void> _checkUsername(String value) async {
    UsernameStatus status;
    String? message;
    try {
      final res = await _auth.checkUsername(value);
      status = res.available ? UsernameStatus.available : UsernameStatus.taken;
      message = res.message;
    } catch (_) {
      // Unknown isn't an error: the server still has the final say on Save.
      status = UsernameStatus.idle;
    }
    // A slower reply for text the runner has since changed is ignored.
    if (_disposed || username.text.trim() != value) return;
    _usernameStatus = status;
    _usernameMessage = message;
    _notify();
  }

  String? validateUsername(String? value) {
    final clean = value?.trim() ?? '';
    if (_usernameRejection != null) return _usernameRejection;
    if (_usernameStatus == UsernameStatus.taken) {
      return _usernameMessage?.isNotEmpty == true
          ? _usernameMessage
          : 'This username is already taken.';
    }
    if (clean.length < 3) return 'Use at least 3 characters.';
    if (clean.length > 32) return 'Cannot exceed 32 characters.';
    if (!_usernamePattern.hasMatch(clean)) {
      return 'Use letters, numbers, and _ . - only.';
    }
    return null;
  }

  String? validateFirstName(String? value) =>
      (value?.trim() ?? '').isEmpty ? 'Enter your name.' : null;

  String? validateBio(String? value) {
    final clean = value?.trim() ?? '';
    // Older bios can be longer than the limit; don't block unrelated edits.
    if (clean == _saved?.bio) return null;
    return clean.characters.length > bioLimit
        ? 'Keep your bio to $bioLimit characters.'
        : null;
  }

  /// Sends only what changed. Returns false on failure, leaving the runner's
  /// edits in place with [usernameRejection] or [saveError] set.
  Future<bool> save() async {
    final saved = _saved;
    if (saved == null || !canSave) return false;
    final draft = _draft;
    String? changed(String next, String previous) =>
        next == previous ? null : next;

    _saving = true;
    _saveError = null;
    _notify();
    try {
      await _auth.updateIdentity(
        username: changed(draft.username, saved.username),
        territoryColor: changed(draft.colorHex, saved.colorHex),
        firstName: changed(draft.firstName, saved.firstName),
        lastName: changed(draft.lastName, saved.lastName),
        city: changed(draft.city, saved.city),
        bio: changed(draft.bio, saved.bio),
      );
      _saved = draft;
      await SessionService.instance.refreshQuietly();
      return true;
    } catch (e) {
      final isUsernameError = e is ApiException &&
          !e.isNetworkError &&
          e.message.toLowerCase().contains('username');
      if (isUsernameError) {
        _usernameRejection = e.userMessage;
      } else {
        _saveError = friendlyError(e);
      }
      return false;
    } finally {
      _saving = false;
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _debounceTimer?.cancel();
    username.dispose();
    firstName.dispose();
    lastName.dispose();
    city.dispose();
    bio.dispose();
    super.dispose();
  }
}
