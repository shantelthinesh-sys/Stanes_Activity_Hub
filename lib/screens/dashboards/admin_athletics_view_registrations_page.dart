import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// COMPLETE WORKING SOLUTION: Fetches athletics registrations using FutureBuilder.
class AdminAthleticsViewRegistrationsPage extends StatefulWidget {
  const AdminAthleticsViewRegistrationsPage({super.key});

  @override
  State<AdminAthleticsViewRegistrationsPage> createState() =>
      _AdminAthleticsViewRegistrationsPageState();
}

class _AdminAthleticsViewRegistrationsPageState
    extends State<AdminAthleticsViewRegistrationsPage> {
  final SupabaseClient _client = Supabase.instance.client;
  late Future<List<Map<String, dynamic>>> _registrationsFuture;

  @override
  void initState() {
    super.initState();
    _registrationsFuture = _fetchRegistrations();
  }

  /// 1. Correct fetch logic with 2. Debug logging
  Future<List<Map<String, dynamic>>> _fetchRegistrations() async {
    try {
      final List<dynamic> response =
          await _client.from('athletics_registrations').select();

      debugPrint('✅ [AthleticsViewRegistrations] FETCH SUCCESS');
      debugPrint('📥 RAW RESPONSE: $response');
      debugPrint('📊 ROW COUNT: ${response.length}');

      if (response.isEmpty) {
        debugPrint('⚠️ [AthleticsViewRegistrations] Response is empty');
      }

      // 4. Correct Casting
      final List<Map<String, dynamic>> result =
          response.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      debugPrint('✅ Cast successful. Final count: ${result.length}');
      return result;
    } catch (e, st) {
      debugPrint('❌ [AthleticsViewRegistrations] fetch error=$e');
      debugPrint('❌ Stack trace: $st');
      rethrow;
    }
  }

  void _handleRefresh() {
    setState(() {
      _registrationsFuture = _fetchRegistrations();
    });
  }

  /// 6. Null-safe date formatting handles 'date_of_birth' and 'dob'
  String _formatDob(dynamic raw) {
    if (raw == null) return '-';
    try {
      if (raw is DateTime) {
        return DateFormat('dd/MM/yyyy').format(raw);
      }

      final s = raw.toString().trim();
      if (s.isEmpty) return '-';

      // If stored as YYYY-MM-DD, parse handles it.
      final dt = DateTime.parse(s);
      return DateFormat('dd/MM/yyyy').format(dt);
    } catch (e) {
      debugPrint(
          '⚠️ [AthleticsViewRegistrations] DOB parse failed raw=$raw err=$e');
      return raw.toString();
    }
  }

  /// 5. ListView.builder row construction
  Widget _buildRow(Map<String, dynamic> r, int index) {
    final name = r['full_name'] ?? r['name'] ?? 'Unknown athlete';
    final classValue = r['class']?.toString().trim();
    final house = r['house']?.toString().trim();
    final event = r['event_name'] ?? r['event'] ?? '-';

    // ✅ Correct field usage: date_of_birth
    final dobRaw = r['date_of_birth'] ?? r['dob'];
    final dob = _formatDob(dobRaw);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.blueGrey.shade700,
          foregroundColor: Colors.white,
          child: Text('${index + 1}', style: const TextStyle(fontSize: 12)),
        ),
        title: Text(name.toString()),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text('DOB: $dob'),
            const SizedBox(height: 2),
            Text('Class: ${classValue ?? '-'}'),
            const SizedBox(height: 2),
            Text('House: ${house ?? '-'}'),
            const SizedBox(height: 2),
            Text('Event: $event'),
          ],
        ),
        isThreeLine: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Athletics Registrations'),
        actions: [
          IconButton(
            onPressed: _handleRefresh,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: SafeArea(
        child: FutureBuilder<List<Map<String, dynamic>>>(
          // 3. COMPLETE working FutureBuilder
          future:
              _registrationsFuture, // Use the future initialized in initState
          builder: (context, snapshot) {
            // 7. Handle different states to ensure UI updates
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text('Error: ${snapshot.error}',
                      style: const TextStyle(color: Colors.red)),
                ),
              );
            }

            final data = snapshot.data;
            if (data == null || data.isEmpty) {
              return const Center(
                child: Text('No registrations found.\nCheck RLS policies.'),
              );
            }

            return ListView.builder(
              itemCount: data.length,
              itemBuilder: (context, index) {
                final row = data[index];
                return _buildRow(row, index);
              },
            );
          },
        ),
      ),
    );
  }
}
