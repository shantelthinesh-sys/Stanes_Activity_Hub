import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../services/supabase_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_header.dart';

class FacultyRegistrationsScreen extends StatefulWidget {
  const FacultyRegistrationsScreen({super.key});

  @override
  State<FacultyRegistrationsScreen> createState() =>
      _FacultyRegistrationsScreenState();
}

class _FacultyRegistrationsScreenState
    extends State<FacultyRegistrationsScreen> {
  bool _loading = true;
  List<Map<String, dynamic>> _rows = [];

  String? _event;
  List<String> _eventOptions = ['Any'];

  String _headerDate = '';
  String _headerPlace = '';
  String _headerVenue = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    debugPrint('[FacultyRegistrations] _load start');
    if (mounted) setState(() => _loading = true);

    try {
      debugPrint('[AdminRegistrations] fetchAllAthleticsRegistrations...');
      final rows = await SupabaseService.fetchAllAthleticsRegistrations();
      debugPrint(
          '[AdminRegistrations] fetchAllAthleticsRegistrations returned ${rows.length} rows');

      debugPrint('[AdminRegistrations] fetchReportHeader...');
      final header = await SupabaseService.fetchReportHeader();

      final events = <String>{};
      for (final r in rows) {
        final e = (r['event_name'] ?? '')?.toString() ?? '';
        if (e.isNotEmpty) events.add(e);
      }

      if (!mounted) return;
      setState(() {
        _rows = rows;
        _eventOptions = ['Any', ...events];
        _headerDate = header['report_date'] ?? '';
        _headerPlace = header['report_place'] ?? '';
        // Fix: _headerVenue was previously referenced without a field declaration.
        // If your header payload includes 'report_venue', we can store it in _headerPlace
        // or add a dedicated _headerVenue field. For now, keep backward compatibility.
        // ignore: unused_local_variable
        final _headerVenue = header['report_venue'] ?? '';
        _loading = false;
      });

      debugPrint('[FacultyRegistrations] _load finished');
    } catch (e, st) {
      debugPrint('[FacultyRegistrations] _load EXCEPTION: $e');
      debugPrint('$st');
      if (!mounted) return;
      setState(() {
        _rows = [];
        _eventOptions = ['Any'];
        _headerDate = '';
        _headerPlace = '';
        _headerVenue = '';

        _loading = false;
      });
    }
  }

  List<Map<String, dynamic>> get _filteredRows {
    return _rows.where((r) {
      if (_event != null && _event != 'Any') {
        final e = (r['event_name'] ?? '')?.toString() ?? '';
        if (e != _event) return false;
      }
      return true;
    }).toList();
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
                          items: _eventOptions
                              .map((e) =>
                                  DropdownMenuItem(value: e, child: Text(e)))
                              .toList(),
                          onChanged: (v) => setState(() {
                            _event = v;
                          }),
                        ),
                      ),
                      const SizedBox(width: 12),
                      TextButton.icon(
                        onPressed: () {
                          setState(() {
                            _event = null;
                          });
                          _load();
                        },
                        icon: const Icon(Icons.refresh_outlined,
                            color: AppColors.primary),
                        label: const Text('Clear',
                            style: TextStyle(color: AppColors.primary)),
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
                    label: const Text('Print',
                        style: TextStyle(color: AppColors.primary)),
                  ),
                  const SizedBox(width: 10),
                  TextButton.icon(
                    onPressed: _exportPdf,
                    icon: const Icon(Icons.picture_as_pdf,
                        color: AppColors.primary),
                    label: const Text('Export PDF',
                        style: TextStyle(color: AppColors.primary)),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _filteredRows.isEmpty
                      ? const Center(
                          child: Text('No registrations found',
                              style: TextStyle(color: Colors.grey)))
                      : SingleChildScrollView(
                          padding: const EdgeInsets.all(20),
                          scrollDirection: Axis.horizontal,
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                                minWidth: MediaQuery.of(context).size.width),
                            child: DataTable(
                              headingRowColor: WidgetStateProperty.all(
                                  AppColors.primary.withAlpha(31)),
                              columns: const [
                                DataColumn(label: Text('Full Name')),
                                DataColumn(label: Text('Event')),
                                DataColumn(label: Text('House')),
                                DataColumn(label: Text('Division')),
                                DataColumn(label: Text('Gender')),
                                DataColumn(label: Text('DOB')),
                                DataColumn(label: Text('Place')),
                                DataColumn(label: Text('Performance')),
                              ],
                              rows: _buildRows(),
                            ),
                          ),
                        ),
            )
          ],
        ),
      ),
    );
  }

  List<DataRow> _buildRows() {
    final fmt = DateFormat('dd/MM/yyyy');
    final list = _filteredRows;
    final rows = <DataRow>[];

    String fmtDob(String s) {
      try {
        if (s.isEmpty) return '';
        return fmt.format(DateTime.parse(s));
      } catch (_) {
        return s;
      }
    }

    for (var i = 0; i < list.length; i++) {
      final r = list[i];

      final name = (r['full_name'] ??
                  r['fullName'] ??
                  (r['form_data'] as Map?)?['full_name'] ??
                  '')
              ?.toString() ??
          '';

      final event =
          (r['event_name'] ?? (r['form_data'] as Map?)?['event_name'] ?? '')
                  ?.toString() ??
              '';

      final house = (r['house'] ?? (r['form_data'] as Map?)?['house'] ?? '')
              ?.toString() ??
          '';

      final division =
          (r['division'] ?? (r['form_data'] as Map?)?['division'] ?? '')
                  ?.toString() ??
              '';

      final gender = (r['gender'] ?? (r['form_data'] as Map?)?['gender'] ?? '')
              ?.toString() ??
          '';

      final dob = (r['date_of_birth'] ?? (r['form_data'] as Map?)?['dob'] ?? '')
              ?.toString() ??
          '';

      final place = (r['place'] ?? (r['form_data'] as Map?)?['place'] ?? '')
              ?.toString() ??
          '';

      final performance =
          (r['performance'] ?? (r['form_data'] as Map?)?['performance'] ?? '')
                  ?.toString() ??
              '';

      rows.add(
        DataRow(cells: [
          DataCell(Text(name)),
          DataCell(Text(event)),
          DataCell(Text(house)),
          DataCell(Text(division)),
          DataCell(Text(gender)),
          DataCell(Text(dob.isEmpty ? '' : fmtDob(dob))),
          DataCell(
            SizedBox(
              width: 140,
              child: TextFormField(
                initialValue: place,
                decoration: const InputDecoration(labelText: 'Place'),
                readOnly: true,
                onChanged: (_) {},
              ),
            ),
          ),
          DataCell(
            SizedBox(
              width: 180,
              child: TextFormField(
                initialValue: performance,
                decoration: const InputDecoration(labelText: 'Performance'),
                readOnly: true,
                onChanged: (_) {},
              ),
            ),
          ),
        ]),
      );
    }

    return rows;
  }

  Future<pw.Document> _buildFixedPdf() async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4.landscape,
        build: (context) {
          final tableHeader = <String>[
            'S.No',
            'Name',
            'Class',
            'Date of Birth',
            'Division',
            'House',
            'Event',
            'Place',
            'Performance',
          ];

          final fmt = DateFormat('dd/MM/yyyy');

          List<List<String>> rows = [];
          for (var i = 0; i < _filteredRows.length; i++) {
            final r = _filteredRows[i];

            String name = (r['full_name'] ?? '').toString();
            String className = (r['class'] ?? r['class_name'] ?? '').toString();
            String dob = (r['date_of_birth'] ?? '').toString();
            String division = (r['division'] ?? '').toString();
            String house = (r['house'] ?? '').toString();
            String category =
                (r['category'] ?? r['module_type'] ?? '').toString();
            String event = (r['event_name'] ?? '').toString();
            String place = (r['place'] ?? '').toString();
            String performance = (r['performance'] ?? '').toString();

            if (r['form_data'] != null) {
              final form = Map<String, dynamic>.from(r['form_data']);
              name = (form['full_name'] ?? name).toString();
              className =
                  (form['class'] ?? form['class_name'] ?? className).toString();
              dob = (form['dob'] ?? dob).toString();
              division = (form['division'] ?? division).toString();
              house = (form['house'] ?? house).toString();
            }

            String fmtDob(String s) {
              try {
                return s.isEmpty ? '' : fmt.format(DateTime.parse(s));
              } catch (_) {
                return s;
              }
            }

            rows.add([
              '${i + 1}',
              name,
              className,
              fmtDob(dob),
              division,
              house,
              event,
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
                        fontSize: 18, fontWeight: pw.FontWeight.bold),
                  ),
                ]),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text('Date: $_headerDate'),
                    pw.Text('Place: $_headerPlace'),
                    pw.Text('Event: ${_event ?? ''}'),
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
    final pdf = await _buildFixedPdf();
    await Printing.layoutPdf(onLayout: (format) => pdf.save());
  }

  Future<void> _exportPdf() async {
    final pdf = await _buildFixedPdf();
    await Printing.sharePdf(
      bytes: await pdf.save(),
      filename: 'athletics_registrations.pdf',
    );
  }
}
