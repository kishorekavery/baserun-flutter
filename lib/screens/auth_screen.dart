import 'dart:async';
import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../models/enums.dart';
import '../models/login_request.dart';
import '../models/register_request.dart';
import '../models/social_login_request.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../widgets/app_button.dart';
import '../widgets/app_text_field.dart';
import '../widgets/brand_header.dart';

enum AuthMode { login, register }

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.mode});

  final AuthMode mode;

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
  final _auth = AuthService();

  bool _loading = false;
  bool _socialLoading = false;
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
    if (!_isRegister) {
      _identifierController.text = 'speedy_alex';
      _passwordController.text = 'Runner123!';
    } else {
      _usernameController.text = 'speedy_alex';
      _fullNameController.text = 'Alex Morgan';
      _emailController.text = 'alex.runner@example.com';
      _passwordController.text = 'Runner123!';
      _confirmPasswordController.text = 'Runner123!';
    }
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
    if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(clean)) {
      return 'Letters, numbers, and underscores only.';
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
            email: _emailController.text.trim(),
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

      if (!mounted) return;
      Navigator.pushReplacementNamed(context, '/profile-setup');
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'Could not reach server. Check the API URL and backend.';
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _handleSocialLogin(String provider) async {
    FocusScope.of(context).unfocus();
    setState(() {
      _socialLoading = true;
      _error = null;
    });

    try {
      // Screen 2: Social Login (Google or Apple)
      final dummyToken = 'oauth_${provider}_${DateTime.now().millisecondsSinceEpoch}';
      final dummyEmail = 'runner_${provider}_${DateTime.now().millisecondsSinceEpoch % 10000}@$provider.com';
      final dummyName = provider == 'google' ? 'Google Runner' : 'Apple Runner';

      await _auth.socialLogin(
        SocialLoginRequest(
          provider: provider == 'google' ? SocialProvider.google : SocialProvider.apple,
          token: dummyToken,
          email: dummyEmail,
          name: dummyName,
        ),
      );

      if (!mounted) return;
      Navigator.pushReplacementNamed(context, '/profile-setup');
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Social authentication failed. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _socialLoading = false);
    }
  }

  Widget _buildUsernameSuffix() {
    if (_isCheckingUsername) {
      return const Padding(
        padding: EdgeInsets.all(12),
        child: SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.navy),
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
                    eyebrow: _isRegister ? 'Start your journey' : 'Welcome back',
                    title: _isRegister ? 'Create your account.' : 'Ready to move?',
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
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (_isRegister) ...[
                            // Screen 3: Username with real-time availability check
                            AppTextField(
                              controller: _usernameController,
                              label: 'Username',
                              hint: 'e.g. trailblazer',
                              textInputAction: TextInputAction.next,
                              validator: _validateUsername,
                              onChanged: _onUsernameChanged,
                              suffixIcon: _buildUsernameSuffix(),
                              helperText: _usernameMessage != null
                                  ? (_isUsernameAvailable == true
                                      ? '✓ $_usernameMessage'
                                      : '✗ $_usernameMessage')
                                  : '3 to 32 letters, numbers, or underscores',
                            ),
                            const SizedBox(height: 16),
                            AppTextField(
                              controller: _fullNameController,
                              label: 'Full name (optional)',
                              hint: 'Alex Morgan',
                              textCapitalization: TextCapitalization.words,
                              textInputAction: TextInputAction.next,
                            ),
                            const SizedBox(height: 16),
                            AppTextField(
                              controller: _emailController,
                              label: 'Email address',
                              hint: 'you@example.com',
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              validator: _validateEmail,
                            ),
                          ] else ...[
                            // Screen 2: Login Identifier (Email or Username)
                            AppTextField(
                              controller: _identifierController,
                              label: 'Email or Username',
                              hint: 'runner@example.com or runner123',
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              validator: (v) => v == null || v.trim().isEmpty
                                  ? 'Enter your email or username.'
                                  : null,
                            ),
                          ],
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _passwordController,
                            obscureText: _obscurePassword,
                            validator: _validatePassword,
                            textInputAction: _isRegister
                                ? TextInputAction.next
                                : TextInputAction.done,
                            onFieldSubmitted: (_) => _isRegister ? null : _submit(),
                            decoration: InputDecoration(
                              labelText: 'Password',
                              helperText: _isRegister ? 'At least 6 characters' : null,
                              suffixIcon: IconButton(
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
                              obscureText: true,
                              textInputAction: TextInputAction.done,
                              onChanged: (_) => setState(() {}),
                              validator: (v) => v != _passwordController.text
                                  ? 'Passwords do not match.'
                                  : null,
                            ),
                          ],
                          if (_error != null) ...[
                            const SizedBox(height: 14),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.red.shade50,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: Colors.red.shade200),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.error_outline,
                                    color: Colors.redAccent,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _error!,
                                      style: const TextStyle(
                                        color: Colors.redAccent,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 22),
                          AppButton(
                            label: _isRegister ? 'Create account' : 'Log in',
                            loading: _loading,
                            onPressed: _submit,
                          ),
                          if (!_isRegister) ...[
                            const SizedBox(height: 20),
                            const Row(
                              children: [
                                Expanded(child: Divider(color: AppTheme.border)),
                                Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 12),
                                  child: Text(
                                    'OR CONTINUE WITH',
                                    style: TextStyle(
                                      color: AppTheme.muted,
                                      fontSize: 11,
                                      letterSpacing: 1.1,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                Expanded(child: Divider(color: AppTheme.border)),
                              ],
                            ),
                            const SizedBox(height: 16),
                            // Screen 2: Social Login Buttons (Google & Apple)
                            OutlinedButton.icon(
                              onPressed: _socialLoading || _loading
                                  ? null
                                  : () => _handleSocialLogin('google'),
                              icon: const Icon(Icons.g_mobiledata, size: 28),
                              label: const Text('Continue with Google'),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(double.infinity, 50),
                                side: const BorderSide(color: AppTheme.border),
                                foregroundColor: AppTheme.navy,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            OutlinedButton.icon(
                              onPressed: _socialLoading || _loading
                                  ? null
                                  : () => _handleSocialLogin('apple'),
                              icon: const Icon(Icons.apple, size: 22),
                              label: const Text('Continue with Apple'),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(double.infinity, 50),
                                side: const BorderSide(color: AppTheme.border),
                                foregroundColor: AppTheme.navy,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 18),
                          Center(
                            child: Wrap(
                              alignment: WrapAlignment.center,
                              children: [
                                Text(
                                  _isRegister
                                      ? 'Already have an account? '
                                      : 'New to Run to Claim? ',
                                  style: const TextStyle(
                                    color: AppTheme.muted,
                                    fontSize: 13,
                                  ),
                                ),
                                GestureDetector(
                                  onTap: _loading || _socialLoading
                                      ? null
                                      : () => Navigator.pushReplacementNamed(
                                            context,
                                            _isRegister ? '/login' : '/register',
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
                  const SizedBox(height: 20),
                  const Center(
                    child: Text(
                      'MOVE WITH PURPOSE. CLAIM YOUR SPACE.',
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
