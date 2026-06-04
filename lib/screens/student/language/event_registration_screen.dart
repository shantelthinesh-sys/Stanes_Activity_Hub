import 'package:flutter/material.dart';
import '../../../widgets/app_header.dart';
import '../../../widgets/common_widgets.dart';
import '../../../theme/app_theme.dart';

class EventRegistrationScreen extends StatefulWidget {
  final String event;

  const EventRegistrationScreen({super.key, required this.event});

  @override
  State<EventRegistrationScreen> createState() =>
      _EventRegistrationScreenState();
}

class _EventRegistrationScreenState extends State<EventRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  String? _standard;
  String? _section;
  final _topicCtrl = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _topicCtrl.dispose();
    super.dispose();
  }

  void _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSubmitting = true);
    await Future.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    setState(() => _isSubmitting = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('${widget.event} registration submitted'),
      backgroundColor: AppColors.primary,
    ));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            AppHeader(title: '${widget.event} Registration'),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Card(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AppTextField(
                            label: 'Name',
                            controller: _nameCtrl,
                            validator: (v) => v == null || v.trim().isEmpty
                                ? 'Enter name'
                                : null,
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            decoration:
                                const InputDecoration(labelText: 'Standard'),
                            hint: const Text('Select standard'),
                            items: List.generate(12, (i) => (i + 1).toString())
                                .map((s) =>
                                    DropdownMenuItem(value: s, child: Text(s)))
                                .toList(),
                            initialValue: _standard,
                            onChanged: (v) => setState(() => _standard = v),
                            validator: (v) =>
                                v == null ? 'Select standard' : null,
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            decoration:
                                const InputDecoration(labelText: 'Section'),
                            hint: const Text('Select section'),
                            items: ['A', 'B', 'C', 'D']
                                .map((s) =>
                                    DropdownMenuItem(value: s, child: Text(s)))
                                .toList(),
                            initialValue: _section,
                            onChanged: (v) => setState(() => _section = v),
                            validator: (v) =>
                                v == null ? 'Select section' : null,
                          ),
                          const SizedBox(height: 12),
                          AppTextField(
                            label: 'Topic',
                            controller: _topicCtrl,
                            validator: (v) => v == null || v.trim().isEmpty
                                ? 'Enter topic'
                                : null,
                          ),
                          const Spacer(),
                          PrimaryButton(
                            text: 'Submit',
                            onPressed: _isSubmitting ? null : _submit,
                            isLoading: _isSubmitting,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
