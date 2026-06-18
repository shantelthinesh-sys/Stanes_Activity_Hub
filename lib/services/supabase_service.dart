import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/event_model.dart';

const String _url = 'https://pgcwiehqvtxuyasdnatb.supabase.co';
const String _anonKey =
    'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InBnY3dpZWhxdnR4dXlhc2RuYXRiIiwicm9sZSI6ImFub24iLCJpYXQiOjE3Nzk5NjUzMjQsImV4cCI6MjA5NTU0MTMyNH0.vor_0UoTBnu5PuWAnH6uLedTlVVTFyzxCRb86AByCQY';

class AuthUser {
  final Map<String, dynamic> data;

  AuthUser(this.data);

  dynamic operator [](String key) => data[key];

  String? get id => data['id']?.toString();
  String? get phone => data['phone_number']?.toString();
  String? get fullName => data['full_name']?.toString();
  String? get role => data['role']?.toString();

  Map<String, dynamic> toMap() => Map<String, dynamic>.from(data);
}

class SupabaseService {
  static SupabaseClient get _client => Supabase.instance.client;

  // Report header helpers: store/read printable report header (date, place, venue)
  // Stored in a simple key-value table `reports_meta` with columns: key, value
  // If the table does not exist, these will return defaults.
  static Future<Map<String, String>> fetchReportHeader() async {
    try {
      final resp = await _client
          .from('reports_meta')
          .select()
          .inFilter('key', ['report_date', 'report_place', 'report_venue']);
      final map = <String, String>{};
      for (final item in resp) {
        final m = Map<String, dynamic>.from(item as Map);
        final k = m['key']?.toString();
        final v = m['value']?.toString() ?? '';
        if (k != null) map[k] = v;
      }
      return {
        'report_date': map['report_date'] ?? '',
        'report_place': map['report_place'] ?? '',
        'report_venue': map['report_venue'] ?? '',
      };
    } catch (_) {
      return {'report_date': '', 'report_place': '', 'report_venue': ''};
    }
  }

  static Future<void> saveReportHeader({
    required String date,
    required String place,
    required String venue,
  }) async {
    try {
      final payload = [
        {'key': 'report_date', 'value': date},
        {'key': 'report_place', 'value': place},
        {'key': 'report_venue', 'value': venue},
      ];
      await _client.from('reports_meta').upsert(payload, onConflict: 'key');
    } catch (e) {
      debugPrint('[Supabase] saveReportHeader error: $e');
      rethrow;
    }
  }

  static Future<void> logAdminAction({
    required String actionType,
    required String description,
  }) async {
    try {
      await _client.from('admin_logs').insert({
        'admin_id': _currentUser?.id,
        'admin_name': _currentUser?.fullName,
        'action_type': actionType,
        'description': description,
        'created_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      debugPrint('[Supabase] logAdminAction error: $e');
    }
  }

  static AuthUser? _currentUser;

  static AuthUser? get currentUser => _currentUser;
  static String? get authUserId => _client.auth.currentUser?.id;

  static Future<void> init() async {
    try {
      debugPrint('[Supabase] Initializing client with url=$_url');
      await Supabase.initialize(
        url: _url,
        anonKey: _anonKey,
        // Forward SDK logs to Flutter console for debugging.
        debug: true,
      );
      debugPrint('[Supabase] Initialization complete');
    } catch (e) {
      debugPrint('[Supabase] Initialization error: $e');
      rethrow;
    }
  }

  static String _hashPassword(String value) {
    return sha256.convert(utf8.encode(value.trim())).toString();
  }

  static Future<Map<String, dynamic>> signUpUser({
    required String fullName,
    required String password,
    required String role,
    String? phoneNumber,
    String? className,
    String? department,
  }) async {
    final normalizedFullName = fullName.trim();
    final normalizedRole = role.trim().toLowerCase();

    final existing = await _client
        .from('users')
        .select('id')
        .eq('full_name', normalizedFullName)
        .eq('role', normalizedRole)
        .maybeSingle();

    if (existing != null) {
      throw Exception('A user with this name and role already exists.');
    }

    final payload = {
      'full_name': normalizedFullName,
      'password': _hashPassword(password),
      'role': normalizedRole,
      'phone_number': phoneNumber?.trim(),
      'class': className?.trim(),
      'department': department?.trim(),
      'created_at': DateTime.now().toIso8601String(),
    };

    try {
      debugPrint('[Supabase] Inserting into users: ${payload.keys}');
      final response =
          await _client.from('users').insert(payload).select().maybeSingle();
      if (response == null) {
        throw Exception('Unable to register user. Empty response.');
      }
      debugPrint('[Supabase] users.insert response: $response');
      return Map<String, dynamic>.from(response);
    } catch (e) {
      debugPrint('[Supabase] users.insert error: $e');
      rethrow;
    }
  }

  static Future<AuthUser?> login({
    required String fullName,
    required String password,
  }) async {
    final hash = _hashPassword(password);
    final user = await _client
        .from('users')
        .select()
        .eq('full_name', fullName.trim())
        .eq('password', hash)
        .maybeSingle();

    if (user == null) return null;
    _currentUser = AuthUser(Map<String, dynamic>.from(user));
    return _currentUser;
  }

  static Future<void> signOut() async {
    _currentUser = null;
  }

  static Future<List<Map<String, dynamic>>> fetchAllProfiles() async {
    final response = await _client.from('users').select().order('full_name');
    return (response as List<dynamic>)
        .map((item) => Map<String, dynamic>.from(item as Map<String, dynamic>))
        .toList();
  }

  static Future<List<Map<String, dynamic>>> fetchEvents() async {
    try {
      final response =
          await _client.from('events').select().order('event_date');
      return (response as List<dynamic>)
          .map(
              (item) => Map<String, dynamic>.from(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<List<EventModel>> fetchUpcomingEvents({int limit = 4}) async {
    try {
      final response = await _client
          .from('events')
          .select()
          .order('event_date', ascending: true)
          .limit(limit);
      return _parseEvents(response);
    } catch (_) {
      return [];
    }
  }

  static Future<List<EventModel>> fetchEventsByCategory(
      String category, String subcategory) async {
    try {
      final response = await _client
          .from('events')
          .select()
          .eq('category', category)
          .eq('subcategory', subcategory)
          .order('event_date', ascending: true);
      return _parseEvents(response);
    } catch (_) {
      return [];
    }
  }

  static Future<List<Map<String, dynamic>>> fetchNotificationsForStudent(
      String studentId) async {
    try {
      final response = await _client
          .from('registrations')
          .select('*, events(*)')
          .eq('student_id', studentId)
          .order('created_at', ascending: false)
          .limit(20);
      return (response as List<dynamic>)
          .map(
              (item) => Map<String, dynamic>.from(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<Map<String, dynamic>> registerForEvent(
      String studentId, String eventId) async {
    final payload = {
      'student_id': studentId,
      'event_id': eventId,
      'status': 'Pending',
      'created_at': DateTime.now().toIso8601String(),
    };
    try {
      debugPrint('[Supabase] Inserting into registrations: $payload');
      final response = await _client
          .from('registrations')
          .insert(payload)
          .select()
          .maybeSingle();
      debugPrint('[Supabase] registrations.insert response: $response');
      if (response == null) {
        throw Exception('Registration failed. Empty response from server.');
      }
      return Map<String, dynamic>.from(response);
    } catch (e) {
      debugPrint('[Supabase] registrations.insert error: $e');
      throw Exception('Registration failed: $e');
    }
  }

  /// Register a student with full form payload for generic modules.
  /// Inserts into `registrations` table with module_type, event_name and form_data JSON.
  static Future<Map<String, dynamic>> registerSubmission(
      String studentId,
      String moduleType,
      String eventName,
      Map<String, dynamic> formData) async {
    final registrationStudentId = await _resolveRegistrationStudentId(
      appStudentId: studentId,
    );
    final normalizedFormData = Map<String, dynamic>.from(formData);
    normalizedFormData['app_user_id'] = studentId;
    normalizedFormData['module_type'] = moduleType;
    normalizedFormData['event_name'] = eventName;

    final payload = {
      'student_id': registrationStudentId,
      'module_type': moduleType,
      'event_name': eventName,
      'form_data': normalizedFormData,
      'date_of_birth':
          normalizedFormData['date_of_birth'] ?? normalizedFormData['dob'],
      'gender': normalizedFormData['gender'],
      'division': normalizedFormData['division'],
      'status': 'Pending',
      'created_at': DateTime.now().toIso8601String(),
    };

    const String tableName = 'registrations';
    final String? currentUserId = currentUser?.id;

    // Extra debug fields requested by task
    final dynamic house = normalizedFormData['house'];
    try {
      debugPrint('[DEBUG][SupabaseInsert] About to INSERT');
      debugPrint('[DEBUG][SupabaseInsert] table=$tableName');
      debugPrint('[DEBUG][SupabaseInsert] currentUser.id=$currentUserId');
      debugPrint(
          '[DEBUG][SupabaseInsert] auth student_id=$registrationStudentId');
      debugPrint('[DEBUG][SupabaseInsert] payload=$payload');
      debugPrint('[DEBUG][SupabaseInsert] event_name=$eventName');
      debugPrint('[DEBUG][SupabaseInsert] module_type=$moduleType');
      debugPrint('[DEBUG][SupabaseInsert] house=$house');

      final response = await _insertRegistrationPayload(payload);

      debugPrint(
          '[DEBUG][SupabaseInsert] registrations.insert response: $response');
      if (response == null) {
        throw Exception('Registration failed. Empty response from server.');
      }
      return Map<String, dynamic>.from(response);
    } catch (e, stackTrace) {
      debugPrint('[DEBUG][SupabaseInsert] ERROR INSERT');
      debugPrint('[DEBUG][SupabaseInsert] e.toString()=${e.toString()}');
      debugPrint('[DEBUG][SupabaseInsert] stackTrace=$stackTrace');

      if (e is PostgrestException) {
        debugPrint(
            '[DEBUG][SupabaseInsert][PostgrestException] message=${e.message}');
        debugPrint(
            '[DEBUG][SupabaseInsert][PostgrestException] details=${e.details}');
        debugPrint(
            '[DEBUG][SupabaseInsert][PostgrestException] code=${e.code}');
        debugPrint(
            '[DEBUG][SupabaseInsert][PostgrestException] hint=${e.hint}');
      } else {
        debugPrint(
            '[DEBUG][SupabaseInsert] non-Postgrest exception type: ${e.runtimeType}');
      }

      debugPrint(
          '[DEBUG][SupabaseInsert] exact table being inserted into: $tableName');
      debugPrint(
          '[DEBUG][SupabaseInsert] exact payload being inserted: $payload');

      rethrow;
    }
  }

  static Future<String> _resolveRegistrationStudentId({
    required String appStudentId,
  }) async {
    final authUser = _client.auth.currentUser;
    if (authUser != null) return authUser.id;

    try {
      final authResponse = await _client.auth.signInAnonymously();
      final anonymousId = authResponse.user?.id;
      if (anonymousId != null && anonymousId.isNotEmpty) {
        debugPrint(
            '[Supabase] Created anonymous auth session for registration: $anonymousId');
        return anonymousId;
      }
    } catch (e) {
      debugPrint(
          '[Supabase] Anonymous auth unavailable; falling back to app user id: $e');
    }

    return appStudentId;
  }

  static Future<Map<String, dynamic>?> _insertRegistrationPayload(
    Map<String, dynamic> payload,
  ) async {
    final mutablePayload = Map<String, dynamic>.from(payload);

    while (true) {
      try {
        return await _client
            .from('registrations')
            .insert(mutablePayload)
            .select()
            .maybeSingle();
      } on PostgrestException catch (e) {
        final missingColumn = _missingColumnFromPostgrest(e);
        if (missingColumn != null &&
            mutablePayload.containsKey(missingColumn)) {
          debugPrint(
              '[Supabase] registrations column "$missingColumn" not found; retrying without it.');
          mutablePayload.remove(missingColumn);
          continue;
        }
        rethrow;
      }
    }
  }

  static String? _missingColumnFromPostgrest(PostgrestException e) {
    final text = '${e.message} ${e.details} ${e.hint}';
    final patterns = [
      RegExp(r"Could not find the '([^']+)' column"),
      RegExp(r'column "([^"]+)" of relation "[^"]+" does not exist'),
      RegExp(r"Could not find a relationship between '([^']+)'"),
    ];

    for (final pattern in patterns) {
      final match = pattern.firstMatch(text);
      if (match != null) return match.group(1);
    }
    return null;
  }

  static List<EventModel> _parseEvents(dynamic response) {
    if (response == null) return [];
    return (response as List<dynamic>)
        .map((item) => EventModel.fromMap(
              Map<String, dynamic>.from(item as Map<String, dynamic>),
            ))
        .toList();
  }

  static Future<List<Map<String, dynamic>>> fetchAllRegistrations() async {
    try {
      final response = await _client
          .from('registrations')
          .select('*, events(*), student:student_id(*)');

      return (response as List<dynamic>).map((item) {
        final row = Map<String, dynamic>.from(item as Map<String, dynamic>);
        if (row['student'] != null) {
          row['profiles'] = Map<String, dynamic>.from(row['student']);
        }
        return row;
      }).toList();
    } catch (_) {
      // If unified `registrations` table is not available, fall back to athletics-specific
      // registrations so admin can still see submitted athletics entries.
      try {
        final ath = await _fetchAllAthleticsRows();
        return ath.map((a) {
          return {
            'id': a['id']?.toString(),
            'module_type': 'Athletics',
            'event_name': a['event_name'],
            'form_data': {
              'full_name': a['full_name'],
              'dob': a['date_of_birth'] ?? a['dob'],
              'division': a['division'],
              'gender': a['gender'],
              'house': a['house'],
              'place': a['place'],
              'performance': a['performance'] ?? a['timing']?.toString(),
            },
            'profiles': null,
            'status': 'Pending',
            'created_at': a['created_at'],
          };
        }).toList();
      } catch (_) {
        return [];
      }
    }
  }

  /// Check whether a table exists / is accessible by attempting a simple select.
  static Future<bool> tableExists(String tableName) async {
    try {
      debugPrint('[Supabase] Checking table existence: $tableName');
      // Use select('*') to avoid Postgrest interpreting literal columns.
      final resp = await _client.from(tableName).select().limit(1);
      debugPrint('[Supabase] tableExists response for $tableName: $resp');
      return true;
    } catch (e) {
      // Handle Postgrest specific errors: PGRST205 = table not found
      if (e is PostgrestException) {
        debugPrint(
            '[Supabase][PostgrestException] tableExists error for $tableName: message=${e.message} code=${e.code} details=${e.details}');
        if (e.code == 'PGRST205' ||
            (e.message.contains("Could not find the table") == true)) {
          return false;
        }
      }
      debugPrint('[Supabase] tableExists error for $tableName: $e');
      return false;
    }
  }

  /// Returns basic Supabase config (URL + masked anon key)
  static Map<String, String> getConfig() {
    String maskedKey = _anonKey;
    if (maskedKey.length > 8) {
      maskedKey =
          '${maskedKey.substring(0, 4)}...${maskedKey.substring(maskedKey.length - 4)}';
    }
    return {'url': _url, 'anonKey': maskedKey};
  }

  /// Run quick diagnostics for important tables and connectivity.
  static Future<Map<String, dynamic>> getDiagnostics() async {
    final tables = [
      'registrations',
      'athletics_registrations',
      'events',
      'users'
    ];
    final Map<String, dynamic> result = {};
    for (final t in tables) {
      result[t] = {'exists': await tableExists(t)};
    }
    // connectivity
    try {
      final user = _client.auth.currentUser;
      result['auth_user'] = user?.id;
    } catch (e) {
      result['auth_user'] = 'error: $e';
    }
    return result;
  }

  static Future<List<Map<String, dynamic>>> fetchMyRegistrations(
      String studentId) async {
    try {
      final response = await _client
          .from('registrations')
          .select('*, events(*), student:student_id(*)')
          .eq('student_id', studentId);

      return (response as List<dynamic>).map((item) {
        final row = Map<String, dynamic>.from(item as Map<String, dynamic>);
        if (row['student'] != null) {
          row['profiles'] = Map<String, dynamic>.from(row['student']);
        }
        return row;
      }).toList();
    } catch (_) {
      return [];
    }
  }

  static Future<Map<String, dynamic>?> fetchProfile(dynamic id) async {
    final response =
        await _client.from('users').select().eq('id', id).maybeSingle();
    if (response == null) return null;
    return Map<String, dynamic>.from(response);
  }

  static Future<void> updateRegistrationStatus(String id, String status) async {
    try {
      await _client
          .from('registrations')
          .update({'status': status}).eq('id', id);
    } catch (_) {
      throw Exception('Unable to update registration status.');
    }
  }

  static Future<void> createEvent({
    required String title,
    required String description,
    required String eventDate,
    required String category,
  }) async {
    final payload = {
      'title': title,
      'description': description,
      'event_date': eventDate,
      'category': category,
      'created_by': _currentUser?.id,
      'created_at': DateTime.now().toIso8601String(),
    };
    try {
      debugPrint('[Supabase] Inserting into events: $payload');
      final response =
          await _client.from('events').insert(payload).select().maybeSingle();
      debugPrint('[Supabase] events.insert response: $response');
    } catch (e) {
      debugPrint('[Supabase] events.insert error: $e');
      throw Exception('Unable to create event: $e');
    }
  }

  static Future<void> deleteEvent(String id) async {
    try {
      await _client.from('events').delete().eq('id', id);
    } catch (_) {
      throw Exception('Unable to delete event. Please try again later.');
    }
  }

  static Future<Map<String, dynamic>?> fetchUserById(dynamic id) async {
    final response =
        await _client.from('users').select().eq('id', id).maybeSingle();
    if (response == null) return null;
    return Map<String, dynamic>.from(response);
  }

  // ──────────────────────────────────────────────────────────────────────────
  // Athletics registrations module
  // ──────────────────────────────────────────────────────────────────────────

  static Future<List<Map<String, dynamic>>> _fetchAllAthleticsRows() async {
    final t0 = DateTime.now();
    debugPrint('🔄 [SupabaseService] Fetching athletics_registrations...');
    try {
      final response = await _client.from('athletics_registrations').select();
      final ms = DateTime.now().difference(t0).inMilliseconds;
      final list = response as List<dynamic>;
      debugPrint(
          '✅ [SupabaseService] Fetch success. rows=${list.length} elapsed=${ms}ms');
      if (list.isNotEmpty) {
        final sample = Map<String, dynamic>.from(list.first as Map);
        debugPrint('📌 [SupabaseService] Sample row keys: ${sample.keys}');
      } else {
        debugPrint(
            '⚠️ [SupabaseService] athletics_registrations response is empty. elapsed=${ms}ms');
      }
      // Avoid dumping the full raw response (can be huge and slow logs/UI)
      return list
          .map((e) => Map<String, dynamic>.from(e as Map<String, dynamic>))
          .toList();
    } catch (e, st) {
      debugPrint('❌ [SupabaseService] _fetchAllAthleticsRows ERROR: $e');
      debugPrint('❌ [SupabaseService] Stack trace: $st');
      return [];
    }
  }

  static Future<int> _countAthleticsSlots({
    required String eventName,
    required String division,
    required String house,
  }) async {
    final rows = await _fetchAllAthleticsRows();
    return rows.where((m) {
      return m['event_name']?.toString() == eventName &&
          m['division']?.toString() == division &&
          m['house']?.toString() == house;
    }).length;
  }

  static Future<bool> checkAthleticsSlotAvailability({
    required String eventName,
    required String division,
    required String house,
  }) async {
    final count = await _countAthleticsSlots(
      eventName: eventName,
      division: division,
      house: house,
    );
    return count < 2;
  }

  static Future<void> createAthleticsRegistration({
    required String fullName,
    required DateTime dateOfBirth,
    required String division,
    required String gender,
    required String house,
    required String eventName,
  }) async {
    // Insert into athletics-specific table (keeps existing slot checks and admin UX intact).
    // Table columns are (see supabase_athletics.sql):
    // full_name, date_of_birth, gender, division, house, event_name, created_at

    final athPayload = <String, dynamic>{
      'full_name': fullName.trim(),
      'date_of_birth': dateOfBirth.toIso8601String().split('T').first,
      'gender': gender,
      'division': division,
      'house': house,
      'event_name': eventName,
      'created_at': DateTime.now().toIso8601String(),
    };

    debugPrint(
        '[Supabase][Athletics] EXACT payload to insert into athletics_registrations: $athPayload');
    try {
      debugPrint('[Supabase] Inserting into athletics_registrations.');
      debugPrint('[Supabase] athletics_registrations payload: $athPayload');
      final athResp = await _client
          .from('athletics_registrations')
          .insert(athPayload)
          .select()
          .maybeSingle();
      debugPrint(
          '[Supabase] athletics_registrations.insert response: $athResp');
    } catch (e) {
      // Detailed logging for PostgrestException and others
      if (e is PostgrestException) {
        debugPrint(
            '[Supabase][PostgrestException] message=${e.message} details=${e.details} hint=${e.hint} code=${e.code}');
      } else {
        debugPrint('[Supabase] athletics_registrations.insert error: $e');
      }
      // Rethrow so callers (UI) can show user-friendly message if needed
      rethrow;
    }

    // Best-effort mirror insert into unified registrations table.
    // Non-fatal: athletics_registrations is the source of truth for athletics submission.
    try {
      final studentId = _currentUser?.id;
      if (studentId == null || studentId.isEmpty) {
        debugPrint(
            '[Supabase][Athletics] Mirror skipped: current user id is null/empty');
      } else {
        // NOTE: Your unified `registrations` schema includes `event_id` (NOT NULL) via FK.
        // This mirror currently only has `event_name`, so it may fail due to constraints/RLS.
        // Keep it best-effort by swallowing any PostgrestException.
        final formData = {
          'full_name': fullName.trim(),
          'dob': dateOfBirth.toIso8601String().split('T').first,
          'date_of_birth': dateOfBirth.toIso8601String().split('T').first,
          'division': division,
          'gender': gender,
          'house': house,
          'place': null,
          'performance': null,
        };

        final regPayload = {
          'student_id': studentId,
          'module_type': 'Athletics',
          'event_name': eventName,
          'form_data': formData,
          'status': 'Pending',
          'created_at': DateTime.now().toIso8601String(),
        };

        debugPrint(
            '[Supabase][Athletics] Attempting mirror insert into registrations');
        debugPrint(
            '[Supabase][Athletics] mirror registrations payload: $regPayload');

        final regResp = await _client
            .from('registrations')
            .insert(regPayload)
            .select()
            .maybeSingle();

        debugPrint(
            '[Supabase][Athletics] registrations.insert response (mirror): $regResp');
      }
    } on PostgrestException catch (e) {
      debugPrint(
          '[Supabase][Athletics][Mirror] PostgrestException: message=${e.message} details=${e.details} hint=${e.hint} code=${e.code}');
      // Non-fatal.
    } catch (e) {
      debugPrint('[Supabase][Athletics][Mirror] error: $e');
      // Non-fatal.
    }
  }

  static Future<List<Map<String, dynamic>>> fetchAllAthleticsRegistrations({
    String? eventName,
    String? division,
    String? house,
    String? gender,
  }) async {
    final rows = await _fetchAllAthleticsRows();
    return rows.where((m) {
      if (eventName != null && m['event_name']?.toString() != eventName) {
        return false;
      }
      if (division != null && m['division']?.toString() != division) {
        return false;
      }
      if (house != null && m['house']?.toString() != house) {
        return false;
      }
      if (gender != null && m['gender']?.toString() != gender) {
        return false;
      }
      return true;
    }).toList();
  }

  static Future<void> deleteAthleticsRegistration(String id) async {
    try {
      debugPrint('[Supabase] Deleting athletics_registrations id=$id');
      await _client.from('athletics_registrations').delete().eq('id', id);
      debugPrint('[Supabase] Deleted athletics_registrations id=$id');
    } catch (e) {
      debugPrint('[Supabase] deleteAthleticsRegistration error: $e');
      throw Exception('Unable to delete athletics registration: $e');
    }
  }

  static Future<void> updateAthleticsTiming({
    required String id,
    required double? timing,
  }) async {
    try {
      await _client
          .from('athletics_registrations')
          .update({'timing': timing}).eq('id', id);
    } catch (e) {
      debugPrint('[Supabase] updateAthleticsTiming error: $e');
      throw Exception('Unable to update timing: $e');
    }
  }

  static Future<void> updateAthleticsRegistration(
    String id, {
    String? fullName,
    DateTime? dateOfBirth,
    String? division,
    String? gender,
    String? house,
    String? eventName,
  }) async {
    final payload = <String, dynamic>{};
    if (fullName != null) payload['full_name'] = fullName.trim();
    if (dateOfBirth != null) {
      payload['date_of_birth'] = dateOfBirth.toIso8601String().split('T').first;
    }
    if (division != null) payload['division'] = division;
    if (gender != null) payload['gender'] = gender;
    if (house != null) payload['house'] = house;
    if (eventName != null) payload['event_name'] = eventName;

    if (payload.isEmpty) return;
    try {
      debugPrint(
          '[Supabase] Updating athletics_registrations id=$id payload=$payload');
      await _client
          .from('athletics_registrations')
          .update(payload)
          .eq('id', id);
      debugPrint('[Supabase] Updated athletics_registrations id=$id');
    } catch (e) {
      debugPrint('[Supabase] updateAthleticsRegistration error: $e');
      throw Exception('Unable to update athletics registration: $e');
    }
  }

  static Future<List<Map<String, dynamic>>> fetchAthleticsRegistrationsFaculty({
    String? eventName,
    String? division,
    String? house,
    String? gender,
  }) async {
    // Same query as admin but faculty UI is read-only; DB RLS controls access.
    return fetchAllAthleticsRegistrations(
      eventName: eventName,
      division: division,
      house: house,
      gender: gender,
    );
  }

  // Finals generation: select top 2 performers from each heat by performance
  static Future<void> generateFinalsFromHeats({
    required String eventName,
    required String division,
    String? gender,
  }) async {
    try {
      debugPrint(
          '[Supabase] Generating finals for event=$eventName, division=$division, gender=$gender');

      // Fetch the event details to determine if it's timing or distance
      final eventResp = await _client
          .from('athletics_events')
          .select()
          .eq('event_name', eventName)
          .maybeSingle();

      final eventDetails = eventResp is Map<String, dynamic> ? eventResp : null;
      final isTiming =
          eventDetails?['event_type']?.toString().toLowerCase() == 'timing';

      debugPrint(
          '[Supabase] Event type: ${isTiming == true ? 'timing' : 'distance'}');

      // Query athletics_registrations with performance data
      var query = _client
          .from('athletics_registrations')
          .select()
          .eq('event_name', eventName)
          .eq('division', division);

      // Supabase SDK version mismatch: PostgrestTransformBuilder does not support eq() chaining.
      // Use inFilter() instead for optional gender.
      if (gender != null) {
        query = query.inFilter('gender', [gender]);
      }

      final registrations = await query;

      // Group by heat (we need to infer heats from the data)
      // For now, split into two groups: first half = heat 1, second half = heat 2
      final Map<int, List<Map<String, dynamic>>> heatMap = {};
      final half = (registrations.length / 2).ceil();

      heatMap[1] = [];
      heatMap[2] = [];

      for (var i = 0; i < registrations.length; i++) {
        final r = Map<String, dynamic>.from(registrations[i] as Map);
        if (i < half) {
          heatMap[1]!.add(r);
        } else {
          heatMap[2]!.add(r);
        }
      }

      // Select top 2 from each heat
      final finalists = <Map<String, dynamic>>[];
      final seenIds = <String>{};

      for (final heatEntry in heatMap.entries) {
        final heatNum = heatEntry.key;
        final athletes = heatEntry.value;

        // Sort athletes by performance
        athletes.sort((a, b) {
          final perfA = a['performance']?.toString().trim() ?? '';
          final perfB = b['performance']?.toString().trim() ?? '';

          if (perfA.isEmpty) return 1;
          if (perfB.isEmpty) return -1;

          try {
            final numA = double.parse(perfA);
            final numB = double.parse(perfB);

            // For timing: lower is better; for distance: higher is better
            if (isTiming) {
              return numA.compareTo(numB);
            } else {
              return numB.compareTo(numA);
            }
          } catch (_) {
            return 0;
          }
        });

        // Take top 2 from this heat
        for (var i = 0; i < 2 && i < athletes.length; i++) {
          final athlete = athletes[i];
          final id = athlete['id']?.toString() ?? '';

          // Prevent duplicates
          if (id.isNotEmpty && !seenIds.contains(id)) {
            seenIds.add(id);
            finalists.add({
              'registration_id': id,
              'full_name': athlete['full_name'] ?? '',
              'house': athlete['house'] ?? '',
              'gender': athlete['gender'] ?? '',
              'division': division,
              'event_name': eventName,
              'heat_qualified_from': heatNum,
              'heat_performance': athlete['performance'] ?? '',
              'finals_performance': '',
              'lane': finalists.length + 1,
              'created_at': DateTime.now().toIso8601String(),
            });
          }
        }
      }

      debugPrint('[Supabase] Generated ${finalists.length} finalists');

      // Insert into athletics_finals table
      if (finalists.isNotEmpty) {
        await _client.from('athletics_finals').insert(finalists);
        await logAdminAction(
          actionType: 'finals_generated',
          description:
              'Generated ${finalists.length} finalists for $eventName ($division${gender != null ? ', $gender' : ''})',
        );
      }
    } catch (e) {
      debugPrint('[Supabase] generateFinalsFromHeats error: $e');
      rethrow;
    }
  }

  // Fetch finals for display
  static Future<List<Map<String, dynamic>>> fetchFinals({
    required String eventName,
    required String division,
    String? gender,
  }) async {
    try {
      // Some supabase_flutter/Postgrest SDK versions used in this project do not
      // support chaining transform builders (eq/inFilter). To stay compatible,
      // fetch first then filter in Dart.
      final response = await _client
          .from('athletics_finals')
          .select()
          .order('lane', ascending: true);

      final filtered = response.where((row) {
        final m = Map<String, dynamic>.from(row as Map);
        final eventOk = m['event_name']?.toString() == eventName;
        final divisionOk = m['division']?.toString() == division;
        final genderOk = gender == null || m['gender']?.toString() == gender;
        return eventOk && divisionOk && genderOk;
      }).toList();

      return filtered.map((e) => Map<String, dynamic>.from(e as Map)).toList();

      /*
      var query = _client
          .from('athletics_finals')
          .select()
          .eq('event_name', eventName)
          .eq('division', division)
          .order('lane', ascending: true);

      if (gender != null) {
        query = query.inFilter('gender', [gender]);
      }

      final response = await query;
      */

      return response.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (e) {
      debugPrint('[Supabase] fetchFinals error: $e');
      return [];
    }
  }

  // Update finals performance
  static Future<void> updateFinalsPerformance({
    required String finalsId,
    required String performance,
  }) async {
    try {
      await _client
          .from('athletics_finals')
          .update({'finals_performance': performance}).eq('id', finalsId);

      await logAdminAction(
        actionType: 'finals_performance_updated',
        description: 'Updated finals performance for finalist $finalsId',
      );
    } catch (e) {
      debugPrint('[Supabase] updateFinalsPerformance error: $e');
      rethrow;
    }
  }

  // Update athletics place
  static Future<void> updateAthleticsPlace(
    String id,
    String place,
  ) async {
    try {
      await _client
          .from('athletics_registrations')
          .update({'place': place}).eq('id', id);
    } catch (e) {
      debugPrint('[Supabase] updateAthleticsPlace error: $e');
      rethrow;
    }
  }

  // Update athletics performance
  static Future<void> updateAthleticsPerformance(
    String id,
    String performance,
  ) async {
    try {
      await _client
          .from('athletics_registrations')
          .update({'performance': performance}).eq('id', id);
    } catch (e) {
      debugPrint('[Supabase] updateAthleticsPerformance error: $e');
      rethrow;
    }
  }
}
