import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'theme/app_theme.dart';
import 'screens/auth/splash_screen.dart';
import 'services/supabase_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseService.init();

  // Auto E2E test: preserved from original app.
  const autoE2E = bool.fromEnvironment('AUTO_E2E', defaultValue: false);
  if (autoE2E) {
    try {
      try {
        await SupabaseService.registerSubmission(
          'auto-e2e-user',
          'E2E',
          'AUTO Test Event',
          {
            'full_name': 'AUTO E2E Student',
            'class': '10',
            'house': 'Fritchley (Red)',
          },
        );
      } catch (_) {}

      await Future.delayed(const Duration(seconds: 2));
      // ignore: avoid_print
      print('AUTO_E2E: submission attempted');
    } catch (e) {
      // ignore: avoid_print
      print('AUTO_E2E: failed - $e');
    }
  }

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );

  runApp(const StanesActivityHub());
}

class StanesActivityHub extends StatelessWidget {
  const StanesActivityHub({super.key});

  @override
  Widget build(BuildContext context) {
    // Temporary debug logging for responsiveness
    final data = MediaQueryData.fromView(View.of(context));
    debugPrint('--- DEVICE METRICS ---');
    debugPrint('Size: ${data.size.width} x ${data.size.height}');
    debugPrint('Pixel Ratio: ${data.devicePixelRatio}');
    debugPrint('Text Scale: ${data.textScaleFactor}');
    debugPrint('Orientation: ${data.orientation}');
    debugPrint('----------------------');

    // Added ErrorBuilder for Global Image asset handling
    return MaterialApp(
      title: 'Stanes Activity Hub',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.theme,
      home: const SplashScreen(),
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(1.0)), // Force stable scaling for testing
          child: child!,
        );
      },
    );
  }
}

/// Simple demo screen:
/// - Two dropdowns (Gender + Division)
/// - Filters a sample list
/// - Responsive layout:
///   Portrait: dropdowns on top, list below
///   Landscape: dropdowns left, list right
class FilterListScreen extends StatefulWidget {
  const FilterListScreen({super.key});

  @override
  State<FilterListScreen> createState() => _FilterListScreenState();
}

class _FilterListScreenState extends State<FilterListScreen> {
  final List<Map<String, String>> players = const [
    {'name': 'Player1', 'gender': 'Boys', 'division': 'A'},
    {'name': 'Player2', 'gender': 'Girls', 'division': 'B'},
    {'name': 'Player3', 'gender': 'Boys', 'division': 'C'},
    {'name': 'Player4', 'gender': 'Girls', 'division': 'A'},
    {'name': 'Player5', 'gender': 'Boys', 'division': 'D'},
    {'name': 'Player6', 'gender': 'Girls', 'division': 'C'},
  ];

  String selectedGender = 'All';
  String selectedDivision = 'All';

  final List<String> genderOptions = const ['All', 'Boys', 'Girls'];
  final List<String> divisionOptions = const ['All', 'A', 'B', 'C', 'D'];

  List<Map<String, String>> get filteredPlayers {
    return players.where((p) {
      final genderOk = selectedGender == 'All' || p['gender'] == selectedGender;
      final divisionOk =
          selectedDivision == 'All' || p['division'] == selectedDivision;
      return genderOk && divisionOk;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;

    final filtersCard = _buildFiltersCard();
    final listWidget = Expanded(child: _buildListCard());

    return Scaffold(
      appBar: AppBar(
        title: const Text('Players Filter'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: isLandscape
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Flexible(flex: 3, child: filtersCard),
                    const SizedBox(width: 16),
                    listWidget,
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    filtersCard,
                    const SizedBox(height: 12),
                    listWidget,
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildFiltersCard() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Filters',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              decoration: const InputDecoration(
                labelText: 'Gender',
                border: OutlineInputBorder(),
              ),
              isDense: true,
              initialValue: selectedGender,
              items: genderOptions
                  .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                  .toList(),
              onChanged: (v) {
                if (v == null) return;
                setState(() => selectedGender = v);
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              decoration: const InputDecoration(
                labelText: 'Division',
                border: OutlineInputBorder(),
              ),
              isDense: true,
              initialValue: selectedDivision,
              items: divisionOptions
                  .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                  .toList(),
              onChanged: (v) {
                if (v == null) return;
                setState(() => selectedDivision = v);
              },
            ),
            const SizedBox(height: 12),
            Text(
              '${filteredPlayers.length} result(s)',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.black54,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildListCard() {
    final items = filteredPlayers;
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: items.isEmpty
            ? Center(
                child: Text(
                  'No players match your filters.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              )
            : ListView.separated(
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, i) {
                  final p = items[i];
                  return Card(
                    color: Colors.grey.withValues(alpha: 0.12),
                    elevation: 0,
                    child: ListTile(
                      dense: true,
                      title: Text(
                        p['name'] ?? '',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      subtitle: Text(
                        'Gender: ${p['gender']} • Division: ${p['division']}',
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
