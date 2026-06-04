import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/athletics_model.dart';
import '../../services/athletics_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/athletics_widgets.dart';

class FacultyAthleticsViewScreen extends StatefulWidget {
  const FacultyAthleticsViewScreen({Key? key}) : super(key: key);

  @override
  State<FacultyAthleticsViewScreen> createState() =>
      _FacultyAthleticsViewScreenState();
}

class _FacultyAthleticsViewScreenState
    extends State<FacultyAthleticsViewScreen> {
  final _athleticsService = AthleticsService();

  List<AthleticsRegistration> _registrations = [];
  List<AthleticsRegistration> _filteredRegistrations = [];
  bool _isLoading = true;
  String? _errorMessage;

  // Filters
  String? _selectedEventFilter;
  String? _selectedDivisionFilter;
  String? _selectedHouseFilter;
  String? _selectedGenderFilter;

  // View mode
  String _viewMode = 'list'; // list or stats

  @override
  void initState() {
    super.initState();
    _loadRegistrations();
  }

  Future<void> _loadRegistrations() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final registrations = await _athleticsService.getAllRegistrations();
      setState(() {
        _registrations = registrations;
        _applyFilters();
      });
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
      });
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
      if (_selectedEventFilter != null &&
          reg.eventName != _selectedEventFilter) {
        return false;
      }
      if (_selectedDivisionFilter != null &&
          reg.division != _selectedDivisionFilter) {
        return false;
      }
      if (_selectedHouseFilter != null && reg.house != _selectedHouseFilter) {
        return false;
      }
      if (_selectedGenderFilter != null &&
          reg.gender != _selectedGenderFilter) {
        return false;
      }
      return true;
    }).toList();

    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Athletics Registrations'),
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(_viewMode == 'list' ? Icons.bar_chart : Icons.list),
            onPressed: () {
              setState(() {
                _viewMode = _viewMode == 'list' ? 'stats' : 'list';
              });
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadRegistrations,
          ),
        ],
      ),
      body: Column(
        children: [
          // Statistics Cards
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                InfoCard(
                  title: 'Total Registrations',
                  value: _registrations.length.toString(),
                  icon: Icons.people,
                ),
                const SizedBox(width: 12),
                InfoCard(
                  title: 'Divisions',
                  value: _getUniqueDivisionsCount().toString(),
                  icon: Icons.layers,
                ),
                const SizedBox(width: 12),
                InfoCard(
                  title: 'Events',
                  value: _getUniqueEventsCount().toString(),
                  icon: Icons.sports,
                ),
                const SizedBox(width: 12),
                InfoCard(
                  title: 'Houses',
                  value: _getUniqueHousesCount().toString(),
                  icon: Icons.home,
                ),
              ],
            ),
          ),

          // Filters
          _buildFilterSection(),

          // Content based on view mode
          Expanded(
            child: _isLoading
                ? const CustomLoadingIndicator(
                    message: 'Loading registrations...')
                : _errorMessage != null
                    ? ErrorMessage(
                        message: _errorMessage!,
                        onRetry: _loadRegistrations,
                      )
                    : _viewMode == 'list'
                        ? _buildListView()
                        : _buildStatsView(),
          ),
        ],
      ),
    );
  }

  Widget _buildListView() {
    return _filteredRegistrations.isEmpty
        ? Center(
            child: Text(
              'No registrations found',
              style: GoogleFonts.poppins(
                fontSize: 16,
                color: AppColors.textSecondary,
              ),
            ),
          )
        : ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _filteredRegistrations.length,
            itemBuilder: (context, index) {
              final registration = _filteredRegistrations[index];
              return RegistrationSummaryCard(
                studentName: registration.fullName,
                division: registration.division,
                house: registration.house,
                event: registration.eventName,
                gender: registration.gender,
                isEditable: false,
              );
            },
          );
  }

  Widget _buildStatsView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Event-wise breakdown
          Text(
            'Event-wise Registrations',
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          ..._buildEventStats(),
          const SizedBox(height: 24),

          // Division-wise breakdown
          Text(
            'Division-wise Breakdown',
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          ..._buildDivisionStats(),
          const SizedBox(height: 24),

          // House-wise breakdown
          Text(
            'House-wise Breakdown',
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          ..._buildHouseStats(),
        ],
      ),
    );
  }

  List<Widget> _buildEventStats() {
    final eventStats = <String, int>{};
    for (final reg in _filteredRegistrations) {
      eventStats[reg.eventName] = (eventStats[reg.eventName] ?? 0) + 1;
    }

    return eventStats.entries.map((entry) {
      return _buildStatCard(entry.key, entry.value.toString(), Colors.blue);
    }).toList();
  }

  List<Widget> _buildDivisionStats() {
    final divisionStats = <String, int>{};
    for (final reg in _filteredRegistrations) {
      divisionStats[reg.division] = (divisionStats[reg.division] ?? 0) + 1;
    }

    return divisionStats.entries.map((entry) {
      return _buildStatCard(entry.key, entry.value.toString(), Colors.green);
    }).toList();
  }

  List<Widget> _buildHouseStats() {
    final houseStats = <String, int>{};
    for (final reg in _filteredRegistrations) {
      houseStats[reg.house] = (houseStats[reg.house] ?? 0) + 1;
    }

    return houseStats.entries.map((entry) {
      return _buildStatCard(entry.key, entry.value.toString(), Colors.orange);
    }).toList();
  }

  Widget _buildStatCard(String label, String count, Color color) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: color.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                count,
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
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
            _buildFilterDropdown(
              'Event',
              _selectedEventFilter,
              AthleticEvent.events.map((e) => e.name).toList(),
              (value) {
                setState(() {
                  _selectedEventFilter = value;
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
            _buildFilterDropdown(
              'Gender',
              _selectedGenderFilter,
              ['Male', 'Female'],
              (value) {
                setState(() {
                  _selectedGenderFilter = value;
                  _applyFilters();
                });
              },
            ),
            const SizedBox(width: 8),
            if (_selectedEventFilter != null ||
                _selectedDivisionFilter != null ||
                _selectedHouseFilter != null ||
                _selectedGenderFilter != null)
              ElevatedButton.icon(
                onPressed: () {
                  setState(() {
                    _selectedEventFilter = null;
                    _selectedDivisionFilter = null;
                    _selectedHouseFilter = null;
                    _selectedGenderFilter = null;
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
    return SizedBox(
      width: 120,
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

  int _getUniqueDivisionsCount() {
    return _registrations.map((r) => r.division).toSet().length;
  }

  int _getUniqueEventsCount() {
    return _registrations.map((r) => r.eventName).toSet().length;
  }

  int _getUniqueHousesCount() {
    return _registrations.map((r) => r.house).toSet().length;
  }
}
