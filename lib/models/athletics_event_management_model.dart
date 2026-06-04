import 'package:meta/meta.dart';

@immutable
class AthleticsHeatRow {
  final String registrationId;
  final String fullName;
  final String house;
  final String? gender;
  final String? division;
  final int lane;
  final num? timing;

  const AthleticsHeatRow({
    required this.registrationId,
    required this.fullName,
    required this.house,
    this.gender,
    this.division,
    required this.lane,
    this.timing,
  });

  factory AthleticsHeatRow.fromMap(Map<String, dynamic> map) {
    return AthleticsHeatRow(
      registrationId: map['registration_id']?.toString() ?? '',
      fullName: map['full_name']?.toString() ?? '',
      house: map['house']?.toString() ?? '',
      gender: map['gender']?.toString(),
      division: map['division']?.toString(),
      lane: int.tryParse(map['lane']?.toString() ?? '') ?? 1,
      timing:
          map['timing'] != null ? num.tryParse(map['timing'].toString()) : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'registration_id': registrationId,
      'full_name': fullName,
      'house': house,
      'gender': gender,
      'division': division,
      'lane': lane,
      'timing': timing,
    };
  }
}

@immutable
class AthleticsFinalRow {
  final String registrationId;
  final String fullName;
  final String house;
  final String? gender;
  final String? division;
  final int lane;
  final int? heatQualifiedFrom;
  final num? heatPerformance;
  final num? timing;
  final int? rank;

  const AthleticsFinalRow({
    required this.registrationId,
    required this.fullName,
    required this.house,
    this.gender,
    this.division,
    required this.lane,
    this.heatQualifiedFrom,
    this.heatPerformance,
    this.timing,
    this.rank,
  });

  factory AthleticsFinalRow.fromMap(Map<String, dynamic> map) {
    return AthleticsFinalRow(
      registrationId: map['registration_id']?.toString() ?? '',
      fullName: map['full_name']?.toString() ?? '',
      house: map['house']?.toString() ?? '',
      gender: map['gender']?.toString(),
      division: map['division']?.toString(),
      lane: int.tryParse(map['lane']?.toString() ?? '') ?? 1,
      heatQualifiedFrom: map['heat_qualified_from'] != null
          ? int.tryParse(map['heat_qualified_from'].toString())
          : null,
      heatPerformance: map['heat_performance'] != null
          ? num.tryParse(map['heat_performance'].toString())
          : null,
      timing:
          map['timing'] != null ? num.tryParse(map['timing'].toString()) : null,
      rank: map['rank'] != null ? int.tryParse(map['rank'].toString()) : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'registration_id': registrationId,
      'full_name': fullName,
      'house': house,
      'gender': gender,
      'division': division,
      'lane': lane,
      'heat_qualified_from': heatQualifiedFrom,
      'heat_performance': heatPerformance,
      'timing': timing,
      'rank': rank,
    };
  }
}
