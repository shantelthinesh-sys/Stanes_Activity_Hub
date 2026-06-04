# House-Balanced Heat Generation Algorithm

## Overview
The Athletics Heat Generation system has been completely redesigned to ensure fair, house-balanced competition. The new algorithm guarantees that each heat contains at most one athlete from each house.

---

## Algorithm Specification

### Core Principle
**HOUSE-BALANCED HEATS**: Every heat should contain one participant from each house whenever possible.

### Rules
1. ✅ Athletes are grouped by house first
2. ✅ Each heat gets at most ONE athlete from each house
3. ✅ No heat can contain duplicate houses
4. ✅ Number of heats = maximum athletes in any single house

---

## Implementation Details

### Step 1: Group by House
```dart
// Group athletes by house
final Map<String, List<Map<String, dynamic>>> houseGroups = {};
for (final record in records) {
  final house = record['house']?.toString() ?? 'Unknown';
  houseGroups.putIfAbsent(house, () => []);
  houseGroups[house]!.add(record);
}
```

**Example:**
```
Fritchley: [A, B]
David:     [C, D]
Groves:    [E, F]
Stanes:    [G, H]
```

### Step 2: Determine Number of Heats
```dart
// Find the house with most athletes
int maxHouseSize = 0;
for (final athletes in houseGroups.values) {
  if (athletes.length > maxHouseSize) {
    maxHouseSize = athletes.length;
  }
}
final numHeats = maxHouseSize;
```

**Example:**
- Fritchley: 2 athletes
- David: 2 athletes
- Groves: 2 athletes
- Stanes: 2 athletes
- **Result: 2 heats needed**

### Step 3: Distribute Athletes
```dart
// Distribute athletes house-by-house
for (final houseName in houseGroups.keys) {
  final athletes = houseGroups[houseName]!;
  for (int i = 0; i < athletes.length; i++) {
    final heatNumber = i + 1; // Heat 1, Heat 2, Heat 3, etc.
    heats[heatNumber]!.add(athletes[i]);
  }
}
```

**Distribution Pattern:**
```
Fritchley athlete #1 → Heat 1
Fritchley athlete #2 → Heat 2

David athlete #1 → Heat 1
David athlete #2 → Heat 2

Groves athlete #1 → Heat 1
Groves athlete #2 → Heat 2

Stanes athlete #1 → Heat 1
Stanes athlete #2 → Heat 2
```

### Step 4: Validation
```dart
// Ensure no heat has duplicate houses
for (final heatEntry in heats.entries) {
  final athletes = heatEntry.value;
  final houses = athletes.map((a) => a['house']?.toString() ?? '').toSet();
  
  if (houses.length != athletes.length) {
    debugPrint('[WARNING] Heat has duplicate houses!');
  }
}
```

---

## Example Scenarios

### Scenario 1: Equal Distribution (4 houses, 2 athletes each)

**Input:**
```
A - Fritchley
B - Fritchley
C - David
D - David
E - Groves
F - Groves
G - Stanes
H - Stanes
```

**Output:**
```
Heat 1:
├─ A (Fritchley)
├─ C (David)
├─ E (Groves)
└─ G (Stanes)

Heat 2:
├─ B (Fritchley)
├─ D (David)
├─ F (Groves)
└─ H (Stanes)
```

✅ **Valid**: Each heat has exactly one athlete from each house.

---

### Scenario 2: Unequal Distribution (4 houses, varying counts)

**Input:**
```
A - Fritchley
B - Fritchley
C - Fritchley
D - David
E - David
F - Groves
G - Stanes
```

**Output:**
```
Heat 1:
├─ A (Fritchley)
├─ D (David)
├─ F (Groves)
└─ G (Stanes)

Heat 2:
├─ B (Fritchley)
└─ E (David)

Heat 3:
└─ C (Fritchley)
```

✅ **Valid**: No heat contains duplicate houses. Fritchley has 3 athletes, so 3 heats are created.

---

### Scenario 3: Single House Dominance

**Input:**
```
A - Fritchley
B - Fritchley
C - Fritchley
D - Fritchley
E - David
```

**Output:**
```
Heat 1:
├─ A (Fritchley)
└─ E (David)

Heat 2:
└─ B (Fritchley)

Heat 3:
└─ C (Fritchley)

Heat 4:
└─ D (Fritchley)
```

✅ **Valid**: 4 heats created because Fritchley has 4 athletes.

---

## Shuffle Feature

### Purpose
The "Regenerate House-Balanced Heats" button allows admins to:
1. Randomize the order of athletes **within each house**
2. Regenerate heat assignments while maintaining house balance

### How It Works
```dart
// 1. Group by house
// 2. Shuffle within each house group
for (final athletes in houseGroups.values) {
  athletes.shuffle();
}

// 3. Interleave houses in round-robin fashion
for (int i = 0; i < maxSize; i++) {
  for (final houseName in houseNames) {
    if (i < houseGroups[houseName]!.length) {
      shuffled.add(houseGroups[houseName]![i]);
    }
  }
}
```

### Example
**Before Shuffle:**
```
Fritchley: [A, B]
David:     [C, D]
```

**After Shuffle (within house):**
```
Fritchley: [B, A]  ← randomized
David:     [D, C]  ← randomized
```

**Result:**
```
Heat 1: B (Fritchley), D (David)
Heat 2: A (Fritchley), C (David)
```

✅ **Still house-balanced**, just different athletes in each heat.

---

## Invalid Scenarios (Prevented by Algorithm)

### ❌ Invalid Heat 1
```
Heat 1:
├─ A (Fritchley)
├─ B (Fritchley)  ← DUPLICATE HOUSE
└─ C (David)
```
**Why Invalid:** Two athletes from Fritchley in the same heat.

### ❌ Invalid Heat 2
```
Heat 1:
├─ A (Fritchley)
├─ C (David)
└─ E (Groves)

Heat 2:
├─ B (Fritchley)
├─ D (David)
├─ F (Groves)
└─ G (Stanes)
└─ H (Stanes)  ← DUPLICATE HOUSE
```
**Why Invalid:** Two athletes from Stanes in Heat 2.

---

## Benefits

### 1. Fair Competition
- Each house competes against all other houses in every heat
- No house has an advantage by having multiple athletes in one heat

### 2. Balanced Heats
- Heats are evenly distributed across houses
- Prevents clustering of athletes from the same house

### 3. Predictable Structure
- Admins can easily verify heat composition
- Clear visual representation of house distribution

### 4. Scalable
- Works with any number of houses
- Handles unequal athlete counts gracefully

---

## UI Changes

### Button Label
**Old:** "Shuffle Athletes"
**New:** "Regenerate House-Balanced Heats"

### Dialog Title
**Old:** "Shuffle Athletes?"
**New:** "Regenerate House-Balanced Heats?"

### Dialog Message
**Old:** "Randomly redistribute athletes between Heat 1 and Heat 2..."
**New:** "This will redistribute athletes into house-balanced heats. Each heat will contain at most one athlete from each house..."

---

## Testing Checklist

### Test Case 1: Equal Distribution
- [ ] 4 houses with 2 athletes each
- [ ] Verify 2 heats created
- [ ] Verify each heat has 4 athletes (one from each house)

### Test Case 2: Unequal Distribution
- [ ] Fritchley: 3, David: 2, Groves: 1, Stanes: 1
- [ ] Verify 3 heats created
- [ ] Verify no heat has duplicate houses

### Test Case 3: Single House
- [ ] Only Fritchley athletes (5 total)
- [ ] Verify 5 heats created
- [ ] Verify each heat has 1 athlete

### Test Case 4: Shuffle Function
- [ ] Click "Regenerate House-Balanced Heats"
- [ ] Verify athletes are redistributed
- [ ] Verify house balance is maintained
- [ ] Verify different athletes in each heat after shuffle

### Test Case 5: Validation
- [ ] Check debug logs for any duplicate house warnings
- [ ] Verify no heat contains same house twice

---

## Code Location

**File:** `lib/screens/dashboards/admin_registrations_screen.dart`

**Methods Modified:**
1. `_splitIntoHeats()` - Core heat generation algorithm
2. `_shuffleAthletes()` - House-balanced shuffle with randomization

---

## Performance Considerations

### Time Complexity
- Grouping by house: O(n)
- Finding max house size: O(h) where h = number of houses
- Distribution: O(n)
- **Total: O(n)** - Linear time complexity

### Space Complexity
- House groups map: O(n)
- Heats map: O(n)
- **Total: O(n)** - Linear space complexity

### Scalability
- Handles 100+ athletes efficiently
- No performance degradation with more houses
- Suitable for large-scale athletic meets

---

## Future Enhancements

### Potential Improvements
1. **Lane Assignment**: Assign specific lanes based on house rotation
2. **Seeding**: Place top performers in different heats
3. **Gender Balance**: Ensure gender distribution within heats
4. **Division Balance**: Consider age divisions in heat assignments

### Advanced Features
1. **Heat Preview**: Show heat composition before saving
2. **Manual Adjustments**: Allow admins to swap athletes between heats
3. **Export**: Generate printable heat sheets with house colors
4. **Analytics**: Show house distribution statistics

---

## Conclusion

The new house-balanced heat generation algorithm ensures fair, transparent, and balanced athletic competition. Every heat is guaranteed to have at most one athlete from each house, preventing any unfair advantages and maintaining the integrity of inter-house competitions.

**Key Takeaway:** House balance is now automatic, validated, and enforced at the algorithm level.
