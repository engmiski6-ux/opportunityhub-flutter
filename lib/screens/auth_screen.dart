import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../services/auth_service.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _register = false;
  bool _forgot = false;
  bool _showPassword = false;
  bool _busy = false;
  String _role = 'jobSeeker';
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_forgot) {
        await AuthService.instance.sendPasswordReset(_email.text);
        if (mounted) {
          setState(() => _forgot = false);
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('Password reset link sent to your email.')));
        }
      } else if (_register) {
        await AuthService.instance.register(
          name: _name.text,
          email: _email.text,
          password: _password.text,
          phone: _phone.text,
          role: _role,
        );
      } else {
        await AuthService.instance.signIn(_email.text, _password.text);
      }
    } catch (error) {
      if (mounted) setState(() => _error = _friendlyAuthError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _googleSignIn() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await AuthService.instance.signInWithGoogle();
    } catch (error) {
      if (mounted) setState(() => _error = _friendlyAuthError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _switchMode() => setState(() {
        _register = !_register;
        _forgot = false;
        _error = null;
      });

  @override
  Widget build(BuildContext context) => Scaffold(
        body: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 900;
            final form = _authForm(context);
            if (!wide) {
              return SafeArea(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: form,
                    ),
                  ),
                ),
              );
            }
            return Row(
              children: [
                const Expanded(flex: 5, child: _BrandPanel()),
                Expanded(
                  flex: 5,
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(32),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 470),
                        child: form,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      );

  Widget _authForm(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (MediaQuery.sizeOf(context).width < 900) ...[
                  const _BrandMark(),
                  const SizedBox(height: 20),
                ],
                Text(
                  _forgot
                      ? 'Reset Password'
                      : _register
                          ? 'Create Your Account'
                          : 'Welcome back',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -.4,
                      ),
                ),
                const SizedBox(height: 6),
                Text(
                  _forgot
                      ? 'Enter your email address to receive a reset link.'
                      : _register
                          ? 'Join OpportunityHub and grow your career.'
                          : 'Login to your account',
                  style: const TextStyle(color: Color(0xFF64748B), height: 1.5),
                ),
                const SizedBox(height: 24),
                if (_register && !_forgot) ...[
                  _field(
                    controller: _name,
                    label: 'Full Name',
                    icon: Icons.person_outline,
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Enter your full name'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  _roleSelector(),
                  const SizedBox(height: 12),
                  _field(
                    controller: _phone,
                    label: 'Phone Number',
                    icon: Icons.phone_outlined,
                    keyboardType: TextInputType.phone,
                  ),
                  const SizedBox(height: 12),
                ],
                _field(
                  controller: _email,
                  label: 'Email Address',
                  icon: Icons.mail_outline,
                  keyboardType: TextInputType.emailAddress,
                  validator: (value) => value == null ||
                          !RegExp(r'^[^@]+@[^@]+\.[^@]+$').hasMatch(value)
                      ? 'Enter a valid email address'
                      : null,
                ),
                if (!_forgot) ...[
                  const SizedBox(height: 12),
                  _field(
                    controller: _password,
                    label: 'Password',
                    icon: Icons.lock_outline,
                    obscureText: !_showPassword,
                    suffix: IconButton(
                      tooltip:
                          _showPassword ? 'Hide password' : 'Show password',
                      icon: Icon(_showPassword
                          ? Icons.visibility_off
                          : Icons.visibility),
                      onPressed: () =>
                          setState(() => _showPassword = !_showPassword),
                    ),
                    validator: (value) => value == null || value.length < 8
                        ? 'Use at least 8 characters'
                        : null,
                  ),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2563EB).withValues(alpha: .07),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(_error!,
                        style: const TextStyle(color: Color(0xFF0F172A))),
                  ),
                ],
                const SizedBox(height: 16),
                SizedBox(
                  height: 50,
                  child: FilledButton(
                    onPressed: _busy ? null : _submit,
                    child: _busy
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        : Text(_forgot
                            ? 'Send Reset Link'
                            : _register
                                ? 'Sign Up'
                                : 'Login'),
                  ),
                ),
                if (!_register && !_forgot) ...[
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => setState(() {
                        _forgot = true;
                        _error = null;
                      }),
                      child: const Text('Forgot Password?'),
                    ),
                  ),
                  const _OrDivider(),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _googleSignIn,
                    icon: const Icon(Icons.g_mobiledata, size: 26),
                    label: const Text('Continue with Google'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF0F172A),
                      side: const BorderSide(color: Color(0xFFE2E8F0)),
                      minimumSize: const Size.fromHeight(48),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () {
                    if (_forgot) {
                      setState(() {
                        _forgot = false;
                        _error = null;
                      });
                    } else {
                      _switchMode();
                    }
                  },
                  child: Text(_forgot
                      ? 'Back to Login'
                      : _register
                          ? 'Already have an account? Login'
                          : 'Don’t have an account? Sign Up'),
                ),
              ],
            ),
          ),
        ),
      );

  Widget _roleSelector() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('I am joining as',
              style: TextStyle(
                  color: Color(0xFF475569), fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final item in const [
                ('jobSeeker', 'Job Seeker'),
                ('employer', 'Employer'),
              ])
                ChoiceChip(
                  label: Text(item.$2),
                  selected: _role == item.$1,
                  onSelected: (_) => setState(() => _role = item.$1),
                ),
              const Tooltip(
                message: 'Administrator accounts are created by the platform.',
                child: Chip(
                  avatar: Icon(Icons.lock_outline, size: 16),
                  label: Text('Admin'),
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ],
          ),
        ],
      );

  Widget _field({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
    bool obscureText = false,
    Widget? suffix,
    String? Function(String?)? validator,
  }) =>
      TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        obscureText: obscureText,
        validator: validator,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          suffixIcon: suffix,
        ),
      );
}

class _BrandMark extends StatelessWidget {
  const _BrandMark();

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Container(
            height: 58,
            width: 58,
            decoration: BoxDecoration(
              color: const Color(0xFF2563EB),
              borderRadius: BorderRadius.circular(18),
            ),
            child:
                const Icon(Icons.work_outline, color: Colors.white, size: 30),
          ),
          const SizedBox(height: 10),
          const Text('OpportunityHub',
              style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A))),
          const Text('Find • Apply • Grow',
              style: TextStyle(color: Color(0xFF64748B))),
        ],
      );
}

class _BrandPanel extends StatelessWidget {
  const _BrandPanel();

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.all(20),
        padding: const EdgeInsets.all(48),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0B1D4A), Color(0xFF2563EB)],
          ),
        ),
        child: Stack(
          children: [
            const Positioned(
              bottom: 0,
              right: 0,
              child: Icon(Icons.location_city,
                  size: 210, color: Color(0x222563EB)),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  height: 68,
                  width: 68,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(Icons.work_outline,
                      color: Colors.white, size: 36),
                ),
                const SizedBox(height: 22),
                const Text('OpportunityHub',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 36,
                        fontWeight: FontWeight.w800)),
                const Text('Find • Apply • Grow',
                    style: TextStyle(color: Colors.white, fontSize: 18)),
                const SizedBox(height: 8),
                Text('Youth Career & Employment Platform',
                    style:
                        TextStyle(color: Colors.white.withValues(alpha: .78))),
                const SizedBox(height: 34),
                const _BrandFeature(
                    icon: Icons.explore_outlined,
                    label: 'Discover real career opportunities'),
                const SizedBox(height: 14),
                const _BrandFeature(
                    icon: Icons.description_outlined,
                    label: 'Build your profile and CV'),
                const SizedBox(height: 14),
                const _BrandFeature(
                    icon: Icons.trending_up,
                    label: 'Grow your future with confidence'),
              ],
            ),
          ],
        ),
      );
}

class _BrandFeature extends StatelessWidget {
  const _BrandFeature({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Icon(icon, color: Colors.white),
          const SizedBox(width: 12),
          Text(label, style: const TextStyle(color: Colors.white)),
        ],
      );
}

class _OrDivider extends StatelessWidget {
  const _OrDivider();

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.symmetric(vertical: 14),
        child: Row(
          children: [
            Expanded(child: Divider(color: Color(0xFFE2E8F0))),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: Text('OR', style: TextStyle(color: Color(0xFF64748B))),
            ),
            Expanded(child: Divider(color: Color(0xFFE2E8F0))),
          ],
        ),
      );
}

String _friendlyAuthError(Object error) {
  if (error is FirebaseAuthException) {
    switch (error.code) {
      case 'google-sign-in-cancelled':
      case 'popup-closed-by-user':
        return 'Google sign-in was cancelled. Try again when you are ready.';
      case 'google-sign-in-unsupported':
        return error.message ??
            'Google sign-in is not available on this platform.';
      case 'network-request-failed':
        return 'Check your internet connection and try again.';
      case 'operation-not-allowed':
        return 'Google sign-in is not enabled for this Firebase project.';
      case 'popup-blocked':
        return 'Allow sign-in popups in your browser and try again.';
      case 'account-exists-with-different-credential':
        return 'This email is already registered with another sign-in method.';
    }
  }
  final message = error.toString();
  if (message.contains('network-request-failed')) {
    return 'Check your internet connection and try again.';
  }
  if (message.contains('popup-blocked')) {
    return 'Allow sign-in popups and try again.';
  }
  return message.replaceFirst(RegExp(r'^Exception:\s*'), '');
}
