import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_service.dart';

class GamesService {
  static SupabaseClient get _client => Supabase.instance.client;

  static Future<void> submitRegistration({
    required String sportType,
    required Map<String, dynamic> formData,
    required String studentId,
  }) async {
    // Delegate to unified registration API so all modules use the same table structure.
    await SupabaseService.registerSubmission(
        studentId, 'Games', sportType, formData);
  }

  static Future<List<Map<String, dynamic>>> fetchMyGameRegistrations(
      String studentId) async {
    if (studentId.isEmpty) return [];

    // Prefer rows recorded with module_type='Games' and event stored in event_name.
    final response = await _client
        .from('registrations')
        .select('*, student:student_id(*)')
        .eq('student_id', SupabaseService.authUserId ?? studentId);

    final normalized = _normalizeResponse(response);
    const allowed = ['Basketball', 'Volleyball', 'Chess', 'Table Tennis'];

    // Support both legacy rows (sport_type) and unified rows (module_type/event_name).
    return normalized.where((row) {
      final module = row['module_type']?.toString();
      final eventName = row['event_name']?.toString();
      final legacySport = row['sport_type']?.toString();
      final formData =
          Map<String, dynamic>.from(row['form_data'] as Map? ?? {});
      final appUserId = formData['app_user_id']?.toString();
      final belongsToStudent = row['student_id']?.toString() == studentId ||
          appUserId == studentId ||
          row['student_id']?.toString() == SupabaseService.authUserId;
      if (!belongsToStudent) return false;
      if (module != null && module.toLowerCase() == 'games') {
        return allowed.contains(eventName);
      }
      if (legacySport != null) return allowed.contains(legacySport);
      return false;
    }).toList();
  }

  static Future<List<Map<String, dynamic>>> fetchRegistrationsBySport(
      String sportType) async {
    final response = await _client
        .from('registrations')
        .select('*, student:student_id(*)')
        .or('sport_type.eq.$sportType,module_type.eq.Games,event_name.eq.$sportType');

    return _normalizeResponse(response);
  }

  static bool isStudentUser() {
    return SupabaseService.currentUser?.role?.toLowerCase() == 'student';
  }

  static List<Map<String, dynamic>> _normalizeResponse(dynamic response) {
    if (response == null) return [];
    return (response as List<dynamic>).map((item) {
      final row = Map<String, dynamic>.from(item as Map<String, dynamic>);
      if (row['student'] != null) {
        row['student_profile'] = Map<String, dynamic>.from(row['student']);
      }
      return row;
    }).toList();
  }
}
