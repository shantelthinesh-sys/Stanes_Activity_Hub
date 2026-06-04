# House-Balanced Heat Generation - Visual Guide

## 📊 Algorithm Flow Diagram

```
┌─────────────────────────────────────────────────────────────┐
│                    INPUT: All Athletes                       │
│  A-Fritchley, B-Fritchley, C-David, D-David,                │
│  E-Groves, F-Groves, G-Stanes, H-Stanes                     │
└─────────────────────────────────────────────────────────────┘
                            │
                            ▼
┌─────────────────────────────────────────────────────────────┐
│              STEP 1: Group by House                          │
│                                                              │
│  ┌──────────────┐  ┌──────────────┐                        │
│  │  Fritchley   │  │    David     │                        │
│  │  ┌───┐ ┌───┐ │  │  ┌───┐ ┌───┐ │                        │
│  │  │ A │ │ B │ │  │  │ C │ │ D │ │                        │
│  │  └───┘ └───┘ │  │  └───┘ └───┘ │                        │
│  └──────────────┘  └──────────────┘                        │
│                                                              │
│  ┌──────────────┐  ┌──────────────┐                        │
│  │   Groves     │  │    Stanes    │                        │
│  │  ┌───┐ ┌───┐ │  │  ┌───┐ ┌───┐ │                        │
│  │  │ E │ │ F │ │  │  │ G │ │ H │ │                        │
│  │  └───┘ └───┘ │  │  └───┘ └───┘ │                        │
│  └──────────────┘  └──────────────┘                        │
└─────────────────────────────────────────────────────────────┘
                            │
                            ▼
┌─────────────────────────────────────────────────────────────┐
│         STEP 2: Determine Number of Heats                    │
│                                                              │
│  Fritchley: 2 athletes                                       │
│  David:     2 athletes                                       │
│  Groves:    2 athletes                                       │
│  Stanes:    2 athletes                                       │
│                                                              │
│  Max = 2  →  Number of Heats = 2                            │
└─────────────────────────────────────────────────────────────┘
                            │
                            ▼
┌─────────────────────────────────────────────────────────────┐
│         STEP 3: Distribute Athletes                          │
│                                                              │
│  Fritchley[0] → Heat 1    (A)                               │
│  Fritchley[1] → Heat 2    (B)                               │
│                                                              │
│  David[0] → Heat 1        (C)                               │
│  David[1] → Heat 2        (D)                               │
│                                                              │
│  Groves[0] → Heat 1       (E)                               │
│  Groves[1] → Heat 2       (F)                               │
│                                                              │
│  Stanes[0] → Heat 1       (G)                               │
│  Stanes[1] → Heat 2       (H)                               │
└─────────────────────────────────────────────────────────────┘
                            │
                            ▼
┌─────────────────────────────────────────────────────────────┐
│              STEP 4: Validate Heats                          │
│                                                              │
│  Heat 1: {Fritchley, David, Groves, Stanes}                 │
│  ✅ All unique houses                                        │
│                                                              │
│  Heat 2: {Fritchley, David, Groves, Stanes}                 │
│  ✅ All unique houses                                        │
└─────────────────────────────────────────────────────────────┘
                            │
                            ▼
┌─────────────────────────────────────────────────────────────┐
│                   OUTPUT: Balanced Heats                     │
│                                                              │
│  ╔═══════════════════════════════════════════════════════╗  │
│  ║                      HEAT 1                           ║  │
│  ╠═══════════════════════════════════════════════════════╣  │
│  ║  Lane 1:  A  (Fritchley - Red)                       ║  │
│  ║  Lane 2:  C  (David - Yellow)                        ║  │
│  ║  Lane 3:  E  (Groves - Green)                        ║  │
│  ║  Lane 4:  G  (Stanes - Blue)                         ║  │
│  ╚═══════════════════════════════════════════════════════╝  │
│                                                              │
│  ╔═══════════════════════════════════════════════════════╗  │
│  ║                      HEAT 2                           ║  │
│  ╠═══════════════════════════════════════════════════════╣  │
│  ║  Lane 1:  B  (Fritchley - Red)                       ║  │
│  ║  Lane 2:  D  (David - Yellow)                        ║  │
│  ║  Lane 3:  F  (Groves - Green)                        ║  │
│  ║  Lane 4:  H  (Stanes - Blue)                         ║  │
│  ╚═══════════════════════════════════════════════════════╝  │
└─────────────────────────────────────────────────────────────┘
```

---

## 🔄 Shuffle Process

```
┌─────────────────────────────────────────────────────────────┐
│              BEFORE SHUFFLE                                  │
│                                                              │
│  Fritchley: [A, B]                                          │
│  David:     [C, D]                                          │
│  Groves:    [E, F]                                          │
│  Stanes:    [G, H]                                          │
└─────────────────────────────────────────────────────────────┘
                            │
                            ▼
┌─────────────────────────────────────────────────────────────┐
│         Shuffle Within Each House                            │
│                                                              │
│  Fritchley: [A, B]  →  [B, A]  🔀                           │
│  David:     [C, D]  →  [D, C]  🔀                           │
│  Groves:    [E, F]  →  [F, E]  🔀                           │
│  Stanes:    [G, H]  →  [H, G]  🔀                           │
└─────────────────────────────────────────────────────────────┘
                            │
                            ▼
┌─────────────────────────────────────────────────────────────┐
│              AFTER SHUFFLE                                   │
│                                                              │
│  Heat 1: B (Fritchley), D (David), F (Groves), H (Stanes)  │
│  Heat 2: A (Fritchley), C (David), E (Groves), G (Stanes)  │
│                                                              │
│  ✅ Still house-balanced!                                    │
└─────────────────────────────────────────────────────────────┘
```

---

## ⚠️ Invalid Scenarios (Prevented)

### ❌ Scenario 1: Duplicate House in Heat
```
╔═══════════════════════════════════════════════════════╗
║                   HEAT 1 (INVALID)                    ║
╠═══════════════════════════════════════════════════════╣
║  Lane 1:  A  (Fritchley - Red)                       ║
║  Lane 2:  B  (Fritchley - Red)  ← DUPLICATE!         ║
║  Lane 3:  C  (David - Yellow)                        ║
║  Lane 4:  E  (Groves - Green)                        ║
╚═══════════════════════════════════════════════════════╝

❌ REJECTED: Two athletes from Fritchley in same heat
```

### ❌ Scenario 2: Unbalanced Distribution
```
╔═══════════════════════════════════════════════════════╗
║                   HEAT 1 (INVALID)                    ║
╠═══════════════════════════════════════════════════════╣
║  Lane 1:  A  (Fritchley - Red)                       ║
║  Lane 2:  B  (Fritchley - Red)  ← DUPLICATE!         ║
║  Lane 3:  C  (Fritchley - Red)  ← DUPLICATE!         ║
╚═══════════════════════════════════════════════════════╝

╔═══════════════════════════════════════════════════════╗
║                   HEAT 2 (INVALID)                    ║
╠═══════════════════════════════════════════════════════╣
║  Lane 1:  D  (David - Yellow)                        ║
║  Lane 2:  E  (Groves - Green)                        ║
║  Lane 3:  F  (Stanes - Blue)                         ║
╚═══════════════════════════════════════════════════════╝

❌ REJECTED: Heat 1 has three Fritchley athletes
```

---

## ✅ Valid Scenarios

### Scenario 1: Equal Distribution (Perfect Balance)
```
╔═══════════════════════════════════════════════════════╗
║                      HEAT 1                           ║
╠═══════════════════════════════════════════════════════╣
║  🔴 Fritchley:  A                                     ║
║  🟡 David:      C                                     ║
║  🟢 Groves:     E                                     ║
║  🔵 Stanes:     G                                     ║
╚═══════════════════════════════════════════════════════╝

╔═══════════════════════════════════════════════════════╗
║                      HEAT 2                           ║
╠═══════════════════════════════════════════════════════╣
║  🔴 Fritchley:  B                                     ║
║  🟡 David:      D                                     ║
║  🟢 Groves:     F                                     ║
║  🔵 Stanes:     H                                     ║
╚═══════════════════════════════════════════════════════╝

✅ VALID: Each heat has one athlete from each house
```

### Scenario 2: Unequal Distribution (Still Valid)
```
Input:
  Fritchley: 3 athletes (A, B, C)
  David:     2 athletes (D, E)
  Groves:    1 athlete  (F)
  Stanes:    1 athlete  (G)

Output:

╔═══════════════════════════════════════════════════════╗
║                      HEAT 1                           ║
╠═══════════════════════════════════════════════════════╣
║  🔴 Fritchley:  A                                     ║
║  🟡 David:      D                                     ║
║  🟢 Groves:     F                                     ║
║  🔵 Stanes:     G                                     ║
╚═══════════════════════════════════════════════════════╝

╔═══════════════════════════════════════════════════════╗
║                      HEAT 2                           ║
╠═══════════════════════════════════════════════════════╣
║  🔴 Fritchley:  B                                     ║
║  🟡 David:      E                                     ║
╚═══════════════════════════════════════════════════════╝

╔═══════════════════════════════════════════════════════╗
║                      HEAT 3                           ║
╠═══════════════════════════════════════════════════════╣
║  🔴 Fritchley:  C                                     ║
╚═══════════════════════════════════════════════════════╝

✅ VALID: No heat has duplicate houses
```

---

## 📈 Performance Metrics

```
┌─────────────────────────────────────────────────────────────┐
│                  Algorithm Complexity                        │
├─────────────────────────────────────────────────────────────┤
│  Time Complexity:   O(n)  where n = number of athletes     │
│  Space Complexity:  O(n)                                    │
│  Scalability:       Linear - handles 1000+ athletes        │
└─────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────┐
│                  Execution Breakdown                         │
├─────────────────────────────────────────────────────────────┤
│  Step 1 (Grouping):      O(n)                              │
│  Step 2 (Max Finding):   O(h)  where h = number of houses  │
│  Step 3 (Distribution):  O(n)                              │
│  Step 4 (Validation):    O(n)                              │
│  ────────────────────────────────────────────────────────   │
│  Total:                  O(n)                              │
└─────────────────────────────────────────────────────────────┘
```

---

## 🎯 Key Benefits

```
┌─────────────────────────────────────────────────────────────┐
│                    FAIRNESS                                  │
│  ✅ Every house competes against all others in each heat    │
│  ✅ No house has multiple athletes in same heat             │
│  ✅ Equal opportunity for all houses                        │
└─────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────┐
│                    BALANCE                                   │
│  ✅ Heats are evenly distributed                            │
│  ✅ Prevents clustering by house                            │
│  ✅ Maintains competitive integrity                         │
└─────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────┐
│                  TRANSPARENCY                                │
│  ✅ Clear, predictable algorithm                            │
│  ✅ Easy to verify correctness                              │
│  ✅ Automated validation                                    │
└─────────────────────────────────────────────────────────────┘
```

---

## 🔍 Validation Checklist

```
Before Saving Heats:

□ No heat contains duplicate houses
□ Each house appears at most once per heat
□ Number of heats = max athletes in any house
□ All athletes are assigned to a heat
□ Heat assignments are logged

If Validation Fails:

⚠️  Display error message
⚠️  Do not save invalid heats
⚠️  Log validation failure
⚠️  Prompt admin to regenerate
```

---

## 📝 Summary

```
╔═══════════════════════════════════════════════════════════╗
║                  HOUSE-BALANCED HEATS                     ║
╠═══════════════════════════════════════════════════════════╣
║                                                           ║
║  INPUT:   Athletes grouped by house                       ║
║  PROCESS: Distribute one per house per heat               ║
║  OUTPUT:  Fair, balanced heats                            ║
║  RESULT:  No house appears twice in any heat              ║
║                                                           ║
║  ✅ Fair Competition                                      ║
║  ✅ Balanced Distribution                                 ║
║  ✅ Automated Validation                                  ║
║  ✅ O(n) Performance                                      ║
║                                                           ║
╚═══════════════════════════════════════════════════════════╝
```
