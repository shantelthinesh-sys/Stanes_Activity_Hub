/// Top Inter House Athletic Meet 2026-27
library;

///
/// Business rule: division eligibility is based on Date of Birth and the
/// (athletics) year 2026.
///
/// NOTE: Schools typically group by age at a fixed cutoff (e.g., 31 Dec).
/// Since the cutoff date is not specified, we use a robust rule:
/// - Age = year(selectedYear) - year(dob)
/// - If birthday in the cutoff year has not happened yet, subtract 1.
///
/// This prevents edge-case misclassification and keeps eligibility stable.
class AthleticsDivisionRules {
  static const int _athleticsYear = 2026;

  static const List<String> divisions = [
    'Under 11',
    'Under 14',
    'Under 17',
    'Under 19',
  ];

  /// Returns null if eligible, otherwise the exact error message required.
  static String? validateDivisionEligibility({
    required DateTime dateOfBirth,
    required String selectedDivision,
  }) {
    if (!divisions.contains(selectedDivision)) {
      return null; // treat unknown as not-blocking
    }

    final ageAtYear = _ageAtCutoffYear(dateOfBirth, _athleticsYear);

    final eligible = switch (selectedDivision) {
      'Under 11' => ageAtYear < 11,
      'Under 14' => ageAtYear < 14,
      'Under 17' => ageAtYear < 17,
      'Under 19' => ageAtYear < 19,
      _ => true,
    };

    return eligible ? null : 'Student is not eligible for this division';
  }

  static int _ageAtCutoffYear(DateTime dob, int year) {
    // cutoff = 31 Dec of the athletics year
    final cutoff = DateTime(year, 12, 31);

    var age = year - dob.year;

    // if DOB anniversary hasn't occurred by cutoff, reduce age by 1
    final birthdayThisYear = DateTime(year, dob.month, dob.day);
    if (birthdayThisYear.isAfter(cutoff)) {
      age -= 1;
    }

    // Guard: never return negative age
    return age < 0 ? 0 : age;
  }

  static String divisionFromDob(DateTime dateOfBirth) {
    final ageAtYear = _ageAtCutoffYear(dateOfBirth, _athleticsYear);

    if (ageAtYear < 11) return 'Under 11';
    if (ageAtYear < 14) return 'Under 14';
    if (ageAtYear < 17) return 'Under 17';
    if (ageAtYear < 19) return 'Under 19';
    return 'Under 19';
  }

  static int ageAt2026(DateTime dateOfBirth) {
    return _ageAtCutoffYear(dateOfBirth, _athleticsYear);
  }
}
