import 'package:flutter/material.dart';
import '../../config/theme.dart';
import '../../models/department.dart';
import '../../services/api_service.dart';
import '../../services/auth_service.dart';
import '../../services/authority_management_service.dart';
import '../../widgets/gradient_button.dart';

/// Premium registration screen for CHARCHA.
/// Allows users to sign up as a citizen or authority with role selection.
class RegisterScreen extends StatefulWidget {
  final VoidCallback onRegister;
  final VoidCallback onLoginTap;

  const RegisterScreen({
    super.key,
    required this.onRegister,
    required this.onLoginTap,
  });

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _designationController = TextEditingController();
  final _wardController = TextEditingController();
  String _selectedRole = 'citizen';
  Department? _selectedDepartment;
  bool _obscurePassword = true;
  bool _isLoading = false;
  bool _acceptTerms = false;

  List<Department> _departments = [];
  bool _loadingDepartments = false;

  @override
  void initState() {
    super.initState();
    _loadDepartments();
  }

  Future<void> _loadDepartments() async {
    setState(() => _loadingDepartments = true);
    try {
      await AuthorityManagementService.instance.load(force: true);
      if (mounted) {
        setState(() {
          _departments = AuthorityManagementService.instance.departments;
          _loadingDepartments = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingDepartments = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _designationController.dispose();
    _wardController.dispose();
    super.dispose();
  }

  Future<void> _handleRegister() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_acceptTerms) {
      _showError('Please accept the terms to continue');
      return;
    }
    if (_selectedRole == 'authority' && _selectedDepartment == null) {
      _showError('Please select your department');
      return;
    }
    if (_selectedRole == 'authority' &&
        _designationController.text.trim().isEmpty) {
      _showError('Please enter your designation');
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Map UI role to backend role. Authority self-registration creates a
      // ward_officer account (entry-level authority).
      final backendRole =
          _selectedRole == 'authority' ? 'ward_officer' : 'citizen';

      await AuthService.instance.register(
        name: _nameController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text,
        role: backendRole,
        phone: _phoneController.text.trim(),
        department: _selectedRole == 'authority'
            ? _selectedDepartment?.name
            : null,
        designation: _selectedRole == 'authority'
            ? _designationController.text.trim()
            : null,
        ward: _selectedRole == 'authority' &&
                _wardController.text.trim().isNotEmpty
            ? _wardController.text.trim()
            : null,
      );

      if (mounted) {
        setState(() => _isLoading = false);
        widget.onRegister();
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        _showError(e.message);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        _showError('Registration failed. Please try again.');
      }
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppTheme.danger,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: widget.onLoginTap,
        ),
        title: const Text('Create Account'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header ──
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: AppTheme.primaryGradient,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.person_add_outlined,
                        size: 32, color: AppTheme.onPrimary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Join CHARCHA',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.onPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Be the change in your community',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppTheme.onPrimary.withValues(alpha: 0.9),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),

              // ── Role Selection ──
              _buildLabel('I am a'),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _roleCard(
                      role: 'citizen',
                      title: 'Citizen',
                      subtitle: 'Report & track issues',
                      icon: Icons.person_outline,
                      color: AppTheme.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _roleCard(
                      role: 'authority',
                      title: 'Authority',
                      subtitle: 'Resolve & manage',
                      icon: Icons.shield_outlined,
                      color: AppTheme.secondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // ── Name ──
              _buildLabel('Full Name'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  hintText: 'Enter your full name',
                  prefixIcon: Icon(Icons.person_outline),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter your name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // ── Email ──
              _buildLabel('Email Address'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  hintText: 'you@example.com',
                  prefixIcon: Icon(Icons.email_outlined),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter your email';
                  }
                  if (!value.contains('@')) {
                    return 'Please enter a valid email';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // ── Phone ──
              _buildLabel('Phone Number'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  hintText: '+91 98765 43210',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter your phone number';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // ── Department (authority only) ──
              if (_selectedRole == 'authority') ...[
                _buildLabel('Department'),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: _loadingDepartments ? null : _showDepartmentPicker,
                  child: AbsorbPointer(
                    child: TextFormField(
                      controller: TextEditingController(
                          text: _selectedDepartment?.name ?? ''),
                      decoration: InputDecoration(
                        hintText: _loadingDepartments
                            ? 'Loading departments…'
                            : 'Select your department',
                        prefixIcon: const Icon(Icons.business_outlined),
                        suffixIcon: const Icon(Icons.keyboard_arrow_down),
                        filled: true,
                        fillColor: _selectedDepartment != null
                            ? AppTheme.primary.withValues(alpha: 0.05)
                            : AppTheme.surfaceVariant,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // ── Designation (authority only) ──
                _buildLabel('Designation'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _designationController,
                  decoration: const InputDecoration(
                    hintText: 'e.g. Junior Engineer, Sanitary Inspector',
                    prefixIcon: Icon(Icons.badge_outlined),
                  ),
                  validator: (value) {
                    if (_selectedRole == 'authority' &&
                        (value == null || value.trim().isEmpty)) {
                      return 'Please enter your designation';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // ── Ward (authority only, optional) ──
                _buildLabel('Ward (Optional)'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _wardController,
                  decoration: const InputDecoration(
                    hintText: 'e.g. Hazratganj, Gomti Nagar',
                    prefixIcon: Icon(Icons.location_on_outlined),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // ── Password ──
              _buildLabel('Password'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                decoration: InputDecoration(
                  hintText: 'Create a strong password',
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                    ),
                    onPressed: () {
                      setState(() {
                        _obscurePassword = !_obscurePassword;
                      });
                    },
                  ),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter a password';
                  }
                  if (value.length < 6) {
                    return 'Password must be at least 6 characters';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),

              // ── Terms ──
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Checkbox(
                    value: _acceptTerms,
                    onChanged: (v) =>
                        setState(() => _acceptTerms = v ?? false),
                    activeColor: AppTheme.primary,
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text.rich(
                        TextSpan(
                          text: 'I agree to the ',
                          style: const TextStyle(
                              fontSize: 13, color: AppTheme.textSecondary),
                          children: [
                            TextSpan(
                              text: 'Terms of Service',
                              style: TextStyle(
                                color: AppTheme.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const TextSpan(text: ' and '),
                            TextSpan(
                              text: 'Privacy Policy',
                              style: TextStyle(
                                color: AppTheme.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // ── Register button ──
              GradientButton(
                label: 'Create Account',
                icon: Icons.person_add,
                isLoading: _isLoading,
                onPressed: _handleRegister,
              ),
              const SizedBox(height: 20),

              // ── Login link ──
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    'Already have an account? ',
                    style: TextStyle(color: AppTheme.textSecondary),
                  ),
                  GestureDetector(
                    onTap: widget.onLoginTap,
                    child: const Text(
                      'Sign In',
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: AppTheme.textPrimary,
      ),
    );
  }

  Widget _roleCard({
    required String role,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
  }) {
    final isSelected = _selectedRole == role;
    return GestureDetector(
      onTap: () {
        if (role == 'authority') {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Authority onboarding is currently invite-only. Please contact your system administrator for access.'),
              backgroundColor: AppTheme.danger,
              behavior: SnackBarBehavior.floating,
            ),
          );
          return;
        }
        setState(() => _selectedRole = role);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? color : color.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? color : color.withValues(alpha: 0.2),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(icon, size: 28, color: isSelected ? Colors.white : color),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: isSelected ? Colors.white : color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 11,
                color: isSelected
                    ? Colors.white.withValues(alpha: 0.85)
                    : AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showDepartmentPicker() {
    if (_departments.isEmpty) {
      _showError('No departments available. Please try again later.');
      return;
    }
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Text(
                      'Select Department',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              ..._departments.map((dept) {
                final isSelected = _selectedDepartment?.id == dept.id;
                return ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.business_outlined,
                        color: AppTheme.textPrimary, size: 20),
                  ),
                  title: Text(dept.name),
                  subtitle: dept.responsibilityArea.isNotEmpty
                      ? Text(
                          dept.responsibilityArea,
                          style: const TextStyle(fontSize: 12),
                        )
                      : null,
                  trailing: isSelected
                      ? const Icon(Icons.check_circle,
                          color: AppTheme.textPrimary)
                      : null,
                  onTap: () {
                    setState(() => _selectedDepartment = dept);
                    Navigator.pop(context);
                  },
                );
              }),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }
}
