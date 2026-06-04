import 'package:flutter/foundation.dart';

import 'athletics_rules.dart';

/// Helper wrapper kept for backwards compatibility.
@immutable
class AthleticsDivisionLogic {
  static const int athleticsYear = 2026;

  static String? validateDivisionEligibility({
    required DateTime dateOfBirth,
    required String selectedDivision,
  }) {
    return AthleticsDivisionRules.validateDivisionEligibility(
      dateOfBirth: dateOfBirth,
      selectedDivision: selectedDivision,
    );
  }
}
