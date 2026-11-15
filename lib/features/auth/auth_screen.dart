import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:run_to_claim/core/theme/app_theme.dart';
import 'package:run_to_claim/data/models/login_request.dart';
import 'package:run_to_claim/data/models/register_request.dart';
import 'package:run_to_claim/data/api/api_client.dart';
import 'package:run_to_claim/data/services/auth_service.dart';
import 'package:run_to_claim/data/services/device_location_service.dart';
import 'package:run_to_claim/data/services/session_service.dart';
import 'package:run_to_claim/core/widgets/app_button.dart';
import 'package:run_to_claim/core/widgets/app_text_field.dart';
import 'package:run_to_claim/core/widgets/brand_header.dart';
import 'package:run_to_claim/core/widgets/state_views.dart';

enum AuthMode { login, register }

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.mode, this.authService});

  final AuthMode mode;
  final AuthService? authService;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _identifierController = TextEditingController();
  final _usernameController = TextEditingController();
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  late final AuthService _auth;

  bool _loading = false;
  bool _obscurePassword = true;
  String? _error;

  // Real-time username check state (Screen 3)
  Timer? _debounceTimer;
  bool _isCheckingUsername = false;
  bool? _isUsernameAvailable;
  String? _usernameMessage;

  bool get _isRegister => widget.mode == AuthMode.register;

  @override
  void initState() {
    super.initState();
    _auth = widget.authService ?? AuthService();
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _identifierController.dispose();
    _usernameController.dispose();
    _fullNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _onUsernameChanged(String value) {
    _debounceTimer?.cancel();
    final clean = value.trim();

    if (clean.length < 3) {
      setState(() {
        _isCheckingUsername = false;
        _isUsernameAvailable = null;
        _usernameMessage = null;
      });
      return;
    }

    setState(() {
      _isCheckingUsername = true;
      _usernameMessage = null;
    });

    _debounceTimer = Timer(const Duration(milliseconds: 350), () async {
      try {
        final res = await _auth.checkUsername(clean);
        if (mounted && _usernameController.text.trim() == clean) {
          setState(() {
            _isCheckingUsername = false;
            _isUsernameAvailable = res.available;
            _usernameMessage = res.message;
          });
        }
      } catch (_) {
        if (mounted) {
          setState(() {
            _isCheckingUsername = false;
            _isUsernameAvailable = null;
            _usernameMessage = null;
          });
        }
      }
    });
  }

  String? _validateUsername(String? value) {
    if (value == null || value.trim().isEmpty) return 'Enter a username.';
    final clean = value.trim();
    if (clean.length < 3) return 'Username must be at least 3 characters.';
    if (clean.length > 32) return 'Username cannot exceed 32 characters.';
    if (!RegExp(r'^[a-zA-Z0-9_.-]+$').hasMatch(clean)) {
      return 'Letters, numbers, and _ . - only.';
    }
    if (_isUsernameAvailable == false) {
      return 'This username is already taken.';
    }
    return null;
  }

  String? _validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) return 'Enter your email.';
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value.trim())) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) return 'Enter your password.';
    if (value.length < 6) {
      return 'Use at least 6 characters.';
    }
    return null;
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    if (_isRegister && _isUsernameAvailable == false) {
      setState(() => _error = 'Please pick an available username.');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      if (_isRegister) {
        final rawName = _fullNameController.text.trim();
        String firstName = rawName.isNotEmpty ? rawName : 'Runner';
        String? lastName;
        if (rawName.contains(' ')) {
          final parts = rawName.split(' ');
          firstName = parts.first;
          lastName = parts.sublist(1).join(' ');
        }

        await _auth.register(
          RegisterRequest(
            username: _usernameController.text.trim(),
            email: _emailController.text.trim().toLowerCase(),
            password: _passwordController.text,
            confirmPassword: _confirmPasswordController.text,
            firstName: firstName,
            lastName: lastName,
          ),
        );
      } else {
        final id = _identifierController.text.trim();
        await _auth.login(
          LoginRequest(
            username: id.contains('@') ? null : id,
            email: id.contains('@') ? id : null,
            password: _passwordController.text,
          ),
        );
      }

      if (_isRegister && !await _auth.isAuthenticated()) {
        // The register response's token is optional; fall back to logging in.
        if (!mounted) return;
        showAppSnackBar(context, 'Account created. Please log in.');
        Navigator.pushReplacementNamed(context, '/login');
        return;
      }
      // Login/register only return a token; load the runner's profile so the
      // rest of the app knows who is signed in.
      await SessionService.instance.refreshProfile();
      if (!mounted) return;
      TextInput.finishAutofillContext();
      if (_isRegister) {
        Navigator.pushReplacementNamed(context, '/profile-setup');
      } else {
        final locEnabled =
            await DeviceLocationService().hasLocationBeenEnabled();
        if (!mounted) return;
        Navigator.pushReplacementNamed(
          context,
          locEnabled ? '/home' : '/location-permission',
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _error = _isRegister ? e.userMessage : _loginError(e);
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = friendlyError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  static String _loginError(ApiException e) {
    if (e.isNotFound) return 'No account found with that username or email.';
    if (e.isUnauthorized) return 'Incorrect username/email or password.';
    return e.userMessage;
  }

  Widget _buildUsernameSuffix() {
    if (_isCheckingUsername) {
      return const Padding(
        padding: EdgeInsets.all(12),
        child: SizedBox(
          width: 18,
          height: 18,
          child:
              CircularProgressIndicator(strokeWidth: 2, color: AppTheme.navy),
        ),
      );
    }
    if (_isUsernameAvailable == true) {
      return const Icon(Icons.check_circle_rounded, color: Color(0xFF16794B));
    }
    if (_isUsernameAvailable == false) {
      return const Icon(Icons.cancel_rounded, color: Colors.redAccent);
    }
    return const SizedBox.shrink();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  BrandHeader(
                    eyebrow:
                        _isRegister ? 'Start your journey' : 'Welcome back',
                    title:
                        _isRegister ? 'Create your account.' : 'Ready to move?',
                    subtitle: _isRegister
                        ? 'Build your runner identity. Your next route starts here.'
                        : 'Sign in and get ready to claim your ground.',
                  ),
                  const SizedBox(height: 28),
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: AppTheme.border),
                    ),
                    child: AutofillGroup(
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (_isRegister) ...[
                              AppTextField(
                                controller: _usernameController,
                                autocorrect: false,
                                inputFormatters: const [
                                  LowerCaseTextFormatter(),
                                ],
                                label: 'Username',
                                hint: 'e.g. trailblazer',
                                enabled: !_loading,
                                maxLength: 32,
                                textInputAction: TextInputAction.next,
                                autofillHints: const [
                                  AutofillHints.newUsername
                                ],
                                validator: _validateUsername,
                                onChanged: _onUsernameChanged,
                                suffixIcon: _buildUsernameSuffix(),
                                helperText: _usernameMessage != null
                                    ? (_isUsernameAvailable == true
                                        ? '✓ $_usernameMessage'
                                        : '✗ $_usernameMessage')
                                    : '3 to 32 letters, numbers, _ . or -',
                              ),
                              const SizedBox(height: 16),
                              AppTextField(
                                controller: _fullNameController,
                                label: 'Full name (optional)',
                                hint: 'Alex Morgan',
                                enabled: !_loading,
                                maxLength: 60,
                                textCapitalization: TextCapitalization.words,
                                textInputAction: TextInputAction.next,
                                autofillHints: const [AutofillHints.name],
                              ),
                              const SizedBox(height: 16),
                              AppTextField(
                                controller: _emailController,
                                autocorrect: false,
                                inputFormatters: [
                                  FilteringTextInputFormatter.deny(
                                      RegExp(r'\s')),
                                ],
                                label: 'Email address',
                                hint: 'you@example.com',
                                enabled: !_loading,
                                keyboardType: TextInputType.emailAddress,
                                textInputAction: TextInputAction.next,
                                autofillHints: const [AutofillHints.email],
                                validator: _validateEmail,
                              ),
                            ] else ...[
                              AppTextField(
                                controller: _identifierController,
                                autocorrect: false,
                                label: 'Email or Username',
                                hint: 'runner@example.com or runner123',
                                enabled: !_loading,
                                keyboardType: TextInputType.emailAddress,
                                textInputAction: TextInputAction.next,
                                autofillHints: const [
                                  AutofillHints.username,
                                  AutofillHints.email,
                                ],
                                validator: (v) => v == null || v.trim().isEmpty
                                    ? 'Enter your email or username.'
                                    : null,
                              ),
                            ],
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _passwordController,
                              obscureText: _obscurePassword,
                              enabled: !_loading,
                              validator: _validatePassword,
                              autofillHints: [
                                _isRegister
                                    ? AutofillHints.newPassword
                                    : AutofillHints.password,
                              ],
                              textInputAction: _isRegister
                                  ? TextInputAction.next
                                  : TextInputAction.done,
                              onChanged: (_) {
                                // Keep the confirm field's match error in sync.
                                if (_isRegister &&
                                    _confirmPasswordController
                                        .text.isNotEmpty) {
                                  _formKey.currentState?.validate();
                                }
                              },
                              onFieldSubmitted: (_) =>
                                  _isRegister ? null : _submit(),
                              decoration: InputDecoration(
                                labelText: 'Password',
                                helperText: _isRegister
                                    ? 'At least 6 characters'
                                    : null,
                                suffixIcon: IconButton(
                                  tooltip: _obscurePassword
                                      ? 'Show password'
                                      : 'Hide password',
                                  onPressed: () => setState(
                                    () => _obscurePassword = !_obscurePassword,
                                  ),
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                  ),
                                ),
                              ),
                            ),
                            if (_isRegister) ...[
                              const SizedBox(height: 16),
                              AppTextField(
                                controller: _confirmPasswordController,
                                label: 'Confirm password',
                                obscureText: _obscurePassword,
                                enabled: !_loading,
                                textInputAction: TextInputAction.done,
                                autofillHints: const [
                                  AutofillHints.newPassword
                                ],
                                onFieldSubmitted: (_) => _submit(),
                                validator: (v) => v != _passwordController.text
                                    ? 'Passwords do not match.'
                                    : null,
                              ),
                            ],
                            if (_error != null) ...[
                              const SizedBox(height: 14),
                              InlineErrorBanner(message: _error!),
                            ],
                            const SizedBox(height: 22),
                            AppButton(
                              label: _isRegister ? 'Create account' : 'Log in',
                              loading: _loading,
                              onPressed: _submit,
                            ),
                            const SizedBox(height: 18),
                            Center(
                              child: Wrap(
                                alignment: WrapAlignment.center,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    _isRegister
                                        ? 'Already have an account? '
                                        : 'New to BASER? ',
                                    style: const TextStyle(
                                      color: AppTheme.muted,
                                      fontSize: 13,
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: _loading
                                        ? null
                                        : () => Navigator.pushReplacementNamed(
                                              context,
                                              _isRegister
                                                  ? '/login'
                                                  : '/register',
                                            ),
                                    style: TextButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 4),
                                      minimumSize: const Size(0, 36),
                                    ),
                                    child: Text(
                                      _isRegister ? 'Log in' : 'Create account',
                                      style: const TextStyle(
                                        color: AppTheme.navy,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Center(
                    child: Text(
                      'MOVE WITH PURPOSE. CLAIM YOUR BASE.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppTheme.muted,
                        fontSize: 10,
                        letterSpacing: 1.3,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
