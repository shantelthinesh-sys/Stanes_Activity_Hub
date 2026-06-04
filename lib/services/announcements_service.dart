import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/announcement_model.dart';
import '../services/supabase_service.dart';

String _genId() => DateTime.now().microsecondsSinceEpoch.toString();

class AnnouncementsService {
  static const _bucket = 'announcements';

  static SupabaseClient get _client => Supabase.instance.client;

  static Future<List<AnnouncementModel>> fetchAnnouncementsForStudent({
    required String category,
  }) async {
    // RLS will enforce published + audience matching.
    final resp = await _client
        .from('announcements')
        .select()
        .eq('category', category)
        .order('created_at', ascending: false);

    if (resp is! List) return [];
    return resp
        .map((e) => AnnouncementModel.fromMap(
              (e as Map).cast<String, dynamic>(),
            ))
        .toList();
  }

  static Future<List<AnnouncementModel>> fetchGeneralFeedForStudent() async {
    final resp = await _client
        .from('announcements')
        .select()
        .eq('category', 'General')
        .order('created_at', ascending: false)
        .limit(10);

    if (resp is! List) return [];
    return resp
        .map((e) => AnnouncementModel.fromMap(
              (e as Map).cast<String, dynamic>(),
            ))
        .toList();
  }

  static Future<void> uploadAndCreateAnnouncement({
    required String title,
    required String description,
    required String category,
    required String audienceType,
    required String? audienceValue,
    required File? attachmentFile,
    required String? attachmentFileName,
    required String? attachmentMime,
    required bool isPublished,
  }) async {
    final createdId = _genId();

    String? attachmentUrl;
    String? attachmentType;

    if (attachmentFile != null && attachmentFileName != null) {
      attachmentType =
          attachmentMime ?? _inferAttachmentType(attachmentFileName);

      final storagePath = '$category/$createdId/$attachmentFileName';
      await _client.storage.from(_bucket).upload(storagePath, attachmentFile,
          fileOptions: const FileOptions(upsert: false));

      // For simplicity we use public URL; if bucket is private, use signed URLs.
      attachmentUrl = _client.storage.from(_bucket).getPublicUrl(storagePath);
    }

    final payload = {
      'id': createdId,
      'title': title.trim(),
      'description': description.trim(),
      'category': category,
      'audience_type': audienceType,
      'audience_value': audienceValue,
      'attachment_url': attachmentUrl,
      'attachment_type': attachmentType,
      'uploaded_by': SupabaseService.currentUser?.id,
      'created_at': DateTime.now().toIso8601String(),
      'is_published': isPublished,
    };

    await _client.from('announcements').insert(payload);

    await SupabaseService.logAdminAction(
      actionType: 'announcement_created',
      description: 'Created announcement: $title (category=$category)',
    );
  }

  static String _inferAttachmentType(String filename) {
    final lower = filename.toLowerCase();
    if (lower.endsWith('.pdf')) return 'pdf';
    if (lower.endsWith('.png') ||
        lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.gif')) {
      return 'image';
    }
    if (lower.endsWith('.doc') ||
        lower.endsWith('.docx') ||
        lower.endsWith('.txt') ||
        lower.endsWith('.ppt') ||
        lower.endsWith('.pptx') ||
        lower.endsWith('.xls') ||
        lower.endsWith('.xlsx')) {
      return 'document';
    }
    return 'document';
  }
}
