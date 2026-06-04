import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/athletics_model.dart';
import '../models/athletics_event_management_model.dart';
import 'supabase_service.dart';

class AthleticsService {
  static final AthleticsService _instance = AthleticsService._internal();

  static const String _heatsTable = 'athletics_heats';
  static const String _finalsTable = 'athletics_finals';

  factory AthleticsService() {
    return _instance;
  }

  AthleticsService._internal();

  final SupabaseClient _client = Supabase.instance.client;
  static const String _tableName = 'athletics_registrations';

  // Register a student for an athletic event
  Future<AthleticsRegistration?> registerStudent(
    AthleticsRegistration registration,
  ) async {
    try {
      // Check slot availability
      final isSlotAvailable = await checkEventSlotAvailability(
        eventName: registration.eventName,
        division: registration.division,
        house: registration.house,
      );

      if (!isSlotAvailable) {
        throw Exception('Slots Already Filled for this event');
      }

      // Validate division eligibility
      final division = AthleticsDivision.fromString(registration.division);
      if (division == null || !division.isEligible(registration.dateOfBirth)) {
        throw Exception('Student is not eligible for this division');
      }

      // Insert registration
      try {
        final payload = registration.toMap();
        debugPrint(
            '[Supabase][AthleticsService] Inserting into $_tableName: $payload');
        final response =
            await _client.from(_tableName).insert(payload).select().single();
        debugPrint('[Supabase][AthleticsService] insert response: $response');
        return AthleticsRegistration.fromMap(response);
      } catch (e) {
        debugPrint('[Supabase][AthleticsService] insert error: $e');
        rethrow;
      }
    } catch (e) {
      rethrow;
    }
  }

  // Check if slots are available for an event (max 2 per house per division)
  Future<bool> checkEventSlotAvailability({
    required String eventName,
    required String division,
    required String house,
  }) async {
    try {
      final response = await _client
          .from(_tableName)
          .select()
          .eq('event_name', eventName)
          .eq('division', division)
          .eq('house', house)
          .eq('status', 'registered');

      return (response as List).length < 2;
    } catch (e) {
      return false;
    }
  }

  // Get count of registrations for an event (event + division + house)
  Future<int> getEventRegistrationCount({
    required String eventName,
    required String division,
    required String house,
  }) async {
    try {
      final response = await _client
          .from(_tableName)
          .select()
          .eq('event_name', eventName)
          .eq('division', division)
          .eq('house', house)
          .eq('status', 'registered');

      return (response as List).length;
    } catch (e) {
      return 0;
    }
  }

  /// Enforce: max 8 participants per (event + division)
  Future<int> getEventDivisionRegistrationCount({
    required String eventName,
    required String division,
  }) async {
    try {
      final response = await _client
          .from(_tableName)
          .select()
          .eq('event_name', eventName)
          .eq('division', division)
          .eq('status', 'registered');

      return (response as List).length;
    } catch (e) {
      return 0;
    }
  }

  Future<bool> checkMaxParticipantsPerEventDivision({
    required String eventName,
    required String division,
    int maxParticipants = 8,
  }) async {
    final count = await getEventDivisionRegistrationCount(
      eventName: eventName,
      division: division,
    );
    return count < maxParticipants;
  }

  // Get all registrations (admin view)
  Future<List<AthleticsRegistration>> getAllRegistrations() async {
    try {
      final response = await _client
          .from(_tableName)
          .select()
          .order('created_at', ascending: false);

      return List<AthleticsRegistration>.from(
        (response as List).map((x) => AthleticsRegistration.fromMap(x)),
      );
    } catch (e) {
      return [];
    }
  }

  // Filter registrations by event
  Future<List<AthleticsRegistration>> filterByEvent(String eventName) async {
    try {
      final response = await _client
          .from(_tableName)
          .select()
          .eq('event_name', eventName)
          .order('created_at', ascending: false);

      return List<AthleticsRegistration>.from(
        (response as List).map((x) => AthleticsRegistration.fromMap(x)),
      );
    } catch (e) {
      return [];
    }
  }

  // Filter registrations by division
  Future<List<AthleticsRegistration>> filterByDivision(
    String division,
  ) async {
    try {
      final response = await _client
          .from(_tableName)
          .select()
          .eq('division', division)
          .order('created_at', ascending: false);

      return List<AthleticsRegistration>.from(
        (response as List).map((x) => AthleticsRegistration.fromMap(x)),
      );
    } catch (e) {
      return [];
    }
  }

  // Filter registrations by house
  Future<List<AthleticsRegistration>> filterByHouse(String house) async {
    try {
      final response = await _client
          .from(_tableName)
          .select()
          .eq('house', house)
          .order('created_at', ascending: false);

      return List<AthleticsRegistration>.from(
        (response as List).map((x) => AthleticsRegistration.fromMap(x)),
      );
    } catch (e) {
      return [];
    }
  }

  // Filter registrations by gender
  Future<List<AthleticsRegistration>> filterByGender(String gender) async {
    try {
      final response = await _client
          .from(_tableName)
          .select()
          .eq('gender', gender)
          .order('created_at', ascending: false);

      return List<AthleticsRegistration>.from(
        (response as List).map((x) => AthleticsRegistration.fromMap(x)),
      );
    } catch (e) {
      return [];
    }
  }

  // Advanced filter
  Future<List<AthleticsRegistration>> filterRegistrations({
    String? eventName,
    String? division,
    String? house,
    String? gender,
  }) async {
    try {
      var query = _client.from(_tableName).select();

      if (eventName != null) {
        query = query.eq('event_name', eventName);
      }
      if (division != null) {
        query = query.eq('division', division);
      }
      if (house != null) {
        query = query.eq('house', house);
      }
      if (gender != null) {
        query = query.eq('gender', gender);
      }

      final response = await query
          .eq('status', 'registered')
          .order('created_at', ascending: false);

      return List<AthleticsRegistration>.from(
        (response as List).map((x) => AthleticsRegistration.fromMap(x)),
      );
    } catch (e) {
      return [];
    }
  }

  // Update specific fields (Place, Performance, Date, Venue)
  Future<void> updateField(
    String id,
    Map<String, dynamic> data,
  ) async {
    try {
      await _client.from(_tableName).update(data).eq('id', id);
    } catch (e) {
      debugPrint('[Supabase][AthleticsService] update error: $e');
      rethrow;
    }
  }

  // Deprecated: updateRegistration replaced by updateField for spreadsheet mode
  Future<AthleticsRegistration?> updateRegistration(
    String id,
    AthleticsRegistration registration,
  ) async {
    try {
      final response = await _client
          .from(_tableName)
          .update(registration.toMap())
          .eq('id', id)
          .select()
          .single();

      return AthleticsRegistration.fromMap(response);
    } catch (e) {
      rethrow;
    }
  }

  // Delete registration (admin only)
  Future<bool> deleteRegistration(String id) async {
    try {
      await _client.from(_tableName).delete().eq('id', id);
      return true;
    } catch (e) {
      return false;
    }
  }

  // Get event statistics
  Future<Map<String, int>> getEventStatistics(String eventName) async {
    try {
      final response = await _client
          .from(_tableName)
          .select()
          .eq('event_name', eventName)
          .eq('status', 'registered');

      final registrations = List<AthleticsRegistration>.from(
        (response as List).map((x) => AthleticsRegistration.fromMap(x)),
      );

      final stats = <String, int>{};
      for (final reg in registrations) {
        final key = '${reg.division}-${reg.house}';
        stats[key] = (stats[key] ?? 0) + 1;
      }

      return stats;
    } catch (e) {
      return {};
    }
  }

  // Get total registrations count
  Future<int> getTotalRegistrationsCount() async {
    try {
      final response =
          await _client.from(_tableName).select().count(CountOption.exact);
      return response.count;
    } catch (e) {
      return 0;
    }
  }

  // Check if student is already registered for an event
  Future<bool> isStudentAlreadyRegistered(
    String fullName,
    String eventName,
    String division,
  ) async {
    try {
      final response = await _client
          .from(_tableName)
          .select()
          .eq('full_name', fullName)
          .eq('event_name', eventName)
          .eq('division', division)
          .eq('status', 'registered');

      return (response as List).isNotEmpty;
    } catch (e) {
      return false;
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Event management: Heats/Finals
  // ─────────────────────────────────────────────────────────────────────────

  Future<List<AthleticsHeatRow>> fetchHeats({
    required String eventName,
    required String division,
    required int heatNumber,
  }) async {
    try {
      final response = await _client
          .from(_heatsTable)
          .select('*, athletics_registrations(id, gender, division)')
          .eq('event_name', eventName)
          .eq('division', division)
          .eq('heat_number', heatNumber)
          .order('lane', ascending: true);

      return List<AthleticsHeatRow>.from(
        (response as List).map((x) {
          final map = Map<String, dynamic>.from(x as Map);
          // Extract gender and division from joined table
          if (map['athletics_registrations'] != null) {
            final reg = map['athletics_registrations'];
            map['gender'] = reg['gender'];
            map['division'] = reg['division'];
          }
          return AthleticsHeatRow.fromMap(map);
        }),
      );
    } catch (e) {
      return [];
    }
  }

  Future<List<AthleticsFinalRow>> fetchFinals({
    required String eventName,
    required String division,
  }) async {
    try {
      final response = await _client
          .from(_finalsTable)
          .select('*')
          .eq('event_name', eventName)
          .eq('division', division)
          .order('lane', ascending: true);

      return List<AthleticsFinalRow>.from(
        (response as List).map((x) =>
            AthleticsFinalRow.fromMap(Map<String, dynamic>.from(x as Map))),
      );
    } catch (e) {
      return [];
    }
  }

  Future<void> generateFinalsFromHeats({
    required String eventName,
    required String division,
    required int bestFromHeatCount,
  }) async {
    // Fetch both heats
    final heat1Rows = await fetchHeats(
      eventName: eventName,
      division: division,
      heatNumber: 1,
    );
    final heat2Rows = await fetchHeats(
      eventName: eventName,
      division: division,
      heatNumber: 2,
    );

    // Qualification-based validation: do NOT require every lane in every heat.
    // Only use athletes with valid (non-null) timing.
    final heat1Timed = heat1Rows.where((r) => r.timing != null).toList();
    final heat2Timed = heat2Rows.where((r) => r.timing != null).toList();

    if (heat1Timed.length < bestFromHeatCount ||
        heat2Timed.length < bestFromHeatCount) {
      throw Exception(
          'Insufficient valid heat timings to generate finals (need $bestFromHeatCount timed athletes per heat).');
    }

    // Sort by timing (lower is better for running events)
    final heat1Sorted = [...heat1Rows]
      ..sort((a, b) => (a.timing as num).compareTo(b.timing as num));
    final heat2Sorted = [...heat2Rows]
      ..sort((a, b) => (a.timing as num).compareTo(b.timing as num));

    // Get top performers from each heat
    final finalists = <Map<String, dynamic>>[];

    // Top 2 from Heat 1
    for (int i = 0; i < bestFromHeatCount && i < heat1Sorted.length; i++) {
      final athlete = heat1Sorted[i];
      finalists.add({
        'registration_id': athlete.registrationId,
        'full_name': athlete.fullName,
        'house': athlete.house,
        'gender': athlete.gender,
        'division': athlete.division,
        'heat_qualified_from': 1,
        'heat_performance': athlete.timing,
      });
    }

    // Top 2 from Heat 2
    for (int i = 0; i < bestFromHeatCount && i < heat2Sorted.length; i++) {
      final athlete = heat2Sorted[i];
      finalists.add({
        'registration_id': athlete.registrationId,
        'full_name': athlete.fullName,
        'house': athlete.house,
        'gender': athlete.gender,
        'division': athlete.division,
        'heat_qualified_from': 2,
        'heat_performance': athlete.timing,
      });
    }

    // Validate no duplicates
    final uniqueIds = <String>{};
    for (final f in finalists) {
      final id = f['registration_id'] as String;
      if (uniqueIds.contains(id)) {
        throw Exception('Duplicate participant found in finals.');
      }
      uniqueIds.add(id);
    }

    // Clear existing finals
    await _client
        .from(_finalsTable)
        .delete()
        .eq('event_name', eventName)
        .eq('division', division);

    // Insert finalists with lane assignments
    final payload = <Map<String, dynamic>>[];
    for (int i = 0; i < finalists.length; i++) {
      payload.add({
        ...finalists[i],
        'event_name': eventName,
        'division': division,
        'lane': i + 1,
      });
    }

    if (payload.isNotEmpty) {
      await _client.from(_finalsTable).insert(payload);
      await SupabaseService.logAdminAction(
        actionType: 'finals_generated',
        description:
            'Generated finals for $eventName/$division with ${payload.length} finalists.',
      );
    }
  }

  Future<void> generateHeatsAndFinals({
    required String eventName,
    required String division,
    required int maxParticipants,
    required int bestFromHeatCount,
    required int finalsLaneCount,
  }) async {
    // Validation
    final count = await getEventDivisionRegistrationCount(
      eventName: eventName,
      division: division,
    );

    if (count == 0) {
      throw Exception('No participants registered for this Event + Division.');
    }

    if (count > maxParticipants) {
      throw Exception(
          'Event/Division has more than $maxParticipants participants.');
    }

    // Load registered participants
    final response = await _client
        .from(_tableName)
        .select('id, full_name, house')
        .eq('event_name', eventName)
        .eq('division', division)
        .eq('status', 'registered')
        .order('created_at', ascending: false);

    final regs = List<Map<String, dynamic>>.from(
      (response as List).map((e) => Map<String, dynamic>.from(e as Map)),
    );

    // Clear existing heats/finals for this event/division
    await _client
        .from(_heatsTable)
        .delete()
        .eq('event_name', eventName)
        .eq('division', division);

    await _client
        .from(_finalsTable)
        .delete()
        .eq('event_name', eventName)
        .eq('division', division);

    // ─────────────────────────────────────────────────────────────────────────
    // Heat generation (HOUSE-balanced, deterministic; no random shuffling)
    // ─────────────────────────────────────────────────────────────────────────

    // EXACTLY per your lane rules:
    // 1) Group registrations by house (deterministic registration order kept).
    // 2) heatCount = max house size.
    // 3) Athlete index 0 from each house -> Heat 1.
    // 4) Athlete index 1 from each house -> Heat 2.
    // 5) Continue similarly for additional heats.

    // Group registrations by *valid* house.
    final houseGroups = <String, List<Map<String, dynamic>>>{};
    for (final reg in regs) {
      final rawHouse = (reg['house']?.toString() ?? '').trim();
      final parsedHouse = House.fromString(rawHouse);
      if (parsedHouse == null) continue;
      // Deterministic: regs is already ordered by created_at descending.
      houseGroups.putIfAbsent(parsedHouse.name, () => []).add(reg);
    }

    final largestHouseCount = houseGroups.values.fold<int>(0, (prev, list) {
      return list.length > prev ? list.length : prev;
    });

    if (largestHouseCount == 0) {
      await SupabaseService.logAdminAction(
        actionType: 'heat_generation',
        description:
            'Generated heats for $eventName/$division but found no valid houses.',
      );
      return;
    }

    final heatCount = largestHouseCount;

    // Heat buckets indexed by (heatIndex = heatNumber - 1)
    final List<List<Map<String, dynamic>>> heatBuckets =
        List.generate(heatCount, (_) => <Map<String, dynamic>>[]);

    // Generate heats house-by-house using your rule:
    // - A heat contains at most one participant from each house whenever possible.
    // - No Random, no shuffling.
    // - We iterate athlete index per house, which guarantees a single from each house in Heat 1,
    //   Heat 2 gets the next remaining athlete from each house, etc.
    for (int athleteIndex = 0; athleteIndex < heatCount; athleteIndex++) {
      final heatIndex = athleteIndex;
      for (final house in House.houses) {
        final athletesForHouse = houseGroups[house.name] ?? const [];
        if (athleteIndex >= athletesForHouse.length) continue;
        heatBuckets[heatIndex].add(athletesForHouse[athleteIndex]);
      }
    }

    final List<Map<String, dynamic>> heatsPayload = [];
    // Convert bucket allocations to heat payload rows with deterministic lane assignments.
    // Lane numbers must restart for every heat.
    for (var heatIndex = 0; heatIndex < heatBuckets.length; heatIndex++) {
      final heatNumber = heatIndex + 1;
      for (var laneCounter = 0;
          laneCounter < heatBuckets[heatIndex].length;
          laneCounter++) {
        final athlete = heatBuckets[heatIndex][laneCounter];
        heatsPayload.add({
          'event_name': eventName,
          'division': division,
          'heat_number': heatNumber,
          'lane': laneCounter + 1,
          'registration_id': athlete['id'],
          'full_name': athlete['full_name'],
          'house': athlete['house'],
        });
      }
    }

    await SupabaseService.logAdminAction(
      actionType: 'heat_generation',
      description:
          'Generated $heatCount house-balanced heats for $eventName/$division (each heat max 1 per house when possible).',
    );

    if (heatsPayload.isNotEmpty) {
      await _client.from(_heatsTable).insert(heatsPayload);
    }

    // Finals generation: select top performers across heats (by timing)
    // Only generate finals if enough athletes have recorded timings.
    final finalsPayload = <Map<String, dynamic>>[];

    final qualified = await _client
        .from(_heatsTable)
        .select('registration_id, full_name, house, timing')
        .eq('event_name', eventName)
        .eq('division', division)
        .order('timing', ascending: true)
        .limit(finalsLaneCount);

    final qualifiedList = <Map<String, dynamic>>[];
    if (qualified is List) {
      // Filter for non-null timings
      qualifiedList.addAll(
        qualified
            .map((e) => Map<String, dynamic>.from(e as Map))
            .where((e) => e['timing'] != null)
            .toList(),
      );
    }

    if (qualifiedList.length >= finalsLaneCount) {
      for (var i = 0; i < qualifiedList.length && i < finalsLaneCount; i++) {
        final q = qualifiedList[i];
        finalsPayload.add({
          'event_name': eventName,
          'division': division,
          'lane': i + 1,
          'registration_id': q['registration_id'],
          'full_name': q['full_name'],
          'house': q['house'],
          'timing': q['timing'],
        });
      }

      if (finalsPayload.isNotEmpty) {
        await _client.from(_finalsTable).insert(finalsPayload);
        await SupabaseService.logAdminAction(
          actionType: 'finals_generated',
          description:
              'Generated finals for $eventName/$division with ${finalsPayload.length} lanes.',
        );
      }
    } else {
      await SupabaseService.logAdminAction(
        actionType: 'finals_not_generated',
        description:
            'Insufficient recorded timings to generate finals for $eventName/$division (found ${qualifiedList.length}, need $finalsLaneCount).',
      );
    }
  }

  Future<void> shuffleHeatLanes({
    required String eventName,
    required String division,
    required int heatNumber,
    required int minLane,
    required int maxLane,
  }) async {
    // Keep deterministic behavior for heat generation. Do NOT use Random/shuffle.
    // This method intentionally does not change lane assignments.
  }

  Future<void> updateHeatTiming({
    required String eventName,
    required String division,
    required int heatNumber,
    required String registrationId,
    required num? timing,
  }) async {
    await _client
        .from(_heatsTable)
        .update({'timing': timing})
        .eq('event_name', eventName)
        .eq('division', division)
        .eq('heat_number', heatNumber)
        .eq('registration_id', registrationId);

    // Sync results to master athletics_registrations table using the 'performance' field
    await _client
        .from(_tableName)
        .update({'performance': timing?.toString()}).eq('id', registrationId);

    // If both heats have timings, qualify best2 -> finals.
    await _generateFinalsByQualification(
        eventName: eventName,
        division: division,
        bestFromHeatCount: 2,
        finalsLaneCount: 4);
  }

  Future<void> updateFinalTiming({
    required String eventName,
    required String division,
    required String registrationId,
    required num? timing,
  }) async {
    await _client
        .from(_finalsTable)
        .update({'timing': timing})
        .eq('event_name', eventName)
        .eq('division', division)
        .eq('registration_id', registrationId);

    // Sync final results to master athletics_registrations table
    await _client
        .from(_tableName)
        .update({'performance': timing?.toString()}).eq('id', registrationId);
  }

  Future<void> shuffleFinalsLanes({
    required String eventName,
    required String division,
    required int minLane,
    required int maxLane,
  }) async {
    // Intentionally no-op: lane order is assigned deterministically during
    // finals qualification and must not be randomly shuffled.
  }

  Future<void> _generateFinalsByQualification({
    required String eventName,
    required String division,
    required int bestFromHeatCount,
    required int finalsLaneCount,
  }) async {
    final heat1Rows = await fetchHeats(
      eventName: eventName,
      division: division,
      heatNumber: 1,
    );
    final heat2Rows = await fetchHeats(
      eventName: eventName,
      division: division,
      heatNumber: 2,
    );

    // Only generate if we have at least bestFromHeatCount timings in both heats.
    final heat1Timed = heat1Rows.where((r) => r.timing != null).toList();
    final heat2Timed = heat2Rows.where((r) => r.timing != null).toList();

    if (heat1Timed.length < bestFromHeatCount ||
        heat2Timed.length < bestFromHeatCount) {
      return;
    }

    final best1 = [...heat1Timed]
      ..sort((a, b) => (a.timing as num).compareTo(b.timing as num));
    final best2 = [...heat2Timed]
      ..sort((a, b) => (a.timing as num).compareTo(b.timing as num));

    final qualifiedIds = <String>[];
    for (int i = 0; i < bestFromHeatCount && i < best1.length; i++) {
      qualifiedIds.add(best1[i].registrationId);
    }
    for (int i = 0; i < bestFromHeatCount && i < best2.length; i++) {
      qualifiedIds.add(best2[i].registrationId);
    }

    final qualified = <String, AthleticsHeatRow>{};
    for (final r in heat1Rows) {
      if (qualifiedIds.contains(r.registrationId))
        qualified[r.registrationId] = r;
    }
    for (final r in heat2Rows) {
      if (qualifiedIds.contains(r.registrationId))
        qualified[r.registrationId] = r;
    }

    // Clear existing finals and insert qualified
    await _client
        .from(_finalsTable)
        .delete()
        .eq('event_name', eventName)
        .eq('division', division);

    final payload = <Map<String, dynamic>>[];
    for (int lane = 1; lane <= finalsLaneCount; lane++) {
      final regId = qualifiedIds[lane - 1];
      final r = qualified[regId];
      if (r == null) continue;
      payload.add({
        'event_name': eventName,
        'division': division,
        'lane': lane,
        'registration_id': regId,
        'full_name': r.fullName,
        'house': r.house,
        'timing': r.timing,
      });
    }

    if (payload.isNotEmpty) {
      await _client.from(_finalsTable).insert(payload);
    }
  }
}
