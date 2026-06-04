import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../models/athletics_model.dart';
import '../../services/athletics_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/athletics_widgets.dart';

class AdminAthleticsScreen extends StatefulWidget {
  final String userRole; // 'admin' or 'faculty'

  const AdminAthleticsScreen({super.key, required this.userRole});

  @override
  State<AdminAthleticsScreen> createState() => _AdminAthleticsScreenState();
}

class _AdminAthleticsScreenState extends State<AdminAthleticsScreen> {
  final _athleticsService = AthleticsService();
  final ScrollController _horizontalScrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();

  List<AthleticsRegistration> _registrations = [];
  List<AthleticsRegistration> _filteredRegistrations = [];

  List<AthleticsRegistration> get _baseFilteredRegistrations =>
      _filteredRegistrations;

  bool _isLoading = true;
  String? _errorMessage;

  // Filters
  // Event/Division workflow (Phase 1)
  String? _selectedEvent;
  String? _selectedDivisionFilter;

  // Legacy filters (existing Admin sheet)
  String? _selectedCategoryFilter;
  String? _selectedHouseFilter;

  @override
  void initState() {
    super.initState();
    _loadRegistrations();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _horizontalScrollController.dispose();
    super.dispose();
  }

  bool get isAdmin => widget.userRole == 'admin';

  Future<void> _loadRegistrations() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final registrations = await _athleticsService.getAllRegistrations();
      if (!mounted) return;
      setState(() {
        _registrations = registrations;
        _applyFilters();
      });
    } catch (e) {
      setState(() => _errorMessage = e.toString());
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _applyFilters() {
    _filteredRegistrations = _registrations.where((reg) {
      final query = _searchController.text.toLowerCase();
      if (query.isNotEmpty && !reg.fullName.toLowerCase().contains(query)) {
        return false;
      }
      if (_selectedCategoryFilter != null &&
          reg.role != _selectedCategoryFilter) {
        return false;
      }
      if (_selectedDivisionFilter != null &&
          reg.division != _selectedDivisionFilter) {
        return false;
      }
      if (_selectedHouseFilter != null && reg.house != _selectedHouseFilter) {
        return false;
      }
      if (_selectedEvent != null && reg.eventName != _selectedEvent) {
        return false;
      }
      return true;
    }).toList();

    setState(() {});
  }

  Future<void> _updateCell(String id, String field, String value) async {
    if (!isAdmin) return;
    try {
      await _athleticsService.updateField(id, {field: value});
      _loadRegistrations(); // Refresh UI to reflect the update
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update $field: $e')),
      );
    }
  }

  void _exportPdf() {
    // Implementation for PDF Export matching screen layout
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Generating Landscape PDF...')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Athletics Registrations'),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => _loadRegistrations(),
          ),
          IconButton(
            icon: const Icon(Icons.picture_as_pdf),
            onPressed: _exportPdf,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          // Filters
          _buildFilterSection(),

          // Sheet Header
          if (!_isLoading && _errorMessage == null) _buildSheetHeader(),

          // Official Table
          Expanded(
            child: _isLoading
                ? const CustomLoadingIndicator(
                    message: 'Loading registrations...')
                : _errorMessage != null
                    ? ErrorMessage(
                        message: _errorMessage!,
                        onRetry: _loadRegistrations,
                      )
                    : _filteredRegistrations.isEmpty
                        ? Center(
                            child: Text('No registrations found',
                                style: GoogleFonts.poppins()))
                        : Scrollbar(
                            controller: _horizontalScrollController,
                            thumbVisibility: true,
                            child: SingleChildScrollView(
                              scrollDirection: Axis.vertical,
                              child: SingleChildScrollView(
                                controller: _horizontalScrollController,
                                scrollDirection: Axis.horizontal,
                                child: Padding(
                                  padding: const EdgeInsets.all(24.0),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      _buildDataTable(),
                                      const SizedBox(height: 60),
                                      _buildSignatures(),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
          ),
        ],
      ),
    );
  }

  Widget _buildSheetHeader() {
    final first =
        _filteredRegistrations.isNotEmpty ? _filteredRegistrations.first : null;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(width: 250),
          Expanded(
            child: Text(
              'INTER HOUSE ATHLETIC MEET - 2026',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
                letterSpacing: 1.2,
              ),
            ),
          ),
          _buildHeaderInfo(first),
        ],
      ),
    );
  }

  Widget _buildHeaderInfo(AthleticsRegistration? reg) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        _buildEditableInline('Date', reg?.reportDate,
            (v) => _updateCell(reg!.id!, 'report_date', v)),
        const SizedBox(height: 8),
        _buildEditableInline(
            'Venue', reg?.venue, (v) => _updateCell(reg!.id!, 'venue', v)),
      ],
    );
  }

  Widget _buildEditableInline(
      String label, String? value, Function(String) onSave) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('$label: ', style: const TextStyle(fontWeight: FontWeight.bold)),
        isAdmin
            ? SizedBox(
                width: 150,
                child: TextField(
                  onSubmitted: onSave,
                  controller: TextEditingController(text: value),
                  decoration: const InputDecoration(
                      isDense: true, border: UnderlineInputBorder()),
                  style: GoogleFonts.poppins(fontSize: 13),
                ),
              )
            : Text(value ?? '__________'),
      ],
    );
  }

  Widget _buildDataTable() {
    return Container(
      decoration:
          BoxDecoration(border: Border.all(color: Colors.black, width: 1)),
      child: DataTable(
        headingRowColor: WidgetStateProperty.all(AppColors.primary),
        border: TableBorder.all(color: Colors.black, width: 0.5),
        columns: [
          'S.No',
          'Name',
          'Class',
          'Date of Birth',
          'Division',
          'House',
          'Category',
          'Event',
          'Place',
          'Performance'
        ]
            .map((c) => DataColumn(
                label: Text(c,
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.bold))))
            .toList(),
        rows: List.generate(_filteredRegistrations.length, (index) {
          final reg = _filteredRegistrations[index];
          return DataRow(cells: [
            DataCell(Text('${index + 1}')),
            DataCell(Text(reg.fullName)),
            DataCell(const Text('-')), // Class placeholder
            DataCell(Text(DateFormat('dd/MM/yyyy').format(reg.dateOfBirth))),
            DataCell(Text(reg.division)),
            DataCell(Text(reg.house)),
            DataCell(Text(reg.role)),
            DataCell(Text(reg.eventName)),
            DataCell(_buildCellInput(reg.id!, 'place', reg.place)),
            DataCell(_buildCellInput(reg.id!, 'performance', reg.performance)),
          ]);
        }),
      ),
    );
  }

  Widget _buildCellInput(String id, String field, String? value) {
    if (!isAdmin) return Text(value ?? '');
    return TextField(
      controller: TextEditingController(text: value),
      onSubmitted: (v) => _updateCell(id, field, v),
      decoration:
          const InputDecoration(border: InputBorder.none, isDense: true),
      style: GoogleFonts.poppins(fontSize: 13),
    );
  }

  Widget _buildSignatures() {
    return SizedBox(
      width: 1000,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _signatureLine('Team Manager Signature'),
          _signatureLine('Official Signature'),
        ],
      ),
    );
  }

  Widget _signatureLine(String label) {
    return Column(
      children: [
        Container(width: 200, height: 1, color: Colors.black),
        const SizedBox(height: 8),
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildFilterSection() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      color: AppColors.surface,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            SizedBox(
              width: 200,
              child: TextField(
                controller: _searchController,
                onChanged: (_) => _applyFilters(),
                decoration: InputDecoration(
                  hintText: 'Search Name...',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  isDense: true,
                  contentPadding: const EdgeInsets.all(8),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ),
            const SizedBox(width: 12),
            _buildFilterDropdown(
              'Sport',
              _selectedCategoryFilter,
              [
                'Athletics',
                'Basketball',
                'Volleyball',
                'Chess',
                'Table Tennis'
              ],
              (value) {
                setState(() {
                  _selectedCategoryFilter = value;
                  _applyFilters();
                });
              },
            ),
            const SizedBox(width: 8),
            _buildFilterDropdown(
              'Event',
              _selectedEvent,
              AthleticEvent.events.map((e) => e.name).toList(),
              (value) {
                setState(() {
                  _selectedEvent = value;
                  _applyFilters();
                });
              },
            ),
            const SizedBox(width: 8),
            _buildFilterDropdown(
              'Division',
              _selectedDivisionFilter,
              AthleticsDivision.divisions.map((d) => d.name).toList(),
              (value) {
                setState(() {
                  _selectedDivisionFilter = value;
                  _applyFilters();
                });
              },
            ),
            const SizedBox(width: 8),
            _buildFilterDropdown(
              'House',
              _selectedHouseFilter,
              House.houses.map((h) => h.name).toList(),
              (value) {
                setState(() {
                  _selectedHouseFilter = value;
                  _applyFilters();
                });
              },
            ),
            const SizedBox(width: 8),
            if (_selectedCategoryFilter != null ||
                _selectedEvent != null ||
                _selectedDivisionFilter != null ||
                _selectedHouseFilter != null)
              ElevatedButton.icon(
                onPressed: () {
                  setState(() {
                    _selectedCategoryFilter = null;
                    _selectedDivisionFilter = null;
                    _selectedHouseFilter = null;
                    _applyFilters();
                  });
                },
                icon: const Icon(Icons.clear, size: 16),
                label: const Text('Clear'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterDropdown(
    String label,
    String? value,
    List<String> items,
    Function(String?) onChanged,
  ) {
    return Container(
      width: 120,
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
            .map((item) => DropdownMenuItem(
                  value: item,
                  child: Text(item, style: const TextStyle(fontSize: 12)),
                ))
            .toList(),
        onChanged: onChanged,
      ),
    );
  }
}
