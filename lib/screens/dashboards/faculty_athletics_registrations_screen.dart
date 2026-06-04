import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart' show PdfColors, PdfPageFormat;

import '../../models/athletics_model.dart';
import '../../services/supabase_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/athletics_widgets.dart';

class FacultyAthleticsRegistrationsScreen extends StatefulWidget {
  const FacultyAthleticsRegistrationsScreen({super.key});

  @override
  State<FacultyAthleticsRegistrationsScreen> createState() =>
      _FacultyAthleticsRegistrationsScreenState();
}

class _FacultyAthleticsRegistrationsScreenState
    extends State<FacultyAthleticsRegistrationsScreen> {
  final ScrollController _horizontalScrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();

  List<AthleticsRegistration> _registrations = [];
  List<AthleticsRegistration> _filteredRegistrations = [];
  bool _isLoading = true;
  String? _errorMessage;

  String? _selectedCategory;
  String? _selectedDivision;
  String? _selectedHouse;

  @override
  void initState() {
    super.initState();
    _loadRegistrations();
  }

  @override
  void dispose() {
    _horizontalScrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadRegistrations() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final rows = await SupabaseService.fetchAllAthleticsRegistrations();
      final regs = rows.map((r) => AthleticsRegistration.fromMap(r)).toList();
      if (!mounted) return;
      setState(() {
        _registrations = regs;
        _applyFilters();
      });
    } catch (e) {
      if (mounted) setState(() => _errorMessage = e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _applyFilters() {
    final query = _searchController.text.toLowerCase();
    _filteredRegistrations = _registrations.where((reg) {
      if (query.isNotEmpty && !reg.fullName.toLowerCase().contains(query)) {
        return false;
      }
      if (_selectedCategory != null && reg.role != _selectedCategory) {
        return false;
      }
      if (_selectedDivision != null && reg.division != _selectedDivision) {
        return false;
      }
      if (_selectedHouse != null && reg.house != _selectedHouse) {
        return false;
      }
      return true;
    }).toList();

    setState(() {});
  }

  Future<void> _printTable() async {
    await _exportPdf();
  }

  Future<void> _exportPdf() async {
    final pdf = pw.Document();

    const int heatSize = 4;
    final int totalAthletes = _filteredRegistrations.length;
    final int totalHeats = (totalAthletes / heatSize).ceil();
    final int loops = totalHeats > 0 ? totalHeats : 1;

    for (int heatIndex = 0; heatIndex < loops; heatIndex++) {
      final heatNumber = heatIndex + 1;
      final start = heatIndex * heatSize;
      final end =
          (start + heatSize) > totalAthletes ? totalAthletes : start + heatSize;

      final List<AthleticsRegistration> heatRows =
          totalAthletes > 0 ? _filteredRegistrations.sublist(start, end) : [];

      final firstInHeat = heatRows.isNotEmpty ? heatRows.first : null;
      final String displayDivision =
          _selectedDivision ?? firstInHeat?.division ?? '';
      final String displayGender = firstInHeat?.gender ?? '';
      final String displayEvent = firstInHeat?.eventName ?? '';

      final String headerDivision =
          _selectedDivision ?? firstInHeat?.division ?? 'N/A';
      final String headerGender = firstInHeat?.gender ?? 'N/A';
      final String headerEvent = firstInHeat?.eventName ?? 'N/A';

      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4.landscape,
          margin: const pw.EdgeInsets.all(32),
          build: (context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.SizedBox(height: 10),
                pw.Center(
                  child: pw.Text(
                    'Inter House Athletic Meet',
                    style: pw.TextStyle(
                      fontSize: 24,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
                pw.SizedBox(height: 15),

                // Info table
                pw.Center(
                  child: pw.Container(
                    width: 450,
                    child: pw.Table(
                      border:
                          pw.TableBorder.all(color: PdfColors.black, width: 1),
                      children: [
                        pw.TableRow(
                          children: [
                            _pdfHeaderCell('Division'),
                            _pdfHeaderCell('Gender'),
                            _pdfHeaderCell('Event'),
                            _pdfHeaderCell('Division', size: 11),
                            _pdfHeaderCell('Gender', size: 11),
                            _pdfHeaderCell('Event', size: 11),
                          ],
                        ),
                        pw.TableRow(
                          children: [
                            _pdfDataCell(displayDivision,
                                align: pw.TextAlign.center),
                            _pdfDataCell(displayGender,
                                align: pw.TextAlign.center),
                            _pdfDataCell(displayEvent,
                                align: pw.TextAlign.center),
                            _pdfDataCell(headerDivision,
                                align: pw.TextAlign.center, size: 11),
                            _pdfDataCell(headerGender,
                                align: pw.TextAlign.center, size: 11),
                            _pdfDataCell(headerEvent,
                                align: pw.TextAlign.center, size: 11),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                pw.SizedBox(height: 15),

                pw.Center(
                  child: pw.Text(
                    'Heat $heatNumber',
                    style: pw.TextStyle(
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),

                pw.SizedBox(height: 15),

                pw.Table(
                  border: pw.TableBorder.all(color: PdfColors.black, width: 1),
                  columnWidths: {
                    0: const pw.FixedColumnWidth(40), // Lane
                    1: const pw.FlexColumnWidth(3), // Name
                    2: const pw.FixedColumnWidth(80), // DOB
                    3: const pw.FixedColumnWidth(60), // Class
                    4: const pw.FlexColumnWidth(2), // House
                    5: const pw.FixedColumnWidth(60), // Place
                    6: const pw.FixedColumnWidth(80), // Performance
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
                      return pw.TableRow(
                        children: [
                          _pdfDataCell('${i + 1}', align: pw.TextAlign.center),
                          _pdfDataCell(r.fullName),
                          _pdfDataCell(
                            DateFormat('dd/MM/yyyy').format(r.dateOfBirth),
                          ),
                          _pdfDataCell(''), // Class placeholder
                          _pdfDataCell(r.house),
                          _pdfDataCell(r.place ?? ''),
                          _pdfDataCell(r.performance ?? ''),
                        ],
                      );
                    }),
                  ],
                ),

                pw.Spacer(),

                pw.Padding(
                  padding: const pw.EdgeInsets.only(top: 40, bottom: 20),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      _pdfSignature('Team Manager Signature'),
                      _pdfSignature('Official Signature'),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      );
    }

    await Printing.layoutPdf(onLayout: (format) async => pdf.save());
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

  pw.Widget _pdfSignature(String label) {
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Faculty Athletics Registrations'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadRegistrations,
          ),
          IconButton(
            icon: const Icon(Icons.print),
            onPressed: _printTable,
          ),
          IconButton(
            icon: const Icon(Icons.picture_as_pdf),
            onPressed: _exportPdf,
          ),
        ],
      ),
      body: Column(
        children: [
          _buildFilters(),
          if (!_isLoading && _errorMessage == null) _buildSheetHeader(),
          Expanded(
            child: _isLoading
                ? const CustomLoadingIndicator()
                : _errorMessage != null
                    ? ErrorMessage(
                        message: _errorMessage!,
                        onRetry: _loadRegistrations,
                      )
                    : _buildSheetArea(),
          ),
        ],
      ),
    );
  }

  // Responsive filters (wrap instead of forcing a single-row overflow)
  Widget _buildFilters() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth;
        final searchWidth = (maxWidth * 0.42).clamp(160.0, 260.0);
        final dropdownWidth = (maxWidth * 0.24).clamp(120.0, 170.0);

        return Container(
          padding: const EdgeInsets.all(12),
          color: AppColors.surface,
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: searchWidth,
                child: TextField(
                  controller: _searchController,
                  onChanged: (_) => _applyFilters(),
                  decoration: const InputDecoration(
                    hintText: 'Search Name...',
                    prefixIcon: Icon(Icons.search, size: 20),
                  ),
                ),
              ),
              SizedBox(
                width: dropdownWidth,
                child: _filterDropdown(
                  'Category',
                  _selectedCategory,
                  const [
                    'Athletics',
                    'Basketball',
                    'Volleyball',
                    'Chess',
                    'Table Tennis'
                  ],
                  (v) {
                    setState(() => _selectedCategory = v);
                    _applyFilters();
                  },
                ),
              ),
              SizedBox(
                width: dropdownWidth,
                child: _filterDropdown(
                  'Division',
                  _selectedDivision,
                  const ['Under 11', 'Under 14', 'Under 17', 'Under 19'],
                  (v) {
                    setState(() => _selectedDivision = v);
                    _applyFilters();
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _filterDropdown(
    String label,
    String? value,
    List<String> items,
    void Function(String?) onChanged,
  ) {
    return Container(
      width: 130,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(8),
      ),
      child: DropdownButton<String>(
        isExpanded: true,
        value: value,
        hint: Text(label, style: const TextStyle(fontSize: 12)),
        items: items
            .map((i) => DropdownMenuItem(
                  value: i,
                  child: Text(i, style: const TextStyle(fontSize: 12)),
                ))
            .toList(),
        onChanged: onChanged,
        underline: const SizedBox(),
      ),
    );
  }

  // Responsive header
  Widget _buildSheetHeader() {
    final first =
        _filteredRegistrations.isNotEmpty ? _filteredRegistrations.first : null;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 520;
        if (isNarrow) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'INTER HOUSE ATHLETIC MEET',
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Date: ${first?.reportDate ?? '__________'}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  'Venue: ${first?.venue ?? '__________'}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          );
        }

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              SizedBox(width: 24),
              Expanded(
                child: Text(
                  'INTER HOUSE ATHLETIC MEET',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'Date: ${first?.reportDate ?? '__________'}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Venue: ${first?.venue ?? '__________'}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSheetArea() {
    return Scrollbar(
      controller: _horizontalScrollController,
      thumbVisibility: true,
      child: SingleChildScrollView(
        scrollDirection: Axis.vertical,
        child: SingleChildScrollView(
          controller: _horizontalScrollController,
          scrollDirection: Axis.horizontal,
          child: Padding(
            // Keep padding symmetric and smaller to avoid 1–2px right overflow.
            padding:
                const EdgeInsets.symmetric(horizontal: 16.0, vertical: 24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildTable(),
                const SizedBox(height: 80),
                _buildSignatures(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTable() {
    return Container(
      decoration: BoxDecoration(border: Border.all(color: Colors.black)),
      child: DataTable(
        headingRowColor: WidgetStateProperty.all(AppColors.primary),
        border: TableBorder.all(color: Colors.black, width: 0.5),
        columns: const [
          DataColumn(
            label: Text(
              'Lane.No',
              style:
                  TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
          DataColumn(
            label: Text(
              'Name',
              style:
                  TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
          DataColumn(
            label: Text(
              'Gender',
              style:
                  TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
          DataColumn(
            label: Text(
              'Division',
              style:
                  TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
          DataColumn(
            label: Text(
              'House',
              style:
                  TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
          DataColumn(
            label: Text(
              'Event',
              style:
                  TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
          DataColumn(
            label: Text(
              'Registration Date',
              style:
                  TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
          DataColumn(
            label: Text(
              'Actions',
              style:
                  TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
        ],
        rows: List.generate(_filteredRegistrations.length, (i) {
          final reg = _filteredRegistrations[i];
          return DataRow(cells: [
            DataCell(Text('${i + 1}')),
            DataCell(Text(reg.fullName)),
            DataCell(Text(reg.gender)),
            DataCell(Text(reg.division)),
            DataCell(Text(reg.house)),
            DataCell(Text(reg.eventName)),
            DataCell(Text(reg.createdAt != null
                ? DateFormat('dd/MM/yyyy').format(reg.createdAt!)
                : '')),
            const DataCell(Text('')),
          ]);
        }),
      ),
    );
  }

  Widget _buildSignatures() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 520;
        if (isNarrow) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sig('Team Manager Signature'),
              const SizedBox(height: 24),
              _sig('Official Signature'),
            ],
          );
        }

        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _sig('Team Manager Signature'),
            _sig('Official Signature'),
          ],
        );
      },
    );
  }

  Widget _sig(String label) {
    return Column(
      children: [
        // Avoid fixed large widths that create tiny right overflow.
        Container(width: 220, height: 1, color: Colors.black),
        const SizedBox(height: 8),
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
      ],
    );
  }
}
