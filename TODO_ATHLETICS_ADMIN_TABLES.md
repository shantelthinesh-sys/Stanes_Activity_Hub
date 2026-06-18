# TODO - Fix Admin Athletics field events showing heats

## Step 1
Inspect `lib/screens/athletics/athletics_event_management_screen.dart` build method and locate the heats table rendering.

## Step 2
Implement `buildFieldEventTable()` and `buildHighJumpTable()` inside the same screen.

## Step 3
In the main event rendering section, force override logic:
- Long Jump / Shot Put / Discus / Triple Jump => `buildFieldEventTable()` only
- High Jump => `buildHighJumpTable()` only
- else => `buildHeats()` only

## Step 4
Remove completely any existing heat/finals rendering for field events (no fallback to heats).

## Step 5 (Debug)
Inside:
- `buildFieldEventTable()` add `Text("FIELD TABLE LOADED")`
- `buildHighJumpTable()` add `Text("HIGH JUMP TABLE LOADED")`

## Step 6
Update the UI so `buildHeats()` is only used for track events.

## Step 7
Run `flutter analyze` (and optionally `flutter test`) to ensure no compile errors.

