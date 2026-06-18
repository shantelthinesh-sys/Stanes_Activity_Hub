import 'package:intl/intl.dart';

enum AthleticsUICategory { track, field, highJump }

// Division options with eligibility age ranges (based on year 2026)
class AthleticsDivision {
  final String name;
  final int minAge;
  final int maxAge;

  const AthleticsDivision({
    required this.name,
    required this.minAge,
    required this.maxAge,
  });

  static const List<AthleticsDivision> divisions = [
    AthleticsDivision(name: 'Under 11', minAge: 0, maxAge: 11),
    AthleticsDivision(name: 'Under 14', minAge: 11, maxAge: 14),
    AthleticsDivision(name: 'Under 17', minAge: 14, maxAge: 17),
    AthleticsDivision(name: 'Under 19', minAge: 17, maxAge: 19),
  ];

  static AthleticsDivision? fromString(String name) {
    try {
      return divisions.firstWhere((d) => d.name == name);
    } catch (e) {
      return null;
    }
  }

  bool isEligible(DateTime dateOfBirth) {
    final age = _calculateAge(dateOfBirth);
    return age >= minAge && age <= maxAge;
  }

  static int _calculateAge(DateTime dateOfBirth) {
    final now = DateTime(2026); // Using fixed year 2026
    int age = now.year - dateOfBirth.year;
    if (now.month < dateOfBirth.month ||
        (now.month == dateOfBirth.month && now.day < dateOfBirth.day)) {
      age--;
    }
    return age;
  }
}

// Gender options
enum Gender { male, female }

extension GenderExtension on Gender {
  String get displayName => this == Gender.male ? 'Male' : 'Female';

  static Gender fromString(String value) {
    return Gender.values.firstWhere(
      (e) => e.displayName == value,
      orElse: () => Gender.male,
    );
  }
}

// House options
class House {
  final String name;
  final String color;

  const House({required this.name, required this.color});

  static const List<House> houses = [
    House(name: 'Fritchley', color: 'Red'),
    House(name: 'David', color: 'Yellow'),
    House(name: 'Groves', color: 'Green'),
    House(name: 'Stanes', color: 'Blue'),
  ];

  static House? fromString(String name) {
    try {
      return houses.firstWhere((h) => h.name == name);
    } catch (e) {
      return null;
    }
  }
}

// Athletic Event
class AthleticEvent {
  final String name;
  final String category; // Track, Field, Relay

  const AthleticEvent({required this.name, required this.category});

  static const List<AthleticEvent> events = [
    // Track Events
    AthleticEvent(name: '100 mts', category: 'Track'),
    AthleticEvent(name: '200 mts', category: 'Track'),
    AthleticEvent(name: '400 mts', category: 'Track'),
    AthleticEvent(name: '800 mts', category: 'Track'),
    AthleticEvent(name: '1500 mts', category: 'Track'),
    // Field Events
    AthleticEvent(name: 'Long Jump', category: 'Field'),
    AthleticEvent(name: 'High Jump', category: 'Field'),
    AthleticEvent(name: 'Triple Jump', category: 'Field'),
    AthleticEvent(name: 'Shot Put', category: 'Field'),
    AthleticEvent(name: 'Discus', category: 'Field'),
    // Relay Events
    AthleticEvent(name: '4x100 Relay', category: 'Relay'),
    AthleticEvent(name: '4x400 Relay', category: 'Relay'),
    AthleticEvent(name: '4x100 Medley Relay', category: 'Relay'),
  ];

  static List<AthleticEvent> getEventsByCategory(String category) {
    return events.where((e) => e.category == category).toList();
  }

  static AthleticEvent? fromString(String name) {
    try {
      return events.firstWhere((e) => e.name == name);
    } catch (e) {
      return null;
    }
  }

  static AthleticsUICategory getUICategory(String? eventName) {
    if (eventName == null) return AthleticsUICategory.track;
    if (eventName == 'High Jump') return AthleticsUICategory.highJump;
    final event = fromString(eventName);
    if (event != null && event.category == 'Field') {
      return AthleticsUICategory.field;
    }
    return AthleticsUICategory.track;
  }
}

// Athletics Registration Model
class AthleticsRegistration {
  final String? id;
  final String fullName;
  final DateTime dateOfBirth;

  final String division;
  final String gender;
  final String house;
  final String eventName;
  final String status;

  // Official sheet fields (admin editable)
  final String? place;
  final String? performance;
  final String? reportDate;
  final String? venue;

  // Scheduling fields (admin)
  final int? lane;
  final num? timing;

  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? createdBy;

  AthleticsRegistration({
    this.id,
    required this.fullName,
    required this.dateOfBirth,
    required this.division,
    required this.gender,
    required this.house,
    required this.eventName,
    this.status = 'registered',
    this.place,
    this.performance,
    this.reportDate,
    this.venue,
    this.lane,
    this.timing,
    this.createdAt,
    this.updatedAt,
    this.createdBy,
  });

  Map<String, dynamic> toMap() {
    return {
      'full_name': fullName,
      'date_of_birth': DateFormat('yyyy-MM-dd').format(dateOfBirth),
      'division': division,
      'gender': gender,
      'house': house,
      'event_name': eventName,
      'status': status,

      // Admin editable fields
      'place': place,
      'performance': performance,
      'report_date': reportDate,
      'venue': venue,
      'lane': lane,
      'timing': timing,
    };
  }

  factory AthleticsRegistration.fromMap(Map<String, dynamic> map) {
    return AthleticsRegistration(
      id: map['id']?.toString(),
      fullName: map['full_name'] ?? '',
      dateOfBirth: (map['date_of_birth'] ?? map['dob']) != null
          ? DateTime.parse((map['date_of_birth'] ?? map['dob']).toString())
          : DateTime.now(),
      division: map['division'] ?? '',
      gender: map['gender'] ?? '',
      house: map['house'] ?? '',
      eventName: map['event_name'] ?? '',
      status: map['status'] ?? 'registered',
      place: map['place']?.toString(),
      performance: map['performance']?.toString(),
      reportDate: map['report_date']?.toString(),
      venue: map['venue']?.toString(),
      lane: map['lane'] != null ? int.tryParse(map['lane'].toString()) : null,
      timing:
          map['timing'] != null ? num.tryParse(map['timing'].toString()) : null,
      createdAt:
          map['created_at'] != null ? DateTime.parse(map['created_at']) : null,
      updatedAt:
          map['updated_at'] != null ? DateTime.parse(map['updated_at']) : null,
      createdBy: map['created_by']?.toString(),
    );
  }

  AthleticsRegistration copyWith({
    String? id,
    String? fullName,
    DateTime? dateOfBirth,
    String? division,
    String? gender,
    String? house,
    String? eventName,
    String? status,
    String? place,
    String? performance,
    String? reportDate,
    String? venue,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? createdBy,
  }) {
    return AthleticsRegistration(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      division: division ?? this.division,
      gender: gender ?? this.gender,
      house: house ?? this.house,
      eventName: eventName ?? this.eventName,
      status: status ?? this.status,
      place: place ?? this.place,
      performance: performance ?? this.performance,
      reportDate: reportDate ?? this.reportDate,
      venue: venue ?? this.venue,
      lane: lane ?? lane,
      timing: timing ?? timing,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      createdBy: createdBy ?? this.createdBy,
    );
  }
}
