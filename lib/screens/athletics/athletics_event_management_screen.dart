import 'dart:math';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../controllers/athletics_event_controller.dart';
import '../../models/athletics_event_management_model.dart';
import '../../models/athletics_model.dart';
import '../../services/athletics_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/athletics_widgets.dart';
import 'widgets/heat_table_widget.dart';
// import 'widgets/finals_table_widget.dart';
// import 'widgets/field_event_table_widget.dart';
// import 'widgets/high_jump_table_widget.dart';

class AthleticsEventManagementScreen extends StatefulWidget {
  final String userRole; // 'admin' | 'faculty'

  const AthleticsEventManagementScreen({
    super.key,
    required this.userRole,
  });

  @override
  State<AthleticsEventManagementScreen> createState() =>
      _AthleticsEventManagementScreenState();
}

class _AthleticsEventManagementScreenState
    extends State<AthleticsEventManagementScreen> {
  final _service = AthleticsService();
  final _controller = AthleticsEventController();

  bool get isAdminOrFaculty =>
      widget.userRole == 'admin' || widget.userRole == 'faculty';

  List<AthleticsHeatRow> _heat1 = [];
  List<AthleticsHeatRow> _heat2 = [];
  List<AthleticsFinalRow> _finals = [];

  bool _loading = false;
  String? _error;

  AthleticsUICategory get _uiCategory => _controller.uiCategory;

  @override
  void initState() {
    super.initState();
  }

  Future<void> _refreshTables() async {
    if (_controller.selectedEvent == null ||
        _controller.selectedDivision == null) {
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final heat1 = await _service.fetchHeats(
        eventName: _controller.selectedEvent!,
        division: _controller.selectedDivision!,
        heatNumber: 1,
      );
      final heat2 = await _service.fetchHeats(
        eventName: _controller.selectedEvent!,
        division: _controller.selectedDivision!,
        heatNumber: 2,
      );
      final finals = await _service.fetchFinals(
        eventName: _controller.selectedEvent!,
        division: _controller.selectedDivision!,
      );

      if (!mounted) return;
      setState(() {
        _heat1 = heat1;
        _heat2 = heat2;
        _finals = finals;
      });
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _ensureGenerated() async {
    if (_controller.selectedEvent == null ||
        _controller.selectedDivision == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Please select an Event and Division first')),
      );
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      await _service.generateHeatsAndFinals(
        eventName: _controller.selectedEvent!,
        division: _controller.selectedDivision!,
        maxParticipants: 8,
        bestFromHeatCount: 2,
        finalsLaneCount: 4,
      );
      await _refreshTables();
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _continueToFinals() async {
    if (_controller.selectedEvent == null ||
        _controller.selectedDivision == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Please select an Event and Division first')),
      );
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      await _service.generateFinalsFromHeats(
        eventName: _controller.selectedEvent!,
        division: _controller.selectedDivision!,
        bestFromHeatCount: 2,
      );
      await _refreshTables();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Finals generated successfully!')),
        );
      }
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _shuffleHeatLanes(int heatNumber) async {
    if (!isAdminOrFaculty) return;
    if (_controller.selectedEvent == null ||
        _controller.selectedDivision == null) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      await _service.shuffleHeatLanes(
        eventName: _controller.selectedEvent!,
        division: _controller.selectedDivision!,
        heatNumber: heatNumber,
        minLane: 1,
        maxLane: 4,
      );
      await _refreshTables();
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _shuffleFinalsLanes() async {
    if (!isAdminOrFaculty) return;
    if (_controller.selectedEvent == null ||
        _controller.selectedDivision == null) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      await _service.shuffleFinalsLanes(
        eventName: _controller.selectedEvent!,
        division: _controller.selectedDivision!,
        minLane: 1,
        maxLane: 4,
      );
      await _refreshTables();
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _saveTiming({
    required bool isFinal,
    required int heatNumber,
    required String registrationId,
    required num? timing,
  }) async {
    if (!isAdminOrFaculty) return;
    if (_controller.selectedEvent == null ||
        _controller.selectedDivision == null) return;

    try {
      if (isFinal) {
        await _service.updateFinalTiming(
          eventName: _controller.selectedEvent!,
          division: _controller.selectedDivision!,
          registrationId: registrationId,
          timing: timing,
        );
      } else {
        await _service.updateHeatTiming(
          eventName: _controller.selectedEvent!,
          division: _controller.selectedDivision!,
          heatNumber: heatNumber,
          registrationId: registrationId,
          timing: timing,
        );
      }

      await _refreshTables();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to save timing: $e')),
      );
    }
  }

  Widget _buildEventDivisionFilters() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      color: AppColors.surface,
      child: Wrap(
        spacing: 12,
        runSpacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(
            width: 220,
            child: DropdownButton<String>(
              isExpanded: true,
              value: _controller.selectedEvent,
              hint: const Text('Event'),
              items: AthleticEvent.events
                  .map((e) => DropdownMenuItem(
                        value: e.name,
                        child: Text(e.name),
                      ))
                  .toList(),
              onChanged: (v) {
                setState(() {
                  _controller.setSelectedEvent(v);
                });
              },
            ),
          ),
          SizedBox(
            width: 220,
            child: DropdownButton<String>(
              isExpanded: true,
              value: _controller.selectedDivision,
              hint: const Text('Division'),
              items: AthleticsDivision.divisions
                  .map((d) => DropdownMenuItem(
                        value: d.name,
                        child: Text(d.name),
                      ))
                  .toList(),
              onChanged: (v) {
                setState(() {
                  _controller.setSelectedDivision(v);
                });
                if (_controller.selectedEvent != null &&
                    _controller.selectedDivision != null) {
                  _refreshTables();
                }
              },
            ),
          ),
          ElevatedButton.icon(
            onPressed: _ensureGenerated,
            icon: const Icon(Icons.auto_awesome_motion),
            label: const Text('Generate Heats + Finals'),
          ),
          ElevatedButton.icon(
            onPressed: _refreshTables,
            icon: const Icon(Icons.refresh),
            label: const Text('Refresh'),
          ),
        ],
      ),
    );
  }

  Widget _buildHeatTable({
    required String title,
    required List<AthleticsHeatRow> rows,
    required int heatNumber,
  }) {
    final laneToRow = <int, AthleticsHeatRow>{};
    for (final r in rows) {
      laneToRow[r.lane] = r;
    }

    return Container(
      decoration:
          BoxDecoration(border: Border.all(color: Colors.black, width: 1)),
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Text(
              title,
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              headingRowColor: WidgetStateProperty.all(AppColors.primary),
              border: TableBorder.all(color: Colors.black, width: 0.5),
              columns: const [
                DataColumn(
                    label: Text('Lane',
                        style: TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold))),
                DataColumn(
                    label: Text('Name',
                        style: TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold))),
                DataColumn(
                    label: Text('House',
                        style: TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold))),
                DataColumn(
                    label: Text('Timing',
                        style: TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold))),
              ],
              rows: List.generate(8, (i) {
                final lane = i + 1;
                final r = laneToRow[lane];
                return DataRow(cells: [
                  DataCell(Text('$lane')),
                  DataCell(Text(r?.fullName ?? '—')),
                  DataCell(Text(r?.house ?? '—')),
                  DataCell(
                    r == null
                        ? const Text('—')
                        : SizedBox(
                            width: 120,
                            child: TextField(
                              controller: TextEditingController(
                                text: r.timing?.toString(),
                              ),
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                isDense: true,
                                border: InputBorder.none,
                              ),
                              onChanged: (v) {
                                final parsed = v.trim().isEmpty
                                    ? null
                                    : num.tryParse(v.trim());

                                if (mounted) {
                                  setState(() {
                                    if (heatNumber == 1) {
                                      final idx = _heat1.indexWhere((x) =>
                                          x.registrationId == r.registrationId);
                                      if (idx != -1) {
                                        _heat1[idx] = AthleticsHeatRow(
                                          lane: _heat1[idx].lane,
                                          fullName: _heat1[idx].fullName,
                                          house: _heat1[idx].house,
                                          timing: parsed,
                                          gender: _heat1[idx].gender,
                                          division: _heat1[idx].division,
                                          registrationId:
                                              _heat1[idx].registrationId,
                                        );
                                      }
                                    } else {
                                      final idx = _heat2.indexWhere((x) =>
                                          x.registrationId == r.registrationId);
                                      if (idx != -1) {
                                        _heat2[idx] = AthleticsHeatRow(
                                          lane: _heat2[idx].lane,
                                          fullName: _heat2[idx].fullName,
                                          house: _heat2[idx].house,
                                          timing: parsed,
                                          gender: _heat2[idx].gender,
                                          division: _heat2[idx].division,
                                          registrationId:
                                              _heat2[idx].registrationId,
                                        );
                                      }
                                    }
                                  });
                                }
                              },
                              onSubmitted: (v) {
                                final parsed = v.trim().isEmpty
                                    ? null
                                    : num.tryParse(v.trim());
                                _saveTiming(
                                  isFinal: false,
                                  heatNumber: heatNumber,
                                  registrationId: r.registrationId,
                                  timing: parsed,
                                );
                              },
                            ),
                          ),
                  ),
                ]);
              }),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildFinalsTable() {
    final laneToRow = <int, AthleticsFinalRow>{};
    for (final r in _finals) {
      laneToRow[r.lane] = r;
    }

    return Container(
      decoration:
          BoxDecoration(border: Border.all(color: Colors.black, width: 1)),
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Text(
              'Finals',
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              headingRowColor: WidgetStateProperty.all(AppColors.primary),
              border: TableBorder.all(color: Colors.black, width: 0.5),
              columns: const [
                DataColumn(
                    label: Text('Lane',
                        style: TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold))),
                DataColumn(
                    label: Text('Name',
                        style: TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold))),
                DataColumn(
                    label: Text('House',
                        style: TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold))),
                DataColumn(
                    label: Text('Gender',
                        style: TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold))),
                DataColumn(
                    label: Text('Division',
                        style: TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold))),
                DataColumn(
                    label: Text('Heat From',
                        style: TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold))),
                DataColumn(
                    label: Text('Heat Performance',
                        style: TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold))),
                DataColumn(
                    label: Text('Finals Performance',
                        style: TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold))),
              ],
              rows: List.generate(_finals.length, (i) {
                final r = _finals[i];
                return DataRow(cells: [
                  DataCell(Text('${r.lane}')),
                  DataCell(Text(r.fullName)),
                  DataCell(Text(r.house)),
                  DataCell(Text(r.gender ?? '—')),
                  DataCell(Text(r.division ?? '—')),
                  DataCell(Text(r.heatQualifiedFrom != null
                      ? 'Heat ${r.heatQualifiedFrom}'
                      : '—')),
                  DataCell(Text(r.heatPerformance?.toString() ?? '—')),
                  DataCell(
                    SizedBox(
                      width: 120,
                      child: TextField(
                        controller:
                            TextEditingController(text: r.timing?.toString()),
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                        ),
                        onSubmitted: (v) {
                          final parsed =
                              v.trim().isEmpty ? null : num.tryParse(v.trim());
                          _saveTiming(
                            isFinal: true,
                            heatNumber: 0,
                            registrationId: r.registrationId,
                            timing: parsed,
                          );
                        },
                      ),
                    ),
                  ),
                ]);
              }),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              ElevatedButton.icon(
                onPressed: _shuffleFinalsLanes,
                icon: const Icon(Icons.shuffle),
                label: const Text('Shuffle Finals Lanes'),
              ),
              const SizedBox(width: 12),
              ElevatedButton.icon(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Finals Print (stub)')),
                  );
                },
                icon: const Icon(Icons.print),
                label: const Text('Finals Print'),
              ),
              const SizedBox(width: 12),
              ElevatedButton.icon(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Finals PDF (stub)')),
                  );
                },
                icon: const Icon(Icons.picture_as_pdf),
                label: const Text('Finals PDF'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // =========================
  // UI Rendering
  // =========================

  Widget _renderEventTables() {
    switch (_uiCategory) {
      case AthleticsUICategory.field:
        return buildFieldEventTable();
      case AthleticsUICategory.highJump:
        return buildHighJumpTable();
      case AthleticsUICategory.track:
      default:
        return buildHeats();
    }
  }

  Widget buildHeats() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: _buildHeatTable(
                title: 'Heat 1',
                rows: _heat1,
                heatNumber: 1,
              ),
            ),
            const SizedBox(width: 16),
            Column(
              children: [
                ElevatedButton.icon(
                  onPressed: () => _shuffleHeatLanes(1),
                  icon: const Icon(Icons.shuffle),
                  label: const Text('Shuffle Heat 1 Lanes'),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildHeatTable(
                title: 'Heat 2',
                rows: _heat2,
                heatNumber: 2,
              ),
            ),
            const SizedBox(width: 16),
            Column(
              children: [
                ElevatedButton.icon(
                  onPressed: () => _shuffleHeatLanes(2),
                  icon: const Icon(Icons.shuffle),
                  label: const Text('Shuffle Heat 2 Lanes'),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Tooltip(
              message: 'Continue To Finals',
              child: ElevatedButton.icon(
                onPressed: _continueToFinals,
                icon: const Icon(Icons.arrow_forward),
                label: const Text('Continue To Finals'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _buildFinalsTable(),
      ],
    );
  }

  Widget buildFieldEventTable() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('FIELD TABLE LOADED'),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            headingRowColor: WidgetStateProperty.all(AppColors.primary),
            border: TableBorder.all(color: Colors.black),
            columns: const [
              DataColumn(
                  label: Text('S.No', style: TextStyle(color: Colors.white))),
              DataColumn(
                  label: Text('Name', style: TextStyle(color: Colors.white))),
              DataColumn(
                  label: Text('Class', style: TextStyle(color: Colors.white))),
              DataColumn(
                  label: Text('DOB', style: TextStyle(color: Colors.white))),
              DataColumn(
                  label:
                      Text('Division', style: TextStyle(color: Colors.white))),
              DataColumn(
                  label: Text('House', style: TextStyle(color: Colors.white))),
              DataColumn(
                  label: Text('Event', style: TextStyle(color: Colors.white))),
              DataColumn(
                  label: Text('1st', style: TextStyle(color: Colors.white))),
              DataColumn(
                  label: Text('2nd', style: TextStyle(color: Colors.white))),
              DataColumn(
                  label: Text('3rd', style: TextStyle(color: Colors.white))),
              DataColumn(
                  label: Text('Best', style: TextStyle(color: Colors.white))),
              DataColumn(
                  label: Text('Place', style: TextStyle(color: Colors.white))),
            ],
            rows: List.generate(8, (i) {
              return DataRow(cells: [
                DataCell(Text('${i + 1}')),
                const DataCell(Text('—')),
                const DataCell(Text('—')),
                const DataCell(Text('—')),
                DataCell(Text(_controller.selectedDivision ?? '')),
                const DataCell(Text('—')),
                DataCell(Text(_controller.selectedEvent ?? '')),
                const DataCell(Text('')),
                const DataCell(Text('')),
                const DataCell(Text('')),
                const DataCell(Text('—')),
                const DataCell(Text('—')),
              ]);
            }),
          ),
        ),
      ],
    );
  }

  Widget buildHighJumpTable() {
    const heights = ['1.20', '1.25', '1.30', '1.35', '1.40', '1.45'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('HIGH JUMP TABLE LOADED'),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            headingRowColor: WidgetStateProperty.all(AppColors.primary),
            border: TableBorder.all(color: Colors.black),
            columns: [
              const DataColumn(
                  label: Text('S.No', style: TextStyle(color: Colors.white))),
              const DataColumn(
                  label: Text('Name', style: TextStyle(color: Colors.white))),
              const DataColumn(
                  label: Text('Class', style: TextStyle(color: Colors.white))),
              const DataColumn(
                  label: Text('DOB', style: TextStyle(color: Colors.white))),
              const DataColumn(
                  label:
                      Text('Division', style: TextStyle(color: Colors.white))),
              const DataColumn(
                  label: Text('House', style: TextStyle(color: Colors.white))),
              ...heights.map(
                (h) => DataColumn(
                    label:
                        Text(h, style: const TextStyle(color: Colors.white))),
              ),
              const DataColumn(
                  label: Text('Best', style: TextStyle(color: Colors.white))),
              const DataColumn(
                  label: Text('Place', style: TextStyle(color: Colors.white))),
            ],
            rows: List.generate(6, (i) {
              return DataRow(cells: [
                DataCell(Text('${i + 1}')),
                const DataCell(Text('—')),
                const DataCell(Text('—')),
                const DataCell(Text('—')),
                DataCell(Text(_controller.selectedDivision ?? '')),
                const DataCell(Text('—')),
                ...heights.map((_) => const DataCell(Text(''))),
                const DataCell(Text('—')),
                const DataCell(Text('—')),
              ]);
            }),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Athletics Event Management'),
      ),
      body: Column(
        children: [
          _buildEventDivisionFilters(),
          if (_controller.error != null)
            Padding(
              padding: const EdgeInsets.all(12),
              child: ErrorMessage(
                message: _controller.error!,
                onRetry: _refreshTables,
              ),
            ),
          if (_controller.loading) const LinearProgressIndicator(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                      "UI TYPE: ${_uiCategory.toString()}"), // 👈 ADD THIS LINE
                  _renderEventTables(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
