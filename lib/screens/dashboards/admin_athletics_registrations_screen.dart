import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../services/supabase_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_header.dart';

/// Admin page for Athletics Registrations (custom UI sheets)
///
/// Events supported:
/// - Table 1: Long Jump, Shot Put, Discus, Triple Jump
/// - Table 2: High Jump
class AdminAthleticsRegistrationsScreen extends StatefulWidget {
  const AdminAthleticsRegistrationsScreen({super.key});

  @override
  State<AdminAthleticsRegistrationsScreen> createState() =>
      _AdminAthleticsRegistrationsScreenState();
}

class _AdminAthleticsRegistrationsScreenState
    extends State<AdminAthleticsRegistrationsScreen> {
  bool _loading = true;
  String _debugInfo = 'Initializing...';
  List<Map<String, dynamic>> _rows = [];

  String? _selectedGender; // Boys / Girls
  String? _selectedEvent;
  String? _selectedDivision; // U11 / U14 / U17 / U19

  final Map<String, String> _genderToBackend = const {
    'Boys': 'Male',
    'Girls': 'Female',
  };

  final Map<String, String> _divisionToBackend = const {
    'U11': 'Under 11',
    'U14': 'Under 14',
    'U17': 'Under 17',
    'U19': 'Under 19',
  };

  final List<String> _genderOptions = const ['Boys', 'Girls'];
  final List<String> _eventOptions = const [
    'Long Jump',
    'Shot Put',
    'Discus',
    'Triple Jump',
    'High Jump',
  ];
  final List<String> _divisionOptions = const ['U11', 'U14', 'U17', 'U19'];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    debugPrint('📱 [AdminAthleticsRegistrationsScreen] _load() called');
    setState(() {
      _loading = true;
      _debugInfo = 'Fetching...';
    });

    try {
      final rows = await SupabaseService.fetchAllAthleticsRegistrations(
        eventName: _selectedEvent,
        division: _selectedDivision != null
            ? _divisionToBackend[_selectedDivision]
            : null,
        house: null,
        gender:
            _selectedGender != null ? _genderToBackend[_selectedGender] : null,
      );

      debugPrint(
          '📱 [AdminAthleticsRegistrationsScreen] Fetched ${rows.length} rows');
      if (rows.isEmpty) {
        debugPrint(
            '⚠️ [AdminAthleticsRegistrationsScreen] No rows returned. Check RLS policies.');
      }

      if (!mounted) return;
      setState(() {
        _rows = rows;
        _loading = false;
        _debugInfo = '✅ Loaded ${rows.length} entries';
      });
    } catch (e, st) {
      debugPrint('❌ [AdminAthleticsRegistrationsScreen] Error: $e');
      debugPrint('❌ Stack: $st');
      if (mounted) {
        setState(() {
          _loading = false;
          _debugInfo = '❌ Error: $e';
          _rows = [];
        });
      }
    }
  }

  Future<void> _loadAll() async {
    debugPrint(
        '🔄 [AdminAthleticsRegistrationsScreen] _loadAll() - bypassing filters');
    setState(() {
      _loading = true;
      _debugInfo = 'Loading ALL (no filters)...';
      _selectedGender = null;
      _selectedEvent = null;
      _selectedDivision = null;
    });

    try {
      final rows = await SupabaseService.fetchAllAthleticsRegistrations();
      debugPrint(
          '🔄 [AdminAthleticsRegistrationsScreen] _loadAll returned ${rows.length} rows');

      if (!mounted) return;
      setState(() {
        _rows = rows;
        _loading = false;
        _debugInfo = '✅ ALL: ${rows.length} entries (no filters)';
      });
    } catch (e, st) {
      debugPrint('❌ [AdminAthleticsRegistrationsScreen] _loadAll error: $e');
      debugPrint('❌ Stack: $st');
      if (mounted) {
        setState(() {
          _loading = false;
          _debugInfo = '❌ Error loading all: $e';
          _rows = [];
        });
      }
    }
  }

  List<Map<String, dynamic>> get _table1Rows => _rows;
  List<Map<String, dynamic>> get _table2Rows => _rows;

  bool get _isHighJump => _selectedEvent == 'High Jump';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            AppHeader(
              title: 'Athletics Registrations',
              subtitle: 'Admin • Inter House Athletic Meet - 2026',
              leading: IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(
                  Icons.arrow_back_ios_new,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ),
            // DEBUG INFO BAR
            Container(
              color: Colors.amber.shade100,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      _debugInfo,
                      style:
                          const TextStyle(fontSize: 12, color: Colors.black87),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  SizedBox(
                    height: 28,
                    child: ElevatedButton(
                      onPressed: _loadAll,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        backgroundColor: Colors.blue.shade700,
                      ),
                      child: const Text('Load All',
                          style: TextStyle(fontSize: 11, color: Colors.white)),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: _buildFilterSection(),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _rows.isEmpty
                      ? const Center(
                          child: Text(
                            'No registrations found',
                            style: TextStyle(color: Colors.grey),
                          ),
                        )
                      : SingleChildScrollView(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (_isHighJump)
                                  _buildTable2HighJump(_table2Rows)
                                else
                                  _buildTable1FieldEvents(_table1Rows),
                                const SizedBox(height: 28),
                                _buildSignatures(),
                              ],
                            ),
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterSection() {
    return Card(
      color: Colors.white,
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _buildDropdown(
                label: 'Gender',
                width: 180,
                value: _selectedGender,
                items: _genderOptions,
                onChanged: (v) {
                  setState(() => _selectedGender = v);
                  _load();
                },
              ),
              const SizedBox(width: 12),
              _buildDropdown(
                label: 'Event',
                width: 220,
                value: _selectedEvent,
                items: _eventOptions,
                onChanged: (v) {
                  setState(() => _selectedEvent = v);
                  _load();
                },
              ),
              const SizedBox(width: 12),
              _buildDropdown(
                label: 'Division',
                width: 190,
                value: _selectedDivision,
                items: _divisionOptions,
                onChanged: (v) {
                  setState(() => _selectedDivision = v);
                  _load();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDropdown({
    required String label,
    required double width,
    required String? value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return SizedBox(
      width: width,
      child: DropdownButtonFormField<String>(
        isExpanded: true,
        initialValue: value,
        decoration: InputDecoration(
          labelText: label,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        items: items
            .map((e) => DropdownMenuItem(value: e, child: Text(e)))
            .toList(),
        onChanged: onChanged,
      ),
    );
  }

  Widget _buildTable1FieldEvents(List<Map<String, dynamic>> rows) {
    // Table 1 columns (exact order):
    // S.No | Name | Class | DOB | Division | House | Event |
    // Performance (1st, 2nd, 3rd chances) | BEST PERFORMANCE | PLACE

    return Scrollbar(
      thumbVisibility: false,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor: WidgetStateProperty.all(
            AppColors.primary,
          ),
          border: TableBorder.all(
            color: Colors.black,
            width: 1,
          ),
          columns: [
            'S.No',
            'Name',
            'Class',
            'DOB',
            'Division',
            'House',
            'Event',
            'Performance',
            'BEST PERFORMANCE',
            'PLACE',
          ]
              .map(
                (c) => DataColumn(
                  label: Text(
                    c,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              )
              .toList(),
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

            // Backend likely stores only a single performance.
            // Requirement asks separate "1st, 2nd, 3rd chances".
            // We show the single value in Performance (and repeat in BEST).
            final performance = r['performance']?.toString() ?? '';
            final bestPerformance = performance;
            final place = r['place']?.toString() ?? '';

            return DataRow(
              cells: [
                DataCell(Text('${i + 1}')),
                DataCell(Text(r['full_name']?.toString() ?? '')),
                DataCell(Text(r['class']?.toString() ?? '-')),
                DataCell(Text(dobStr)),
                DataCell(Text(r['division']?.toString() ?? '')),
                DataCell(Text(r['house']?.toString() ?? '')),
                DataCell(Text(r['event_name']?.toString() ?? '')),
                DataCell(Text(performance)),
                DataCell(Text(bestPerformance)),
                DataCell(Text(place)),
              ],
            );
          }),
        ),
      ),
    );
  }

  Widget _buildTable2HighJump(List<Map<String, dynamic>> rows) {
    // Table 2 columns:
    // S.No | Name | Class | DOB | Division | House |
    // Heights: 1.20m..1.45m each with 3 attempts |
    // Best Height Cleared | Place

    const heights = [
      '1.20m',
      '1.25m',
      '1.30m',
      '1.35m',
      '1.40m',
      '1.45m',
    ];

    // We allocate 6 heights * 3 attempt cols = 18 cols.
    // Total columns = 6 + 18 + 2 = 26.
    // Scroll horizontally to avoid overflow.

    List<DataColumn> columns = [];

    void addCol(String title) {
      columns.add(
        DataColumn(
          label: Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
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

            final place = r['place']?.toString() ?? '';
            final performance = r['performance']?.toString() ?? '';

            // Without backend attempt fields, we render attempts blank and use
            // a best height derived from performance if it looks numeric.
            final best = _deriveBestHeightFromPerformance(performance);

            return DataRow(
              cells: [
                DataCell(Text('${i + 1}')),
                DataCell(Text(r['full_name']?.toString() ?? '')),
                DataCell(Text(r['class']?.toString() ?? '-')),
                DataCell(Text(dobStr)),
                DataCell(Text(r['division']?.toString() ?? '')),
                DataCell(Text(r['house']?.toString() ?? '')),
                // Height attempt cells
                for (int j = 0; j < heights.length * 3; j++)
                  const DataCell(Text('')),
                DataCell(Text(best)),
                DataCell(Text(place)),
              ],
            );
          }),
        ),
      ),
    );
  }

  String _deriveBestHeightFromPerformance(String performance) {
    final cleaned = performance.trim();
    if (cleaned.isEmpty) return '';

    // Common forms might be: "1.30" or "1.30m" or "1.30m (cleared)".
    final match = RegExp(r'(\d+\.\d+)').firstMatch(cleaned);
    if (match == null) return cleaned;
    final value = match.group(1) ?? cleaned;

    // Ensure it matches one of expected height values formatted with 2 decimals
    // when possible.
    try {
      final numVal = double.parse(value);
      return numVal.toStringAsFixed(2);
    } catch (_) {
      return cleaned;
    }
  }

  Widget _buildSignatures() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _signatureLine('Official Signature'),
        _signatureLine('Team Manager Signature'),
      ],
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
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}
