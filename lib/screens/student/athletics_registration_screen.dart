import 'package:flutter/material.dart';

import '../../services/supabase_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/athletics_rules.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/app_header.dart';

class AthleticsRegistrationScreen extends StatefulWidget {
  const AthleticsRegistrationScreen({super.key});

  @override
  State<AthleticsRegistrationScreen> createState() =>
      _AthleticsRegistrationScreenState();
}

class _AthleticsRegistrationScreenState
    extends State<AthleticsRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();

  final _fullNameCtrl = TextEditingController();
  late final TextEditingController _dobController;
  DateTime? _dob;

  String? _division;
  String? _gender;
  String? _house;
  String? _eventName;

  bool _isSubmitting = false;

  String? _divisionError;
  bool _slotsFull = false;

  final _trackEvents = const [
    '100m',
    '200m',
    '400m',
    '800m',
    '1500m',
  ];

  final _fieldEvents = const [
    'Long Jump',
    'High Jump',
    'Triple Jump',
    'Shot Put',
    'Discus',
  ];

  final _relayEvents = const [
    '4x100 Relay',
    '4x400 Relay',
    '4x100 Medley Relay',
  ];

  List<String> get _allEvents =>
      [..._trackEvents, ..._fieldEvents, ..._relayEvents];

  @override
  void initState() {
    super.initState();
    _dobController = TextEditingController();
  }

  @override
  void dispose() {
    _fullNameCtrl.dispose();
    _dobController.dispose();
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

    setState(() {
      _dob = picked;
      _dobController.text =
          '${picked.day.toString().padLeft(2, '0')}/${picked.month.toString().padLeft(2, '0')}/${picked.year}';
    });

    _revalidateDivision();
  }

  void _revalidateDivision() {
    if (_dob == null || _division == null) {
      setState(() => _divisionError = null);
      return;
    }

    final err = AthleticsDivisionRules.validateDivisionEligibility(
      dateOfBirth: _dob!,
      selectedDivision: _division!,
    );

    setState(() => _divisionError = err);
  }

  Future<void> _checkSlots() async {
    if (_eventName == null || _division == null || _house == null) {
      setState(() => _slotsFull = false);
      return;
    }
    if (_divisionError != null) {
      setState(() => _slotsFull = false);
      return;
    }

    final available = await SupabaseService.checkAthleticsSlotAvailability(
      eventName: _eventName!,
      division: _division!,
      house: _house!,
    );

    setState(() => _slotsFull = !available);
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();

    if (_divisionError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_divisionError!),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (_slotsFull) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Not Applicable - Slots Already Filled'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    final fullName = _fullNameCtrl.text.trim();
    final dob = _dob!;

    final studentUser = SupabaseService.currentUser;
    if (studentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please login again.'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      await SupabaseService.createAthleticsRegistration(
        fullName: fullName,
        dateOfBirth: dob,
        division: _division!,
        gender: _gender!,
        house: _house!,
        eventName: _eventName!,
        role: 'student',
      );

      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Registration saved successfully'),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isFormReady = _division != null &&
        _dob != null &&
        _gender != null &&
        _house != null &&
        _eventName != null &&
        _divisionError == null;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            AppHeader(
              title: 'Athletics Registration',
              subtitle: 'Top Inter House Athletic Meet 2026-27',
              leading: IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back_ios_new,
                    color: Colors.white, size: 20),
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _checkSlots,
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
                              GestureDetector(
                                onTap: _pickDob,
                                child: AbsorbPointer(
                                  child: AppTextField(
                                    label: 'Date of Birth',
                                    hint: 'Select DOB',
                                    controller: TextEditingController(
                                      text: _dob == null
                                          ? ''
                                          : '${_dob!.day.toString().padLeft(2, '0')} '
                                              '${_dob!.month.toString().padLeft(2, '0')} '
                                              '${_dob!.year}',
                                    ),
                                    prefixIcon: const Icon(
                                        Icons.calendar_today_outlined,
                                        color: AppColors.primary),
                                    validator: (v) => _dob == null
                                        ? 'Date of birth is required'
                                        : null,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),
                              const Divider(height: 26),
                              const Text(
                                'Athletics Category',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 10),
                              DropdownButtonFormField<String>(
                                value: _division,
                                decoration: InputDecoration(
                                  labelText: 'Division',
                                  prefixIcon: const Icon(Icons.shield_outlined,
                                      color: AppColors.primary),
                                  filled: true,
                                  fillColor: AppColors.surface,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: BorderSide.none,
                                  ),
                                ),
                                items: AthleticsDivisionRules.divisions
                                    .map((d) => DropdownMenuItem(
                                          value: d,
                                          child: Text(d),
                                        ))
                                    .toList(),
                                onChanged: (v) {
                                  setState(() => _division = v);
                                  _revalidateDivision();
                                  _checkSlots();
                                },
                                validator: (v) =>
                                    v == null ? 'Division is required' : null,
                              ),
                              if (_divisionError != null) ...[
                                const SizedBox(height: 8),
                                Text(
                                  _divisionError!,
                                  style: const TextStyle(
                                    color: AppColors.error,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 10),
                              ],
                              DropdownButtonFormField<String>(
                                value: _gender,
                                decoration: InputDecoration(
                                  labelText: 'Gender',
                                  prefixIcon: const Icon(
                                      Icons.transgender_outlined,
                                      color: AppColors.primary),
                                  filled: true,
                                  fillColor: AppColors.surface,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: BorderSide.none,
                                  ),
                                ),
                                items: const ['Male', 'Female']
                                    .map((g) => DropdownMenuItem(
                                          value: g,
                                          child: Text(g),
                                        ))
                                    .toList(),
                                onChanged: (v) {
                                  setState(() => _gender = v);
                                },
                                validator: (v) =>
                                    v == null ? 'Gender is required' : null,
                              ),
                              const SizedBox(height: 14),
                              DropdownButtonFormField<String>(
                                value: _house,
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
                                  'Stanes (Blue)',
                                ]
                                    .map((h) => DropdownMenuItem(
                                          value: h,
                                          child: Text(h),
                                        ))
                                    .toList(),
                                onChanged: (v) {
                                  setState(() => _house = v);
                                  _checkSlots();
                                },
                                validator: (v) =>
                                    v == null ? 'House is required' : null,
                              ),
                              const SizedBox(height: 14),
                              DropdownButtonFormField<String>(
                                value: _eventName,
                                decoration: InputDecoration(
                                  labelText: 'Athletics Event',
                                  prefixIcon: const Icon(Icons.sports,
                                      color: AppColors.primary),
                                  filled: true,
                                  fillColor: AppColors.surface,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: BorderSide.none,
                                  ),
                                ),
                                items: _allEvents
                                    .map((e) => DropdownMenuItem(
                                          value: e,
                                          child: Text(e),
                                        ))
                                    .toList(),
                                onChanged: (v) {
                                  setState(() => _eventName = v);
                                  _checkSlots();
                                },
                                validator: (v) =>
                                    v == null ? 'Event is required' : null,
                              ),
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
                                          : AppColors.success,
                                    ),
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
                                              : AppColors.success,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 18),
                              PrimaryButton(
                                text: 'Submit Registration',
                                isLoading: _isSubmitting,
                                onPressed: (!isFormReady ||
                                        _slotsFull ||
                                        _isSubmitting)
                                    ? () {}
                                    : () {
                                        _submit();
                                      },
                              ),
                              const SizedBox(height: 4),
                              if (_slotsFull)
                                const Text(
                                  'Submit disabled because the event is already full for the selected house and division.',
                                  style: TextStyle(
                                    color: AppColors.error,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Card(
                      color: Colors.white,
                      elevation: 2,
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            Text(
                              'How eligibility works',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Division is automatically validated using your Date of Birth for the 2026-27 season.',
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                                height: 1.6,
                              ),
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
