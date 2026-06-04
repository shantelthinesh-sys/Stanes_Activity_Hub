# Athletics Admin Quick Reference Guide

## Continue To Finals Feature

### When to Use
After all athletes in both Heat 1 and Heat 2 have completed their performances and you've entered their timings.

### How It Works

#### Step 1: Enter Heat Performances
1. Navigate to Event Management Screen
2. Select Event and Division
3. Click "Generate Heats + Finals" if not already done
4. Enter timing for each athlete in Heat 1
5. Enter timing for each athlete in Heat 2

#### Step 2: Continue To Finals
1. Once ALL athletes have timings entered, the "Continue To Finals" button becomes enabled
2. Click "Continue To Finals"
3. System automatically:
   - Sorts Heat 1 by performance (best to worst)
   - Sorts Heat 2 by performance (best to worst)
   - Selects top 2 from Heat 1
   - Selects top 2 from Heat 2
   - Creates Finals with 4 finalists
   - Assigns lanes 1-4

#### Step 3: Enter Finals Performances
1. Finals table appears below heats
2. Shows:
   - Lane number
   - Athlete name
   - House
   - Gender
   - Division
   - Which heat they qualified from
   - Their heat performance
   - Empty field for finals performance
3. Enter finals timing for each finalist
4. Press Enter to save

### Button States

#### Disabled (Gray)
- **Reason**: Not all heat performances entered
- **Tooltip**: "Complete all heat performances before generating finals"
- **Action**: Enter missing timings in heats

#### Enabled (Blue)
- **Reason**: All heat performances entered
- **Tooltip**: "Generate finals from heat results"
- **Action**: Click to generate finals

### Qualification Rules

#### Running Events (100m, 200m, 400m, etc.)
- **Rule**: Lower time is better
- **Example**:
  ```
  Heat 1: 12.1s, 12.5s, 13.0s → Top 2: 12.1s, 12.5s
  Heat 2: 11.9s, 12.2s, 12.8s → Top 2: 11.9s, 12.2s
  Finals: 12.1s, 12.5s, 11.9s, 12.2s (4 finalists)
  ```

#### Field Events (Long Jump, Shot Put, etc.)
- **Rule**: Higher distance/measurement is better
- **Note**: Currently uses same logic as running events. Will be updated.

### Important Notes

1. **All Performances Required**: You must enter timing for EVERY athlete in BOTH heats before the button enables.

2. **No Duplicates**: System prevents the same athlete from appearing twice in finals.

3. **Automatic Selection**: You don't choose who goes to finals - system automatically selects top 2 from each heat.

4. **Cannot Undo**: Once finals are generated, you can regenerate by clicking the button again (it will overwrite existing finals).

5. **Save Automatically**: Finals performances save when you press Enter in the field.

### Troubleshooting

#### Button Won't Enable
- Check if all athletes in Heat 1 have timings
- Check if all athletes in Heat 2 have timings
- Look for empty timing fields (shown as blank or "—")

#### Error: "Complete all heat performances"
- At least one athlete is missing a timing
- Go through each heat and fill in all timing fields

#### Error: "Duplicate participant found"
- System detected same athlete in both heats
- Contact technical support

#### Finals Not Showing
- Click "Refresh" button
- Check if event and division are selected
- Verify finals were generated successfully

### Workflow Summary

```
1. Generate Heats
   ↓
2. Enter Heat 1 Timings (all athletes)
   ↓
3. Enter Heat 2 Timings (all athletes)
   ↓
4. Click "Continue To Finals" (now enabled)
   ↓
5. System generates finals automatically
   ↓
6. Enter Finals Timings
   ↓
7. Results saved
```

### Tips

- **Enter timings as you go**: Don't wait until all heats are complete. Enter timings immediately after each heat finishes.

- **Double-check entries**: Once you click "Continue To Finals", the top 2 from each heat are locked in.

- **Use decimal points**: Enter timings like "12.5" not "12.50" or "12.5s"

- **Print heat sheets first**: Print heat sheets before the event so you have paper forms to record timings.

### Contact Support

If you encounter issues:
1. Take a screenshot of the error
2. Note which event and division
3. Note how many athletes have timings entered
4. Contact technical support with this information
