import 'dart:math';

import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../utils/games_knockout_fixtures.dart';
import '../../widgets/games/admin_knockout_bracket_widget.dart';
import '../basketball_player_table_page.dart';

class AdminGameBasketballFixturesPage extends StatefulWidget {
  const AdminGameBasketballFixturesPage({super.key});

  @override
  State<AdminGameBasketballFixturesPage> createState() =>
      _AdminGameBasketballFixturesPageState();
}

class _AdminGameBasketballFixturesPageState
    extends State<AdminGameBasketballFixturesPage> {
  final Random _random = Random();

  Map<String, dynamic> _fixtures = const {};
  bool _loading = true;

  // Filters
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

    final generated = generateKnockoutFixturesForSports(
      random: _random,
      sports: ['Basketball'],
      categories: kGameCategories,
      houses: kGameHouses,
    );

    setState(() {
      _fixtures = generated;
      _loading = false;
    });
  }

  List<String> _filteredCategories() {
    // Current fixtures generator uses existing kGameCategories.
    // kGameCategories are U12, U14, U17, U19.
    // UI requirement uses Under-11; map it to U12.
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
      case 'All':
      default:
        mapped = null;
        break;
    }

    if (mapped == null) return kGameCategories;
    return kGameCategories.where((c) => c == mapped).toList();
  }

  String _sportLabel() {
    if (_selectedGender == 'All') return 'Basketball';
    return 'Basketball • $_selectedGender';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        title: const Text('Basketball Fixtures (Admin)'),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SafeArea(
        child: OrientationBuilder(
          builder: (context, orientation) {
            final isLandscape = orientation == Orientation.landscape;

            final filters = Card(
              color: Colors.white,
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Filters',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedGender,
                      decoration: const InputDecoration(
                        labelText: 'Gender',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                      items: _genderOptions
                          .map(
                            (e) => DropdownMenuItem(
                              value: e,
                              child: Text(e),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v == null) return;
                        setState(() => _selectedGender = v);
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedDivision,
                      decoration: const InputDecoration(
                        labelText: 'Division',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                      items: _divisionOptions
                          .map(
                            (e) => DropdownMenuItem(
                              value: e,
                              child: Text(e),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v == null) return;
                        setState(() => _selectedDivision = v);
                      },
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: _regenerate,
                      icon: const Icon(Icons.shuffle),
                      label: const Text('Shuffle Fixtures'),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const BasketballPlayerTablePage(),
                          ),
                        ),
                        icon: const Icon(Icons.people),
                        label: const Text('Continue to Player Table'),
                        style: OutlinedButton.styleFrom(
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );

            Widget fixturesList = _loading
                ? const Center(child: CircularProgressIndicator())
                : ListView.separated(
                    padding: const EdgeInsets.only(top: 10, bottom: 10),
                    itemCount: _filteredCategories().length,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    separatorBuilder: (_, __) => const SizedBox(height: 16),
                    itemBuilder: (context, idx) {
                      final category = _filteredCategories()[idx];
                      final key = 'Basketball-$category';
                      final cat = _fixtures[key] as Map<String, dynamic>?;

                      final sf1 = (cat?['SF1'] as List?)
                              ?.map((e) => e.toString())
                              .toList() ??
                          const [];
                      final sf2 = (cat?['SF2'] as List?)
                              ?.map((e) => e.toString())
                              .toList() ??
                          const [];

                      // Always build using exactly 4 teams.
                      // If the fixture data is malformed, show an error card and do not build the bracket.
                      final teams = [...sf1, ...sf2];
                      if (teams.length != 4) {
                        return Card(
                          elevation: 0,
                          color: Colors.transparent,
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text(
                              'Invalid fixtures',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: Colors.red.shade700,
                                  ),
                            ),
                          ),
                        );
                      }

                      final match1 = [teams[0], teams[1]];
                      final match2 = [teams[2], teams[3]];

                      return Card(
                        elevation: 0,
                        color: Colors.transparent,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: AdminKnockoutBracketWidget(
                              sportName: '${_sportLabel()} • $category',
                              match1TeamA: match1[0],
                              match1TeamB: match1[1],
                              match2TeamA: match2[0],
                              match2TeamB: match2[1],
                            ),
                          ),
                        ),
                      );
                    },
                  );

            return SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: isLandscape
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Flexible(flex: 2, child: filters),
                          const SizedBox(width: 16),
                          Expanded(child: fixturesList),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          filters,
                          const SizedBox(height: 16),
                          fixturesList,
                        ],
                      ),
              ),
            );
          },
        ),
      ),
    );
  }
}
