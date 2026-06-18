import 'package:flutter/material.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/app_header.dart';
import '../../../widgets/common_widgets.dart';
import '../../../models/event_model.dart';
import '../../../services/supabase_service.dart';

class RegistrationScreen extends StatefulWidget {
  final EventModel event;

  const RegistrationScreen({super.key, required this.event});

  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _classCtrl = TextEditingController();
  final _sectionCtrl = TextEditingController();
  final _extraCtrl = TextEditingController();

  String? _house;
  bool _submitting = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _classCtrl.dispose();
    _sectionCtrl.dispose();
    _extraCtrl.dispose();
    super.dispose();
  }

  String _extraFieldLabel() {
    final cat = widget.event.category.toLowerCase();
    if (cat == 'language') return 'Topic';
    if (cat == 'music') return 'Instrument / Type';
    if (cat == 'sports') return 'Team Name / Role';
    if (cat.contains('extra') || cat.contains('extracurricular')) {
      return 'Activity Role';
    }
    return 'Details';
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final studentId = SupabaseService.currentUser?.id;
    if (studentId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Please login to register'),
        backgroundColor: AppColors.error,
      ));
      return;
    }

    setState(() => _submitting = true);
    try {
      final formData = {
        'name': _nameCtrl.text.trim(),
        'class': _classCtrl.text.trim(),
        'section': _sectionCtrl.text.trim(),
        'house': _house,
        'event_name': widget.event.title,
        'extra': _extraCtrl.text.trim().isEmpty ? null : _extraCtrl.text.trim(),
      };

      await SupabaseService.registerSubmission(
        studentId,
        widget.event.category,
        widget.event.title,
        formData,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Registration successful'),
        backgroundColor: AppColors.success,
      ));
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Registration failed: $e'),
        backgroundColor: AppColors.error,
      ));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            AppHeader(
              title: '${widget.event.title} — Registration',
              subtitle: 'Fill the form below to register',
              leading: IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back_ios_new,
                    color: Colors.white, size: 20),
              ),
            ),
            Expanded(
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
                            const Text('Student Details',
                                style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textPrimary)),
                            const SizedBox(height: 10),
                            AppTextField(
                              label: 'Full Name',
                              controller: _nameCtrl,
                              prefixIcon: const Icon(Icons.person_outline,
                                  color: AppColors.primary),
                              validator: (v) => v == null || v.trim().isEmpty
                                  ? 'Name is required'
                                  : null,
                            ),
                            const SizedBox(height: 12),
                            AppTextField(
                              label: 'Class / Standard',
                              controller: _classCtrl,
                              validator: (v) => v == null || v.trim().isEmpty
                                  ? 'Class is required'
                                  : null,
                            ),
                            const SizedBox(height: 12),
                            AppTextField(
                              label: 'Section',
                              controller: _sectionCtrl,
                              validator: (v) => v == null || v.trim().isEmpty
                                  ? 'Section is required'
                                  : null,
                            ),
                            const SizedBox(height: 12),
                            DropdownButtonFormField<String>(
                              initialValue: _house,
                              decoration: InputDecoration(
                                labelText: 'House',
                                prefixIcon: const Icon(Icons.location_city_outlined,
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
                            const SizedBox(height: 12),
                            AppTextField(
                              label: 'Event',
                              controller: TextEditingController(
                                  text: widget.event.title),
                              validator: (_) => null,
                            ),
                            const SizedBox(height: 12),
                            AppTextField(
                              label: _extraFieldLabel(),
                              controller: _extraCtrl,
                              validator: (v) {
                                final cat = widget.event.category.toLowerCase();
                                // optional for most, but for sports/games require when appropriate
                                if (cat == 'sports' &&
                                    widget.event.subcategory.toLowerCase() ==
                                        'games') {
                                  return (v == null || v.trim().isEmpty)
                                      ? 'This field is required'
                                      : null;
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 18),
                            PrimaryButton(
                              text: 'Submit',
                              isLoading: _submitting,
                              onPressed: _submitting ? null : _submit,
                              color: AppColors.primary,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
