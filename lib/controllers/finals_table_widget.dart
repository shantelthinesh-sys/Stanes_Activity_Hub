import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../controllers/athletics_event_controller.dart';
import '../../../../models/athletics_event_management_model.dart';
import '../../../../theme/app_theme.dart';

class FinalsTableWidget extends StatelessWidget {
  final List<AthleticsFinalRow> rows;
  final AthleticsEventController controller;

  const FinalsTableWidget(
      {super.key, required this.rows, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration:
          BoxDecoration(border: Border.all(color: Colors.black, width: 1)),
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Text('Finals',
                style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary)),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              headingRowColor: WidgetStateProperty.all(AppColors.primary),
              border: TableBorder.all(color: Colors.black, width: 0.5),
              columns: _buildColumns(),
              rows: rows.map((r) => _buildRow(r)).toList(),
            ),
          ),
        ],
      ),
    );
  }

  List<DataColumn> _buildColumns() {
    return const [
      DataColumn(
          label: Text('Lane',
              style:
                  TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
      DataColumn(
          label: Text('Name',
              style:
                  TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
      DataColumn(
          label: Text('House',
              style:
                  TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
      DataColumn(
          label: Text('Heat Perf',
              style:
                  TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
      DataColumn(
          label: Text('Final Timing',
              style:
                  TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
    ];
  }

  DataRow _buildRow(AthleticsFinalRow r) {
    return DataRow(cells: [
      DataCell(Text('${r.lane}')),
      DataCell(Text(r.fullName)),
      DataCell(Text(r.house)),
      DataCell(Text(r.heatPerformance?.toString() ?? '—')),
      DataCell(
        SizedBox(
          width: 100,
          child: _FinalTimingCell(controller: controller, row: r),
        ),
      ),
    ]);
  }
}

class _FinalTimingCell extends StatefulWidget {
  final AthleticsEventController controller;
  final AthleticsFinalRow row;
  const _FinalTimingCell({required this.controller, required this.row});

  @override
  State<_FinalTimingCell> createState() => _FinalTimingCellState();
}

class _FinalTimingCellState extends State<_FinalTimingCell> {
  late final TextEditingController _textController;

  @override
  void initState() {
    super.initState();
    final text = widget.controller.draftTextFor(widget.row.registrationId) ??
        widget.row.timing?.toString() ??
        '';
    _textController = TextEditingController(text: text);
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _textController,
      keyboardType: TextInputType.number,
      decoration:
          const InputDecoration(isDense: true, border: InputBorder.none),
      onChanged: (v) {
        widget.controller.updateFinalTimingDraft(
          registrationId: widget.row.registrationId,
          rawText: v,
        );
      },
      onSubmitted: (v) async {
        await widget.controller.commitFinalTimingNow(
          registrationId: widget.row.registrationId,
        );
      },
    );
  }
}
