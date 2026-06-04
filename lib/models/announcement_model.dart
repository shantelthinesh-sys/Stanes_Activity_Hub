class AnnouncementModel {
  final String id;
  final String title;
  final String description;
  final String category;

  final String audienceType;
  final String? audienceValue;

  final String? attachmentUrl;
  final String? attachmentType;

  String? get fileUrl => attachmentUrl;
  String? get fileType => attachmentType;

  final String? uploadedBy;
  final DateTime createdAt;
  final bool isPublished;

  AnnouncementModel({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.audienceType,
    required this.audienceValue,
    required this.attachmentUrl,
    required this.attachmentType,
    required this.uploadedBy,
    required this.createdAt,
    required this.isPublished,
  });

  factory AnnouncementModel.fromMap(Map<String, dynamic> m) {
    return AnnouncementModel(
      id: m['id']?.toString() ?? '',
      title: m['title']?.toString() ?? '',
      description: m['description']?.toString() ?? '',
      category: m['category']?.toString() ?? '',
      audienceType: m['audience_type']?.toString() ?? 'all_students',
      audienceValue: m['audience_value']?.toString(),
      attachmentUrl: m['attachment_url']?.toString(),
      attachmentType: m['attachment_type']?.toString(),
      uploadedBy: m['uploaded_by']?.toString(),
      createdAt: DateTime.tryParse(m['created_at']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      isPublished: (m['is_published'] as bool?) ?? false,
    );
  }
}
