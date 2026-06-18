import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../services/supabase_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_header.dart';

class AdminGamePlayerTablePage extends StatefulWidget {
  final String? initialGame;
  const AdminGamePlayerTablePage({super.key, this.initialGame});

  @override
  State<AdminGamePlayerTablePage> createState() =>
      _AdminGamePlayerTablePageState();
}

class _AdminGamePlayerTablePageState extends State<AdminGamePlayerTablePage> {
  bool _loading = true;
  List<Map<String, dynamic>> _allRegistrations = [];
  List<Map<String, dynamic>> _filteredRows = [];

  String _selectedGame = 'All';
  String _selectedGender = 'All';
  String _selectedDivision = 'All';

  final List<String> _gameOptions = [
    'All',
    'Basketball',
    'Volleyball',
    'Chess',
    'Table Tennis'
  ];
  final List<String> _genderOptions = ['All', 'Boys', 'Girls'];
  final List<String> _divisionOptions = ['All', 'U12', 'U14', 'U17', 'U19'];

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
      // Filter only for Games (exclude Athletics)
      _allRegistrations =
          data.where((reg) => _gameFromRegistration(reg) != null).toList();
      _applyFilters();
    } catch (e) {
      debugPrint('Error loading game registrations: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _applyFilters() {
    setState(() {
      _filteredRows = _allRegistrations.where((reg) {
        final formData = reg['form_data'] as Map<String, dynamic>? ?? {};

        final game = _gameFromRegistration(reg);
        final gameMatch = _selectedGame == 'All' || game == _selectedGame;
        final genderMatch =
            _selectedGender == 'All' || formData['gender'] == _selectedGender;
        final divMatch = _selectedDivision == 'All' ||
            formData['division'] == _selectedDivision;

        return gameMatch && genderMatch && divMatch;
      }).toList();
    });
  }

  String _getPlayerName(Map<String, dynamic> reg) {
    final formData = reg['form_data'] as Map<String, dynamic>? ?? {};
    if (formData.containsKey('player2') && formData['player2'] != null) {
      return "${formData['player1']} & ${formData['player2']} (Doubles)";
    }
    return formData['full_name'] ?? formData['player1'] ?? 'N/A';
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            AppHeader(
              title: 'Game Participants',
              subtitle: 'Registration Records',
              leading: IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back_ios_new,
                    color: Colors.white, size: 20),
              ),
            ),
            _buildFilterCard(),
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

  Widget _buildFilterCard() {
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
                              _selectedGame = v!;
                              _applyFilters();
                            }))),
                const SizedBox(width: 8),
                Expanded(
                    child: _filterDropdown(
                        'Gender',
                        _selectedGender,
                        _genderOptions,
                        (v) => setState(() {
                              _selectedGender = v!;
                              _applyFilters();
                            }))),
                const SizedBox(width: 8),
                Expanded(
                    child: _filterDropdown(
                        'Division',
                        _selectedDivision,
                        _divisionOptions,
                        (v) => setState(() {
                              _selectedDivision = v!;
                              _applyFilters();
                            }))),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _printTable,
                icon: const Icon(Icons.print),
                label: const Text('Print Player Table'),
                style:
                    FilledButton.styleFrom(backgroundColor: AppColors.primary),
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _filterDropdown(String label, String value, List<String> items,
      ValueChanged<String?> onChanged) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      decoration: InputDecoration(
          labelText: label, isDense: true, border: const OutlineInputBorder()),
      items: items
          .map((e) => DropdownMenuItem(
              value: e, child: Text(e, style: const TextStyle(fontSize: 12))))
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
                AppColors.primary.withValues(alpha: 0.1)),
            columns: const [
              DataColumn(label: Text('Name')),
              DataColumn(label: Text('Class')),
              DataColumn(label: Text('DOB')),
              DataColumn(label: Text('Gender')),
              DataColumn(label: Text('Division')),
              DataColumn(label: Text('Game')),
            ],
            rows: _filteredRows.map((reg) {
              final formData = reg['form_data'] as Map<String, dynamic>? ?? {};
              return DataRow(cells: [
                DataCell(Text(_getPlayerName(reg))),
                DataCell(Text(formData['class'] ?? '-')),
                DataCell(Text(formData['dob'] ?? '-')),
                DataCell(Text(formData['gender'] ?? '-')),
                DataCell(Text(formData['division'] ?? '-')),
                DataCell(Text(_gameFromRegistration(reg) ?? '-')),
              ]);
            }).toList(),
          ),
        ),
      ),
    );
  }

  Future<void> _printTable() async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          pw.Header(
            level: 0,
            child: pw.Center(
                child: pw.Text('Stanes Activity Hub - Games Participants',
                    style: pw.TextStyle(
                        fontSize: 20, fontWeight: pw.FontWeight.bold))),
          ),
          pw.SizedBox(height: 10),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text('Game: $_selectedGame'),
              pw.Text('Gender: $_selectedGender'),
              pw.Text('Division: $_selectedDivision'),
            ],
          ),
          pw.SizedBox(height: 20),
          pw.TableHelper.fromTextArray(
            border: pw.TableBorder.all(),
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            headers: ['Name', 'Class', 'DOB', 'Gender', 'Division', 'Game'],
            data: _filteredRows.map((reg) {
              final formData = reg['form_data'] as Map<String, dynamic>? ?? {};
              return [
                _getPlayerName(reg),
                formData['class'] ?? '-',
                formData['dob'] ?? '-',
                formData['gender'] ?? '-',
                formData['division'] ?? '-',
                _gameFromRegistration(reg) ?? '-',
              ];
            }).toList(),
          ),
          pw.Spacer(),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              _pdfSignature('Official Signature'),
              _pdfSignature('Head of Sports'),
            ],
          )
        ],
      ),
    );

    await Printing.layoutPdf(onLayout: (format) => pdf.save());
  }

  pw.Widget _pdfSignature(String label) {
    return pw.Column(
      children: [
        pw.Container(width: 150, height: 1, color: PdfColors.black),
        pw.SizedBox(height: 4),
        pw.Text(label, style: const pw.TextStyle(fontSize: 10)),
      ],
    );
  }
}
