import 'package:flutter/material.dart';

import '../../../services/supabase_service.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/common_widgets.dart';
import '../../../widgets/app_header.dart';
import '../../../services/games_service.dart';

class GamesRegistrationScreen extends StatefulWidget {
  final String initialGame;
  const GamesRegistrationScreen({super.key, required this.initialGame});

  @override
  State<GamesRegistrationScreen> createState() =>
      _GamesRegistrationScreenState();
}

class _GamesRegistrationScreenState extends State<GamesRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameCtrl = TextEditingController();
  DateTime? _dob;

  String? _division;
  String? _gender;
  String? _house;
  String? _game;

  // dynamic fields
  final _teamNameCtrl = TextEditingController();
  String? _playerRole;
  String? _experienceLevel;
  String? _eventType;

  bool _isSubmitting = false;
  final bool _slotsFull = false; // placeholder for slot check if needed

  @override
  void initState() {
    super.initState();
    _game = widget.initialGame;
  }

  @override
  void dispose() {
    _fullNameCtrl.dispose();
    _teamNameCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDob() async {
    final now = DateTime.now();
    final initial = _dob ?? DateTime(now.year - 13, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 40),
      lastDate: now,
    );
    if (picked == null) return;
    setState(() => _dob = picked);
  }

  bool get _isFormReady {
    if (_fullNameCtrl.text.trim().isEmpty) return false;
    if (_dob == null) return false;
    if (_division == null ||
        _gender == null ||
        _house == null ||
        _game == null) {
      return false;
    }

    // game specific
    if (_game == 'Basketball' || _game == 'Volleyball') {
      if (_teamNameCtrl.text.trim().isEmpty) return false;
      if (_playerRole == null) return false;
    }
    if (_game == 'Chess') {
      if (_experienceLevel == null) return false;
    }
    if (_game == 'Table Tennis') {
      if (_eventType == null) return false;
      if (_eventType == 'Doubles' && _teamNameCtrl.text.trim().isEmpty) {
        // reuse teamName as partner field for doubles
        return false;
      }
    }
    return true;
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    final studentUser = SupabaseService.currentUser;
    if (studentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Please login again.'),
        backgroundColor: AppColors.error,
      ));
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final studentId = studentUser.id!;
      final formData = {
        'full_name': _fullNameCtrl.text.trim(),
        'date_of_birth': _dob!.toIso8601String(),
        // Backward compatibility for parts of the app that read `dob`
        'dob': _dob!.toIso8601String().split('T').first,
        'division': _division,
        'gender': _gender,
        'house': _house,
        'game': _game,
        'team_name': _teamNameCtrl.text.trim().isEmpty
            ? null
            : _teamNameCtrl.text.trim(),
        'player_role': _playerRole,
        'experience_level': _experienceLevel,
        'event_type': _eventType,
      };

      await GamesService.submitRegistration(
        sportType: _game!,
        formData: formData,
        studentId: studentId,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Registration Successful'),
        backgroundColor: AppColors.success,
      ));
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Error: $e'),
        backgroundColor: AppColors.error,
      ));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Widget _buildDateField() {
    return GestureDetector(
      onTap: _pickDob,
      child: AbsorbPointer(
        child: AppTextField(
          label: 'Date of Birth',
          controller: TextEditingController(
            text: _dob == null
                ? ''
                : '${_dob!.day.toString().padLeft(2, '0')}/${_dob!.month.toString().padLeft(2, '0')}/${_dob!.year}',
          ),
          prefixIcon: const Icon(Icons.calendar_today_outlined,
              color: AppColors.primary),
          validator: (v) => _dob == null ? 'Date of birth is required' : null,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            AppHeader(
              title: 'Games Registration',
              subtitle: 'Top Inter House Games Meet 2026-27',
              leading: IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back_ios_new,
                    color: Colors.white, size: 20),
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async {},
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
                  children: [
                    Card(
                      color: Colors.white,
                      elevation: 2,
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Student Details',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 10),
                              AppTextField(
                                label: 'Full Name',
                                controller: _fullNameCtrl,
                                prefixIcon: const Icon(Icons.person_outline,
                                    color: AppColors.primary),
                                validator: (v) => v == null || v.trim().isEmpty
                                    ? 'Full name is required'
                                    : null,
                              ),
                              const SizedBox(height: 14),
                              const Divider(height: 26),
                              const Text(
                                'Games Category',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 10),
                              DropdownButtonFormField<String>(
                                initialValue: _house,
                                decoration: InputDecoration(
                                  labelText: 'House',
                                  prefixIcon: const Icon(
                                      Icons.location_city_outlined,
                                      color: AppColors.primary),
                                  filled: true,
                                  fillColor: AppColors.surface,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: BorderSide.none,
                                  ),
                                ),
                                items: const [
                                  'Fritchley (Red)',
                                  'David (Yellow)',
                                  'Groves (Green)',
                                  'Stanes (Blue)'
                                ]
                                    .map((h) => DropdownMenuItem(
                                        value: h, child: Text(h)))
                                    .toList(),
                                onChanged: (v) => setState(() => _house = v),
                                validator: (v) =>
                                    v == null ? 'House is required' : null,
                              ),
                              const SizedBox(height: 14),
                              DropdownButtonFormField<String>(
                                initialValue: _game,
                                decoration: InputDecoration(
                                  labelText: 'Game',
                                  prefixIcon: const Icon(Icons.sports,
                                      color: AppColors.primary),
                                  filled: true,
                                  fillColor: AppColors.surface,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: BorderSide.none,
                                  ),
                                ),
                                items: const [
                                  'Basketball',
                                  'Volleyball',
                                  'Chess',
                                  'Table Tennis'
                                ]
                                    .map((g) => DropdownMenuItem(
                                        value: g, child: Text(g)))
                                    .toList(),
                                onChanged: (v) => setState(() => _game = v),
                                validator: (v) =>
                                    v == null ? 'Game is required' : null,
                              ),
                              const SizedBox(height: 14),

                              // Dynamic Fields
                              if (_game == 'Basketball' ||
                                  _game == 'Volleyball') ...[
                                AppTextField(
                                  label: 'Team Name',
                                  controller: _teamNameCtrl,
                                  prefixIcon: const Icon(Icons.group,
                                      color: AppColors.primary),
                                  validator: (v) =>
                                      v == null || v.trim().isEmpty
                                          ? 'Team Name is required'
                                          : null,
                                ),
                                const SizedBox(height: 12),
                                DropdownButtonFormField<String>(
                                  initialValue: _playerRole,
                                  decoration: InputDecoration(
                                    labelText: 'Player Role / Position',
                                    filled: true,
                                    fillColor: AppColors.surface,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14),
                                      borderSide: BorderSide.none,
                                    ),
                                  ),
                                  items: const [
                                    'Captain',
                                    'Forward',
                                    'Guard',
                                    'Center',
                                    'Defender'
                                  ]
                                      .map((r) => DropdownMenuItem(
                                          value: r, child: Text(r)))
                                      .toList(),
                                  onChanged: (v) =>
                                      setState(() => _playerRole = v),
                                  validator: (v) =>
                                      v == null ? 'Role is required' : null,
                                ),
                                const SizedBox(height: 6),
                                const Text(
                                  'Team size: Basketball 5–12 players, Volleyball 6–12 players',
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary),
                                ),
                                const SizedBox(height: 14),
                              ],

                              if (_game == 'Chess') ...[
                                DropdownButtonFormField<String>(
                                  initialValue: _experienceLevel,
                                  decoration: InputDecoration(
                                    labelText: 'Experience Level',
                                    filled: true,
                                    fillColor: AppColors.surface,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14),
                                      borderSide: BorderSide.none,
                                    ),
                                  ),
                                  items: const [
                                    'Beginner',
                                    'Intermediate',
                                    'Advanced'
                                  ]
                                      .map((e) => DropdownMenuItem(
                                          value: e, child: Text(e)))
                                      .toList(),
                                  onChanged: (v) =>
                                      setState(() => _experienceLevel = v),
                                  validator: (v) => v == null
                                      ? 'Experience is required'
                                      : null,
                                ),
                                const SizedBox(height: 14),
                              ],

                              if (_game == 'Table Tennis') ...[
                                DropdownButtonFormField<String>(
                                  initialValue: _eventType,
                                  decoration: InputDecoration(
                                    labelText: 'Event Type',
                                    filled: true,
                                    fillColor: AppColors.surface,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14),
                                      borderSide: BorderSide.none,
                                    ),
                                  ),
                                  items: const ['Singles', 'Doubles']
                                      .map((e) => DropdownMenuItem(
                                          value: e, child: Text(e)))
                                      .toList(),
                                  onChanged: (v) =>
                                      setState(() => _eventType = v),
                                  validator: (v) => v == null
                                      ? 'Event type is required'
                                      : null,
                                ),
                                const SizedBox(height: 12),
                                if (_eventType == 'Doubles') ...[
                                  AppTextField(
                                    label: 'Partner Name',
                                    controller: _teamNameCtrl,
                                    prefixIcon: const Icon(Icons.person,
                                        color: AppColors.primary),
                                    validator: (v) {
                                      if (_eventType == 'Doubles' &&
                                          (v == null || v.trim().isEmpty)) {
                                        return 'Partner name is required';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 14),
                                ]
                              ],

                              // --- NEW FIELDS INSERTED BELOW TEAM NAME / ROLE ---
                              const SizedBox(height: 16),
                              GestureDetector(
                                onTap: _pickDob,
                                child: AbsorbPointer(
                                  child: TextFormField(
                                    controller: TextEditingController(
                                      text: _dob == null
                                          ? ''
                                          : '${_dob!.day.toString().padLeft(2, '0')}/${_dob!.month.toString().padLeft(2, '0')}/${_dob!.year}',
                                    ),
                                    decoration: const InputDecoration(
                                      labelText: 'Date of Birth',
                                      prefixIcon:
                                          Icon(Icons.calendar_today_outlined),
                                      border:
                                          OutlineInputBorder(), // Required Border Style
                                    ),
                                    validator: (v) => _dob == null
                                        ? 'Date of birth is required'
                                        : null,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              DropdownButtonFormField<String>(
                                initialValue: _gender,
                                decoration: const InputDecoration(
                                  labelText: 'Gender',
                                  prefixIcon: Icon(Icons.transgender_outlined),
                                  border:
                                      OutlineInputBorder(), // Required Border Style
                                ),
                                items: const ['Boys', 'Girls']
                                    .map((g) => DropdownMenuItem(
                                        value: g, child: Text(g)))
                                    .toList(),
                                onChanged: (v) => setState(() => _gender = v),
                                validator: (v) =>
                                    v == null ? 'Gender is required' : null,
                              ),
                              const SizedBox(height: 16),
                              DropdownButtonFormField<String>(
                                initialValue: _division,
                                decoration: const InputDecoration(
                                  labelText: 'Division',
                                  prefixIcon: Icon(Icons.shield_outlined),
                                  border:
                                      OutlineInputBorder(), // Required Border Style
                                ),
                                items: const ['U12', 'U14', 'U17', 'U19']
                                    .map((d) => DropdownMenuItem(
                                        value: d, child: Text(d)))
                                    .toList(),
                                onChanged: (v) => setState(() => _division = v),
                                validator: (v) =>
                                    v == null ? 'Division is required' : null,
                              ),
                              const SizedBox(height: 16),

                              const SizedBox(height: 12),

                              AnimatedContainer(
                                duration: const Duration(milliseconds: 250),
                                padding: const EdgeInsets.all(14),
                                width: double.infinity,
                                decoration: BoxDecoration(
                                  color: _slotsFull
                                      ? AppColors.error.withValues(alpha: 0.10)
                                      : AppColors.success
                                          .withValues(alpha: 0.10),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: _slotsFull
                                        ? AppColors.error
                                            .withValues(alpha: 0.35)
                                        : AppColors.success
                                            .withValues(alpha: 0.35),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                        _slotsFull
                                            ? Icons.block
                                            : Icons.check_circle,
                                        color: _slotsFull
                                            ? AppColors.error
                                            : AppColors.success),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        _slotsFull
                                            ? 'Not Applicable - Slots Already Filled'
                                            : 'Slots Available',
                                        style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                            color: _slotsFull
                                                ? AppColors.error
                                                : AppColors.success),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(height: 18),
                              PrimaryButton(
                                text: 'Submit Registration',
                                isLoading: _isSubmitting,
                                onPressed: (!_isFormReady ||
                                        _slotsFull ||
                                        _isSubmitting)
                                    ? null
                                    : _submit,
                                color: AppColors.primary,
                              ),

                              if (_slotsFull) ...[
                                const SizedBox(height: 8),
                                const Text(
                                  'Submit disabled because the event is already full for the selected house and division.',
                                  style: TextStyle(
                                      color: AppColors.error,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Card(
                      color: Colors.white,
                      elevation: 2,
                      child: Padding(
                        padding: EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'How eligibility works',
                              style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary),
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Division is automatically validated using your Date of Birth for the 2026-27 season.',
                              style: TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                  height: 1.6),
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
      ),
    );
  }
}
