class AnnouncementCategoryRouting {
  static const sports = 'Sports';
  static const events = 'Events';
  static const exams = 'Exams';
  static const academics = 'Academics';
  static const general = 'General';

  /// Maps student page context/category to the announcements category.
  static String toAnnouncementsCategory({
    required String studentCategory,
  }) {
    // Student pages in this project use label strings like 'Sports'.
    // For the rest of the categories we pass through.
    switch (studentCategory) {
      case sports:
      case events:
      case exams:
      case academics:
      case general:
        return studentCategory;
      default:
        return general;
    }
  }
}
