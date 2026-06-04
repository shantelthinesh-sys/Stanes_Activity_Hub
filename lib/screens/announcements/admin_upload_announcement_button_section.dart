import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

class AdminUploadAnnouncementButtonSection extends StatelessWidget {
  final VoidCallback onTap;

  const AdminUploadAnnouncementButtonSection({
    super.key,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            onPressed: onTap,
            icon: const Icon(Icons.upload_file_outlined, size: 18),
            label: const Text('Upload Announcement'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
