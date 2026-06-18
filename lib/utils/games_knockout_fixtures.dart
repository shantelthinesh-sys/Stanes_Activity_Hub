import 'dart:math';

/// Houses for Stanes Anglo Indian Hr Sec School
const kGameHouses = [
  'David',
  'Fritchley',
  'Stanes',
  'Groves',
];

/// Categories for inter-house games
const kGameCategories = ['U12', 'U14', 'U17', 'U19'];

/// Sports we generate knockouts for
const kGameSports = ['Basketball', 'Volleyball'];

/// Builds knockout fixtures in a Map (dictionary) format.
///
/// Key format:
///   "{Sport}-{Category}" (e.g. "Basketball-U14")
///
/// Value format:
/// {
///   "semifinals": [
///     [teamA, teamB],
///     [teamC, teamD],
///   ],
///   "final": ["Winner1", "Winner2"]
/// }
///
/// Logic:
/// - Shuffle houses randomly before creating fixtures.
/// - SF1 = shuffled[0] vs shuffled[1]
/// - SF2 = shuffled[2] vs shuffled[3]
/// - Final = Winner1 vs Winner2 (placeholders)
///
/// NOTE:
/// - This guarantees no duplicate matches in a 4-house bracket.
Map<String, dynamic> generateKnockoutFixturesForSports({
  Random? random,
  List<String> sports = kGameSports,
  List<String> categories = kGameCategories,
  List<String> houses = kGameHouses,
}) {
  final rng = random ?? Random();

  final Map<String, dynamic> result = {};

  for (final sport in sports) {
    for (final category in categories) {
      // Shuffle houses for each (sport, category)
      final shuffled = [...houses]..shuffle(rng);

      // SF1 / SF2 / Final placeholders (winners).
      final sf1 = <String>[shuffled[0], shuffled[1]];
      final sf2 = <String>[shuffled[2], shuffled[3]];
      final finalMatch = <String>['Winner SF1', 'Winner SF2'];

      result['$sport-$category'] = {
        'SF1': sf1,
        'SF2': sf2,
        'Final': finalMatch,
      };
    }
  }

  return result;
}

/// Convenience wrapper for a single sport + category.
Map<String, dynamic> generateKnockoutFixturesForSportCategory({
  required String sport,
  required String category,
  Random? random,
  List<String> houses = kGameHouses,
}) {
  final fixtures = generateKnockoutFixturesForSports(
    random: random,
    sports: [sport],
    categories: [category],
    houses: houses,
  );

  return {
    '$sport-$category': fixtures['$sport-$category'],
  };
}

/// Example output helper.
Map<String, dynamic> exampleFixtures() {
  // Fixed seed for repeatable example.
  return generateKnockoutFixturesForSports(random: Random(42));
}
