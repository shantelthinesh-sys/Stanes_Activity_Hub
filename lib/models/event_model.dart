class EventModel {
  final String id;
  final String title;
  final String category;
  final String subcategory;
  final String description;
  final String venue;
  final String eventDate;
  final bool isRegistered;
  final int registeredCount;
  final String status;

  EventModel({
    required this.id,
    required this.title,
    required this.category,
    required this.subcategory,
    required this.description,
    required this.venue,
    required this.eventDate,
    this.isRegistered = false,
    this.registeredCount = 0,
    this.status = 'Pending',
  });

  factory EventModel.fromMap(Map<String, dynamic> data,
      {bool isRegistered = false,
      int registeredCount = 0,
      String status = 'Pending'}) {
    return EventModel(
      id: data['id']?.toString() ?? '',
      title: data['title']?.toString() ?? 'Untitled Event',
      category: data['category']?.toString() ?? 'General',
      subcategory: data['subcategory']?.toString() ?? '',
      description: data['description']?.toString() ?? '',
      venue: data['venue']?.toString() ?? 'Campus Hall',
      eventDate: data['event_date']?.toString() ?? '',
      isRegistered: isRegistered,
      registeredCount: registeredCount,
      status: status,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'category': category,
      'subcategory': subcategory,
      'description': description,
      'venue': venue,
      'event_date': eventDate,
      'is_registered': isRegistered,
      'registered_count': registeredCount,
      'status': status,
    };
  }
}
