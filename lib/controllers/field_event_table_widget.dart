import 'package:flutter/material.dart';
import '../../../../controllers/athletics_event_controller.dart';
import '../../../../models/athletics_model.dart';
import '../../../../theme/app_theme.dart';
import 'package:intl/intl.dart';

class FieldEventTableWidget extends StatelessWidget {
  final List<AthleticsRegistration> registrations;
  final AthleticsEventController controller;

  const FieldEventTableWidget(
      {super.key, required this.registrations, required this.controller});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        headingRowColor: WidgetStateProperty.all(AppColors.primary),
        border: TableBorder.all(color: Colors.black, width: 0.5),
        columns: const [
          DataColumn(
              label: Text('S.No', style: TextStyle(color: Colors.white))),
          DataColumn(
              label: Text('Name', style: TextStyle(color: Colors.white))),
          DataColumn(
              label: Text('Class', style: TextStyle(color: Colors.white))),
          DataColumn(label: Text('DOB', style: TextStyle(color: Colors.white))),
          DataColumn(
              label: Text('House', style: TextStyle(color: Colors.white))),
          DataColumn(label: Text('1st', style: TextStyle(color: Colors.white))),
          DataColumn(label: Text('2nd', style: TextStyle(color: Colors.white))),
          DataColumn(label: Text('3rd', style: TextStyle(color: Colors.white))),
          DataColumn(
              label: Text('BEST', style: TextStyle(color: Colors.white))),
          DataColumn(
              label: Text('PLACE', style: TextStyle(color: Colors.white))),
        ],
        rows: List.generate(registrations.length, (index) {
          final r = registrations[index];
          return DataRow(cells: [
            DataCell(Text('${index + 1}')),
            DataCell(Text(r.fullName)),
            const DataCell(Text('-')),
            DataCell(Text(DateFormat('dd/MM/yyyy').format(r.dateOfBirth))),
            DataCell(Text(r.house)),
            ..._buildAttemptCells(r),
            DataCell(Text(r.performance ?? '—')),
            DataCell(_buildPlaceCell(r)),
          ]);
        }),
      ),
    );
  }

  List<DataCell> _buildAttemptCells(AthleticsRegistration r) {
    return List.generate(
        3,
        (i) => DataCell(
              SizedBox(
                width: 60,
                child: TextField(
                  decoration: const InputDecoration(
                      isDense: true, border: InputBorder.none),
                  onSubmitted: (v) {
                    // Logic to calculate best and save
                    controller
                        .updateFieldPerformance(r.id!, {'performance': v});
                  },
                ),
              ),
            ));
  }

  Widget _buildPlaceCell(AthleticsRegistration r) {
    return SizedBox(
      width: 50,
      child: TextField(
        controller: TextEditingController(text: r.place),
        onSubmitted: (v) =>
            controller.updateFieldPerformance(r.id!, {'place': v}),
      ),
    );
  }
}
