class AthleticsConstants {
  static const List<String> divisions = [
    'Under 11',
    'Under 14',
    'Under 17',
    'Under 19',
  ];

  static const List<String> genders = ['Male', 'Female'];

  static const List<String> houses = [
    'Fritchley (Red)',
    'David (Yellow)',
    'Groves (Green)',
    'Stanes (Blue)',
  ];

  static const List<String> trackEvents = [
    '100 mts',
    '200 mts',
    '400 mts',
    '800 mts',
    '1500 mts',
  ];

  static const List<String> fieldEvents = [
    'Long Jump',
    'High Jump',
    'Triple Jump',
    'Shot Put',
    'Discus',
  ];

  static const List<String> relayEvents = [
    '4x100 Relay',
    '4x400 Relay',
    '4x100 Medley Relay',
  ];

  static List<String> allEvents() =>
      [...trackEvents, ...fieldEvents, ...relayEvents];
}
