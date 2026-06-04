import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';

import '../../services/supabase_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_header.dart';

class AdminAthleticsRegistrationsScreen extends StatefulWidget {
  const AdminAthleticsRegistrationsScreen({super.key});

  @override
  State<AdminAthleticsRegistrationsScreen> createState() =>
      _AdminAthleticsRegistrationsScreenState();
}

class _AdminAthleticsRegistrationsScreenState
    extends State<AdminAthleticsRegistrationsScreen> {
  bool _loading = true;
  List<Map<String, dynamic>> _rows = [];

  String? _event;
  String? _division;
  String? _house;
  String? _gender;

  final List<String> _divisions = [
    'Under 11',
    'Under 14',
    'Under 17',
    'Under 19',
  ];

  final List<String> _genders = ['Male', 'Female'];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final rows = await SupabaseService.fetchAllAthleticsRegistrations(
      eventName: _event,
      division: _division,
      house: _house,
      gender: _gender,
    );
    if (!mounted) return;
    setState(() {
      _rows = rows;
      _loading = false;
    });
  }

  List<Map<String, dynamic>> get _filteredRows {
    // Group into heats of 4
    return _rows;
  }

  // Generate heats for display
  List<List<Map<String, dynamic>>> get _heats {
    const int heatSize = 4;
    final List<List<Map<String, dynamic>>> heats = [];
    
    for (int i = 0; i < _rows.length; i += heatSize) {
      final end = (i + heatSize > _rows.length) ? _rows.length : i + heatSize;
      heats.add(_rows.sublist(i, end));
    }
    
    return heats;
  }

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
                icon: const Icon(Icons.arrow_back_ios_new,
                    color: Colors.white, size: 20),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: Card(
                color: Colors.white,
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _event ?? 'Any',
                          decoration: const InputDecoration(labelText: 'Event'),
                          items: _buildEventOptions(),
                          onChanged: (v) => setState(() {
                            _event = v == 'Any' ? null : v;
                            _load();
                          }),
                        ),
                      ),
                      const SizedBox(width: 12),
                      SizedBox(
                        width: 160,
                        child: DropdownButtonFormField<String>(
                          initialValue: _division ?? 'Any',
                          decoration:
                              const InputDecoration(labelText: 'Division'),
                          items: ['Any', ..._divisions]
                              .map((d) =>
                                  DropdownMenuItem(value: d, child: Text(d)))
                              .toList(),
                          onChanged: (v) => setState(() {
                            _division = v == 'Any' ? null : v;
                            _load();
                          }),
                        ),
                      ),
                      const SizedBox(width: 12),
                      SizedBox(
                        width: 160,
                        child: DropdownButtonFormField<String>(
                          initialValue: _gender ?? 'Any',
                          decoration:
                              const InputDecoration(labelText: 'Gender'),
                          items: ['Any', ..._genders]
                              .map((g) =>
                                  DropdownMenuItem(value: g, child: Text(g)))
                              .toList(),
                          onChanged: (v) => setState(() {
                            _gender = v == 'Any' ? null : v;
                            _load();
                          }),
                        ),
                      ),
                      const SizedBox(width: 12),
                      TextButton.icon(
                        onPressed: () {
                          setState(() {
                            _event = null;
                            _division = null;
                            _house = null;
                            _gender = null;
                          });
                          _load();
                        },
                        icon: const Icon(Icons.refresh_outlined,
                            color: AppColors.primary),
                        label: const Text('Clear',
                            style: TextStyle(color: AppColors.primary)),
                      ),
                      const SizedBox(width: 12),
                      TextButton.icon(
                        onPressed: _printTable,
                        icon: const Icon(Icons.print, color: AppColors.primary),
                        label: const Text('Print',
                            style: TextStyle(color: AppColors.primary)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            // Event Info Display
            if (!_loading && _rows.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Card(
                  color: Colors.white,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Text(
                          'Inter House Athletic Meet',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Table(
                          border: TableBorder.all(color: Colors.black, width: 1),
                          columnWidths: const {
                            0: FlexColumnWidth(1),
                            1: FlexColumnWidth(1),
                            2: FlexColumnWidth(1),
                          },
                          children: [
                            TableRow(
                              decoration: BoxDecoration(
                                color: AppColors.primary.withAlpha(51),
                              ),
                              children: [
                                _tableCell('Division', isHeader: true),
                                _tableCell('Gender', isHeader: true),
                                _tableCell('Event', isHeader: true),
                              ],
                            ),
                            TableRow(
                              children: [
                                _tableCell(_division ?? 'N/A'),
                                _tableCell(_gender ?? 'N/A'),
                                _tableCell(_event ?? 'N/A'),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 12),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _rows.isEmpty
                      ? const Center(
                          child: Text('No registrations found',
                              style: TextStyle(color: Colors.grey)))
                      : ListView.builder(
                          padding: const EdgeInsets.all(20),
                          itemCount: _heats.length,
                          itemBuilder: (context, heatIndex) {
                            final heat = _heats[heatIndex];
                            return Card(
                              margin: const EdgeInsets.only(bottom: 24),
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Center(
                                      child: Text(
                                        'Heat ${heatIndex + 1}',
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    SingleChildScrollView(
                                      scrollDirection: Axis.horizontal,
                                      child: DataTable(
                                        headingRowColor:
                                            WidgetStateProperty.all(
                                                AppColors.primary),
                                        border: TableBorder.all(
                                            color: Colors.black, width: 1),
                                        columns: const [
                                          DataColumn(
                                              label: Text('Lane',
                                                  style: TextStyle(
                                                      color: Colors.white,
                                                      fontWeight:
                                                          FontWeight.bold))),
                                          DataColumn(
                                              label: Text('Name',
                                                  style: TextStyle(
                                                      color: Colors.white,
                                                      fontWeight:
                                                          FontWeight.bold))),
                                          DataColumn(
                                              label: Text('DOB',
                                                  style: TextStyle(
                                                      color: Colors.white,
                                                      fontWeight:
                                                          FontWeight.bold))),
                                          DataColumn(
                                              label: Text('Class',
                                                  style: TextStyle(
                                                      color: Colors.white,
                                                      fontWeight:
                                                          FontWeight.bold))),
                                          DataColumn(
                                              label: Text('House',
                                                  style: TextStyle(
                                                      color: Colors.white,
                                                      fontWeight:
                                                          FontWeight.bold))),
                                          DataColumn(
                                              label: Text('Place',
                                                  style: TextStyle(
                                                      color: Colors.white,
                                                      fontWeight:
                                                          FontWeight.bold))),
                                          DataColumn(
                                              label: Text('Performance',
                                                  style: TextStyle(
                                                      color: Colors.white,
                                                      fontWeight:
                                                          FontWeight.bold))),
                                        ],
                                        rows: List.generate(heat.length, (i) {
                                          final r = heat[i];
                                          String fmtDate(String s) {
                                            try {
                                              return DateFormat('dd/MM/yyyy')
                                                  .format(DateTime.parse(s));
                                            } catch (_) {
                                              return s.toString();
                                            }
                                          }

                                          return DataRow(cells: [
                                            DataCell(Text('${i + 1}')), // Lane
                                            DataCell(Text(
                                                r['full_name']?.toString() ??
                                                    '')),
                                            DataCell(Text(r['dob'] == null ||
                                                    r['dob'] == ''
                                                ? ''
                                                : fmtDate(
                                                    r['dob'].toString()))),
                                            DataCell(Text('')), // Class
                                            DataCell(Text(
                                                r['house']?.toString() ?? '')),
                                            DataCell(Text('')), // Place
                                            DataCell(Text('')), // Performance
                                          ]);
                                        }),
                                      ),
                                    ),
                                    const SizedBox(height: 24),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        _signatureWidget(
                                            'Team Manager Signature'),
                                        _signatureWidget('Official Signature'),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
            )
          ],
        ),
      ),
    );
  }

  Widget _tableCell(String text, {bool isHeader = false}) {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Center(
        child: Text(
          text,
          style: TextStyle(
            fontWeight: isHeader ? FontWeight.bold : FontWeight.normal,
            fontSize: isHeader ? 14 : 13,
          ),
        ),
      ),
    );
  }

  Widget _signatureWidget(String label) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 200,
          height: 1,
          color: Colors.black,
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
        ),
      ],
    );
  }

  List<DropdownMenuItem<String>> _buildEventOptions() {
    final events = <String>{'Any'};
    for (final r in _rows) {
      final e = r['event_name']?.toString() ?? '';
      if (e.isNotEmpty) events.add(e);
    }
    return events
        .map((e) => DropdownMenuItem(value: e, child: Text(e)))
        .toList();
  }

  Future<void> _printTable() async {
    print('🖨️🖨️🖨️ NEW CODE IS RUNNING - Print button pressed 🖨️🖨️🖨️');
    print('🔥🔥🔥 GENERATING NEW PDF WITH HEAT LAYOUT 🔥🔥🔥');
    
    // Show dialog to confirm new code is running
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('🎉 NEW PDF CODE IS RUNNING! Check console for debug output.'),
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

    // If no data, generate at least one empty report page
    final int loops = totalHeats > 0 ? totalHeats : 1;

    for (int heatIndex = 0; heatIndex < loops; heatIndex++) {
      final heatNumber = heatIndex + 1;
      final start = heatIndex * heatSize;
      final end =
          (start + heatSize) > totalAthletes ? totalAthletes : start + heatSize;

      final List<Map<String, dynamic>> heatRows =
          totalAthletes > 0 ? _filteredRows.sublist(start, end) : [];

      print('📄 Generating Heat $heatNumber with ${heatRows.length} athletes');

      // UI Data - only for display in the Info Table
      final first = heatRows.isNotEmpty ? heatRows.first : null;
      final String division = _division ?? first?['division']?.toString() ?? 'N/A';
      final String gender = _gender ?? first?['gender']?.toString() ?? 'N/A';
      final String event = _event ?? first?['event_name']?.toString() ?? 'N/A';

      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4.landscape,
          margin: const pw.EdgeInsets.all(32),
          build: (context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                // 1. TITLE (Top Center)
                pw.Center(
                  child: pw.Text(
                    'Inter House Athletic Meet',
                    style: pw.TextStyle(
                        fontSize: 24, fontWeight: pw.FontWeight.bold),
                  ),
                ),
                pw.SizedBox(height: 15),

                // 2. EVENT INFO TABLE (Centered Small Table)
                pw.Center(
                  child: pw.Container(
                    width: 450,
                    child: pw.Table(
                      border: pw.TableBorder.all(color: PdfColors.black, width: 1),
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

                // 3. HEAT HEADING
                pw.Text(
                  'Heat $heatNumber',
                  style: pw.TextStyle(
                      fontSize: 16, fontWeight: pw.FontWeight.bold),
                ),
                pw.SizedBox(height: 15),

                // 4. ATHLETE TABLE (Main Table)
                pw.Table(
                  border: pw.TableBorder.all(color: PdfColors.black, width: 1),
                  columnWidths: {
                    0: const pw.FixedColumnWidth(40), // Lane (FIRST)
                    1: const pw.FlexColumnWidth(3), // Name
                    2: const pw.FixedColumnWidth(85), // DOB
                    3: const pw.FixedColumnWidth(65), // Class
                    4: const pw.FlexColumnWidth(2), // House
                    5: const pw.FixedColumnWidth(65), // Place
                    6: const pw.FixedColumnWidth(90), // Performance
                  },
                  children: [
                    // TABLE HEADERS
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
                    // TABLE ROWS - Lane resets per heat
                    ...List.generate(heatRows.length, (i) {
                      final r = heatRows[i];
                      String fmtDate(String? s) {
                        if (s == null || s.isEmpty) return '';
                        try {
                          return DateFormat('dd/MM/yyyy').format(DateTime.parse(s));
                        } catch (_) {
                          return s;
                        }
                      }
                      return pw.TableRow(
                        children: [
                          _pdfDataCell('${i + 1}', align: pw.TextAlign.center),
                          _pdfDataCell(r['full_name']?.toString() ?? ''),
                          _pdfDataCell(fmtDate(r['dob']?.toString())),
                          _pdfDataCell(''), // Class placeholder
                          _pdfDataCell(r['house']?.toString() ?? ''),
                          _pdfDataCell(''), // Place (empty for heats)
                          _pdfDataCell(''), // Performance (empty for heats)
                        ],
                      );
                    }),
                  ],
                ),
                pw.Spacer(),

                // 5. SIGNATURE SECTION (Bottom)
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
}
