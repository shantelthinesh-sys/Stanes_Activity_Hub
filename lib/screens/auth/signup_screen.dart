import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../services/supabase_service.dart';
import 'login_screen.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _departmentCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  String _selectedRole = 'Student';
  String? _selectedClass;
  String? _selectedSection;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _isLoading = false;
  String? _errorMsg;

  static const List<String> _roles = ['Student', 'Faculty', 'Admin'];
  static const List<String> _studentClasses = [
    '1',
    '2',
    '3',
    '4',
    '5',
    '6',
    '7',
    '8',
    '9',
    '10',
    '11',
    '12'
  ];
  static const List<String> _studentSections = ['A', 'B', 'C', 'D', 'E', 'F'];

  bool get _isStudent => _selectedRole == 'Student';
  bool get _isFaculty => _selectedRole == 'Faculty';

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _departmentCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _signup() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isLoading = true;
      _errorMsg = null;
    });

    try {
      await SupabaseService.signUpUser(
        fullName: _nameCtrl.text.trim(),
        password: _passwordCtrl.text,
        role: _selectedRole.toLowerCase(),
        phoneNumber: _isStudent ? null : _phoneCtrl.text.trim(),
        className: _isStudent ? _selectedClass : null,
        section: _isStudent ? _selectedSection : null,
        department: _isFaculty ? _departmentCtrl.text.trim() : null,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Account created successfully! Please login.'),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (_) => false,
      );
    } catch (error) {
      setState(() {
        _errorMsg = error.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Widget _sectionLabel(String label) => Padding(
        padding: const EdgeInsets.only(bottom: 12, top: 8),
        child: Text(label,
            style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
                letterSpacing: 0.8)),
      );

  InputDecoration _dropdownDeco(String label, IconData icon) => InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: AppColors.primary),
        filled: true,
        fillColor: AppColors.surface,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFE5E7EB), width: 1.5)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.primary, width: 2)),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.primary, AppColors.primaryLight],
              ),
            ),
          ),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 12),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back_ios_new,
                        color: Colors.white),
                  ),
                  const SizedBox(height: 8),
                  const Text('Create Account',
                      style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          color: Colors.white)),
                  const SizedBox(height: 8),
                  const Text('Choose a role and complete the form.',
                      style: TextStyle(color: Colors.white70, fontSize: 15)),
                  const SizedBox(height: 28),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 24,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_errorMsg != null) ...[
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: AppColors.error.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Text(_errorMsg!,
                                  style: const TextStyle(
                                      color: AppColors.error, fontSize: 13)),
                            ),
                            const SizedBox(height: 18),
                          ],
                          _sectionLabel('SELECT ROLE'),
                          Row(
                            children: _roles.map((role) {
                              final selected = _selectedRole == role;
                              return Expanded(
                                child: GestureDetector(
                                  onTap: () => setState(() {
                                    _selectedRole = role;
                                    _selectedClass = null;
                                    _selectedSection = null;
                                    _errorMsg = null;
                                  }),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 200),
                                    margin: EdgeInsets.only(
                                        right: role != 'Admin' ? 8 : 0),
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 12),
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? AppColors.primary
                                          : AppColors.surface,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                          color: selected
                                              ? AppColors.primary
                                              : const Color(0xFFE5E7EB)),
                                    ),
                                    child: Text(role,
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                            color: selected
                                                ? Colors.white
                                                : AppColors.textSecondary,
                                            fontWeight: FontWeight.w600)),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 22),
                          AppTextField(
                            label: 'Full Name',
                            controller: _nameCtrl,
                            prefixIcon: const Icon(Icons.person_outline,
                                color: AppColors.primary),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Enter your full name';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          if (_isStudent) ...[
                            DropdownButtonFormField<String>(
                              decoration: _dropdownDeco('Class', Icons.book),
                              initialValue: _selectedClass,
                              items: _studentClasses
                                  .map((value) => DropdownMenuItem(
                                      value: value, child: Text(value)))
                                  .toList(),
                              onChanged: (value) => setState(() =>
                                  _selectedClass = value ?? _selectedClass),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Select your class';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                            DropdownButtonFormField<String>(
                              decoration:
                                  _dropdownDeco('Section', Icons.grid_view),
                              initialValue: _selectedSection,
                              items: _studentSections
                                  .map((value) => DropdownMenuItem(
                                      value: value, child: Text(value)))
                                  .toList(),
                              onChanged: (value) => setState(() =>
                                  _selectedSection = value ?? _selectedSection),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Choose a section';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                          ],
                          if (_isFaculty) ...[
                            AppTextField(
                              label: 'Phone Number',
                              controller: _phoneCtrl,
                              keyboardType: TextInputType.phone,
                              prefixIcon: const Icon(Icons.phone,
                                  color: AppColors.primary),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Enter your phone number';
                                }
                                if (value.trim().length < 10) {
                                  return 'Enter a valid phone number';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                            AppTextField(
                              label: 'Department',
                              controller: _departmentCtrl,
                              prefixIcon: const Icon(Icons.school,
                                  color: AppColors.primary),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Enter your department';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                          ],
                          if (!_isStudent && !_isFaculty) ...[
                            AppTextField(
                              label: 'Phone Number',
                              controller: _phoneCtrl,
                              keyboardType: TextInputType.phone,
                              prefixIcon: const Icon(Icons.phone,
                                  color: AppColors.primary),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Enter your phone number';
                                }
                                if (value.trim().length < 10) {
                                  return 'Enter a valid phone number';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                          ],
                          AppTextField(
                            label: 'Password',
                            controller: _passwordCtrl,
                            obscureText: _obscurePassword,
                            prefixIcon: const Icon(Icons.lock_outline,
                                color: AppColors.primary),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                color: AppColors.textSecondary,
                              ),
                              onPressed: () => setState(
                                  () => _obscurePassword = !_obscurePassword),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Enter a password';
                              }
                              if (value.length < 6) {
                                return 'Password must be at least 6 characters';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          AppTextField(
                            label: 'Confirm Password',
                            controller: _confirmCtrl,
                            obscureText: _obscureConfirm,
                            prefixIcon: const Icon(Icons.lock_outline,
                                color: AppColors.primary),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscureConfirm
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                color: AppColors.textSecondary,
                              ),
                              onPressed: () => setState(
                                  () => _obscureConfirm = !_obscureConfirm),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Confirm your password';
                              }
                              if (value != _passwordCtrl.text) {
                                return 'Passwords do not match';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 24),
                          PrimaryButton(
                            text: 'Create Account',
                            isLoading: _isLoading,
                            onPressed: _signup,
                          ),
                          const SizedBox(height: 12),
                          PrimaryButton(
                            text: 'Back to Login',
                            color: Colors.white,
                            textColor: AppColors.primary,
                            onPressed: () => Navigator.pop(context),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
