import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/athletics_event_management_model.dart';
import '../models/athletics_model.dart';
import '../services/athletics_service.dart';

class _DraftEntry {
  _DraftEntry({required this.text, this.value});
  String text;
  num? value;
}

class AthleticsEventController extends ChangeNotifier {
  AthleticsEventController({AthleticsService? service})
      : _service = service ?? AthleticsService();

  final AthleticsService _service;

  bool _loading = false;
  bool get loading => _loading;

  String? _error;
  String? get error => _error;

  String? _selectedEvent;
  String? get selectedEvent => _selectedEvent;

  String? _selectedDivision;
  String? get selectedDivision => _selectedDivision;

  // Supports heatCount > 2
  final Map<int, List<AthleticsHeatRow>> heatsByNumber = {};
  List<AthleticsFinalRow> finals = const [];
  List<AthleticsRegistration> fieldRegistrations = [];

  final Map<String, _DraftEntry> _drafts = {};
  final Map<String, Timer> _debounceTimers = {};

  // For input performance: update drafts without rebuilding whole screen.
  // Table widgets can read draft text/value from here.
  String? draftTextFor(String registrationId) => _drafts[registrationId]?.text;
  num? draftValueFor(String registrationId) => _drafts[registrationId]?.value;

  AthleticsUICategory get uiCategory {
    if (selectedEvent == null) return AthleticsUICategory.track;

    final e = selectedEvent!.toLowerCase();
    print("EVENT VALUE: $e"); // 👈 ADD THIS

    // High Jump (separate UI)
    if (e.contains('high jump')) {
      return AthleticsUICategory.highJump;
    }

    // Field Events
    if ((e.contains('long') && e.contains('jump')) ||
        (e.contains('triple') && e.contains('jump')) ||
        (e.contains('shot') && e.contains('put')) ||
        e.contains('discus')) {
      return AthleticsUICategory.field;
    }

    // Default → Track Events
    return AthleticsUICategory.track;
  }

  void setSelectedEvent(String? event) {
    _selectedEvent = event;
    notifyListeners(); // 🔥 VERY IMPORTANT
  }

  void setSelectedDivision(String? division) {
    _selectedDivision = division;
    notifyListeners(); // 🔥 VERY IMPORTANT
  }

  Future<void> refreshTables() async {
    if (_selectedEvent == null || _selectedDivision == null) return;

    _setLoading(true);
    try {
      if (uiCategory != AthleticsUICategory.track) {
        final results = await _service.filterRegistrations(
          eventName: _selectedEvent!,
          division: _selectedDivision!,
        );
        fieldRegistrations = results;
        heatsByNumber.clear();
        finals = const [];
        notifyListeners();
        _setLoading(false);
        return;
      }

      fieldRegistrations = const [];

      // Fetch Heats (Dynamic rendering)
      final heat1 = await _service.fetchHeats(
        eventName: _selectedEvent!,
        division: _selectedDivision!,
        heatNumber: 1,
      );
      final heat2 = await _service.fetchHeats(
        eventName: _selectedEvent!,
        division: _selectedDivision!,
        heatNumber: 2,
      );
      final finalRows = await _service.fetchFinals(
        eventName: _selectedEvent!,
        division: _selectedDivision!,
      );

      heatsByNumber
        ..clear()
        ..[1] = heat1
        ..[2] = heat2;
      finals = finalRows;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    } finally {
      _setLoading(false);
    }
  }

  Future<void> ensureGenerated() async {
    if (_selectedEvent == null || _selectedDivision == null) return;

    _setLoading(true);
    try {
      await _service.generateHeatsAndFinals(
        eventName: _selectedEvent!,
        division: _selectedDivision!,
        maxParticipants: 8,
        bestFromHeatCount: 2,
        finalsLaneCount: 4,
      );
      await refreshTables();
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  Future<void> continueToFinals() async {
    if (_selectedEvent == null || _selectedDivision == null) return;

    _setLoading(true);
    try {
      await _service.generateFinalsFromHeats(
        eventName: _selectedEvent!,
        division: _selectedDivision!,
        bestFromHeatCount: 2,
      );
      await refreshTables();
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  Future<void> shuffleHeatLanes(int heatNumber) async {
    if (_selectedEvent == null || _selectedDivision == null) return;

    _setLoading(true);
    try {
      await _service.shuffleHeatLanes(
        eventName: _selectedEvent!,
        division: _selectedDivision!,
        heatNumber: heatNumber,
        minLane: 1,
        maxLane: 8,
      );
      await refreshTables();
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  Future<void> shuffleFinalsLanes() async {
    if (_selectedEvent == null || _selectedDivision == null) return;

    _setLoading(true);
    try {
      await _service.shuffleFinalsLanes(
        eventName: _selectedEvent!,
        division: _selectedDivision!,
        minLane: 1,
        maxLane: 4,
      );
      await refreshTables();
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  void _setLoading(bool v) {
    _loading = v;
    _error = null;
    notifyListeners();
  }

  Future<void> updateFieldPerformance(
      String id, Map<String, dynamic> data) async {
    // This allows saving the '1st', '2nd', '3rd' or 'Heights' into the performance field
    // while keeping backend structure intact (storing as string/JSON or summary)
    await _service.updateField(id, data);
    // Update local state optimistically
    final idx = fieldRegistrations.indexWhere((r) => r.id == id);
    if (idx != -1) {
      fieldRegistrations[idx] = fieldRegistrations[idx].copyWith(
        performance: data['performance'],
        place: data['place'],
      );
      notifyListeners();
    }
  }

  num? _parseNumOrNull(String text) {
    final t = text.trim();
    if (t.isEmpty) return null;
    return num.tryParse(t);
  }

  void updateHeatTimingDraft({
    required int heatNumber,
    required String registrationId,
    required String rawText,
  }) {
    final value = _parseNumOrNull(rawText);
    _drafts[registrationId] = _DraftEntry(text: rawText, value: value);

    // Update visible in-memory rows without network calls.
    final rows = heatsByNumber[heatNumber];
    if (rows != null) {
      final idx = rows.indexWhere((r) => r.registrationId == registrationId);
      if (idx != -1) {
        final old = rows[idx];
        final updated = AthleticsHeatRow(
          registrationId: old.registrationId,
          fullName: old.fullName,
          house: old.house,
          gender: old.gender,
          division: old.division,
          lane: old.lane,
          timing: value,
        );
        final newList = [...rows];
        newList[idx] = updated;
        heatsByNumber[heatNumber] = newList;
      }
    }

    notifyListeners();
    _debounceCommitHeat(
      heatNumber: heatNumber,
      registrationId: registrationId,
      value: value,
    );
  }

  void updateFinalTimingDraft({
    required String registrationId,
    required String rawText,
  }) {
    final value = _parseNumOrNull(rawText);
    _drafts[registrationId] = _DraftEntry(text: rawText, value: value);

    final idx = finals.indexWhere((r) => r.registrationId == registrationId);
    if (idx != -1) {
      final old = finals[idx];
      final updated = AthleticsFinalRow(
        registrationId: old.registrationId,
        fullName: old.fullName,
        house: old.house,
        gender: old.gender,
        division: old.division,
        lane: old.lane,
        heatQualifiedFrom: old.heatQualifiedFrom,
        heatPerformance: old.heatPerformance,
        timing: value,
        rank: old.rank,
      );
      final newFinals = [...finals];
      newFinals[idx] = updated;
      finals = newFinals;
    }

    notifyListeners();
    _debounceCommitFinal(
      registrationId: registrationId,
      value: value,
    );
  }

  Future<void> commitHeatTimingNow({
    required int heatNumber,
    required String registrationId,
  }) async {
    if (_selectedEvent == null || _selectedDivision == null) return;
    final entry = _drafts[registrationId];
    final value = entry?.value;
    await _service.updateHeatTiming(
      eventName: _selectedEvent!,
      division: _selectedDivision!,
      heatNumber: heatNumber,
      registrationId: registrationId,
      timing: value,
    );
    await refreshTables();
  }

  Future<void> commitFinalTimingNow({
    required String registrationId,
  }) async {
    if (_selectedEvent == null || _selectedDivision == null) return;
    final entry = _drafts[registrationId];
    final value = entry?.value;
    await _service.updateFinalTiming(
      eventName: _selectedEvent!,
      division: _selectedDivision!,
      registrationId: registrationId,
      timing: value,
    );
    await refreshTables();
  }

  void _debounceCommitHeat({
    required int heatNumber,
    required String registrationId,
    required num? value,
  }) {
    if (_selectedEvent == null || _selectedDivision == null) return;

    _debounceTimers[registrationId]?.cancel();
    _debounceTimers[registrationId] =
        Timer(const Duration(milliseconds: 500), () async {
      try {
        await _service.updateHeatTiming(
          eventName: _selectedEvent!,
          division: _selectedDivision!,
          heatNumber: heatNumber,
          registrationId: registrationId,
          timing: value,
        );
        // Keep local optimistic state; do not refresh on every keystroke.
        // If you want full sync, call refreshTables() here.
      } catch (_) {
        // swallow to avoid UI flicker; error will be surfaced when user submits.
      }
    });
  }

  void _debounceCommitFinal({
    required String registrationId,
    required num? value,
  }) {
    if (_selectedEvent == null || _selectedDivision == null) return;

    _debounceTimers['final:$registrationId']?.cancel();
    _debounceTimers['final:$registrationId'] =
        Timer(const Duration(milliseconds: 500), () async {
      try {
        await _service.updateFinalTiming(
          eventName: _selectedEvent!,
          division: _selectedDivision!,
          registrationId: registrationId,
          timing: value,
        );
      } catch (_) {}
    });
  }

  @override
  void dispose() {
    for (final t in _debounceTimers.values) {
      t.cancel();
    }
    _debounceTimers.clear();
    super.dispose();
  }
}
