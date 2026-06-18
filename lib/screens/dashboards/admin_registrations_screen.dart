import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';
import 'dart:convert'; // For JSON encoding/decoding
import 'dart:math';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../services/supabase_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_header.dart';
import 'finals_screen.dart';

class AdminRegistrationsScreen extends StatefulWidget {
  const AdminRegistrationsScreen({super.key});

  @override
  State<AdminRegistrationsScreen> createState() =>
      _AdminRegistrationsScreenState();
}

class _AdminRegistrationsScreenState extends State<AdminRegistrationsScreen> {
  bool _loading = true;
  List<Map<String, dynamic>> _rows = [];
  bool _resultsSaved = false; // Track if results are saved

  // Debug / performance counters
  int _lastBuildRenderedRows = 0;
  int _lastBuildRenderedWidgetsApprox = 0;

  // When shuffling, we reorder the *currently filtered* rows locally (no API calls).
  // This preserves athlete data and refreshes UI immediately.
  List<Map<String, dynamic>> _shuffledFilteredRows = [];

  // Persist chest numbers locally in state (keyed by registration id).
  final Map<String, String> _chestNumbers = {};
  final Map<String, TextEditingController> _chestControllers = {};
  // Persist performance and place inputs in state similarly.
  final Map<String, String> _performanceValues = {};
  final Map<String, TextEditingController> _performanceControllers = {};
  final Map<String, String> _placeValues = {};
  final Map<String, TextEditingController> _placeControllers = {};
  // Scroll controllers to use with visible table scrollbars
  final ScrollController _verticalScrollController = ScrollController();
  final ScrollController _horizontalScrollController = ScrollController();
  // Heat assignments: 1 => Heat 1 list, 2 => Heat 2 list
  Map<int, List<Map<String, dynamic>>> _heats = {};
  bool _heatsAssigned = false;
  // Assigned lanes per registration id (e.g. id -> 'Lane 1')
  final Map<String, String> _assignedLanes = {};

  // Phase 1: Event + Division scheduling inputs
  String? _event;
  String? _division;
  String? _gender;

  final List<String> _divisionOptions = [
    'Any',
    'U11', // Changed from U12 to U11 for consistency with AthleticsDivision model
    'U14',
    'U17',
    'U19',
  ];

  final List<String> _genderOptions = ['All', 'Boys', 'Girls'];

  List<String> _eventOptions = ['Any'];

  String _headerDate = '';
  String _headerPlace = '';

  bool get _isFieldEventSelected {
    final e = _event;
    return e == 'Long Jump' ||
        e == 'Shot Put' ||
        e == 'Discus' ||
        e == 'Triple Jump';
  }

  bool get _isHighJumpSelected => _event == 'High Jump';

  Future<void> _load() async {
    final t0 = DateTime.now();
    debugPrint(
        '[AdminRegistrations] _load start (thread/UI): ${DateTime.now().toIso8601String()}');
    if (mounted) setState(() => _loading = true);

    try {
      debugPrint('[AdminRegistrations] fetchAllAthleticsRegistrations...');
      final rows = await SupabaseService.fetchAllAthleticsRegistrations();
      debugPrint(
          '[AdminRegistrations] fetchAllAthleticsRegistrations returned ${rows.length} rows in ${DateTime.now().difference(t0).inMilliseconds}ms');
      debugPrint(
          '[AdminRegistrations] First row sample: ${rows.isNotEmpty ? rows.first : "NO DATA"}');

      debugPrint('[AdminRegistrations] fetchReportHeader...');
      final header = await SupabaseService.fetchReportHeader();

      if (!mounted) return;

      final events = <String>{};
      for (final r in rows) {
        final e = r['event_name']?.toString() ?? '';
        if (e.isNotEmpty) events.add(e);
      }

      setState(() {
        _rows = rows;
        _eventOptions = ['Any', ...events];
        _headerDate = header['report_date'] ?? '';
        _headerPlace = header['report_place'] ?? '';
        _loading = false;
        _resultsSaved = false; // Reset on load

        // RESET FILTERS to show all data
        _event = 'Any'; // Set to 'Any' instead of null
        _division = 'Any'; // Set to 'Any' instead of null
        _gender = 'All'; // Set to 'All' instead of null
        _shuffledFilteredRows = [];

        debugPrint(
            '[AdminRegistrations] After load: _rows=${_rows.length}, _filteredRows=${_filteredRows.length}');
      });

      debugPrint('[AdminRegistrations] _load finished (loading=false)');
    } catch (e, st) {
      debugPrint('[AdminRegistrations] _load EXCEPTION: $e');
      debugPrint('$st');
      if (mounted) {
        setState(() {
          _rows = [];
          _eventOptions = ['Any'];
          _headerDate = '';
          _headerPlace = '';
          _loading = false;
          _shuffledFilteredRows = [];
        });
      }
    }
  }

  @override
  void initState() {
    super.initState();
    debugPrint(
        '[AdminRegistrations] screen entered: AdminRegistrationsScreen @ ${DateTime.now().toIso8601String()}');
    _load();
  }

  @override
  void dispose() {
    // Dispose any created controllers
    for (final c in _chestControllers.values) {
      c.dispose();
    }
    for (final c in _performanceControllers.values) {
      c.dispose();
    }
    for (final c in _placeControllers.values) {
      c.dispose();
    }
    _chestControllers.clear();
    _performanceControllers.clear();
    _placeControllers.clear();
    _verticalScrollController.dispose();
    _horizontalScrollController.dispose();
    _heats.clear();
    super.dispose();
  }

  String _getId(Map<String, dynamic> r) => r['id']?.toString() ?? '';

  List<Map<String, dynamic>> get _filteredRows {
    final base = _rows.where((r) {
      if (_event != null && _event != 'Any') {
        final e = r['event_name']?.toString() ?? '';
        if (e != _event) return false;
      }
      if (_division != null && _division != 'Any') {
        final d = r['division']?.toString() ?? '';
        if (_normalizeDivision(d) != _division) return false;
      }
      if (_gender != null && _gender != 'All') {
        final g = r['gender']?.toString() ?? '';
        final normalized = _gender == 'Boys' ? 'Male' : 'Female';
        if (g != normalized) return false;
      }
      return true;
    }).toList();

    // Debug
    if (_rows.isNotEmpty && base.isEmpty) {
      debugPrint(
          '[AdminRegistrations] ⚠️ Filter result is EMPTY! _rows=${_rows.length}, filters: event=$_event, division=$_division, gender=$_gender');
    }
    if (base.isNotEmpty) {
      debugPrint(
          '[AdminRegistrations] ✅ _filteredRows count: ${base.length} (shuffled: ${_shuffledFilteredRows.length})');
    }

    // If shuffled is active, show shuffled version (same records, reordered).
    return _shuffledFilteredRows.isNotEmpty ? _shuffledFilteredRows : base;
  }

  List<Map<String, dynamic>> get _table1Rows => _filteredRows;
  List<Map<String, dynamic>> get _table2Rows => _filteredRows;

  // Normalizes division labels stored in Supabase into the dropdown display values.
  // Always returns a String (never a function reference).
  String _normalizeDivision(String division) {
    switch (division.trim()) {
      case 'Under 11':
      case 'U11':
        return 'U11';
      case 'Under 12': // Keep U12 if it's a valid option in the DB, but not in the model
      case 'U12':
        return 'U12'; // This might be a legacy division
      case 'Under 14':
      case 'U14':
        return 'U14';
      case 'Under 17':
      case 'U17':
        return 'U17';
      case 'Under 19':
      case 'U19':
        return 'U19';
      default:
        return division;
    }
  }

  String _normalizeDivisionSafe(dynamic divisionValue) {
    final raw = divisionValue?.toString() ?? '';
    if (raw.trim().isEmpty) return '-';
    try {
      return _normalizeDivision(raw);
    } catch (_) {
      // UI-only safety: never show raw dart code/function objects.
      return raw;
    }
  }

  String _displayHouse(dynamic houseValue) {
    final house = houseValue?.toString().trim() ?? '';
    if (house.toLowerCase().startsWith('fritchley')) return 'Fritchley';
    if (house.toLowerCase().startsWith('david')) return 'David';
    if (house.toLowerCase().startsWith('groves')) return 'Groves';
    if (house.toLowerCase().startsWith('stanes')) return 'Stanes';
    return house.isEmpty ? '-' : house;
  }

  // Helper to format DOB
  String _formatDob(dynamic dobRaw) {
    if (dobRaw == null) return '-';
    final s = dobRaw.toString().trim();
    if (s.isEmpty) return '-';
    try {
      final d = DateTime.parse(s.split('T').first);
      return DateFormat('dd/MM/yyyy').format(d);
    } catch (_) {
      return s;
    }
  }

  // Helper to get display performance
  String _getDisplayPerformance(dynamic performance, String? eventName) {
    final raw = performance?.toString().trim() ?? '';
    if (raw.isEmpty) return '';

    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        if (eventName == 'High Jump') {
          return decoded['best_height']?.toString() ?? '';
        } else if (_isFieldEventSelected) {
          return decoded['best']?.toString() ?? '';
        }
      }
    } catch (_) {
      // Not a JSON string, treat as plain performance
    }
    return raw;
  }

  /// Split records into house-balanced heats.
  /// Each heat gets at most one athlete from each house.
  Map<int, List<Map<String, dynamic>>> _splitIntoHeats(
    List<Map<String, dynamic>> records,
  ) {
    if (records.isEmpty) return {};

    // Step 1: Group athletes by house
    final Map<String, List<Map<String, dynamic>>> houseGroups = {};
    for (final record in records) {
      final house = record['house']?.toString() ?? 'Unknown';
      houseGroups.putIfAbsent(house, () => []);
      houseGroups[house]!.add(record);
    }

    // Step 2: Determine number of heats (max athletes in any house)
    int maxHouseSize = 0;
    for (final athletes in houseGroups.values) {
      if (athletes.length > maxHouseSize) {
        maxHouseSize = athletes.length;
      }
    }

    final numHeats = maxHouseSize;
    if (numHeats == 0) return {};

    // Step 3: Initialize heats
    final Map<int, List<Map<String, dynamic>>> heats = {};
    for (int i = 1; i <= numHeats; i++) {
      heats[i] = [];
    }

    // Step 4: Distribute athletes house-by-house
    // Each house's athletes go into sequential heats
    for (final houseName in houseGroups.keys) {
      final athletes = houseGroups[houseName]!;
      for (int i = 0; i < athletes.length; i++) {
        final heatNumber = i + 1; // Heat 1, Heat 2, Heat 3, etc.
        heats[heatNumber]!.add(athletes[i]);
      }
    }

    // Step 5: Validate - ensure no heat has duplicate houses
    for (final heatEntry in heats.entries) {
      final heatNum = heatEntry.key;
      final athletes = heatEntry.value;
      final houses = athletes.map((a) => a['house']?.toString() ?? '').toSet();

      if (houses.length != athletes.length) {
        debugPrint(
            '[WARNING] Heat $heatNum has duplicate houses! This should not happen with the current algorithm.');
      }
    }

    return heats;
  }

  Future<void> _shuffleAthletes() async {
    if (_filteredRows.isEmpty) return;

    // Confirmation dialog before shuffling.
    final shouldShuffle = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Regenerate House-Balanced Heats?'),
          content: const Text(
            'This will redistribute athletes into house-balanced heats. Each heat will contain at most one athlete from each house. This will not change their registration data—only the heat assignments.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor: AppColors.primary,
              ),
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Regenerate'),
            ),
          ],
        );
      },
    );

    if (shouldShuffle != true) return;

    // Group by house
    final Map<String, List<Map<String, dynamic>>> houseGroups = {};
    for (final record in _filteredRows) {
      final house = record['house']?.toString() ?? 'Unknown';
      houseGroups.putIfAbsent(house, () => []);
      houseGroups[house]!.add(record);
    }

    // Shuffle within each house group (randomize order within house)
    for (final athletes in houseGroups.values) {
      athletes.shuffle();
    }

    // Rebuild the filtered rows list by interleaving houses
    final shuffled = <Map<String, dynamic>>[];
    final houseNames = houseGroups.keys.toList();

    // Find max athletes in any house
    int maxSize = 0;
    for (final athletes in houseGroups.values) {
      if (athletes.length > maxSize) maxSize = athletes.length;
    }

    // Interleave: take one from each house in round-robin fashion
    for (int i = 0; i < maxSize; i++) {
      for (final houseName in houseNames) {
        final athletes = houseGroups[houseName]!;
        if (i < athletes.length) {
          shuffled.add(athletes[i]);
        }
      }
    }

    setState(() {
      _shuffledFilteredRows = shuffled;
    });
  }

  /// Split the given records into exactly two heats obeying the rules:
  /// - max 8 participants per heat
  /// - no house repeats within the same heat (if possible)
  Map<int, List<Map<String, dynamic>>> _splitIntoTwoHeats(
      List<Map<String, dynamic>> records) {
    final heats = {1: <Map<String, dynamic>>[], 2: <Map<String, dynamic>>[]};
    if (records.isEmpty) return heats;

    final Set<String> houses1 = {};
    final Set<String> houses2 = {};

    for (final r in records) {
      final house = (r['house'] ?? '').toString();

      // Try heat 1 first (balance by filling heat with fewer athletes)
      if (heats[1]!.length < 8 && !houses1.contains(house)) {
        heats[1]!.add(r);
        houses1.add(house);
        continue;
      }

      // Then try heat 2
      if (heats[2]!.length < 8 && !houses2.contains(house)) {
        heats[2]!.add(r);
        houses2.add(house);
        continue;
      }

      // Fallbacks: if strict house rule cannot be satisfied, fill whichever heat has space
      if (heats[1]!.length < 8) {
        heats[1]!.add(r);
        houses1.add(house);
        continue;
      }
      if (heats[2]!.length < 8) {
        heats[2]!.add(r);
        houses2.add(house);
        continue;
      }

      // If both heats full, ignore extras (should not normally happen)
    }

    return heats;
  }

  void _assignLanesForHeats() {
    _assignedLanes.clear();
    for (final heatNum in _heats.keys) {
      final list = _heats[heatNum] ?? [];
      for (var i = 0; i < list.length; i++) {
        final id = (list[i]['id'] ?? '').toString();
        _assignedLanes[id] = 'Lane ${i + 1}';
      }
    }
  }

  Future<void> _shuffleHeats() async {
    if (_filteredRows.isEmpty) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Shuffle Heats'),
        content: const Text(
            'Shuffle participants into Heat 1 and Heat 2 (max 8 each). This will not change any registration data.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Shuffle Heats')),
        ],
      ),
    );

    if (confirm != true) return;

    final rnd = Random();
    final copy = List<Map<String, dynamic>>.from(_filteredRows);
    copy.shuffle(rnd);

    final heats = _splitIntoTwoHeats(copy);

    setState(() {
      _heats = heats;
      _heatsAssigned = true;
      _assignLanesForHeats();
    });
  }

  Future<void> _showRowContextMenu(
    Map<String, dynamic> row, [
    Offset? position,
  ]) async {
    String? selected;

    if (position != null) {
      selected = await showMenu<String>(
        context: context,
        position: RelativeRect.fromLTRB(
          position.dx,
          position.dy,
          position.dx,
          position.dy,
        ),
        items: [
          const PopupMenuItem(value: 'edit', child: Text('Edit')),
          const PopupMenuItem(value: 'delete', child: Text('Delete')),
        ],
      );
    } else {
      selected = await showDialog<String>(
        context: context,
        builder: (context) {
          return AlertDialog(
            title: const Text('Registration actions'),
            content: const Text('Choose an action for this registration.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop('edit'),
                child: const Text('Edit'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop('delete'),
                child: const Text('Delete'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
            ],
          );
        },
      );
    }

    if (selected == 'delete') {
      await _confirmDeleteRegistration(row);
    } else if (selected == 'edit') {
      await _editRegistration(row);
    }
  }

  Future<void> _confirmDeleteRegistration(Map<String, dynamic> row) async {
    final id = row['id']?.toString();
    if (id == null || id.isEmpty) return;

    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete this registration permanently?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor: AppColors.primary,
              ),
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (shouldDelete == true) {
      await _deleteRegistration(row);
    }
  }

  Future<void> _deleteRegistration(Map<String, dynamic> row) async {
    final id = row['id']?.toString();
    if (id == null || id.isEmpty) return;

    try {
      await SupabaseService.deleteAthleticsRegistration(id);
      await SupabaseService.logAdminAction(
        actionType: 'registration_deletion',
        description: 'Deleted registration ${row['full_name'] ?? ''} (id=$id).',
      );
      setState(() {
        _rows.removeWhere((r) => r['id']?.toString() == id);
        _shuffledFilteredRows.removeWhere((r) => r['id']?.toString() == id);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Registration deleted successfully.')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to delete registration: $e')),
      );
    }
  }

  Future<void> _editRegistration(Map<String, dynamic> row) async {
    final id = row['id']?.toString();
    if (id == null || id.isEmpty) return;

    final fullNameController = TextEditingController(
      text: row['full_name']?.toString() ?? '',
    );
    String? eventName = row['event_name']?.toString();
    String? division = row['division']?.toString();
    String? gender = row['gender']?.toString();
    String? house = row['house']?.toString();

    String? place = row['place']?.toString();
    String? performance = _getDisplayPerformance(row['performance'], eventName);
    final eventOptions = _eventOptions.where((e) => e != 'Any').toList();
    if (eventName != null &&
        eventName.isNotEmpty &&
        !eventOptions.contains(eventName)) {
      eventOptions.add(eventName);
    }

    const genderOptions = ['Male', 'Female'];

    final updated = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(builder: (context, setDialogState) {
          return AlertDialog(
            // Changed to use value for dropdowns
            title: const Text('Edit registration'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: fullNameController,
                    decoration: const InputDecoration(labelText: 'Full Name'),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: eventName,
                    decoration: const InputDecoration(labelText: 'Event'),
                    items: eventOptions
                        .map((e) => DropdownMenuItem(
                              value: e,
                              child: Text(e),
                            ))
                        .toList(),
                    onChanged: (value) => setDialogState(() {
                      eventName = value;
                    }),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: division,
                    decoration: const InputDecoration(labelText: 'Division'),
                    items: _divisionOptions
                        .where((d) => d != 'Any')
                        .map((d) => DropdownMenuItem(
                              value: d,
                              child: Text(d),
                            ))
                        .toList(),
                    onChanged: (value) => setDialogState(() {
                      division = value;
                    }),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: gender,
                    decoration: const InputDecoration(labelText: 'Gender'),
                    items: genderOptions
                        .map((g) => DropdownMenuItem(
                              value: g,
                              child: Text(g),
                            ))
                        .toList(),
                    onChanged: (value) => setDialogState(() {
                      gender = value;
                    }),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    initialValue: place,
                    decoration: const InputDecoration(labelText: 'Place'),
                    onChanged: (value) => place = value,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    initialValue: performance,
                    decoration: const InputDecoration(labelText: 'Performance'),
                    onChanged: (value) => performance = value,
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: AppColors.primary,
                ),
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Save'),
              ),
            ],
          );
        });
      },
    );

    if (updated != true) return;

    try {
      await SupabaseService.updateAthleticsRegistration(
        id,
        fullName: fullNameController.text.trim(),
        eventName: eventName,
        division: division,
        gender: gender,
        house: house,
      );
      // Update place and performance separately as they are not part of updateAthleticsRegistration
      if (place != row['place']?.toString()) {
        await SupabaseService.updateAthleticsPlace(id, place ?? '');
      }
      if (performance !=
          _getDisplayPerformance(row['performance'], eventName)) {
        await SupabaseService.updateAthleticsPerformance(id, performance ?? '');
      }
      await SupabaseService.logAdminAction(
        actionType: 'manual_edit',
        description:
            'Edited registration ${fullNameController.text.trim()} (id=$id).',
      );
      setState(() {
        final idx = _rows.indexWhere((r) => r['id']?.toString() == id);
        if (idx != -1) {
          _rows[idx] = {
            ..._rows[idx],
            'full_name': fullNameController.text.trim(),
            'event_name': eventName,
            'division': division,
            'gender': gender,
            'house': house,
          };
        } // Reload data to reflect all changes, including place/performance
        _shuffledFilteredRows = [];
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Registration updated successfully.')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update registration: $e')),
      );
    }
  }

  Future<void> _saveResults() async {
    // Reload data from database to ensure we have latest values
    setState(() => _loading = true);

    try {
      debugPrint('🔄 Reloading data from database...');
      final rows = await SupabaseService.fetchAllAthleticsRegistrations();
      debugPrint('✅ Loaded ${rows.length} rows from database');

      // Debug: Print some sample data
      if (rows.isNotEmpty) {
        final sample = rows.first;
        debugPrint(
            'Sample row: place=${sample['place']}, performance=${sample['performance']}');
      }

      if (!mounted) return;

      setState(() {
        _rows = rows;
        _shuffledFilteredRows = []; // Clear shuffle to show fresh data
        _resultsSaved = true;
        _loading = false;
      });

      // Debug: Check filtered rows
      debugPrint('📊 Filtered rows count: ${_filteredRows.length}');
      debugPrint('✅ All performances complete: ${_allPerformancesComplete()}');

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              '✅ Results saved successfully! PDF and Finals are now ready.'),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 2),
        ),
      );
    } catch (e) {
      debugPrint('❌ Failed to reload results: $e');
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save results: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Widget _buildHeatsArea() {
    final heats = _splitIntoHeats(_filteredRows);
    final heat1 = heats[1] ?? const [];
    final heat2 = heats[2] ?? const [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHeatCard(heatNumber: 1, records: heat1),
        const SizedBox(height: 14),
        _buildHeatCard(heatNumber: 2, records: heat2),
        const SizedBox(height: 18),

        // Save Results Button
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: _resultsSaved ? Colors.green : AppColors.accent,
              foregroundColor: _resultsSaved ? Colors.white : AppColors.primary,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed:
                (_filteredRows.isEmpty || _loading) ? null : _saveResults,
            icon: Icon(_resultsSaved ? Icons.check_circle : Icons.save),
            label: Text(_resultsSaved ? 'Results Saved ✅' : 'Save Results'),
          ),
        ),
        const SizedBox(height: 12),

        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.accent,
              foregroundColor: AppColors.primary,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed:
                (_filteredRows.isEmpty || _loading) ? null : _shuffleAthletes,
            icon: const Icon(Icons.shuffle),
            label: const Text('Regenerate House-Balanced Heats'),
          ),
        ),
        const SizedBox(height: 12),
        Tooltip(
          message: !_resultsSaved
              ? 'Save results before generating finals'
              : _allPerformancesComplete()
                  ? 'Generate finals from heats'
                  : 'Complete all heat performances before generating finals',
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: (_resultsSaved && _allPerformancesComplete())
                  ? _continueToFinals
                  : null,
              icon: const Icon(Icons.arrow_forward),
              label: const Text('Continue To Finals'),
            ),
          ),
        ),
      ],
    );
  }

  // Missing getter used by _buildActionButtons and PDF logic.
  bool get _isTrackEventSelected =>
      _event == '100m' ||
      _event == '200m' ||
      _event == '400m' ||
      _event == '800m' ||
      _event == '1500m' ||
      _event == '3000m' ||
      _event == '400m Hurdles' ||
      _event == '100m Hurdles' ||
      _event == '110m Hurdles' ||
      _event == '4x100m' ||
      _event == '4x400m';

  // Restored missing method: heat generation UI depends on this.
  Widget _buildHeatCard({
    required int heatNumber,
    required List<Map<String, dynamic>> records,
  }) {
    return Card(
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Heat $heatNumber',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  '${records.length} athletes',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            records.isEmpty
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text('No athletes for this heat.'),
                  )
                : Column(
                    children: [
                      for (int i = 0; i < records.length; i++)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color:
                                      AppColors.primary.withValues(alpha: 0.10),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  '${i + 1}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      records[i]['full_name']?.toString() ??
                                          '-',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 3),
                                    Wrap(
                                      spacing: 10,
                                      runSpacing: 3,
                                      children: [
                                        Text(
                                          'House: ${_displayHouse(records[i]['house'])}',
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                        Text(
                                          'Division: ${_normalizeDivisionSafe(records[i]['division'])}',
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                        Text(
                                          'Place: ${records[i]['place']?.toString() ?? '-'}',
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
          ],
        ),
      ),
    );
  }

  bool _allPerformancesComplete() {
    for (final r in _filteredRows) {
      final performance = r['performance']?.toString().trim() ?? '';
      if (performance.trim().isEmpty) {
        return false;
      }
    }
    return true;
  }

  Future<void> _continueToFinals() async {
    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const AlertDialog(
          title: Text('Generating Finals...'),
          content: SizedBox(
            height: 50,
            child: Center(child: CircularProgressIndicator()),
          ),
        ),
      );

      final eventName = _event ?? 'Any';
      final division = _division ?? 'Any';
      final gender =
          _gender == 'All' ? null : (_gender == 'Boys' ? 'Male' : 'Female');

      debugPrint(
          '[AdminRegistrations] Generating finals for Event=$eventName, Division=$division, Gender=$gender');

      await SupabaseService.generateFinalsFromHeats(
        eventName: eventName,
        division: division,
        gender: gender,
      );

      if (mounted) {
        Navigator.pop(context); // Close loading dialog

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Finals generated successfully!'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );

        // Navigate to finals screen
        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted) {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => FinalsScreen(
                  eventName: eventName,
                  division: division,
                  gender: gender,
                ),
              ),
            );
          }
        });
      }
    } catch (e, st) {
      debugPrint('[AdminRegistrations] Finals generation error: $e');
      debugPrint('$st');

      if (mounted) {
        Navigator.pop(context); // Close loading dialog

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error generating finals: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  Widget _buildRegistrationsVirtualList(List<Map<String, dynamic>> records) {
    final buildStart = DateTime.now();
    final visibleCount = records.length;

    // Update debug counters (helps confirm we’re no longer building the entire DataTable at once)
    _lastBuildRenderedRows = visibleCount;
    _lastBuildRenderedWidgetsApprox =
        visibleCount; // approx; ListView.builder builds lazily.

    debugPrint(
        '[AdminRegistrations] build VirtualList: rows=$visibleCount elapsed=${DateTime.now().difference(buildStart).inMilliseconds}ms');

    if (visibleCount > 500) {
      debugPrint(
          '[AdminRegistrations][Perf] Large dataset detected: $visibleCount rows. Using lazy ListView.builder for responsiveness.');
    }

    return Scrollbar(
      controller: _verticalScrollController,
      thumbVisibility: true,
      child: ListView.builder(
        controller: _verticalScrollController,
        itemCount: visibleCount,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemBuilder: (context, i) {
          final r = records[i];

          final name = r['full_name']?.toString() ?? '';
          final gender = r['gender']?.toString() ?? '';
          final division = r['division']?.toString() ?? '';
          final house = r['house']?.toString() ?? '';
          final classValue = r['class']?.toString() ?? '-';
          final dobRaw =
              r['date_of_birth']?.toString() ?? r['dob']?.toString() ?? '';
          final place = r['place']?.toString() ?? '';
          final performance = r['performance']?.toString() ?? '';
          final eventName = r['event_name']?.toString() ?? '';
          final id = r['id']?.toString() ?? '';

          String fmtDob(String s) {
            try {
              if (s.trim().isEmpty) return '';
              return DateFormat('dd/MM/yyyy').format(DateTime.parse(s));
            } catch (_) {
              return s;
            }
          }

          return Card(
            margin: const EdgeInsets.symmetric(vertical: 6),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        alignment: Alignment.center,
                        child: Text('${i + 1}',
                            style: const TextStyle(fontSize: 12)),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          name,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 12,
                    runSpacing: 6,
                    children: [
                      Text('Gender: $gender'),
                      Text('Division: ${_normalizeDivisionSafe(division)}'),
                      Text('House: $house'),
                      Text('Class: $classValue'),
                      if (eventName.isNotEmpty) Text('Event: $eventName'),
                      Text('DOB: ${fmtDob(dobRaw)}'),
                      Text('Performance: $performance'),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      // NOTE: We intentionally avoid triggering async DB writes on every keystroke here.
                      // This keeps UI responsive even for large datasets.
                      Expanded(
                        child: TextFormField(
                          initialValue: place,
                          decoration: const InputDecoration(
                            labelText: 'Place',
                            isDense: true,
                          ),
                          onFieldSubmitted: (value) async {
                            if (id.isEmpty) return;
                            try {
                              debugPrint(
                                  '[AdminRegistrations][Row:$i] update place id=$id value=$value');
                              await SupabaseService.updateAthleticsPlace(
                                  id, value);
                              setState(() => _resultsSaved = false);
                            } catch (e) {
                              debugPrint(
                                  '[AdminRegistrations][Row:$i] update place error: $e');
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                      content:
                                          Text('Failed to update place: $e'),
                                      backgroundColor: AppColors.error),
                                );
                              }
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // Legacy table widget (kept for PDF generation and future use)
  Widget _buildTable1FieldEvents(List<Map<String, dynamic>> rows) {
    const fixedHeaders = [
      'S.No',
      'Name',
      'Class',
      'DOB',
      'Division',
      'House',
      'Event',
    ];

    DataColumn header(String title) {
      return DataColumn(
        label: Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
          ),
        ),
      );
    }

    return Scrollbar(
      thumbVisibility: false,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: Colors.black, width: 1),
              ),
              child: Row(
                children: [
                  for (final title in fixedHeaders)
                    _groupHeaderCell(title, width: title == 'Name' ? 180 : 110),
                  _groupHeaderCell('Performance', width: 240),
                  _groupHeaderCell('BEST PERFORMANCE', width: 170),
                  _groupHeaderCell('PLACE', width: 120),
                ],
              ),
            ),
            DataTable(
              headingRowColor: WidgetStateProperty.all(AppColors.primary),
              border: TableBorder.all(color: Colors.black, width: 1),
              columnSpacing: 18,
              columns: [
                header('S.No'),
                header('Name'),
                header('Class'),
                header('DOB'),
                header('Division'),
                header('House'),
                header('Event'),
                header('1st'),
                header('2nd'),
                header('3rd'),
                header('BEST PERFORMANCE'),
                header('PLACE'),
              ],
              rows: List.generate(rows.length, (i) {
                final r = rows[i];
                final dobRaw = r['date_of_birth']?.toString();
                String dobStr = '';
                if (dobRaw != null && dobRaw.isNotEmpty) {
                  try {
                    dobStr =
                        DateFormat('dd/MM/yyyy').format(DateTime.parse(dobRaw));
                  } catch (_) {
                    dobStr = dobRaw;
                  }
                }

                final performanceData = _parsePerformanceJson(r['performance']);

                return DataRow(
                  cells: [
                    DataCell(Text('${i + 1}')),
                    DataCell(Text(r['full_name']?.toString() ?? '')),
                    DataCell(Text(r['class']?.toString() ?? '-')),
                    DataCell(Text(dobStr)),
                    DataCell(Text(
                        _normalizeDivision(r['division']?.toString() ?? ''))),
                    DataCell(Text(_displayHouse(r['house']))),
                    DataCell(Text(r['event_name']?.toString() ?? '')),
                    DataCell(_buildEditableCell(
                      r['id'],
                      'attempt1',
                      performanceData['attempt1'] ?? '',
                      (value) =>
                          _updatePerformanceData(r['id'], 'attempt1', value),
                    )),
                    DataCell(_buildEditableCell(
                      r['id'],
                      'attempt2',
                      performanceData['attempt2'] ?? '',
                      (value) =>
                          _updatePerformanceData(r['id'], 'attempt2', value),
                    )),
                    DataCell(_buildEditableCell(
                      r['id'],
                      'attempt3',
                      performanceData['attempt3'] ?? '',
                      (value) =>
                          _updatePerformanceData(r['id'], 'attempt3', value),
                    )),
                    DataCell(_buildEditableCell(
                      r['id'],
                      'best',
                      performanceData['best'] ?? '',
                      (value) => _updatePerformanceData(r['id'], 'best', value),
                    )),
                    DataCell(_buildEditableCell(
                      r['id'],
                      'place',
                      r['place']?.toString() ?? '',
                      (value) =>
                          SupabaseService.updateAthleticsPlace(r['id'], value),
                    )),
                  ],
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _groupHeaderCell(String title, {required double width}) {
    return Container(
      width: width,
      height: 42,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: AppColors.primary,
        border: Border(right: BorderSide(color: Colors.black, width: 1)),
      ),
      child: Text(
        title,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _buildTable2HighJump(List<Map<String, dynamic>> rows) {
    const heights = [
      '1.20m',
      '1.25m',
      '1.30m',
      '1.35m',
      '1.40m',
      '1.45m',
    ];

    List<DataColumn> columns = [];

    void addCol(String title) {
      columns.add(
        DataColumn(
          label: Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      );
    }

    addCol('S.No');
    addCol('Name');
    addCol('Class');
    addCol('DOB');
    addCol('Division');
    addCol('House');

    for (final h in heights) {
      addCol('$h A1');
      addCol('$h A2');
      addCol('$h A3');
    }

    addCol('Best Height Cleared');
    addCol('Place');

    return Scrollbar(
      thumbVisibility: false,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor: WidgetStateProperty.all(AppColors.primary),
          border: TableBorder.all(color: Colors.black, width: 1),
          columns: columns,
          rows: List.generate(rows.length, (i) {
            final r = rows[i];

            final dobRaw = r['date_of_birth']?.toString();
            String dobStr = '';
            if (dobRaw != null && dobRaw.isNotEmpty) {
              try {
                dobStr =
                    DateFormat('dd/MM/yyyy').format(DateTime.parse(dobRaw));
              } catch (_) {
                dobStr = dobRaw;
              }
            }

            final performanceData = _parsePerformanceJson(r['performance']);

            return DataRow(
              cells: [
                DataCell(Text('${i + 1}')),
                DataCell(Text(r['full_name']?.toString() ?? '')),
                DataCell(Text(r['class']?.toString() ?? '-')),
                DataCell(Text(dobStr)),
                DataCell(
                    Text(_normalizeDivision(r['division']?.toString() ?? ''))),
                DataCell(Text(_displayHouse(r['house']))),
                ...heights.expand((height) => [
                      DataCell(_buildEditableCell(
                        r['id'],
                        '${height}_1',
                        performanceData['${height}_1'] ?? '',
                        (value) => _updatePerformanceData(
                            r['id'], '${height}_1', value),
                      )),
                      DataCell(_buildEditableCell(
                        r['id'],
                        '${height}_2',
                        performanceData['${height}_2'] ?? '',
                        (value) => _updatePerformanceData(
                            r['id'], '${height}_2', value),
                      )),
                      DataCell(_buildEditableCell(
                        r['id'],
                        '${height}_3',
                        performanceData['${height}_3'] ?? '',
                        (value) => _updatePerformanceData(
                            r['id'], '${height}_3', value),
                      )),
                    ]),
                DataCell(_buildEditableCell(
                  r['id'],
                  'best_height',
                  performanceData['best_height'] ?? '',
                  (value) =>
                      _updatePerformanceData(r['id'], 'best_height', value),
                )),
                DataCell(_buildEditableCell(
                  r['id'],
                  'place',
                  r['place']?.toString() ?? '',
                  (value) =>
                      SupabaseService.updateAthleticsPlace(r['id'], value),
                )),
              ],
            );
          }),
        ),
      ),
    );
  }

  Future<pw.Document> _buildFixedPdf() async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4.landscape,
        build: (context) {
          final tableHeader = <String>[
            'Full Name',
            'Event',
            'House',
            'Division',
            'Gender',
            'DOB',
            'Place',
            'Performance',
          ];

          final fmt = DateFormat('dd/MM/yyyy');

          List<List<String>> rows = [];
          for (var i = 0; i < _filteredRows.length; i++) {
            final r = _filteredRows[i];

            String fmtDob(String s) {
              try {
                return s.isEmpty ? '' : fmt.format(DateTime.parse(s));
              } catch (_) {
                return s;
              }
            }

            final name = (r['full_name'] ?? '').toString();
            final event = (r['event_name'] ?? '').toString();
            final house = (r['house'] ?? '').toString();
            final division = (r['division'] ?? '').toString();
            final gender = (r['gender'] ?? '').toString();
            final dobRaw = (r['date_of_birth'] ?? '').toString();
            final dobText = dobRaw == '' ? '' : fmtDob(dobRaw);

            final place = (r['place'] ?? '').toString();
            final performance = (r['performance'] ?? '').toString();

            rows.add([
              name,
              event,
              house,
              division,
              gender,
              dobText,
              place,
              performance,
            ]);
          }

          return pw.Column(children: [
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Container(),
                pw.Column(children: [
                  pw.Text(
                    'Inter House Athletic Meet - 2026',
                    style: pw.TextStyle(
                      fontSize: 18,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ]),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text('Date: $_headerDate'),
                    pw.Text('Place: $_headerPlace'),
                  ],
                ),
              ],
            ),
            pw.SizedBox(height: 12),
            pw.TableHelper.fromTextArray(
              context: context,
              data: <List<String>>[
                tableHeader,
                ...rows,
              ],
            ),
            pw.Spacer(),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(children: [pw.Text('Team Manager Signature')]),
                pw.Column(children: [pw.Text('Official Signature')]),
              ],
            ),
          ]);
        },
      ),
    );

    return pdf;
  }

  final List<String> _highJumpHeights = [
    '1.20m',
    '1.25m',
    '1.30m',
    '1.35m',
    '1.40m',
    '1.45m',
  ];

  Future<void> _printTable() async {
    print('🖨️🖨️🖨️ NEW CODE IS RUNNING - Print button pressed 🖨️🖨️🖨️');
    print('🔥🔥🔥 GENERATING NEW PDF WITH HEAT LAYOUT 🔥🔥🔥');

    // Debug: Print current data state
    print('📊 Total filtered rows: ${_filteredRows.length}');
    if (_filteredRows.isNotEmpty) {
      final sample = _filteredRows.first;
      print(
          '🔍 Sample data: place=${sample['place']}, performance=${sample['performance']}');
    }

    // Show green confirmation
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              '🎉 NEW PDF CODE IS RUNNING! Check console for debug output.'),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 3),
        ),
      );
    }

    final pdf = await _buildVisibleTablePdf();
    await Printing.layoutPdf(onLayout: (format) => pdf.save());
    print('🖨️ Print dialog opened');
  }

  pw.Document _buildEventSpecificPdf() {
    final pdf = pw.Document();
    int pagesGenerated = 0;

    if (_isHighJumpSelected) {
      pdf.addPage(_buildHighJumpPdfPage(_filteredRows));
      pagesGenerated = 1;
    } else if (_isFieldEventSelected) {
      pdf.addPage(_buildFieldEventPdfPage(_filteredRows));
      pagesGenerated = 1;
    } else {
      // Track events - use heats logic
      final heats = _splitIntoHeats(_filteredRows);
      final heatKeys = heats.keys.toList()..sort();

      for (final heatNumber in heatKeys) {
        final heatRows = heats[heatNumber]!;
        pdf.addPage(_buildHeatPdfPage(heatNumber, heatRows));
        pagesGenerated++;
      }
    }

    print('✅ PDF generated with $pagesGenerated pages');
    return pdf;
  }

  pw.Page _buildHeatPdfPage(
      int heatNumber, List<Map<String, dynamic>> heatRows) {
    return pw.Page(
      pageFormat: PdfPageFormat.a4.landscape,
      build: (context) {
        return pw.Column(
          children: [
            pw.Text('Inter House Athletic Meet',
                style:
                    pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 10),
            pw.Text('Heat $heatNumber',
                style:
                    pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 10),
            pw.Table(
              border: pw.TableBorder.all(),
              children: [
                pw.TableRow(
                  children: [
                    _pdfHeaderCell('Lane'),
                    _pdfHeaderCell('Name'),
                    _pdfHeaderCell('House'),
                    _pdfHeaderCell('Place'),
                    _pdfHeaderCell('Performance'),
                  ],
                ),
                ...List.generate(heatRows.length, (i) {
                  final r = heatRows[i];
                  return pw.TableRow(
                    children: [
                      _pdfDataCell('${i + 1}', align: pw.TextAlign.center),
                      _pdfDataCell(r['full_name'] ?? ''),
                      _pdfDataCell(_displayHouse(
                          r['house'])), // Use _displayHouse for consistency
                      _pdfDataCell(r['place'] ?? ''),
                      _pdfDataCell(r['performance'] ?? ''),
                    ],
                  );
                }),
              ],
            ),
          ],
        );
      },
    );
  }

  pw.Page _buildFieldEventPdfPage(List<Map<String, dynamic>> rows) {
    final tableHeaders = [
      'S.No',
      'Name',
      'Class',
      'DOB',
      'Division',
      'House',
      'Event',
      '1st',
      '2nd',
      '3rd',
      'BEST',
      'PLACE'
    ];

    return pw.Page(
      pageFormat: PdfPageFormat.a4.landscape,
      build: (context) {
        return pw.Column(
          children: [
            pw.Text('Inter House Athletic Meet',
                style:
                    pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 10),
            pw.Text(_event ?? 'Field Event',
                style:
                    pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 10),
            pw.Table.fromTextArray(
              context: context,
              headers: tableHeaders,
              data: rows.asMap().entries.map((entry) {
                final i = entry.key;
                final r = entry.value;
                final dobRaw = r['date_of_birth']?.toString();
                String dobStr = '';
                if (dobRaw != null && dobRaw.isNotEmpty) {
                  try {
                    dobStr =
                        DateFormat('dd/MM/yyyy').format(DateTime.parse(dobRaw));
                  } catch (_) {
                    dobStr = dobRaw;
                  }
                }
                final performanceData = _parsePerformanceJson(r['performance']);
                return [
                  '${i + 1}',
                  r['full_name']?.toString() ?? '',
                  r['class']?.toString() ?? '-',
                  dobStr,
                  _normalizeDivisionSafe(r[
                      'division']), // Use _normalizeDivisionSafe for consistency
                  _displayHouse(r['house']),
                  r['event_name']?.toString() ?? '',
                  performanceData['attempt1'] ?? '',
                  performanceData['attempt2'] ?? '',
                  performanceData['attempt3'] ?? '',
                  performanceData['best'] ?? '',
                  r['place']?.toString() ?? '',
                ];
              }).toList(),
            ),
          ],
        );
      },
    );
  }

  pw.Page _buildHighJumpPdfPage(List<Map<String, dynamic>> rows) {
    final List<String> tableHeaders = [
      'S.No',
      'Name',
      'Class',
      'DOB',
      'Division',
      'House',
      ..._highJumpHeights.expand((h) => ['$h A1', '$h A2', '$h A3']),
      'BEST HEIGHT',
      'PLACE'
    ];

    return pw.Page(
      pageFormat: PdfPageFormat.a4.landscape,
      build: (context) {
        return pw.Column(
          children: [
            pw.Text('Inter House Athletic Meet',
                style:
                    pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 10),
            pw.Text('High Jump',
                style:
                    pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 10),
            pw.Table.fromTextArray(
              context: context,
              headers: tableHeaders,
              data: rows.asMap().entries.map((entry) {
                final i = entry.key;
                final r = entry.value;
                final dobRaw = r['date_of_birth']?.toString();
                String dobStr = '';
                if (dobRaw != null && dobRaw.isNotEmpty) {
                  try {
                    dobStr =
                        DateFormat('dd/MM/yyyy').format(DateTime.parse(dobRaw));
                  } catch (_) {
                    dobStr = dobRaw;
                  }
                }
                final performanceData = _parsePerformanceJson(r['performance']);

                final List<String> rowData = [
                  '${i + 1}',
                  r['full_name']?.toString() ?? '',
                  r['class']?.toString() ?? '-',
                  dobStr, // Use _formatDob for consistency
                  _normalizeDivision(r['division']?.toString() ?? ''),
                  _displayHouse(r['house']),
                ];

                for (final height in _highJumpHeights) {
                  rowData.add(performanceData['${height}_1'] ?? '');
                  rowData.add(performanceData['${height}_2'] ?? '');
                  rowData.add(performanceData['${height}_3'] ?? '');
                }

                rowData.add(performanceData['best_height'] ?? '');
                rowData.add(r['place']?.toString() ?? '');
                return rowData;
              }).toList(),
            ),
          ],
        );
      },
    );
  }

  Widget _buildEditableCell(String? id, String fieldKey, String initialValue,
      Function(String) onSubmitted) {
    if (id == null) return Text(initialValue);
    return SizedBox(
      width: 80, // Adjust width as needed
      child: TextFormField(
        initialValue: initialValue,
        textAlign: TextAlign.center,
        decoration: const InputDecoration(
          isDense: true,
          contentPadding: EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          border: OutlineInputBorder(),
        ),
        onFieldSubmitted: (value) => onSubmitted(value),
      ),
    );
  }

  Map<String, dynamic> _parsePerformanceJson(dynamic performance) {
    final raw = performance?.toString().trim() ?? '';
    if (raw.isEmpty) return <String, dynamic>{};

    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is Map) {
        return decoded.map(
          (key, value) => MapEntry(key.toString(), value),
        );
      }
    } catch (_) {
      // Existing records may contain a plain performance string.
    }

    return _isHighJumpSelected
        ? <String, dynamic>{'best_height': raw}
        : <String, dynamic>{'best': raw};
  }

  Future<void> _updatePerformanceData(
      String id, String fieldKey, String value) async {
    try {
      final currentReg = _rows.firstWhere((r) => r['id'] == id);
      final performanceData = _parsePerformanceJson(currentReg['performance']);
      performanceData[fieldKey] = value;

      // Recalculate best performance for field events (not high jump) - This logic is for the old UI, but kept for reference if needed elsewhere.
      if (_isFieldEventSelected) {
        performanceData['best'] = _calculateBestPerformance(performanceData);
      } else if (_isHighJumpSelected) {
        performanceData['best_height'] =
            _calculateBestHighJump(performanceData);
      }

      await SupabaseService.updateAthleticsPerformance(
          id, jsonEncode(performanceData));
      // Optimistically update local state
      final idx = _rows.indexWhere((r) => r['id'] == id);
      if (idx != -1) {
        setState(() {
          _rows[idx]['performance'] = jsonEncode(performanceData);
          _resultsSaved = false;
        });
      }
    } catch (e) {
      debugPrint('Failed to update performance data: $e');
    }
  } // This method is no longer directly used by the main table display.

  String _calculateBestPerformance(Map<String, dynamic> performanceData) {
    double best = 0.0;
    for (var i = 1; i <= 3; i++) {
      final attempt = performanceData['attempt$i'];
      if (attempt != null) {
        final value = double.tryParse(attempt.toString());
        if (value != null && value > best) {
          best = value;
        }
      }
    }
    return best > 0 ? best.toStringAsFixed(2) : '';
  }

  String _calculateBestHighJump(Map<String, dynamic> performanceData) {
    double bestHeight = 0.0;
    for (final height in _highJumpHeights) {
      for (var i = 1; i <= 3; i++) {
        final attemptKey = '${height}_$i';
        if (performanceData[attemptKey] == 'O') {
          // 'O' for cleared
          final heightValue = double.tryParse(height.replaceAll('m', ''));
          if (heightValue != null && heightValue > bestHeight) {
            bestHeight = heightValue;
          }
        }
      }
    }
    return bestHeight > 0 ? '${bestHeight.toStringAsFixed(2)}m' : '';
  }

  pw.Widget _pdfHeaderCell(String text, {double size = 10}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      child: pw.Center(
        child: pw.Text(
          text,
          style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: size),
        ),
      ),
    );
  }

  pw.Widget _pdfDataCell(String text,
      {pw.TextAlign align = pw.TextAlign.left, double size = 10}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 6, horizontal: 4),
      child: pw.Text(
        text,
        textAlign: align,
        style: pw.TextStyle(fontSize: size),
      ),
    );
  }

  pw.Widget _pdfSignatureSection(String label) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Container(width: 200, height: 1, color: PdfColors.black),
        pw.SizedBox(height: 4),
        pw.Text(
          label,
          style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
        ),
      ],
    );
  }

  Widget _buildSignatures() {
    return SizedBox(
      width: double.infinity,
      child: Row(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.45),
                child: _signatureLine('Official Signature'),
              ),
            ),
          ),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.45),
                child: _signatureLine('Team Manager Signature'),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _signatureLine(String label) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(width: 220, height: 1, color: Colors.black),
        const SizedBox(height: 8),
        Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ],
    );
  }

  Future<void> _exportPdf() async {
    final pdf = await _buildVisibleTablePdf();
    await Printing.sharePdf(
      bytes: await pdf.save(),
      filename: 'athletics_registrations.pdf',
    );
  }

  Future<pw.Document> _buildVisibleTablePdf() async {
    final pdf = pw.Document();

    final headers = [
      'No',
      'Chest Number',
      'Lane',
      'Name',
      'Gender',
      'Division',
      'House',
      'Class',
      'Event',
      'DOB',
      'Performance',
      'Place',
    ];

    final fmt = DateFormat('dd/MM/yyyy');

    // Determine heats to use: prefer existing assigned heats, otherwise split into two.
    final heats = (_heatsAssigned && _heats.isNotEmpty)
        ? _heats
        : _splitIntoTwoHeats(List<Map<String, dynamic>>.from(_filteredRows));

    final heatNumbers = [1, 2];
    for (final heatNumber in heatNumbers) {
      final heatRows = heats[heatNumber] ?? [];
      final List<List<String>> rows = [];

      for (var i = 0; i < heatRows.length; i++) {
        final r = heatRows[i];
        final id = r['id']?.toString() ?? '';
        final chest = _chestNumbers[id] ?? '';
        final lane = _assignedLanes[id] ??
            (r['lane'] ??
                    r['heat_lane'] ??
                    r['assigned_lane'] ??
                    r['athletics_lane'])
                ?.toString() ??
            '';
        final name = (r['full_name'] ?? '').toString();
        final gender = (r['gender'] ?? '').toString();
        final division = _normalizeDivisionSafe(r['division']);
        final house = _displayHouse(r['house']);
        final classValue = (r['class'] ?? '').toString();
        final eventName = (r['event_name'] ?? '').toString();
        final dobRaw = (r['date_of_birth'] ?? r['dob'])?.toString() ?? '';
        String dobText = '';
        if (dobRaw.isNotEmpty) {
          try {
            dobText = fmt.format(DateTime.parse(dobRaw.split('T').first));
          } catch (_) {
            dobText = dobRaw;
          }
        }

        final performance = _performanceValues[id] ??
            _getDisplayPerformance(r['performance'], eventName);
        final place = _placeValues[id] ?? (r['place']?.toString() ?? '');

        rows.add([
          '${i + 1}',
          chest,
          lane,
          name,
          gender,
          division,
          house,
          classValue,
          eventName,
          dobText,
          performance,
          place,
        ]);
      }

      pdf.addPage(pw.Page(
          pageFormat: PdfPageFormat.a4.landscape,
          build: (context) {
            return pw.Column(children: [
              pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Container(),
                    pw.Column(children: [
                      pw.Text('Inter House Athletic Meet',
                          style: pw.TextStyle(
                              fontSize: 18, fontWeight: pw.FontWeight.bold)),
                      pw.SizedBox(height: 4),
                      pw.Text('Heat $heatNumber',
                          style: pw.TextStyle(fontSize: 14)),
                    ]),
                    pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.end,
                        children: [
                          pw.Text('Date: $_headerDate'),
                          pw.Text('Place: $_headerPlace'),
                        ]),
                  ]),
              pw.SizedBox(height: 12),
              pw.TableHelper.fromTextArray(
                  context: context, data: <List<String>>[headers, ...rows]),
              pw.Spacer(),
              pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(children: [pw.Text('Official Signature')]),
                    pw.Column(children: [pw.Text('Team Manager Signature')]),
                  ]),
            ]);
          }));
    }

    return pdf;
  }

  // NEW: Main DataTable widget for displaying registrations
  Widget _buildMainRegistrationsTable(List<Map<String, dynamic>> records) {
    if (records.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: Center(
          child: Text(
            'No registrations found for selected filters.',
            style: TextStyle(color: Colors.grey),
          ),
        ),
      );
    }

    final headerTextStyle = TextStyle(
      fontWeight: FontWeight.w700,
      color: Colors.white, // Changed to white for primary background
    );

    // UI requirement: show Boys/Girls while backend stores Male/Female.
    String _genderDisplay(dynamic genderValue) {
      final raw = genderValue?.toString().trim() ?? '';
      if (raw.isEmpty) return '-';
      if (raw == 'Male') return 'Boys';
      if (raw == 'Female') return 'Girls';
      return raw;
    }

    // UI requirement: Division must display actual database value.
    // Also fix data issue: never show Closure: (String) => String.
    String _divisionDisplay(dynamic divisionValue) {
      final raw = divisionValue?.toString() ?? '';
      if (raw.isEmpty) return '-';
      if (raw.startsWith('Closure:')) return '-';
      return _normalizeDivisionSafe(raw);
    }

    // Chest Number: manual editable by admin (local only; no DB write required).
    // Persist chest numbers in the state maps so values survive filtering
    // and page refreshes during this session.
    String getId(Map<String, dynamic> r) => r['id']?.toString() ?? '';

    // Lane: Keep lane column but show placeholder for now if lane data isn't available.
    // If later lane is present in row fields, this will display it automatically.
    String _getLane(Map<String, dynamic> r) {
      final laneCandidate = r['lane'] ??
          r['heat_lane'] ??
          r['assigned_lane'] ??
          r['athletics_lane'];
      final s = laneCandidate?.toString().trim() ?? '';
      return s.isEmpty ? '' : s;
    }

    return Scrollbar(
      controller: _horizontalScrollController,
      thumbVisibility: true,
      child: SingleChildScrollView(
        controller: _horizontalScrollController,
        scrollDirection: Axis.horizontal,
        physics: const ClampingScrollPhysics(),
        child: DataTable(
          headingRowColor: WidgetStateProperty.all(AppColors.primary),
          dataRowMinHeight: 44,
          dataRowMaxHeight: 52,
          headingTextStyle: headerTextStyle,
          columnSpacing: 14,
          horizontalMargin: 0,
          columns: const [
            DataColumn(
                label: Text('No.',
                    style: TextStyle(
                        fontWeight: FontWeight.w700, color: Colors.white))),
            DataColumn(
                label: Text('Chest Number',
                    style: TextStyle(
                        fontWeight: FontWeight.w700, color: Colors.white))),
            DataColumn(
                label: Text('Lane',
                    style: TextStyle(
                        fontWeight: FontWeight.w700, color: Colors.white))),
            DataColumn(
                label: Text('Name',
                    style: TextStyle(
                        fontWeight: FontWeight.w700, color: Colors.white))),
            DataColumn(
                label: Text('Gender',
                    style: TextStyle(
                        fontWeight: FontWeight.w700, color: Colors.white))),
            DataColumn(
                label: Text('Division',
                    style: TextStyle(
                        fontWeight: FontWeight.w700, color: Colors.white))),
            DataColumn(
                label: Text('House',
                    style: TextStyle(
                        fontWeight: FontWeight.w700, color: Colors.white))),
            DataColumn(
                label: Text('Class',
                    style: TextStyle(
                        fontWeight: FontWeight.w700, color: Colors.white))),
            DataColumn(
                label: Text('Event',
                    style: TextStyle(
                        fontWeight: FontWeight.w700, color: Colors.white))),
            DataColumn(
                label: Text('DOB',
                    style: TextStyle(
                        fontWeight: FontWeight.w700, color: Colors.white))),
            DataColumn(
                label: Text('Performance',
                    style: TextStyle(
                        fontWeight: FontWeight.w700, color: Colors.white))),
            DataColumn(
                label: Text('Place',
                    style: TextStyle(
                        fontWeight: FontWeight.w700, color: Colors.white))),
          ],
          rows: List.generate(records.length, (i) {
            final r = records[i];
            final id = _getId(r);

            final name = r['full_name']?.toString() ?? '';
            final gender = _genderDisplay(r['gender']);
            final division = _divisionDisplay(r['division']);
            final house = r['house']?.toString() ?? '';
            final classValue = r['class']?.toString() ?? '-';
            final eventName = r['event_name']?.toString() ?? '';
            final dobRaw = r['date_of_birth'] ?? r['dob'];
            final place = r['place']?.toString() ?? '';
            final performance =
                _getDisplayPerformance(r['performance'], eventName);

            final lane = _assignedLanes[id] ?? _getLane(r);

            final controller = _chestControllers.putIfAbsent(
                id, () => TextEditingController(text: _chestNumbers[id] ?? ''));

            // Keep controller text in sync with _chestNumbers in case
            // it was updated elsewhere.
            if ((_chestNumbers[id] ?? '') != controller.text) {
              controller.text = _chestNumbers[id] ?? '';
            }

            return DataRow(
              color: WidgetStateProperty.resolveWith<Color?>(
                (states) => i.isEven
                    ? AppColors.surface.withValues(alpha: 0.65)
                    : Colors.white,
              ),
              onLongPress: () => _showRowContextMenu(r),
              cells: [
                DataCell(Text('${i + 1}')),
                DataCell(
                  SizedBox(
                    width: 100,
                    child: TextField(
                      controller: controller,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      decoration: const InputDecoration(
                        isDense: true,
                        contentPadding:
                            EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (v) {
                        // Persist locally in state so chest numbers survive
                        // filtering and refreshes during this session.
                        setState(() {
                          _chestNumbers[id] = v;
                        });
                      },
                    ),
                  ),
                ),
                DataCell(
                  SizedBox(
                    width: 70,
                    child: Text(
                      lane,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
                DataCell(
                  SizedBox(
                    width: 180,
                    child: Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                DataCell(Text(gender)),
                DataCell(Text(division)),
                DataCell(Text(_displayHouse(house))),
                DataCell(Text(classValue)),
                DataCell(Text(eventName)),
                DataCell(Text(_formatDob(dobRaw))),
                DataCell(
                  SizedBox(
                    width: 120,
                    child: TextField(
                      controller: _performanceControllers.putIfAbsent(
                          id,
                          () => TextEditingController(
                              text: _performanceValues[id] ??
                                  (performance.isNotEmpty ? performance : ''))),
                      textAlign: TextAlign.center,
                      decoration: const InputDecoration(
                        isDense: true,
                        contentPadding:
                            EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (v) {
                        setState(() {
                          _performanceValues[id] = v;
                        });
                      },
                    ),
                  ),
                ),
                DataCell(
                  SizedBox(
                    width: 100,
                    child: TextField(
                      controller: _placeControllers.putIfAbsent(
                          id,
                          () => TextEditingController(
                              text: _placeValues[id] ?? place)),
                      textAlign: TextAlign.center,
                      decoration: const InputDecoration(
                        isDense: true,
                        contentPadding:
                            EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (v) {
                        setState(() {
                          _placeValues[id] = v;
                        });
                      },
                    ),
                  ),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }

  // NEW: Action buttons for heat/finals management
  Widget _buildActionButtons() {
    final isTrack = _isTrackEventSelected;
    // final isFieldOrHighJump = _isFieldEventSelected || _isHighJumpSelected; // Not directly used for button visibility

    // Only show these buttons if an event is selected (not 'Any')
    if (_event == 'Any' || _event == null) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Column(
        children: [
          // Save Results Button
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor:
                    _resultsSaved ? Colors.green : AppColors.accent,
                foregroundColor:
                    _resultsSaved ? Colors.white : AppColors.primary,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed:
                  (_filteredRows.isEmpty || _loading) ? null : _saveResults,
              icon: Icon(_resultsSaved ? Icons.check_circle : Icons.save),
              label: Text(_resultsSaved ? 'Results Saved ✅' : 'Save Results'),
            ),
          ),
          const SizedBox(height: 12),

          // Regenerate House-Balanced Heats Button (only for track events)
          if (isTrack) ...[
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: (_filteredRows.isEmpty || _loading)
                    ? null
                    : _shuffleAthletes,
                icon: const Icon(Icons.shuffle),
                label: const Text('Regenerate House-Balanced Heats'),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed:
                    (_filteredRows.isEmpty || _loading) ? null : _shuffleHeats,
                icon: const Icon(Icons.shuffle_on_outlined),
                label: const Text('Shuffle Heats'),
              ),
            ),
            const SizedBox(height: 12),
          ],

          // Continue To Finals Button (only for track events)
          if (isTrack)
            Tooltip(
              message: !_resultsSaved
                  ? 'Save results before generating finals'
                  : _allPerformancesComplete()
                      ? 'Generate finals from heats'
                      : 'Complete all heat performances before generating finals',
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: (_resultsSaved && _allPerformancesComplete())
                      ? _continueToFinals
                      : null,
                  icon: const Icon(Icons.arrow_forward),
                  label: const Text('Continue To Finals'),
                ),
              ),
            ),
          if (isTrack) const SizedBox(height: 12),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          child: SizedBox(
            width: MediaQuery.of(context).size.width,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppHeader(
                  title: 'Admin Registrations → Sports View',
                  subtitle: 'Sports registration management page',
                  leading: IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(
                      Icons.arrow_back_ios_new,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                  child: Card(
                    color: Colors.white,
                    elevation: 2,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          SizedBox(
                            width: 260,
                            child: DropdownButtonFormField<String>(
                              value:
                                  _event, // Use value instead of initialValue
                              decoration:
                                  const InputDecoration(labelText: 'Event'),
                              items: _eventOptions
                                  .map((e) => DropdownMenuItem(
                                        value: e,
                                        child: Text(e),
                                      ))
                                  .toList(),
                              onChanged: (v) {
                                setState(() {
                                  _event = v;
                                  _shuffledFilteredRows = [];
                                  _resultsSaved = false;
                                });
                              },
                            ),
                          ),
                          SizedBox(
                            width: 180,
                            child: DropdownButtonFormField<String>(
                              value:
                                  _division, // Use value instead of initialValue
                              decoration:
                                  const InputDecoration(labelText: 'Division'),
                              items: _divisionOptions
                                  .map((d) => DropdownMenuItem(
                                        value: d,
                                        child: Text(d),
                                      ))
                                  .toList(),
                              onChanged: (v) {
                                setState(() {
                                  _division = v;
                                  _shuffledFilteredRows = [];
                                  _resultsSaved = false;
                                });
                              },
                            ),
                          ),
                          SizedBox(
                            width: 160,
                            child: DropdownButtonFormField<String>(
                              value:
                                  _gender, // Use value instead of initialValue
                              decoration:
                                  const InputDecoration(labelText: 'Gender'),
                              items: _genderOptions
                                  .map((g) => DropdownMenuItem(
                                        value: g,
                                        child: Text(g),
                                      ))
                                  .toList(),
                              onChanged: (v) {
                                setState(() {
                                  _gender = v;
                                  _shuffledFilteredRows = [];
                                  _resultsSaved = false;
                                });
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Action buttons (Save, Shuffle, Finals)
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton.icon(
                        onPressed: _printTable,
                        icon: const Icon(Icons.print, color: AppColors.primary),
                        label: const Text(
                          'Print',
                          style: TextStyle(color: AppColors.primary),
                        ),
                      ),
                      const SizedBox(width: 10),
                      TextButton.icon(
                        onPressed: _exportPdf,
                        icon: const Icon(
                          Icons.picture_as_pdf,
                          color: AppColors.primary,
                        ),
                        label: const Text(
                          'Export PDF',
                          style: TextStyle(color: AppColors.primary),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _buildActionButtons(), // Moved action buttons here
                if (_loading)
                  const Center(child: CircularProgressIndicator())
                else
                  // Render the registrations table in a constrained, scrollable
                  // container so it behaves responsively and avoids RenderFlex
                  // overflow when inside the surrounding SingleChildScrollView.
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        // Limit height so the parent SingleChildScrollView can
                        // still scroll; this keeps the table responsive on
                        // small screens while allowing vertical scrolling.
                        maxHeight: MediaQuery.of(context).size.height * 0.62,
                      ),
                      child: Scrollbar(
                        controller: _verticalScrollController,
                        thumbVisibility: true,
                        child: SingleChildScrollView(
                          controller: _verticalScrollController,
                          // Vertical scroll for table body
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (_heatsAssigned) ...[
                                Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 8.0),
                                  child: Text('Heat 1',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium),
                                ),
                                _buildMainRegistrationsTable(_heats[1] ?? []),
                                const SizedBox(height: 16),
                                Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 8.0),
                                  child: Text('Heat 2',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium),
                                ),
                                _buildMainRegistrationsTable(_heats[2] ?? []),
                              ] else ...[
                                _buildMainRegistrationsTable(_filteredRows),
                              ]
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                // Signatures removed from screen display per requirements.
              ],
            ),
          ),
        ),
      ),
    );
  }
}
