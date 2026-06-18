import 'dart:math';
import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../utils/games_knockout_fixtures.dart';
import '../../widgets/games/admin_knockout_bracket_widget.dart';
import '../player_table_page.dart';

class AdminGameTableTennisFixturesPage extends StatefulWidget {
  const AdminGameTableTennisFixturesPage({super.key});

  @override
  State<AdminGameTableTennisFixturesPage> createState() =>
      _AdminGameTableTennisFixturesPageState();
}

class _AdminGameTableTennisFixturesPageState
    extends State<AdminGameTableTennisFixturesPage> {
  final Random _random = Random();
  Map<String, dynamic> _fixtures = const {};
  bool _loading = true;

  String _selectedGender = 'All';
  String _selectedDivision = 'All';

  static const List<String> _genderOptions = ['All', 'Boys', 'Girls'];
  static const List<String> _divisionOptions = [
    'All',
    'Under-11',
    'Under-14',
    'Under-17',
    'Under-19'
  ];

  @override
  void initState() {
    super.initState();
    _regenerate();
  }

  void _regenerate() {
    setState(() => _loading = true);
    // Generate fixtures for 4 houses
    final generated = generateKnockoutFixturesForSports(
      random: _random,
      sports: ['Table Tennis'],
      categories: kGameCategories,
      houses: ['Fritchley', 'David', 'Groves', 'Stanes'],
    );
    setState(() {
      _fixtures = generated;
      _loading = false;
    });
  }

  List<String> _filteredCategories() {
    String? mapped;
    switch (_selectedDivision) {
      case 'Under-11':
        mapped = 'U12';
        break;
      case 'Under-14':
        mapped = 'U14';
        break;
      case 'Under-17':
        mapped = 'U17';
        break;
      case 'Under-19':
        mapped = 'U19';
        break;
      default:
        mapped = null;
        break;
    }
    if (mapped == null) return kGameCategories;
    return kGameCategories.where((c) => c == mapped).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        title: const Text('Table Tennis Fixtures'),
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildFilters(),
              const SizedBox(height: 20),
              _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _buildFixturesList(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilters() {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            DropdownButtonFormField<String>(
              initialValue: _selectedGender,
              decoration: const InputDecoration(
                  labelText: 'Gender', border: OutlineInputBorder()),
              items: _genderOptions
                  .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                  .toList(),
              onChanged: (v) => setState(() => _selectedGender = v!),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _selectedDivision,
              decoration: const InputDecoration(
                  labelText: 'Division', border: OutlineInputBorder()),
              items: _divisionOptions
                  .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                  .toList(),
              onChanged: (v) => setState(() => _selectedDivision = v!),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _regenerate,
                icon: const Icon(Icons.shuffle),
                label: const Text('Shuffle Houses'),
                style:
                    FilledButton.styleFrom(backgroundColor: AppColors.primary),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) =>
                          const PlayerTablePage(initialGame: 'Table Tennis')),
                ),
                icon: const Icon(Icons.people),
                label: const Text('Continue to Table'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFixturesList() {
    final categories = _filteredCategories();
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: categories.length,
      separatorBuilder: (_, __) => const SizedBox(height: 16),
      itemBuilder: (context, idx) {
        final cat = categories[idx];
        final data = _fixtures['Table Tennis-$cat'];
        final sf1 =
            (data?['SF1'] as List?)?.map((e) => e.toString()).toList() ?? [];
        final sf2 =
            (data?['SF2'] as List?)?.map((e) => e.toString()).toList() ?? [];
        final houses = [...sf1, ...sf2];

        if (houses.length < 4) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('Not enough houses',
                  style: TextStyle(
                      color: Colors.red, fontWeight: FontWeight.bold)),
            ),
          );
        }

        return FittedBox(
          fit: BoxFit.scaleDown,
          child: AdminKnockoutBracketWidget(
            sportName: 'Table Tennis • $_selectedGender • $cat',
            match1TeamA: houses[0],
            match1TeamB: houses[1],
            match2TeamA: houses[2],
            match2TeamB: houses[3],
          ),
        );
      },
    );
  }
}
