import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../services/supabase_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_header.dart';

/// Basketball player register table.
///
/// Backend source (per project):
/// - Uses unified `registrations` data via `SupabaseService.fetchAllRegistrations()`
/// - Filters in Dart (combined filters): Gender + Division + House
/// - Looks for basketball rows by `module_type == 'Basketball'`
class BasketballPlayerTablePage extends StatefulWidget {
  const BasketballPlayerTablePage({super.key});

  @override
  State<BasketballPlayerTablePage> createState() =>
      _BasketballPlayerTablePageState();
}

class _BasketballPlayerTablePageState extends State<BasketballPlayerTablePage> {
  bool _loading = true;
  List<Map<String, dynamic>> _all = [];
  List<_PlayerRow> _rows = [];

  // Filters
  String _selectedGender = 'All';
  String _selectedDivision = 'All';
  String _selectedHouse = 'All';

  // UI options (per requirement)
  static const List<String> genderOptions = ['All', 'Boys', 'Girls'];
  static const List<String> divisionOptions = [
    'All',
    'U11',
    'U14',
    'U17',
    'U19'
  ];
  static const List<String> houseOptions = [
    'All',
    'David',
    'Fritchley',
    'Stanes',
    'Groves'
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await SupabaseService.fetchAllRegistrations();

      // Keep only basketball registrations. Support both unified rows
      // (module_type=Games, event_name=Basketball) and older rows.
      _all = data
          .where((reg) =>
              reg['event_name']?.toString() == 'Basketball' ||
              reg['module_type']?.toString() == 'Basketball' ||
              reg['sport_type']?.toString() == 'Basketball')
          .toList();

      _applyFilters();
    } catch (e) {
      debugPrint('BasketballPlayerTablePage load error: $e');
      _all = [];
      _rows = [];
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _applyFilters() {
    final filtered = <_PlayerRow>[];

    for (final reg in _all) {
      final formData =
          reg['form_data'] as Map<String, dynamic>? ?? <String, dynamic>{};

      final gender = (formData['gender'] ?? reg['gender']).toString();
      final division = (formData['division'] ?? reg['division']).toString();
      final houseRaw = (formData['house'] ?? reg['house']).toString();
      final house = _normalizeHouse(houseRaw);

      final genderMatch = _selectedGender == 'All' || gender == _selectedGender;
      final divisionMatch =
          _selectedDivision == 'All' || division == _selectedDivision;
      final houseMatch = _selectedHouse == 'All' || house == _selectedHouse;

      if (!genderMatch || !divisionMatch || !houseMatch) continue;

      final name = _resolveName(formData);
      final className = (formData['class'] ?? '-').toString();

      final dobRaw = formData['dob'] ?? formData['date_of_birth'];
      final dob = _formatDob(dobRaw);

      // Place is optional for results.
      final placeVal = formData['place'];
      final place = (placeVal == null || placeVal.toString().trim().isEmpty)
          ? ''
          : placeVal.toString();

      filtered.add(
        _PlayerRow(
          name: name,
          className: className,
          dob: dob,
          house: house,
          place: place,
        ),
      );
    }

    setState(() {
      _rows = filtered;
    });
  }

  String _normalizeHouse(String raw) {
    final s = raw.trim();
    // Examples seen in project: "Fritchley (Red)".
    final lower = s.toLowerCase();
    if (lower.startsWith('david')) return 'David';
    if (lower.startsWith('fritchley')) return 'Fritchley';
    if (lower.startsWith('stanes')) return 'Stanes';
    if (lower.startsWith('groves')) return 'Groves';
    // If already plain
    for (final h in ['David', 'Fritchley', 'Stanes', 'Groves']) {
      if (s == h) return h;
    }
    return s.isEmpty ? '-' : s;
  }

  String _resolveName(Map<String, dynamic> formData) {
    // Prefer full_name, then common keys.
    final fullName = formData['full_name'] ?? formData['name'];
    if (fullName != null && fullName.toString().trim().isNotEmpty) {
      return fullName.toString().trim();
    }

    // Some basketball payloads may have player1/player2 or team_name.
    final player1 = formData['player1'];
    if (player1 != null && player1.toString().trim().isNotEmpty) {
      return player1.toString().trim();
    }

    final team = formData['team_name'];
    if (team != null && team.toString().trim().isNotEmpty) {
      return team.toString().trim();
    }

    return '-';
  }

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

  Future<void> _printSheet() async {
    final pdf = pw.Document();

    final headers = [
      'S.No',
      'Name',
      'Class',
      'Date of Birth',
      'House',
      'Place'
    ];

    final data = <List<String>>[];
    for (int i = 0; i < _rows.length; i++) {
      final r = _rows[i];
      data.add([
        '${i + 1}',
        r.name,
        r.className,
        r.dob,
        r.house,
        r.place,
      ]);
    }

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(18),
        build: (context) => [
          pw.Header(
            level: 0,
            child: pw.Text(
              'Basketball Player Register',
              style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Text(
              'Filters: ${_selectedGender == 'All' ? 'All' : _selectedGender} • '
              '${_selectedDivision == 'All' ? 'All' : _selectedDivision} • '
              '${_selectedHouse == 'All' ? 'All' : _selectedHouse}'),
          pw.SizedBox(height: 14),
          pw.TableHelper.fromTextArray(
            border: pw.TableBorder.all(width: 0.6),
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            headers: headers,
            data: data,
            cellAlignment: pw.Alignment.centerLeft,
            headerAlignment: pw.Alignment.centerLeft,
          ),
          pw.SizedBox(height: 18),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              _pdfSignature('Official Signature'),
              _pdfSignature('Head of Sports'),
            ],
          ),
        ],
      ),
    );

    await Printing.layoutPdf(onLayout: (format) => pdf.save());
  }

  pw.Widget _pdfSignature(String label) {
    return pw.Column(
      children: [
        pw.Container(width: 150, height: 1, color: PdfColors.black),
        pw.SizedBox(height: 6),
        pw.Text(label, style: const pw.TextStyle(fontSize: 10)),
      ],
    );
  }

  Widget _buildFilters() {
    return Card(
      margin: const EdgeInsets.all(16),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                    child: _filterDropdown(
                        'Gender', _selectedGender, genderOptions, (v) {
                  setState(() => _selectedGender = v ?? 'All');
                  _applyFilters();
                })),
                const SizedBox(width: 10),
                Expanded(
                    child: _filterDropdown(
                        'Division', _selectedDivision, divisionOptions, (v) {
                  setState(() => _selectedDivision = v ?? 'All');
                  _applyFilters();
                })),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                    child: _filterDropdown(
                        'House', _selectedHouse, houseOptions, (v) {
                  setState(() => _selectedHouse = v ?? 'All');
                  _applyFilters();
                })),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: FilledButton.icon(
                      onPressed: _printSheet,
                      icon: const Icon(Icons.print),
                      label: const Text('Print'),
                      style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _filterDropdown(
    String label,
    String value,
    List<String> items,
    ValueChanged<String?> onChanged,
  ) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      decoration: InputDecoration(
        labelText: label,
        isDense: true,
        border: const OutlineInputBorder(),
      ),
      items: items
          .map(
            (e) => DropdownMenuItem(
              value: e,
              child: Text(e, style: const TextStyle(fontSize: 12)),
            ),
          )
          .toList(),
      onChanged: onChanged,
    );
  }

  Widget _buildTable() {
    // To behave like a sheet/register without overflow:
    // - outer vertical scroll
    // - inner horizontal scroll
    // - DataTable provides a grid look with header + cell padding.
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Card(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: BoxConstraints(minWidth: constraints.maxWidth),
                child: DataTable(
                  headingRowColor: WidgetStateProperty.all(
                      AppColors.primary.withValues(alpha: 0.12)),
                  dataRowMinHeight: 40,
                  dataRowMaxHeight: 44,
                  headingTextStyle:
                      const TextStyle(fontWeight: FontWeight.w700),
                  columnSpacing: 18,
                  columns: const [
                    DataColumn(label: Text('S.No')),
                    DataColumn(label: Text('Name')),
                    DataColumn(label: Text('Class')),
                    DataColumn(label: Text('Date of Birth')),
                    DataColumn(label: Text('House')),
                    DataColumn(label: Text('Place')),
                  ],
                  rows: List.generate(
                    _rows.length,
                    (i) => DataRow(
                      cells: [
                        DataCell(Text('${i + 1}')),
                        DataCell(Text(_rows[i].name,
                            maxLines: 2, overflow: TextOverflow.ellipsis)),
                        DataCell(Text(_rows[i].className)),
                        DataCell(Text(_rows[i].dob)),
                        DataCell(Text(_rows[i].house)),
                        DataCell(Text(
                            _rows[i].place.isEmpty ? '-' : _rows[i].place)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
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
              title: 'Player Table',
              subtitle: 'Basketball Register',
              leading: IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back_ios_new,
                    color: Colors.white, size: 20),
              ),
            ),
            _buildFilters(),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _rows.isEmpty
                      ? const Center(child: Text('No records found'))
                      : _buildTable(),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlayerRow {
  final String name;
  final String className;
  final String dob;
  final String house;
  final String place;

  const _PlayerRow({
    required this.name,
    required this.className,
    required this.dob,
    required this.house,
    required this.place,
  });
}
