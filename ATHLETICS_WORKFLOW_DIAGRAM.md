# Athletics Admin - Continue To Finals Workflow

## Visual Flow Diagram

```
┌─────────────────────────────────────────────────────────────────┐
│                    ATHLETICS EVENT MANAGEMENT                    │
└─────────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────────┐
│  STEP 1: SELECT EVENT & DIVISION                                │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────────────┐  │
│  │ Event: 100m  │  │ Division:    │  │ [Generate Heats +    │  │
│  │              │  │ Under 14     │  │  Finals]             │  │
│  └──────────────┘  └──────────────┘  └──────────────────────┘  │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────────┐
│  STEP 2: HEAT 1 - ENTER PERFORMANCES                            │
│  ┌──────┬──────────────┬──────────┬──────────┐                 │
│  │ Lane │ Name         │ House    │ Timing   │                 │
│  ├──────┼──────────────┼──────────┼──────────┤                 │
│  │  1   │ Athlete A    │ Fritchley│ [12.1]   │ ✓ Entered      │
│  │  2   │ Athlete B    │ David    │ [12.5]   │ ✓ Entered      │
│  │  3   │ Athlete C    │ Groves   │ [13.0]   │ ✓ Entered      │
│  │  4   │ Athlete D    │ Stanes   │ [12.8]   │ ✓ Entered      │
│  └──────┴──────────────┴──────────┴──────────┘                 │
│  [Shuffle Heat 1 Lanes]                                         │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────────┐
│  STEP 3: HEAT 2 - ENTER PERFORMANCES                            │
│  ┌──────┬──────────────┬──────────┬──────────┐                 │
│  │ Lane │ Name         │ House    │ Timing   │                 │
│  ├──────┼──────────────┼──────────┼──────────┤                 │
│  │  1   │ Athlete E    │ Fritchley│ [11.9]   │ ✓ Entered      │
│  │  2   │ Athlete F    │ David    │ [12.2]   │ ✓ Entered      │
│  │  3   │ Athlete G    │ Groves   │ [12.8]   │ ✓ Entered      │
│  │  4   │ Athlete H    │ Stanes   │ [13.1]   │ ✓ Entered      │
│  └──────┴──────────────┴──────────┴──────────┘                 │
│  [Shuffle Heat 2 Lanes]                                         │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────────┐
│  STEP 4: CONTINUE TO FINALS BUTTON                              │
│                                                                  │
│  ┌────────────────────────────────────────────────────────────┐ │
│  │  ⚠️  Button State Check:                                   │ │
│  │                                                             │ │
│  │  Heat 1: All 4 athletes have timing? ✓ YES                │ │
│  │  Heat 2: All 4 athletes have timing? ✓ YES                │ │
│  │                                                             │ │
│  │  Result: Button ENABLED ✓                                  │ │
│  └────────────────────────────────────────────────────────────┘ │
│                                                                  │
│  ┌────────────────────────────────────────────────────────────┐ │
│  │         [→ Continue To Finals]  ← CLICK HERE               │ │
│  └────────────────────────────────────────────────────────────┘ │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────────┐
│  STEP 5: AUTOMATIC QUALIFICATION LOGIC                          │
│                                                                  │
│  Heat 1 Results (sorted by timing):                             │
│  1. Athlete A - 12.1s  ← TOP 1 ✓ QUALIFIES                     │
│  2. Athlete B - 12.5s  ← TOP 2 ✓ QUALIFIES                     │
│  3. Athlete D - 12.8s                                           │
│  4. Athlete C - 13.0s                                           │
│                                                                  │
│  Heat 2 Results (sorted by timing):                             │
│  1. Athlete E - 11.9s  ← TOP 1 ✓ QUALIFIES                     │
│  2. Athlete F - 12.2s  ← TOP 2 ✓ QUALIFIES                     │
│  3. Athlete G - 12.8s                                           │
│  4. Athlete H - 13.1s                                           │
│                                                                  │
│  ✓ 4 Finalists Selected                                         │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────────┐
│  STEP 6: FINALS TABLE GENERATED                                 │
│  ┌──────┬──────────┬──────────┬────────┬──────────┬───────────┬─────────────┬──────────────┐
│  │ Lane │ Name     │ House    │ Gender │ Division │ Heat From │ Heat Perf   │ Finals Perf  │
│  ├──────┼──────────┼──────────┼────────┼──────────┼───────────┼─────────────┼──────────────┤
│  │  1   │Athlete A │Fritchley │ Male   │ Under 14 │ Heat 1    │ 12.1        │ [____]       │
│  │  2   │Athlete B │David     │ Male   │ Under 14 │ Heat 1    │ 12.5        │ [____]       │
│  │  3   │Athlete E │Fritchley │ Male   │ Under 14 │ Heat 2    │ 11.9        │ [____]       │
│  │  4   │Athlete F │David     │ Male   │ Under 14 │ Heat 2    │ 12.2        │ [____]       │
│  └──────┴──────────┴──────────┴────────┴──────────┴───────────┴─────────────┴──────────────┘
│                                                                  │
│  [Shuffle Finals Lanes]  [Print]  [PDF]                         │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────────┐
│  STEP 7: ENTER FINALS PERFORMANCES                              │
│  ┌──────┬──────────┬──────────┬────────┬──────────┬───────────┬─────────────┬──────────────┐
│  │ Lane │ Name     │ House    │ Gender │ Division │ Heat From │ Heat Perf   │ Finals Perf  │
│  ├──────┼──────────┼──────────┼────────┼──────────┼───────────┼─────────────┼──────────────┤
│  │  1   │Athlete A │Fritchley │ Male   │ Under 14 │ Heat 1    │ 12.1        │ [11.8] ✓     │
│  │  2   │Athlete B │David     │ Male   │ Under 14 │ Heat 1    │ 12.5        │ [12.0] ✓     │
│  │  3   │Athlete E │Fritchley │ Male   │ Under 14 │ Heat 2    │ 11.9        │ [11.7] ✓     │
│  │  4   │Athlete F │David     │ Male   │ Under 14 │ Heat 2    │ 12.2        │ [12.1] ✓     │
│  └──────┴──────────┴──────────┴────────┴──────────┴───────────┴─────────────┴──────────────┘
│                                                                  │
│  ✓ All Finals Performances Saved                                │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────────┐
│  FINAL RESULTS                                                   │
│                                                                  │
│  🥇 1st Place: Athlete E (11.7s) - Fritchley                    │
│  🥈 2nd Place: Athlete A (11.8s) - Fritchley                    │
│  🥉 3rd Place: Athlete B (12.0s) - David                        │
│     4th Place: Athlete F (12.1s) - David                        │
│                                                                  │
│  ✓ Event Complete                                               │
└─────────────────────────────────────────────────────────────────┘
```

## Button State Logic

```
┌─────────────────────────────────────────────────────────────────┐
│  BUTTON STATE DECISION TREE                                     │
└─────────────────────────────────────────────────────────────────┘

                    [Check Heat 1]
                          │
                ┌─────────┴─────────┐
                │                   │
         All have timing?      Missing timing?
                │                   │
                ✓                   ✗
                │                   │
                │                   ▼
                │          ┌──────────────────┐
                │          │ Button: DISABLED │
                │          │ Tooltip: "Complete│
                │          │ all heat         │
                │          │ performances"    │
                │          └──────────────────┘
                │
                ▼
         [Check Heat 2]
                │
        ┌───────┴───────┐
        │               │
  All have timing? Missing timing?
        │               │
        ✓               ✗
        │               │
        │               ▼
        │      ┌──────────────────┐
        │      │ Button: DISABLED │
        │      │ Tooltip: "Complete│
        │      │ all heat         │
        │      │ performances"    │
        │      └──────────────────┘
        │
        ▼
┌──────────────────┐
│ Button: ENABLED  │
│ Tooltip: "Generate│
│ finals from heat │
│ results"         │
└──────────────────┘
```

## Data Flow

```
┌─────────────────────────────────────────────────────────────────┐
│  DATABASE FLOW                                                   │
└─────────────────────────────────────────────────────────────────┘

athletics_registrations
        │
        │ (Generate Heats)
        ▼
athletics_heats
  ├─ heat_number: 1
  ├─ lane: 1-8
  ├─ registration_id
  ├─ full_name
  ├─ house
  ├─ gender ← NEW
  ├─ division ← NEW
  └─ timing (entered by admin)
        │
        │ (Continue To Finals)
        │ (Top 2 from each heat)
        ▼
athletics_finals
  ├─ lane: 1-4
  ├─ registration_id
  ├─ full_name
  ├─ house
  ├─ gender ← NEW
  ├─ division ← NEW
  ├─ heat_qualified_from ← NEW (1 or 2)
  ├─ heat_performance ← NEW (original timing)
  └─ timing (finals performance)
```

## Error Handling

```
┌─────────────────────────────────────────────────────────────────┐
│  ERROR SCENARIOS                                                 │
└─────────────────────────────────────────────────────────────────┘

Scenario 1: Incomplete Heat Data
  ├─ Detection: _canContinueToFinals() returns false
  ├─ Action: Button remains disabled
  └─ Message: Tooltip shows "Complete all heat performances"

Scenario 2: No Athletes in Heat
  ├─ Detection: _heat1.isEmpty or _heat2.isEmpty
  ├─ Action: Button remains disabled
  └─ Message: Generate heats first

Scenario 3: Duplicate Athlete
  ├─ Detection: Same registration_id in both heats
  ├─ Action: Exception thrown during generation
  └─ Message: "Duplicate participant found in finals"

Scenario 4: Database Error
  ├─ Detection: Supabase insert/update fails
  ├─ Action: Error caught and displayed
  └─ Message: Error message from database

Scenario 5: Network Error
  ├─ Detection: Connection timeout
  ├─ Action: Loading state ends, error shown
  └─ Message: "Network error, please try again"
```

## Success Indicators

```
┌─────────────────────────────────────────────────────────────────┐
│  SUCCESS CHECKPOINTS                                             │
└─────────────────────────────────────────────────────────────────┘

✓ Heat 1 Complete
  └─ All athletes have timing values

✓ Heat 2 Complete
  └─ All athletes have timing values

✓ Button Enabled
  └─ Visual feedback: Blue color, clickable

✓ Finals Generated
  └─ Success message appears
  └─ Finals table populates

✓ Correct Qualifiers
  └─ Top 2 from Heat 1 present
  └─ Top 2 from Heat 2 present
  └─ Total 4 finalists

✓ Data Persisted
  └─ Refresh page shows same data
  └─ Database query returns correct records

✓ Finals Complete
  └─ All finalists have finals performance
  └─ Results can be viewed/printed
```
