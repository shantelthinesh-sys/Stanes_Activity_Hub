import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../services/supabase_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_header.dart';

/// Player table for Games module.
///
/// Requirements:
/// - Uses existing registrations data from Supabase (same backend rows).
/// - Filters: Gender, Game, Division.
/// - Columns: Name, Class, Date of Birth, Gender, Division, Game.
/// - Print table with clean formatting.
/// - Table Tennis & Chess show singles/doubles correctly via player1/player2 fields.
class PlayerTablePage extends StatefulWidget {
  const PlayerTablePage({super.key, this.initialGame});

  final String? initialGame;

  @override
  State<PlayerTablePage> createState() => _PlayerTablePageState();
}

class _PlayerRow {
  final String name;
  final String className;
  final String dob;
  final String gender;
  final String division;
  final String game;

  const _PlayerRow({
    required this.name,
    required this.className,
    required this.dob,
    required this.gender,
    required this.division,
    required this.game,
  });
}

class _PlayerTablePageState extends State<PlayerTablePage> {
  bool _loading = true;
  List<Map<String, dynamic>> _allRegistrations = [];
  List<_PlayerRow> _filteredRows = [];

  String _selectedGame = 'All';
  String _selectedGender = 'All';
  String _selectedDivision = 'All';

  final List<String> _gameOptions = const [
    'All',
    'Basketball',
    'Volleyball',
    'Chess',
    'Table Tennis'
  ];
  final List<String> _genderOptions = const ['All', 'Boys', 'Girls'];
  final List<String> _divisionOptions = const [
    'All',
    'U12',
    'U14',
    'U17',
    'U19'
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialGame != null) _selectedGame = widget.initialGame!;
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final data = await SupabaseService.fetchAllRegistrations();

      _allRegistrations =
          data.where((reg) => _gameFromRegistration(reg) != null).toList();

      _applyFilters();
    } catch (e) {
      debugPrint('Error loading player table data: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _applyFilters() {
    setState(() {
      final rows = <_PlayerRow>[];

      for (final reg in _allRegistrations) {
        final formData =
            reg['form_data'] as Map<String, dynamic>? ?? <String, dynamic>{};

        final game = _gameFromRegistration(reg) ?? '';
        final gender = (formData['gender'] ?? '').toString();
        final division = (formData['division'] ?? '').toString();

        final gameMatch = _selectedGame == 'All' || game == _selectedGame;
        final genderMatch =
            _selectedGender == 'All' || gender == _selectedGender;
        final divisionMatch =
            _selectedDivision == 'All' || division == _selectedDivision;

        if (!gameMatch || !genderMatch || !divisionMatch) continue;

        final dobRaw = formData['dob'] ?? formData['date_of_birth'];
        final dob = _formatDob(dobRaw);

        final name = _resolvePlayerNameForGame(game, formData);

        rows.add(_PlayerRow(
          name: name,
          className: (formData['class'] ?? '').toString(),
          dob: dob,
          gender: gender.isEmpty ? '-' : gender,
          division: division.isEmpty ? '-' : division,
          game: game.isEmpty ? '-' : game,
        ));
      }

      _filteredRows = rows;
    });
  }

  String? _gameFromRegistration(Map<String, dynamic> reg) {
    const allowed = ['Basketball', 'Volleyball', 'Chess', 'Table Tennis'];
    final module = reg['module_type']?.toString();
    final eventName = reg['event_name']?.toString();
    final sportType = reg['sport_type']?.toString();
    if (module == 'Games' && allowed.contains(eventName)) return eventName;
    if (allowed.contains(module)) return module;
    if (allowed.contains(eventName)) return eventName;
    if (allowed.contains(sportType)) return sportType;
    return null;
  }

  String _formatDob(dynamic dobRaw) {
    if (dobRaw == null) return '-';
    final s = dobRaw.toString();
    if (s.trim().isEmpty) return '-';

    // Support YYYY-MM-DD and ISO strings.
    try {
      final d = DateTime.parse(s.split('T').first);
      return DateFormat('dd/MM/yyyy').format(d);
    } catch (_) {
      return s;
    }
  }

  /// Game rules:
  /// Chess & Table Tennis: singles/doubles comes from `event_type`.
  /// - Singles: only player1
  /// - Doubles: exactly 2 players -> show both names.
  /// Basketball & Volleyball: keep existing logic unchanged.
  String _resolvePlayerNameForGame(String game, Map<String, dynamic> formData) {
    // If backend already stores player1/player2, prefer those.
    final player1 =
        (formData['player1'] ?? formData['full_name'] ?? formData['name'] ?? '')
            .toString()
            .trim();
    final player2 = (formData['player2'] ?? formData['partner_name'] ?? '')
        .toString()
        .trim();

    // If mode/event_type exists, enforce singles/doubles logic for Chess/Tennis.
    final eventType =
        (formData['event_type'] ?? formData['mode'] ?? '').toString();

    if (game == 'Chess' || game == 'Table Tennis') {
      final isDoubles = eventType.toLowerCase().contains('double');
      if (isDoubles) {
        // Exactly 2 players required: show both names if player2 exists.
        if (player2.isNotEmpty) {
          return '$player1 & $player2';
        }
        // Fallback: still show player1 only (data might be incomplete).
        return player1.isEmpty ? '-' : player1;
      }
      // Singles
      return player1.isEmpty ? '-' : player1;
    }

    // Basketball & Volleyball: keep existing logic unchanged (use full_name/team name keys)
    // Common keys in this project: full_name, player1, team_name.
    if (player2.isNotEmpty) {
      // In case the backend used player2 for other modules, keep as legacy.
      return '$player1 & $player2';
    }

    final teamName = (formData['team_name'] ?? '').toString().trim();
    if (teamName.isNotEmpty) return teamName;
    if (player1.isNotEmpty) return player1;

    return (formData['full_name'] ?? '-').toString();
  }

  Future<void> _printTable() async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(18),
        build: (context) {
          return [
            pw.Header(
              level: 0,
              child: pw.Text(
                'Player Table - Games Participants',
                style:
                    pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
              ),
            ),
            pw.SizedBox(height: 10),
            pw.Text('Game: $_selectedGame'),
            pw.Text('Gender: $_selectedGender'),
            pw.Text('Division: $_selectedDivision'),
            pw.SizedBox(height: 14),
            pw.TableHelper.fromTextArray(
              border: pw.TableBorder.all(width: 0.6),
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              headers: ['Name', 'Class', 'DOB', 'Gender', 'Division', 'Game'],
              data: _filteredRows
                  .map((r) => [
                        r.name,
                        r.className,
                        r.dob,
                        r.gender,
                        r.division,
                        r.game
                      ])
                  .toList(),
            ),
            pw.SizedBox(height: 18),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                _pdfSignature('Official Signature'),
                _pdfSignature('Head of Sports'),
              ],
            ),
          ];
        },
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
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: _filterDropdown(
                    'Game',
                    _selectedGame,
                    _gameOptions,
                    (v) => setState(() {
                      _selectedGame = v ?? 'All';
                      _applyFilters();
                    }),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _filterDropdown(
                    'Gender',
                    _selectedGender,
                    _genderOptions,
                    (v) => setState(() {
                      _selectedGender = v ?? 'All';
                      _applyFilters();
                    }),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _filterDropdown(
                    'Division',
                    _selectedDivision,
                    _divisionOptions,
                    (v) => setState(() {
                      _selectedDivision = v ?? 'All';
                      _applyFilters();
                    }),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _printTable,
                icon: const Icon(Icons.print),
                label: const Text('Print Table'),
                style:
                    FilledButton.styleFrom(backgroundColor: AppColors.primary),
              ),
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
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Card(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            headingRowColor: WidgetStateProperty.all(
              AppColors.primary.withValues(alpha: 0.1),
            ),
            columns: const [
              DataColumn(label: Text('Name')),
              DataColumn(label: Text('Class')),
              DataColumn(label: Text('Date of Birth')),
              DataColumn(label: Text('Gender')),
              DataColumn(label: Text('Division')),
              DataColumn(label: Text('Game')),
            ],
            rows: _filteredRows.map((r) {
              return DataRow(cells: [
                DataCell(Text(r.name)),
                DataCell(Text(r.className.isEmpty ? '-' : r.className)),
                DataCell(Text(r.dob)),
                DataCell(Text(r.gender)),
                DataCell(Text(r.division)),
                DataCell(Text(r.game)),
              ]);
            }).toList(),
          ),
        ),
      ),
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
              subtitle: 'Games Participants',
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
                  : _filteredRows.isEmpty
                      ? const Center(child: Text('No records found'))
                      : _buildTable(),
            ),
          ],
        ),
      ),
    );
  }
}
