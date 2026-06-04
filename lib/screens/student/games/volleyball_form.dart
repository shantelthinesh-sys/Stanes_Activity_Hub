import 'package:flutter/material.dart';
import '../../../services/games_service.dart';
import '../../../services/supabase_service.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/app_header.dart';
import '../../../widgets/common_widgets.dart';

class VolleyballFormScreen extends StatefulWidget {
  const VolleyballFormScreen({super.key});

  @override
  State<VolleyballFormScreen> createState() => _VolleyballFormScreenState();
}

class _VolleyballFormScreenState extends State<VolleyballFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _teamNameController = TextEditingController();
  final _captainNameController = TextEditingController();
  DateTime? _dateOfBirth;
  String? _gender;
  String? _division;
  String? _house;
  int? _players;
  bool _isLoading = false;

  @override
  void dispose() {
    _fullNameController.dispose();
    _teamNameController.dispose();
    _captainNameController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final current = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: current.subtract(const Duration(days: 365 * 14)),
      firstDate: DateTime(2004),
      lastDate: current,
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(
            primary: AppColors.primary,
            onPrimary: Colors.white,
            onSurface: AppColors.textPrimary,
          ),
        ),
        child: child!,
      ),
    );

    if (picked != null) {
      setState(() {
        _dateOfBirth = picked;
      });
    }
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Select Date of Birth';
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  Future<void> _submit() async {
    if (!GamesService.isStudentUser()) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Only students may submit registrations.'),
      ));
      return;
    }

    if (!_formKey.currentState!.validate()) return;
    if (_dateOfBirth == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Please choose your date of birth.'),
      ));
      return;
    }

    final studentId = SupabaseService.currentUser?.id;
    if (studentId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Unable to resolve student identity.'),
      ));
      return;
    }

    setState(() => _isLoading = true);

    try {
      await GamesService.submitRegistration(
        sportType: 'Volleyball',
        studentId: studentId,
        formData: {
          'full_name': _fullNameController.text.trim(),
          'date_of_birth': _dateOfBirth!.toIso8601String(),
          'gender': _gender,
          'division': _division,
          'house': _house,
          'team_name': _teamNameController.text.trim(),
          'number_of_players': _players,
          'captain_name': _captainNameController.text.trim(),
        },
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Registration Successful'),
        backgroundColor: AppColors.success,
      ));
      _resetForm();
      Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(error.toString()),
        backgroundColor: AppColors.error,
      ));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _resetForm() {
    _formKey.currentState?.reset();
    _fullNameController.clear();
    _teamNameController.clear();
    _captainNameController.clear();
    _dateOfBirth = null;
    _gender = null;
    _division = null;
    _house = null;
    _players = null;
  }

  @override
  Widget build(BuildContext context) {
    final bool isStudent = GamesService.isStudentUser();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            AppHeader(
              title: 'Volleyball Registration',
              subtitle: 'Enter your team roster and captain details.',
              leading: IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(
                  Icons.arrow_back_ios_new,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
                child: Form(
                  key: _formKey,
                  child: ListView(
                    physics: const BouncingScrollPhysics(),
                    children: [
                      const SizedBox(height: 2),
                      AppTextField(
                        label: 'Full Name',
                        controller: _fullNameController,
                        validator: (value) => _required(value, 'Full Name'),
                      ),
                      const SizedBox(height: 14),
                      _buildDateField(),
                      const SizedBox(height: 14),
                      _buildDropdown<String>(
                        value: _gender,
                        label: 'Gender',
                        items: const ['Male', 'Female', 'Other'],
                        onChanged: (value) => setState(() => _gender = value),
                      ),
                      const SizedBox(height: 14),
                      _buildDropdown<String>(
                        value: _division,
                        label: 'Division',
                        items: const [
                          'Under-14',
                          'Under-16',
                          'Under-18',
                          'Open',
                        ],
                        onChanged: (value) => setState(() => _division = value),
                      ),
                      const SizedBox(height: 14),
                      _buildDropdown<String>(
                        value: _house,
                        label: 'House',
                        items: const ['Red', 'Blue', 'Green', 'Yellow'],
                        onChanged: (value) => setState(() => _house = value),
                      ),
                      const SizedBox(height: 14),
                      AppTextField(
                        label: 'Team Name',
                        controller: _teamNameController,
                        validator: (value) => _required(value, 'Team Name'),
                      ),
                      const SizedBox(height: 14),
                      _buildDropdown<int>(
                        value: _players,
                        label: 'Number of Players',
                        items: List.generate(7, (index) => index + 6),
                        itemText: (value) => value.toString(),
                        onChanged: (value) => setState(() => _players = value),
                        validator: (value) {
                          if (value == null) {
                            return 'Please choose number of players';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      AppTextField(
                        label: 'Captain Name',
                        controller: _captainNameController,
                        validator: (value) => _required(value, 'Captain Name'),
                      ),
                      const SizedBox(height: 24),
                      PrimaryButton(
                        text: 'Submit Registration',
                        onPressed: isStudent && !_isLoading ? _submit : null,
                        isLoading: _isLoading,
                        color: AppColors.accent,
                        textColor: AppColors.primary,
                      ),
                      if (!isStudent) ...[
                        const SizedBox(height: 18),
                        const Text(
                          'Only Students may submit registrations for this module.',
                          style: TextStyle(color: AppColors.error),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDateField() {
    return GestureDetector(
      onTap: _selectDate,
      child: AbsorbPointer(
        child: TextFormField(
          decoration: InputDecoration(
            labelText: 'Date of Birth',
            hintText: _formatDate(_dateOfBirth),
            suffixIcon: const Icon(Icons.calendar_month),
          ),
          validator: (value) {
            if (_dateOfBirth == null) return 'Please select date of birth';
            return null;
          },
          readOnly: true,
        ),
      ),
    );
  }

  Widget _buildDropdown<T>({
    required T? value,
    required String label,
    required List<T> items,
    String Function(T)? itemText,
    required void Function(T?) onChanged,
    String? Function(T?)? validator,
  }) {
    return DropdownButtonFormField<T>(
      value: value,
      decoration: InputDecoration(labelText: label),
      items: items
          .map(
            (item) => DropdownMenuItem<T>(
              value: item,
              child: Text(itemText?.call(item) ?? item.toString()),
            ),
          )
          .toList(),
      onChanged: onChanged,
      validator: validator,
    );
  }

  String? _required(String? value, String label) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter $label';
    }
    return null;
  }
}
