import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../controllers/athletics_event_controller.dart';
import '../../../../models/athletics_event_management_model.dart';
import '../../../../theme/app_theme.dart';

class HeatTableWidget extends StatelessWidget {
  const HeatTableWidget({
    super.key,
    required this.heatNumber,
    required this.title,
    required this.rows,
    required this.controller,
  });

  final int heatNumber;
  final String title;
  final List<AthleticsHeatRow> rows;
  final AthleticsEventController controller;

  @override
  Widget build(BuildContext context) {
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
                          color: Colors.white, fontWeight: FontWeight.bold)),
                ),
                DataColumn(
                  label: Text('Name',
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold)),
                ),
                DataColumn(
                  label: Text('House',
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold)),
                ),
                DataColumn(
                  label: Text('Timing',
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ],
              rows: List.generate(8, (i) {
                final lane = i + 1;
                final r = laneToRow[lane];

                // Use TextField(initialValue) to avoid controller creation inside build.
                return DataRow(
                  cells: [
                    DataCell(Text('$lane')),
                    DataCell(Text(r?.fullName ?? '—')),
                    DataCell(Text(r?.house ?? '—')),
                    DataCell(
                      r == null
                          ? const Text('—')
                          : SizedBox(
                              width: 120,
                              child: _TimingCell(
                                controller: controller,
                                heatNumber: heatNumber,
                                row: r,
                              ),
                            ),
                    ),
                  ],
                );
              }),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _TimingCell extends StatefulWidget {
  const _TimingCell({
    required this.controller,
    required this.heatNumber,
    required this.row,
  });

  final AthleticsEventController controller;
  final int heatNumber;
  final AthleticsHeatRow row;

  @override
  State<_TimingCell> createState() => _TimingCellState();
}

class _TimingCellState extends State<_TimingCell> {
  late final TextEditingController _textController;

  @override
  void initState() {
    super.initState();
    final raw = widget.controller.draftTextFor(widget.row.registrationId);
    final text = raw ?? widget.row.timing?.toString() ?? '';
    _textController = TextEditingController(text: text);
  }

  @override
  void didUpdateWidget(covariant _TimingCell oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Update controller text if draft changed externally.
    final raw = widget.controller.draftTextFor(widget.row.registrationId);
    final text = raw ?? widget.row.timing?.toString() ?? '';
    if (_textController.text != text) {
      _textController.text = text;
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        return TextField(
          key: ValueKey(
              'heat:${widget.heatNumber}:${widget.row.registrationId}'),
          controller: _textController,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            isDense: true,
            border: InputBorder.none,
          ),
          onChanged: (v) {
            widget.controller.updateHeatTimingDraft(
              heatNumber: widget.heatNumber,
              registrationId: widget.row.registrationId,
              rawText: v,
            );
          },
          onSubmitted: (v) async {
            await widget.controller.commitHeatTimingNow(
              heatNumber: widget.heatNumber,
              registrationId: widget.row.registrationId,
            );
          },
        );
      },
    );
  }
}
