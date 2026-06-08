import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';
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

  // When shuffling, we reorder the *currently filtered* rows locally (no API calls).
  // This preserves athlete data and refreshes UI immediately.
  List<Map<String, dynamic>> _shuffledFilteredRows = [];

  // Phase 1: Event + Division scheduling inputs
  String? _event;
  String? _division;
  String? _gender;

  final List<String> _divisionOptions = [
    'Any',
    'Under 11',
    'Under 14',
    'Under 17',
    'Under 19',
  ];

  final List<String> _genderOptions = ['All', 'Boys', 'Girls'];

  List<String> _eventOptions = ['Any'];

  String _headerDate = '';
  String _headerPlace = '';

  Future<void> _load() async {
    debugPrint('[AdminRegistrations] _load start');
    if (mounted) setState(() => _loading = true);

    try {
      debugPrint('[AdminRegistrations] fetchAllAthleticsRegistrations...');
      final rows = await SupabaseService.fetchAllAthleticsRegistrations();
      debugPrint(
          '[AdminRegistrations] fetchAllAthleticsRegistrations returned ${rows.length} rows');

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

        // Reset shuffle to match the newly loaded dataset.
        _shuffledFilteredRows = [];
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
    _load();
  }

  List<Map<String, dynamic>> get _filteredRows {
    final base = _rows.where((r) {
      if (_event != null && _event != 'Any') {
        final e = r['event_name']?.toString() ?? '';
        if (e != _event) return false;
      }
      if (_division != null && _division != 'Any') {
        final d = r['division']?.toString() ?? '';
        if (d != _division) return false;
      }
      if (_gender != null && _gender != 'All') {
        final g = r['gender']?.toString() ?? '';
        final normalized = _gender == 'Boys' ? 'Male' : 'Female';
        if (g != normalized) return false;
      }
      return true;
    }).toList();

    // If shuffled is active, show shuffled version (same records, reordered).
    return _shuffledFilteredRows.isNotEmpty ? _shuffledFilteredRows : base;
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

  Widget _buildRegistrationsTable(List<Map<String, dynamic>> records) {
    const headerTextStyle = TextStyle(
      fontWeight: FontWeight.w700,
      color: Colors.black,
    );

    return records.isEmpty
        ? const Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: Text('No athletes in this heat.'),
          )
        : Scrollbar(
            thumbVisibility: true,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minWidth: MediaQuery.of(context).size.width,
                ),
                child: DataTable(
                  headingRowColor: WidgetStatePropertyAll(
                    AppColors.primary.withAlpha(31),
                  ),
                  columnSpacing: 18,
                  dataRowMinHeight: 56,
                  dataRowMaxHeight: 68,
                  headingTextStyle: headerTextStyle,
                  columns: const [
                    DataColumn(label: Text('Name')),
                    DataColumn(label: Text('Gender')),
                    DataColumn(label: Text('Division')),
                    DataColumn(label: Text('House')),
                    DataColumn(label: Text('Class')),
                    DataColumn(label: Text('Date of Birth')),
                    DataColumn(label: Text('Place')),
                    DataColumn(label: Text('Performance')),
                    DataColumn(label: Text('Actions')),
                  ],
                  rows: records.asMap().entries.map((entry) {
                    final index = entry.key;
                    final r = entry.value;
                    final name = r['full_name'] ?? '';
                    final event = r['event_name'] ?? '';
                    final house = r['house'] ?? '';
                    final division = r['division'] ?? '';
                    final gender = r['gender'] ?? '';
                    final createdAt = r['created_at'] ?? '';

                    String fmtDate(String s) {
                      try {
                        return DateFormat('dd/MM/yyyy')
                            .format(DateTime.parse(s));
                      } catch (_) {
                        return s.toString();
                      }
                    }

                    final place = (r['place'] ?? '')?.toString() ?? '';
                    final performance =
                        (r['performance'] ?? '')?.toString() ?? '';

                    return DataRow(
                      color: WidgetStateProperty.resolveWith<Color?>(
                        (states) => index.isEven
                            ? AppColors.surface.withValues(alpha: 0.65)
                            : Colors.white,
                      ),
                      cells: [
                        DataCell(_buildInteractiveCell(
                          name.toString(),
                          r,
                          maxWidth: 220,
                        )),
                        DataCell(_buildInteractiveCell(
                          gender.toString(),
                          r,
                          maxWidth: 110,
                        )),
                        DataCell(_buildInteractiveCell(
                          division.toString(),
                          r,
                          maxWidth: 140,
                        )),
                        DataCell(_buildInteractiveCell(
                          house.toString(),
                          r,
                          maxWidth: 110,
                        )),
                        DataCell(_buildInteractiveCell(
                          event.toString(),
                          r,
                          maxWidth: 180,
                        )),
                        DataCell(_buildInteractiveCell(
                          createdAt == '' ? '' : fmtDate(createdAt.toString()),
                          r,
                          maxWidth: 140,
                        )),
                        DataCell(SizedBox(
                          width: 120,
                          child: TextFormField(
                            initialValue: place,
                            decoration: const InputDecoration(
                              labelText: 'Place',
                              isDense: true,
                            ),
                            onChanged: (value) async {
                              try {
                                await SupabaseService.updateAthleticsPlace(
                                  r['id']?.toString() ?? '',
                                  value,
                                );
                                // Mark as unsaved when changed
                                setState(() {
                                  _resultsSaved = false;
                                });
                              } catch (e) {
                                debugPrint('Failed to update place: $e');
                              }
                            },
                          ),
                        )),
                        DataCell(SizedBox(
                          width: 140,
                          child: TextFormField(
                            initialValue: performance,
                            decoration: const InputDecoration(
                              labelText: 'Performance',
                              isDense: true,
                            ),
                            onChanged: (value) async {
                              try {
                                await SupabaseService
                                    .updateAthleticsPerformance(
                                  r['id']?.toString() ?? '',
                                  value,
                                );
                                // Mark as unsaved when changed
                                setState(() {
                                  _resultsSaved = false;
                                });
                              } catch (e) {
                                debugPrint('Failed to update performance: $e');
                              }
                            },
                          ),
                        )),
                        DataCell(Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.more_vert),
                              color: AppColors.primary,
                              tooltip: 'Actions',
                              onPressed: () => _showRowContextMenu(r),
                            ),
                          ],
                        )),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ),
          );
  }

  Widget _buildInteractiveCell(
    String text,
    Map<String, dynamic> row, {
    double maxWidth = 140,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onSecondaryTapDown: (details) =>
          _showRowContextMenu(row, details.globalPosition),
      onLongPress: () => _showRowContextMenu(row),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Text(
          text,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 14),
        ),
      ),
    );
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
                    initialValue: eventName,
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
                    initialValue: division,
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
                    initialValue: gender,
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
        }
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

  Widget _buildHeatCard({
    required int heatNumber,
    required List<Map<String, dynamic>> records,
  }) {
    return Card(
      elevation: 2,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'HEAT $heatNumber',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 12),
            _buildRegistrationsTable(records),
          ],
        ),
      ),
    );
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

  bool _allPerformancesComplete() {
    for (final r in _filteredRows) {
      final performance = r['performance']?.toString().trim() ?? '';
      if (performance.isEmpty) {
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
            final dobRaw = (r['dob'] ?? '').toString();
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
                    pw.Text('Date: ${_headerDate ?? ''}'),
                    pw.Text('Place: ${_headerPlace ?? ''}'),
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

    final pdf = pw.Document();

    // STRICT PAGE RULE: Each Heat must be on a separate page
    const int heatSize = 4;
    final int totalAthletes = _filteredRows.length;
    final int totalHeats = (totalAthletes / heatSize).ceil();
    print('🔥 Total heats to generate: $totalHeats');

    final int loops = totalHeats > 0 ? totalHeats : 1;

    for (int heatIndex = 0; heatIndex < loops; heatIndex++) {
      final heatNumber = heatIndex + 1;
      final start = heatIndex * heatSize;
      final end =
          (start + heatSize) > totalAthletes ? totalAthletes : start + heatSize;

      final List<Map<String, dynamic>> heatRows =
          totalAthletes > 0 ? _filteredRows.sublist(start, end) : [];

      print('📄 Generating Heat $heatNumber with ${heatRows.length} athletes');

      // Debug: Print place/performance for this heat
      for (int i = 0; i < heatRows.length; i++) {
        final r = heatRows[i];
        print(
            '  Lane ${i + 1}: ${r['full_name']} - Place: ${r['place']}, Performance: ${r['performance']}');
      }

      final first = heatRows.isNotEmpty ? heatRows.first : null;
      final String division = _division != 'Any' && _division != null
          ? _division!
          : (first?['division']?.toString() ?? 'N/A');
      final String gender = _gender != 'All' && _gender != null
          ? _gender!
          : (first?['gender']?.toString() ?? 'N/A');
      final String event = _event != 'Any' && _event != null
          ? _event!
          : (first?['event_name']?.toString() ?? 'N/A');

      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4.landscape,
          margin: const pw.EdgeInsets.all(32),
          build: (context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                // TITLE
                pw.Center(
                  child: pw.Text(
                    'Inter House Athletic Meet',
                    style: pw.TextStyle(
                        fontSize: 24, fontWeight: pw.FontWeight.bold),
                  ),
                ),
                pw.SizedBox(height: 15),

                // EVENT INFO TABLE
                pw.Center(
                  child: pw.Container(
                    width: 450,
                    child: pw.Table(
                      border:
                          pw.TableBorder.all(color: PdfColors.black, width: 1),
                      children: [
                        pw.TableRow(
                          children: [
                            _pdfHeaderCell('Division', size: 11),
                            _pdfHeaderCell('Gender', size: 11),
                            _pdfHeaderCell('Event', size: 11),
                          ],
                        ),
                        pw.TableRow(
                          children: [
                            _pdfDataCell(division,
                                align: pw.TextAlign.center, size: 11),
                            _pdfDataCell(gender,
                                align: pw.TextAlign.center, size: 11),
                            _pdfDataCell(event,
                                align: pw.TextAlign.center, size: 11),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                pw.SizedBox(height: 15),

                // HEAT HEADING
                pw.Text(
                  'Heat $heatNumber',
                  style: pw.TextStyle(
                      fontSize: 16, fontWeight: pw.FontWeight.bold),
                ),
                pw.SizedBox(height: 15),

                // ATHLETE TABLE
                pw.Table(
                  border: pw.TableBorder.all(color: PdfColors.black, width: 1),
                  columnWidths: {
                    0: const pw.FixedColumnWidth(40), // Lane
                    1: const pw.FlexColumnWidth(3), // Name
                    2: const pw.FixedColumnWidth(85), // DOB
                    3: const pw.FixedColumnWidth(65), // Class
                    4: const pw.FlexColumnWidth(2), // House
                    5: const pw.FixedColumnWidth(65), // Place
                    6: const pw.FixedColumnWidth(90), // Performance
                  },
                  children: [
                    pw.TableRow(
                      children: [
                        _pdfHeaderCell('Lane'),
                        _pdfHeaderCell('Name'),
                        _pdfHeaderCell('DOB'),
                        _pdfHeaderCell('Class'),
                        _pdfHeaderCell('House'),
                        _pdfHeaderCell('Place'),
                        _pdfHeaderCell('Performance'),
                      ],
                    ),
                    ...List.generate(heatRows.length, (i) {
                      final r = heatRows[i];
                      String fmtDate(String? s) {
                        if (s == null || s.isEmpty) return '';
                        try {
                          return DateFormat('dd/MM/yyyy')
                              .format(DateTime.parse(s));
                        } catch (_) {
                          return s;
                        }
                      }

                      return pw.TableRow(
                        children: [
                          _pdfDataCell('${i + 1}', align: pw.TextAlign.center),
                          _pdfDataCell(r['full_name']?.toString() ?? ''),
                          _pdfDataCell(fmtDate(r['dob']?.toString())),
                          _pdfDataCell(''),
                          _pdfDataCell(r['house']?.toString() ?? ''),
                          _pdfDataCell(r['place']?.toString() ?? ''),
                          _pdfDataCell(r['performance']?.toString() ?? ''),
                        ],
                      );
                    }),
                  ],
                ),
                pw.Spacer(),

                // SIGNATURES
                pw.Padding(
                  padding: const pw.EdgeInsets.only(bottom: 20),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      _pdfSignatureSection('Team Manager Signature'),
                      _pdfSignatureSection('Official Signature'),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      );
    }

    print('✅ PDF generated successfully with $loops pages');
    await Printing.layoutPdf(onLayout: (format) => pdf.save());
    print('🖨️ Print dialog opened');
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

  Future<void> _exportPdf() async {
    final pdf = await _buildFixedPdf();
    await Printing.sharePdf(
      bytes: await pdf.save(),
      filename: 'athletics_registrations.pdf',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            AppHeader(
              title: 'All Registrations',
              subtitle: 'Filter by event',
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
                          initialValue: _event ?? 'Any',
                          decoration: const InputDecoration(labelText: 'Event'),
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
                              _resultsSaved =
                                  false; // Reset when filter changes
                            });
                          },
                        ),
                      ),
                      SizedBox(
                        width: 180,
                        child: DropdownButtonFormField<String>(
                          initialValue: _division ?? 'Any',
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
                              _resultsSaved =
                                  false; // Reset when filter changes
                            });
                          },
                        ),
                      ),
                      SizedBox(
                        width: 160,
                        child: DropdownButtonFormField<String>(
                          initialValue: _gender ?? 'All',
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
                              _resultsSaved =
                                  false; // Reset when filter changes
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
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
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _filteredRows.isEmpty
                      ? const Center(
                          child: Text(
                            'No registrations found',
                            style: TextStyle(color: Colors.grey),
                          ),
                        )
                      : SingleChildScrollView(
                          padding: const EdgeInsets.all(20),
                          child: _buildHeatsArea(),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
