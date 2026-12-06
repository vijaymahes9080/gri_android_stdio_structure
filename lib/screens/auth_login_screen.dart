import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../main.dart';
import '../providers/gri_provider.dart';
import '../services/supabase_service.dart';
import '../utils/gri_colors.dart';
import 'auth_forgot_password_screen.dart';
import 'auth_register_screen.dart';

class AuthLoginScreen extends StatefulWidget {
  const AuthLoginScreen({super.key, this.onAuthenticated});

  final VoidCallback? onAuthenticated;

  @override
  State<AuthLoginScreen> createState() => _AuthLoginScreenState();
}

class _AuthLoginScreenState extends State<AuthLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final provider = context.read<GriProvider>();

    try {
      if (SupabaseService.instance.isConfigured) {
        final response = await SupabaseService.instance.signInWithEmailPassword(
          email: email,
          password: password,
        );
        if (response?.user == null) {
          setState(() {
            _errorMessage = 'Sign-in failed. Please verify your credentials.';
            _isLoading = false;
          });
          return;
        }
        await provider.syncFromSupabaseAuthUser(response!.user!);
      } else {
        final matched = provider.signInOfflineByEmail(email);
        if (!matched) {
          setState(() {
            _errorMessage =
                'Offline Vault: No matching institutional account for "$email". Use Demo Sign-In or Register.';
            _isLoading = false;
          });
          return;
        }
      }

      if (!mounted) return;
      setState(() => _isLoading = false);
      _finishAuthentication();
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage =
            'Unable to reach authentication service. Check your network connection.';
        _isLoading = false;
      });
    }
  }

  /// Leaves the sign-in screen after a verified session exists. When the
  /// screen was opened as a route (e.g. after sign-out) it simply pops; when it
  /// is the root of the app it enters the institutional workspace directly.
  void _finishAuthentication() {
    if (widget.onAuthenticated != null) {
      widget.onAuthenticated!();
      return;
    }
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop(true);
      return;
    }
    navigator.pushReplacement(
      MaterialPageRoute(builder: (_) => const MainScaffold()),
    );
  }

  void _continueDemoMode() {
    context.read<GriProvider>().continueOfflineDemo();
    _finishAuthentication();
  }

  Future<void> _openRegistration() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const AuthRegisterScreen()),
    );
    if (!mounted) return;
    // Registration signs the new account in; continue straight to the app.
    if (context.read<GriProvider>().isAuthenticated) {
      _finishAuthentication();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isCloud = SupabaseService.instance.isConfigured;

    return Scaffold(
      appBar: AppBar(
        title: const Text('GRI Portal Sign In'),
        backgroundColor: GriColors.forestPrimary,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(
                    Icons.account_balance,
                    size: 56,
                    color: GriColors.forestPrimary,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'The Gandhigram Rural Institute',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: GriColors.forestPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isCloud
                        ? 'Sign in with your institutional Supabase account'
                        : 'Offline-Vault Mode (Cloud keys not configured)',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey.shade700,
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (_errorMessage != null) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.red.shade200),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.error_outline, color: Colors.red.shade700),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _errorMessage!,
                              style: TextStyle(color: Colors.red.shade800),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    decoration: const InputDecoration(
                      labelText: 'Institutional Email',
                      prefixIcon: Icon(Icons.email_outlined),
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      final v = value?.trim() ?? '';
                      if (v.isEmpty) return 'Email is required';
                      if (!v.contains('@') || !v.contains('.')) {
                        return 'Enter a valid email address';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    autofillHints: const [AutofillHints.password],
                    decoration: InputDecoration(
                      labelText: 'Password',
                      prefixIcon: const Icon(Icons.lock_outline),
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_off
                              : Icons.visibility,
                        ),
                        onPressed: () {
                          setState(() => _obscurePassword = !_obscurePassword);
                        },
                      ),
                    ),
                    validator: (value) {
                      if ((value ?? '').isEmpty) return 'Password is required';
                      if ((value ?? '').length < 6) {
                        return 'Password must be at least 6 characters';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _isLoading
                          ? null
                          : () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      const AuthForgotPasswordScreen(),
                                ),
                              );
                            },
                      child: const Text('Forgot Password?'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _isLoading ? null : _handleLogin,
                    style: FilledButton.styleFrom(
                      backgroundColor: GriColors.forestPrimary,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Sign In'),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: _isLoading ? null : _openRegistration,
                    child: const Text('Create Institutional Account'),
                  ),
                  if (!isCloud) ...[
                    const SizedBox(height: 12),
                    TextButton.icon(
                      onPressed: _continueDemoMode,
                      icon: const Icon(Icons.offline_bolt_outlined),
                      label: const Text('Continue in Offline Demo Mode'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
