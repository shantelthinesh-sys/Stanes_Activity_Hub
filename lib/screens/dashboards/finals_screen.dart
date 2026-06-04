import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../services/supabase_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_header.dart';

class FinalsScreen extends StatefulWidget {
  final String eventName;
  final String division;
  final String? gender;

  const FinalsScreen({
    super.key,
    required this.eventName,
    required this.division,
    this.gender,
  });

  @override
  State<FinalsScreen> createState() => _FinalsScreenState();
}

class _FinalsScreenState extends State<FinalsScreen> {
  bool _loading = true;
  List<Map<String, dynamic>> _finalists = [];

  @override
  void initState() {
    super.initState();
    _loadFinalists();
  }

  Future<void> _loadFinalists() async {
    if (mounted) setState(() => _loading = true);

    try {
      final finalists = await SupabaseService.fetchFinals(
        eventName: widget.eventName,
        division: widget.division,
        gender: widget.gender,
      );

      if (mounted) {
        setState(() {
          _finalists = finalists;
          _loading = false;
        });
      }
    } catch (e) {
      debugPrint('[FinalsScreen] Error loading finalists: $e');
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _updatePerformance(String finalsId, String currentValue) async {
    final controller = TextEditingController(text: currentValue);

    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Update Finals Performance'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Performance',
            hintText: 'Enter time or distance',
          ),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (result != null && result.isNotEmpty) {
      try {
        await SupabaseService.updateFinalsPerformance(
          finalsId: finalsId,
          performance: result,
        );

        await _loadFinalists();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Performance updated successfully!'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 2),
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error updating performance: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Future<pw.Document> _buildFinalsPdf() async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4.landscape,
        build: (context) {
          final tableHeader = <String>[
            'Lane',
            'Name',
            'House',
            'Gender',
            'Heat Perf.',
            'Finals Perf.',
          ];

          List<List<String>> rows = [];
          for (final finalist in _finalists) {
            rows.add([
              (finalist['lane'] ?? '').toString(),
              (finalist['full_name'] ?? '').toString(),
              (finalist['house'] ?? '').toString(),
              (finalist['gender'] ?? '').toString(),
              (finalist['heat_performance'] ?? '').toString(),
              (finalist['finals_performance'] ?? '').toString(),
            ]);
          }

          return pw.Column(children: [
            pw.Text(
              'Finals - ${widget.eventName} (${widget.division}${widget.gender != null ? ', ${widget.gender}' : ''})',
              style: pw.TextStyle(
                fontSize: 18,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 12),
            pw.TableHelper.fromTextArray(
              context: context,
              data: <List<String>>[
                tableHeader,
                ...rows,
              ],
            ),
          ]);
        },
      ),
    );

    return pdf;
  }

  Future<void> _printFinalsSheet() async {
    final pdf = await _buildFinalsPdf();
    await Printing.layoutPdf(onLayout: (format) => pdf.save());
  }

  Future<void> _exportFinalsSheet() async {
    final pdf = await _buildFinalsPdf();
    await Printing.sharePdf(
      bytes: await pdf.save(),
      filename: 'finals_${widget.eventName}_${widget.division}.pdf',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            AppHeader(
              title: 'Finals Round',
              subtitle:
                  '${widget.eventName} - ${widget.division}${widget.gender != null ? ' (${widget.gender})' : ''}',
              leading: IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(
                  Icons.arrow_back_ios_new,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton.icon(
                    onPressed: _printFinalsSheet,
                    icon: const Icon(Icons.print, color: AppColors.primary),
                    label: const Text(
                      'Print',
                      style: TextStyle(color: AppColors.primary),
                    ),
                  ),
                  const SizedBox(width: 10),
                  TextButton.icon(
                    onPressed: _exportFinalsSheet,
                    icon: const Icon(
                      Icons.picture_as_pdf,
                      color: AppColors.primary,
                    ),
                    label: const Text(
                      'Export PDF',
                      style: TextStyle(color: AppColors.primary),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _finalists.isEmpty
                      ? const Center(
                          child: Text(
                            'No finalists found',
                            style: TextStyle(color: Colors.grey),
                          ),
                        )
                      : SingleChildScrollView(
                          padding: const EdgeInsets.all(20),
                          child: _buildFinalsTable(),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFinalsTable() {
    const headerTextStyle = TextStyle(
      fontWeight: FontWeight.bold,
      fontSize: 14,
      color: Colors.white,
    );

    return Scrollbar(
      thumbVisibility: true,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: MediaQuery.of(context).size.width,
          ),
          child: Card(
            color: Colors.white,
            elevation: 2,
            child: DataTable(
              headingRowColor: WidgetStatePropertyAll(
                AppColors.primary.withAlpha(31),
              ),
              columnSpacing: 18,
              dataRowMinHeight: 56,
              dataRowMaxHeight: 68,
              headingTextStyle: headerTextStyle,
              columns: const [
                DataColumn(label: Text('Lane')),
                DataColumn(label: Text('Name')),
                DataColumn(label: Text('House')),
                DataColumn(label: Text('Gender')),
                DataColumn(label: Text('Division')),
                DataColumn(label: Text('Heat Perf.')),
                DataColumn(label: Text('Finals Perf.')),
                DataColumn(label: Text('Actions')),
              ],
              rows: _finalists.asMap().entries.map((entry) {
                final index = entry.key;
                final finalist = entry.value;

                final lane = (finalist['lane'] ?? '').toString();
                final name = (finalist['full_name'] ?? '').toString();
                final house = (finalist['house'] ?? '').toString();
                final gender = (finalist['gender'] ?? '').toString();
                final division = (finalist['division'] ?? '').toString();
                final heatPerf =
                    (finalist['heat_performance'] ?? '').toString();
                final finalsPerf =
                    (finalist['finals_performance'] ?? '').toString();
                final finalsId = finalist['id']?.toString() ?? '';

                return DataRow(
                  color: WidgetStateProperty.resolveWith<Color?>(
                    (states) => index.isEven
                        ? AppColors.surface.withValues(alpha: 0.65)
                        : Colors.white,
                  ),
                  cells: [
                    DataCell(Text(lane)),
                    DataCell(Text(name)),
                    DataCell(Text(house)),
                    DataCell(Text(gender)),
                    DataCell(Text(division)),
                    DataCell(Text(heatPerf)),
                    DataCell(
                      GestureDetector(
                        onTap: () => _updatePerformance(finalsId, finalsPerf),
                        onLongPress: () =>
                            _updatePerformance(finalsId, finalsPerf),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: finalsPerf.isEmpty
                                ? Colors.yellow.withValues(alpha: 0.3)
                                : Colors.green.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            finalsPerf.isEmpty ? '—' : finalsPerf,
                            style: TextStyle(
                              color: finalsPerf.isEmpty
                                  ? Colors.orange
                                  : Colors.green,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                    DataCell(
                      IconButton(
                        icon: const Icon(
                          Icons.edit,
                          size: 18,
                          color: AppColors.primary,
                        ),
                        onPressed: () =>
                            _updatePerformance(finalsId, finalsPerf),
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
          ),
        ),
      ),
    );
  }
}
