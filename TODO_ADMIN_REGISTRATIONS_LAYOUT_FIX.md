# TODO_ADMIN_REGISTRATIONS_LAYOUT_FIX

- [x] Inspect current AdminRegistrationsScreen implementation (heat card + page layout).
- [ ] Replace AdminRegistrationsScreen._buildHeatCard with the provided FINAL FIX pattern (Card + Padding + Column + SingleChildScrollView(horizontal) wrapping DataTable).
- [ ] Adjust the page body layout if needed to match the provided Scaffold/SafeArea/SingleChildScrollView/SizedBox(width)/Column pattern.
- [ ] Remove any shared ScrollController usages inside heat card area (if present).
- [ ] Run `flutter analyze` and a build to confirm no layout crashes.

