import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user_model.dart';
import '../providers/gri_provider.dart';
import '../services/supabase_service.dart';
import '../utils/gri_colors.dart';

class AuthRegisterScreen extends StatefulWidget {
  const AuthRegisterScreen({super.key});

  @override
  State<AuthRegisterScreen> createState() => _AuthRegisterScreenState();
}

class _AuthRegisterScreenState extends State<AuthRegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _idController = TextEditingController();
  final _departmentController = TextEditingController();
  final _programmeOrDesignationController = TextEditingController();
  final _phoneController = TextEditingController();

  // Only non-privileged onboarding roles are selectable publicly;
  // Admin and COE Staff require administrator-approved role assignment.
  UserRole _selectedRole = UserRole.STUDENT;
  bool _obscurePassword = true;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _idController.dispose();
    _departmentController.dispose();
    _programmeOrDesignationController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _handleRegister() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final idNumber = _idController.text.trim();
    final department = _departmentController.text.trim();
    final extra = _programmeOrDesignationController.text.trim();
    final phone = _phoneController.text.trim();

    final provider = context.read<GriProvider>();

    try {
      if (SupabaseService.instance.isConfigured) {
        final response = await SupabaseService.instance.signUpWithEmailPassword(
          email: email,
          password: password,
          data: {
            'full_name': name,
            'requested_role': _selectedRole.name,
            'institutional_id': idNumber,
            'department': department,
            'programme_or_designation': extra,
            if (phone.isNotEmpty) 'phone': phone,
          },
        );
        if (response?.user == null) {
          setState(() {
            _errorMessage = 'Registration failed. Please try again.';
            _isLoading = false;
          });
          return;
        }
      }

      provider.registerUser(
        name: name,
        email: email,
        mobile: phone.isEmpty ? 'N/A' : phone,
        role: _selectedRole,
        department: department,
        idNumber: idNumber,
        programme: _selectedRole == UserRole.STUDENT ? extra : null,
        designation: _selectedRole == UserRole.FACULTY ? extra : null,
        researchArea: _selectedRole == UserRole.SCHOLAR ? extra : null,
      );

      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            SupabaseService.instance.isConfigured
                ? 'Registration submitted. Please verify your email and await institutional approval if applicable.'
                : 'Account registered in Offline Vault.',
          ),
        ),
      );
      Navigator.of(context).pop(true);
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Registration failed due to a network or server error.';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Institutional Registration'),
        backgroundColor: GriColors.forestPrimary,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_errorMessage != null) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.red.shade200),
                      ),
                      child: Text(
                        _errorMessage!,
                        style: TextStyle(color: Colors.red.shade800),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  DropdownButtonFormField<UserRole>(
                    isExpanded: true,
                    initialValue: _selectedRole,
                    decoration: const InputDecoration(
                      labelText: 'Registration Category',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: UserRole.STUDENT,
                        child: Text('Student'),
                      ),
                      DropdownMenuItem(
                        value: UserRole.SCHOLAR,
                        child: Text('Research Scholar'),
                      ),
                      DropdownMenuItem(
                        value: UserRole.FACULTY,
                        child: Text('Faculty (Requires Admin Approval)'),
                      ),
                    ],
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedRole = val);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Full Name',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) =>
                        (v?.trim().isEmpty ?? true) ? 'Full name is required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Institutional Email',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) {
                      final email = v?.trim() ?? '';
                      if (email.isEmpty || !email.contains('@') || !email.contains('.')) {
                        return 'Enter a valid email address';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    decoration: InputDecoration(
                      labelText: 'Password',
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
                    validator: (v) {
                      final pass = v ?? '';
                      if (pass.length < 8) {
                        return 'Password must be at least 8 characters';
                      }
                      if (!RegExp(r'[A-Z]').hasMatch(pass) ||
                          !RegExp(r'[0-9]').hasMatch(pass)) {
                        return 'Include at least 1 uppercase letter and 1 number';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _confirmPasswordController,
                    obscureText: _obscurePassword,
                    decoration: const InputDecoration(
                      labelText: 'Confirm Password',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => v != _passwordController.text
                        ? 'Passwords do not match'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _idController,
                    decoration: InputDecoration(
                      labelText: _selectedRole == UserRole.FACULTY
                          ? 'Staff ID'
                          : 'Student / Scholar Roll No',
                      border: const OutlineInputBorder(),
                    ),
                    validator: (v) =>
                        (v?.trim().isEmpty ?? true) ? 'ID is required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _departmentController,
                    decoration: const InputDecoration(
                      labelText: 'Department',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) =>
                        (v?.trim().isEmpty ?? true) ? 'Department is required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _programmeOrDesignationController,
                    decoration: InputDecoration(
                      labelText: _selectedRole == UserRole.FACULTY
                          ? 'Designation'
                          : _selectedRole == UserRole.SCHOLAR
                              ? 'Research Area'
                              : 'Programme (e.g. M.C.A.)',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Phone Number (Optional)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: _isLoading ? null : _handleRegister,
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
                        : const Text('Register Account'),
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
