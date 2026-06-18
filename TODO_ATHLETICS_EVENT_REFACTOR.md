# TODO: AthleticsEventManagementScreen Refactor (Heats + Finals + Field Events)

## Step 1 — Controller layer ✅
- Create `lib/controllers/athletics_event_controller.dart`
- Implement ChangeNotifier state: loading/error, selected event/division, heatsByNumber, finalsRows, field event + high jump scaffolding
- Implement timing draft cache per registrationId
- Add debounced commit helpers to call `AthleticsService.updateHeatTiming/updateFinalTiming`

## Step 2 — UI widgets split (partial)
- ✅ Created `HeatTableWidget`:
  - `lib/screens/athletics/widgets/heat_table_widget.dart`
  - Timing cell uses a `StatefulWidget` so TextEditingController is created/disposed correctly
- ⏳ Create:
  - `FinalsTableWidget`
  - `FieldEventTableWidget`
  - `HighJumpTableWidget`

## Step 3 — Replace screen internals (partial)
- ⏳ Update `lib/screens/athletics/athletics_event_management_screen.dart`
- Wire controller + HeatTableWidget
- Keep Finals/Field/HighJump as-is until compile is clean

## Step 4 — Constants / enums
- ⏳ Update `lib/widgets/athletics/athletics_constants.dart`
- Add event enum/constant mapping and helper methods: field event detection, high jump detection, display-name ↔ enum

## Step 5 — Validation & performance checks
- ⏳ Run `flutter analyze`
- Manual verification:
  - Typing does not create TextEditingController leaks
  - Typing does not rebuild whole table unnecessarily
  - Generate/Refresh/Shuffle/Continue flows still call AthleticsService
  - Heat rendering scales beyond Heat 2 (backend already supports heat_number)

