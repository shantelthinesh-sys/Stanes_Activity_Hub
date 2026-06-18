import 'package:flutter/material.dart';

import '../../models/announcement_model.dart';
import '../../services/announcements_service.dart';
import '../../theme/app_theme.dart';

class AnnouncementsFeedScreen extends StatefulWidget {
  final String category;
  final bool isGeneral;

  const AnnouncementsFeedScreen(
      {super.key, required this.category, this.isGeneral = false});

  @override
  State<AnnouncementsFeedScreen> createState() =>
      _AnnouncementsFeedScreenState();
}

class _AnnouncementsFeedScreenState extends State<AnnouncementsFeedScreen> {
  bool _loading = true;
  List<AnnouncementModel> _announcements = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    if (widget.isGeneral) {
      _announcements = await AnnouncementsService.fetchGeneralFeedForStudent();
    } else {
      _announcements = await AnnouncementsService.fetchAnnouncementsForStudent(
          category: widget.category);
    }
    if (!mounted) return;
    setState(() => _loading = false);
  }

  void _openAttachment(AnnouncementModel a) {
    final url = a.fileUrl;
    if (url == null || url.isEmpty) return;

    // Use default platform handler.
    // If url_launcher isn't available in your deps, replace with your preferred
    // implementation (e.g., open via WebView).
    // ignore: avoid_print
    debugPrint('Open attachment: $url');
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.isGeneral
        ? 'General Announcements'
        : '${widget.category} Announcements';

    return SafeArea(
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Column(
          children: [
            AppBar(
              backgroundColor: Colors.white,
              foregroundColor: AppColors.textPrimary,
              elevation: 0,
              title: Text(title,
                  style: const TextStyle(fontWeight: FontWeight.w800)),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _load,
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _announcements.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.announcement_outlined,
                                    size: 68, color: Colors.grey.shade300),
                                const SizedBox(height: 16),
                                Text('No announcements yet',
                                    style: TextStyle(
                                        color: Colors.grey.shade500,
                                        fontSize: 15)),
                              ],
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.all(20),
                            itemCount: _announcements.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 14),
                            itemBuilder: (_, i) {
                              final a = _announcements[i];
                              return _AnnouncementCard(
                                announcement: a,
                                onView: () => _openAttachment(a),
                                onDownload: () => _openAttachment(a),
                              );
                            },
                          ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnnouncementCard extends StatelessWidget {
  final AnnouncementModel announcement;
  final VoidCallback onView;
  final VoidCallback onDownload;

  const _AnnouncementCard({
    required this.announcement,
    required this.onView,
    required this.onDownload,
  });

  @override
  Widget build(BuildContext context) {
    final dt = announcement.createdAt;

    return Card(
      elevation: 2,
      shadowColor: AppColors.primary.withValues(alpha: 0.08),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    announcement.title,
                    style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary),
                  ),
                ),
                if (announcement.fileType != null)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      announcement.fileType!.toUpperCase(),
                      style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w700),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              announcement.description,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  color: AppColors.textSecondary, fontSize: 13, height: 1.5),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.access_time_outlined,
                    size: 16, color: AppColors.textSecondary),
                const SizedBox(width: 6),
                Text(
                  '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}',
                  style:
                      const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onView,
                    icon: const Icon(Icons.visibility_outlined, size: 18),
                    label: const Text('View PDF'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: onDownload,
                    icon: const Icon(Icons.download_outlined, size: 18),
                    label: const Text('Download'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
