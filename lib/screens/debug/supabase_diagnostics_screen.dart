import 'package:flutter/material.dart';
import '../../services/supabase_service.dart';
import '../../theme/app_theme.dart';

class SupabaseDiagnosticsScreen extends StatefulWidget {
  const SupabaseDiagnosticsScreen({super.key});

  @override
  State<SupabaseDiagnosticsScreen> createState() =>
      _SupabaseDiagnosticsScreenState();
}

class _SupabaseDiagnosticsScreenState extends State<SupabaseDiagnosticsScreen> {
  Map<String, dynamic>? _diag;
  bool _running = false;

  Future<void> _runDiagnostics() async {
    if (!mounted) return;
    setState(() => _running = true);
    final res = await SupabaseService.getDiagnostics();
    if (!mounted) return;
    setState(() {
      _diag = res;
      _running = false;
    });
  }

  Future<void> _testInsert() async {
    setState(() => _running = true);
    try {
      final studentId = SupabaseService.currentUser?.id ?? 'test-user';
      await SupabaseService.registerSubmission(
        studentId,
        'Diagnostics',
        'Diag Test Event',
        {'full_name': 'Diag Test', 'class': 'X', 'section': 'A'},
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Test insert succeeded'),
        backgroundColor: AppColors.success,
      ));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Test insert failed: $e'),
        backgroundColor: AppColors.error,
      ));
    } finally {
      setState(() => _running = false);
      await _runDiagnostics();
    }
  }

  Future<void> _testAthleticsInsert() async {
    setState(() => _running = true);
    try {
      await SupabaseService.createAthleticsRegistration(
        fullName: 'Diag Athletics',
        dateOfBirth: DateTime(2012, 1, 1),
        division: 'Under 14',
        gender: 'Male',
        house: 'Fritchley (Red)',
        eventName: '100m',
        role: 'student',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Athletics test insert succeeded'),
        backgroundColor: AppColors.success,
      ));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Athletics test insert failed: $e'),
        backgroundColor: AppColors.error,
      ));
    } finally {
      setState(() => _running = false);
      await _runDiagnostics();
    }
  }

  @override
  void initState() {
    super.initState();
    _runDiagnostics();
  }

  @override
  Widget build(BuildContext context) {
    final cfg = SupabaseService.getConfig();
    return Scaffold(
      appBar: AppBar(title: const Text('Supabase Diagnostics')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('URL: ${cfg['url']}',
                style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text('Anon Key: ${cfg['anonKey']}'),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _running ? null : _runDiagnostics,
              icon: const Icon(Icons.refresh),
              label: Text(_running ? 'Running...' : 'Run Diagnostics'),
            ),
            const SizedBox(height: 12),
            if (_diag == null)
              const Text('No diagnostics yet')
            else ...[
              Text('Diagnostics result:',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              ..._diag!.entries.map((e) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text('${e.key}: ${e.value}'),
                );
              }).toList(),
              const SizedBox(height: 12),
              Row(
                children: [
                  ElevatedButton(
                    onPressed: _running ? null : _testInsert,
                    child: const Text('Run Registrations Test Insert'),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    onPressed: _running ? null : _testAthleticsInsert,
                    child: const Text('Run Athletics Test Insert'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
