import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/athletics_model.dart';
import '../../services/athletics_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/athletics_widgets.dart';

class AthleticsRegistrationScreen extends StatefulWidget {
  const AthleticsRegistrationScreen({super.key});

  @override
  State<AthleticsRegistrationScreen> createState() =>
      _AthleticsRegistrationScreenState();
}

class _AthleticsRegistrationScreenState
    extends State<AthleticsRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _athleticsService = AthleticsService();

  // Form controllers
  late TextEditingController _fullNameController;
  DateTime? _selectedDOB;
  String? _selectedDivision;
  String? _selectedGender;
  String? _selectedHouse;
  String? _selectedEvent;
  String? _selectedCategory = 'Track';

  // State management - NO async in build/initState
  bool _isLoading = false;
  bool _isCheckingSlots = false;
  String? _errorMessage;
  String? _divisionEligibilityError;
  String? _slotAvailabilityError;
  int _registrationCount = 0;

  // Debounce timer for slot checking
  Timer? _slotCheckDebounce;

  @override
  void initState() {
    super.initState();
    _fullNameController = TextEditingController();
    // UI renders instantly - no async calls here
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _slotCheckDebounce?.cancel();
    super.dispose();
  }

  // Synchronous validation - instant feedback
  void _validateDivisionEligibility() {
    if (_selectedDivision != null && _selectedDOB != null) {
      final division = AthleticsDivision.fromString(_selectedDivision!);
      if (division != null && !division.isEligible(_selectedDOB!)) {
        setState(() {
          _divisionEligibilityError =
              'Student is not eligible for this division';
        });
      } else {
        setState(() {
          _divisionEligibilityError = null;
        });
      }
    }
  }

  // Debounced async slot check - only runs after user stops typing/selecting
  void _scheduleSlotCheck() {
    _slotCheckDebounce?.cancel();
    setState(() {
      _slotAvailabilityError = null;
      _isCheckingSlots = true;
    });

    _slotCheckDebounce = Timer(const Duration(milliseconds: 500), () {
      _checkSlotAvailability();
    });
  }

  Future<void> _checkSlotAvailability() async {
    if (_selectedEvent == null ||
        _selectedDivision == null ||
        _selectedHouse == null) {
      setState(() {
        _isCheckingSlots = false;
      });
      return;
    }

    try {
      final count = await _athleticsService.getEventRegistrationCount(
        eventName: _selectedEvent!,
        division: _selectedDivision!,
        house: _selectedHouse!,
      );

      if (mounted) {
        setState(() {
          _registrationCount = count;
          _isCheckingSlots = false;
          if (count >= 2) {
            _slotAvailabilityError = 'Not Applicable - Slots Already Filled';
          } else {
            _slotAvailabilityError = null;
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _slotAvailabilityError = 'Error checking availability';
          _isCheckingSlots = false;
        });
      }
    }
  }

  Future<void> _submitRegistration() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    // Check eligibility
    if (_divisionEligibilityError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_divisionEligibilityError!),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    // Check slot availability
    if (_slotAvailabilityError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_slotAvailabilityError!),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final registration = AthleticsRegistration(
        fullName: _fullNameController.text.trim(),
        dateOfBirth: _selectedDOB!,
        division: _selectedDivision!,
        gender: _selectedGender!,
        house: _selectedHouse!,
        eventName: _selectedEvent!,
      );

      await _athleticsService.registerStudent(registration);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Registration successful!'),
            backgroundColor: AppColors.success,
          ),
        );

        // Clear form after submission
        _clearForm();

        // Navigate back after success
        Future.delayed(const Duration(seconds: 1), () {
          if (mounted) {
            Navigator.pop(context);
          }
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_errorMessage ?? 'Registration failed'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _clearForm() {
    _fullNameController.clear();
    setState(() {
      _selectedDOB = null;
      _selectedDivision = null;
      _selectedGender = null;
      _selectedHouse = null;
      _selectedEvent = null;
      _selectedCategory = 'Track';
      _divisionEligibilityError = null;
      _slotAvailabilityError = null;
      _registrationCount = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    // UI renders instantly - no FutureBuilder, no async calls
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Athletics Registration'),
        elevation: 0,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        AppColors.primary,
                        AppColors.primaryLight,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.3),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Top Inter House Athletic Meet',
                        style: GoogleFonts.poppins(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '2026-27',
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: AppColors.accent,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Form Card
                Card(
                  elevation: 2,
                  shadowColor: AppColors.primary.withValues(alpha: 0.08),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Full Name
                        CustomTextField(
                          label: 'Full Name',
                          hintText: 'Enter your full name',
                          controller: _fullNameController,
                          keyboardType: TextInputType.name,
                          validator: (value) {
                            if (value?.isEmpty ?? true) {
                              return 'Full name is required';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 20),

                        // Date of Birth
                        CustomDatePicker(
                          label: 'Date of Birth',
                          selectedDate: _selectedDOB,
                          onDateChanged: (date) {
                            setState(() {
                              _selectedDOB = date;
                              _validateDivisionEligibility();
                            });
                          },
                          validator: (value) {
                            if (_selectedDOB == null) {
                              return 'Date of birth is required';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 20),

                        // Division Dropdown
                        CustomDropdown<String>(
                          label: 'Division',
                          value: _selectedDivision,
                          items: AthleticsDivision.divisions
                              .map((division) => DropdownMenuItem(
                                    value: division.name,
                                    child: Text(division.name),
                                  ))
                              .toList(),
                          onChanged: (value) {
                            setState(() {
                              _selectedDivision = value;
                              _validateDivisionEligibility();
                            });
                          },
                          validator: (value) {
                            if (value == null) {
                              return 'Please select a division';
                            }
                            return null;
                          },
                        ),

                        // Division Eligibility Error
                        if (_divisionEligibilityError != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.error.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: AppColors.error),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.error,
                                    color: AppColors.error,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _divisionEligibilityError!,
                                      style: GoogleFonts.poppins(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        color: AppColors.error,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                        const SizedBox(height: 20),

                        // Gender Dropdown
                        CustomDropdown<String>(
                          label: 'Gender',
                          value: _selectedGender,
                          items: const [
                            DropdownMenuItem(
                                value: 'Male', child: Text('Male')),
                            DropdownMenuItem(
                                value: 'Female', child: Text('Female')),
                          ],
                          onChanged: (value) {
                            setState(() {
                              _selectedGender = value;
                            });
                          },
                          validator: (value) {
                            if (value == null) return 'Please select gender';
                            return null;
                          },
                        ),

                        // House Dropdown
                        CustomDropdown<String>(
                          label: 'House',
                          value: _selectedHouse,
                          items: House.houses
                              .map((house) => DropdownMenuItem(
                                    value: house.name,
                                    child:
                                        Text('${house.name} (${house.color})'),
                                  ))
                              .toList(),
                          onChanged: (value) {
                            setState(() {
                              _selectedHouse = value;
                              _scheduleSlotCheck();
                            });
                          },
                          validator: (value) {
                            if (value == null) return 'Please select a house';
                            return null;
                          },
                        ),
                        const SizedBox(height: 20),

                        // Event Category Selection
                        Text(
                          'Event Category',
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              EventCategoryChip(
                                label: 'Track',
                                isSelected: _selectedCategory == 'Track',
                                onTap: () {
                                  setState(() {
                                    _selectedCategory = 'Track';
                                    _selectedEvent = null;
                                    _slotAvailabilityError = null;
                                  });
                                },
                              ),
                              const SizedBox(width: 8),
                              EventCategoryChip(
                                label: 'Field',
                                isSelected: _selectedCategory == 'Field',
                                onTap: () {
                                  setState(() {
                                    _selectedCategory = 'Field';
                                    _selectedEvent = null;
                                    _slotAvailabilityError = null;
                                  });
                                },
                              ),
                              const SizedBox(width: 8),
                              EventCategoryChip(
                                label: 'Relay',
                                isSelected: _selectedCategory == 'Relay',
                                onTap: () {
                                  setState(() {
                                    _selectedCategory = 'Relay';
                                    _selectedEvent = null;
                                    _slotAvailabilityError = null;
                                  });
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Event Dropdown
                        CustomDropdown<String>(
                          label: 'Athletic Event',
                          value: _selectedEvent,
                          items: AthleticEvent.getEventsByCategory(
                                  _selectedCategory ?? 'Track')
                              .map((event) => DropdownMenuItem(
                                    value: event.name,
                                    child: Text(event.name),
                                  ))
                              .toList(),
                          onChanged: (value) {
                            setState(() {
                              _selectedEvent = value;
                              _scheduleSlotCheck();
                            });
                          },
                          validator: (value) {
                            if (value == null) {
                              return 'Please select an event';
                            }
                            return null;
                          },
                        ),

                        // Slot Availability Status
                        if (_selectedEvent != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: _isCheckingSlots
                                    ? AppColors.surface
                                    : _slotAvailabilityError != null
                                        ? AppColors.error.withValues(alpha: 0.1)
                                        : AppColors.success
                                            .withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: _isCheckingSlots
                                      ? AppColors.textSecondary
                                      : _slotAvailabilityError != null
                                          ? AppColors.error
                                          : AppColors.success,
                                ),
                              ),
                              child: Row(
                                children: [
                                  if (_isCheckingSlots)
                                    const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                          AppColors.textSecondary,
                                        ),
                                      ),
                                    )
                                  else
                                    Icon(
                                      _slotAvailabilityError != null
                                          ? Icons.error
                                          : Icons.check_circle,
                                      color: _slotAvailabilityError != null
                                          ? AppColors.error
                                          : AppColors.success,
                                      size: 18,
                                    ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _isCheckingSlots
                                          ? 'Checking availability...'
                                          : _slotAvailabilityError ??
                                              'Slots available (${2 - _registrationCount}/2)',
                                      style: GoogleFonts.poppins(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        color: _isCheckingSlots
                                            ? AppColors.textSecondary
                                            : _slotAvailabilityError != null
                                                ? AppColors.error
                                                : AppColors.success,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                        const SizedBox(height: 32),

                        // Submit Button
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.accent,
                              foregroundColor: AppColors.primary,
                              disabledBackgroundColor: AppColors.textSecondary
                                  .withValues(alpha: 0.3),
                              minimumSize: const Size(double.infinity, 52),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: (_slotAvailabilityError != null ||
                                    _divisionEligibilityError != null ||
                                    _isLoading ||
                                    _isCheckingSlots)
                                ? null
                                : _submitRegistration,
                            child: _isLoading
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        AppColors.primary,
                                      ),
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(
                                    'Submit Registration',
                                    style: GoogleFonts.poppins(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.primary,
                                    ),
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
        ),
      ),
    );
  }
}
