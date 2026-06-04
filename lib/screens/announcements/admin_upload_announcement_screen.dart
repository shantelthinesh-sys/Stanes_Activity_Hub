import 'dart:io';

import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';

import '../../models/announcement_model.dart';

import '../../services/announcements_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/app_header.dart';

class AdminUploadAnnouncementScreen extends StatefulWidget {
  const AdminUploadAnnouncementScreen({super.key});

  @override
  State<AdminUploadAnnouncementScreen> createState() =>
      _AdminUploadAnnouncementScreenState();
}

class _AdminUploadAnnouncementScreenState
    extends State<AdminUploadAnnouncementScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();

  String _category = 'Sports';

  File? _file;
  String? _fileName;
  String? _mime;
  bool _loading = false;

  static const List<String> _categories = [
    'Sports',
    'Events',
    'Academics',
    'Exams',
    'Cultural',
    'Placement',
    'General',
  ];

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png'],
      );

      if (result == null || result.files.isEmpty) return;

      // file_picker gives bytes on web; for mobile/desktop it usually gives a path.
      final picked = result.files.first;

      final filePath = picked.path;
      if (filePath == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Please upload a local file (path missing).')),
        );
        return;
      }

      final name = picked.name;
      final lower = name.toLowerCase();
      final ext = lower.split('.').last;

      final mime = ext == 'pdf' ? 'application/pdf' : 'image/$ext';

      setState(() {
        _file = File(filePath);
        _fileName = name;
        _mime = mime;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('File selection failed: $e')),
      );
    }
  }

  String? _validateFileType() {
    if (_file == null || _fileName == null) return 'Attachment is required.';
    final lower = _fileName!.toLowerCase();
    if (lower.endsWith('.pdf')) return null;
    if (lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.png')) return null;
    return 'Unsupported file type. Use PDF/JPG/JPEG/PNG.';
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final fileTypeError = _validateFileType();
    if (fileTypeError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(fileTypeError)),
      );
      return;
    }

    if (_file == null || _fileName == null) return;

    setState(() => _loading = true);
    try {
      await AnnouncementsService.uploadAndCreateAnnouncement(
        title: _titleCtrl.text,
        description: _descCtrl.text,
        category: _category,
        // audience targeting: default to all students
        audienceType: 'all_students',
        audienceValue: null,
        attachmentFile: _file,
        attachmentFileName: _fileName,
        attachmentMime: _mime,
        isPublished: true,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Announcement uploaded successfully.'),
          backgroundColor: AppColors.success,
        ),
      );

      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Upload failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final fileLabel =
        _fileName != null ? _fileName!.split('/').last : 'No file selected';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AppHeader(
                  title: 'Upload Announcement',
                  subtitle: 'Add a new announcement for students',
                ),
                const SizedBox(height: 18),
                AppTextField(
                  label: 'Title',
                  controller: _titleCtrl,
                  prefixIcon: const Icon(Icons.title_outlined,
                      color: AppColors.primary),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? 'Title is required'
                      : null,
                ),
                const SizedBox(height: 14),
                AppTextField(
                  label: 'Description',
                  controller: _descCtrl,
                  maxLines: 4,
                  prefixIcon: const Icon(Icons.description_outlined,
                      color: AppColors.primary),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? 'Description is required'
                      : null,
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  value: _category,
                  decoration: InputDecoration(
                    labelText: 'Category',
                    prefixIcon: const Icon(Icons.category_outlined,
                        color: AppColors.primary),
                    filled: true,
                    fillColor: AppColors.surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(
                        color: Color(0xFFE5E7EB),
                        width: 1.5,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(
                        color: AppColors.primary,
                        width: 2,
                      ),
                    ),
                  ),
                  items: _categories
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) {
                    if (v == null) return;
                    setState(() => _category = v);
                  },
                ),
                const SizedBox(height: 18),
                Text(
                  'File Picker (PDF/JPG/JPEG/PNG)',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          fileLabel,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _pickFile,
                                icon: const Icon(Icons.attach_file_outlined,
                                    color: AppColors.primary),
                                label: const Text('Choose file'),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Tip: This implementation currently uses image picker for JPG/JPEG/PNG. If you need PDF selection, add file_picker dependency and swap _pickFile.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: PrimaryButton(
                    text: _loading ? 'Uploading...' : 'Upload Announcement',
                    isLoading: _loading,
                    onPressed: _submit,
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
