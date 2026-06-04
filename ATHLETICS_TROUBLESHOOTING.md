# Athletics Admin - Troubleshooting Guide

## Common Issues and Solutions

---

## Issue 1: "Continue To Finals" Button Won't Enable

### Symptoms
- Button remains gray/disabled
- Tooltip shows "Complete all heat performances before generating finals"
- All heats appear to have data

### Possible Causes & Solutions

#### Cause 1: Missing Timing Values
**Check**: Look for empty timing fields in Heat 1 or Heat 2
**Solution**: 
1. Scroll through Heat 1 table
2. Look for blank or "—" in Timing column
3. Enter missing timing value
4. Press Enter to save
5. Repeat for Heat 2
6. Button should enable

#### Cause 2: Null vs Empty String
**Check**: Timing field shows blank but isn't actually null
**Solution**:
1. Click in the blank timing field
2. Delete any spaces
3. Enter the correct timing value
4. Press Enter

#### Cause 3: Page Not Refreshed
**Check**: Data entered but page state not updated
**Solution**:
1. Click the "Refresh" button at top
2. Re-check all timing values
3. Button should update

#### Cause 4: Browser Cache
**Check**: Old page version cached
**Solution**:
1. Hard refresh: Ctrl+Shift+R (Windows) or Cmd+Shift+R (Mac)
2. Or clear browser cache
3. Reload page

---

## Issue 2: Finals Not Generating

### Symptoms
- Button is enabled and clicked
- Loading indicator appears
- No finals table shows up
- Error message may appear

### Possible Causes & Solutions

#### Cause 1: Network Error
**Error**: "Network error" or timeout
**Solution**:
1. Check internet connection
2. Verify Supabase is accessible
3. Try again after a moment
4. Contact IT if persists

#### Cause 2: Database Permission Error
**Error**: "Permission denied" or "RLS policy"
**Solution**:
1. Verify you're logged in as admin
2. Check user role in database
3. Contact database admin if needed

#### Cause 3: Duplicate Athletes
**Error**: "Duplicate participant found in finals"
**Solution**:
1. Check if same athlete appears in both heats
2. This shouldn't happen with proper heat generation
3. Contact technical support
4. May need to regenerate heats

#### Cause 4: Invalid Data
**Error**: "Invalid timing value" or similar
**Solution**:
1. Check all timing values are numbers
2. Remove any text or special characters
3. Use format: 12.5 (not 12.5s or 12.50)
4. Re-enter invalid values

---

## Issue 3: House Column Not Showing

### Symptoms
- House column missing from registrations table
- Only seeing Name, Gender, Division, Event

### Possible Causes & Solutions

#### Cause 1: Wrong Screen
**Check**: Are you on the correct screen?
**Solution**:
1. Verify you're on "Faculty Athletics Registrations" screen
2. Not "Admin Athletics Registrations" screen
3. Navigate to correct screen

#### Cause 2: Code Not Deployed
**Check**: Latest code version not deployed
**Solution**:
1. Check deployment status
2. Verify latest version is live
3. Hard refresh browser
4. Contact deployment team

#### Cause 3: Browser Cache
**Check**: Old version cached
**Solution**:
1. Clear browser cache
2. Hard refresh: Ctrl+Shift+R
3. Close and reopen browser

---

## Issue 4: House Filter Still Showing

### Symptoms
- House dropdown filter visible at top
- Should only see Category and Division filters

### Possible Causes & Solutions

#### Cause 1: Code Not Updated
**Check**: Old code version running
**Solution**:
1. Verify deployment completed
2. Check git commit history
3. Redeploy if needed

#### Cause 2: Browser Cache
**Check**: Cached old version
**Solution**:
1. Hard refresh browser
2. Clear cache
3. Restart browser

---

## Issue 5: Finals Table Shows Wrong Data

### Symptoms
- Wrong athletes in finals
- Not top 2 from each heat
- Missing expected finalists

### Possible Causes & Solutions

#### Cause 1: Timing Values Changed
**Check**: Heat timings modified after finals generated
**Solution**:
1. Finals are based on timing at generation time
2. If heat timings changed, regenerate finals
3. Click "Continue To Finals" again
4. Confirm overwrite

#### Cause 2: Sorting Error
**Check**: Athletes not sorted correctly
**Solution**:
1. Verify timing values are numbers
2. Check for typos (12.5 vs 125)
3. Regenerate finals after fixing

#### Cause 3: Old Finals Data
**Check**: Viewing old finals from previous generation
**Solution**:
1. Click "Refresh" button
2. Verify event and division selected
3. Check created_at timestamp in database

---

## Issue 6: Cannot Enter Finals Performance

### Symptoms
- Finals performance field not editable
- Clicking field does nothing
- Cannot type in field

### Possible Causes & Solutions

#### Cause 1: Not Admin User
**Check**: User role permissions
**Solution**:
1. Verify logged in as admin
2. Faculty may have read-only access
3. Contact admin for access

#### Cause 2: Field Disabled
**Check**: Field appears grayed out
**Solution**:
1. Check if event is locked
2. Verify finals were generated
3. Refresh page

#### Cause 3: Browser Issue
**Check**: JavaScript error in console
**Solution**:
1. Open browser console (F12)
2. Check for errors
3. Refresh page
4. Try different browser

---

## Issue 7: Data Not Saving

### Symptoms
- Enter finals performance
- Press Enter
- Value disappears or reverts

### Possible Causes & Solutions

#### Cause 1: Network Error
**Check**: Save request failing
**Solution**:
1. Check internet connection
2. Look for error message
3. Try again
4. Contact IT if persists

#### Cause 2: Invalid Format
**Check**: Value format incorrect
**Solution**:
1. Use numbers only: 12.5
2. Don't use: 12.5s, 12.50, 12,5
3. Use decimal point, not comma
4. Re-enter correctly

#### Cause 3: Database Error
**Check**: Database constraint violation
**Solution**:
1. Check browser console for errors
2. Verify database connection
3. Contact database admin

---

## Issue 8: Duplicate Athletes in Finals

### Symptoms
- Same athlete appears twice in finals
- Should only appear once

### Possible Causes & Solutions

#### Cause 1: Data Corruption
**Check**: Same registration_id in multiple heats
**Solution**:
1. This should be prevented by validation
2. Contact technical support immediately
3. Do not proceed with event
4. May need to regenerate heats

#### Cause 2: Manual Database Edit
**Check**: Someone edited database directly
**Solution**:
1. Never edit athletics_finals table directly
2. Always use application interface
3. Delete duplicate records
4. Regenerate finals properly

---

## Issue 9: Missing Gender or Division in Finals

### Symptoms
- Gender column shows "—"
- Division column shows "—"
- Other data present

### Possible Causes & Solutions

#### Cause 1: Database Migration Not Run
**Check**: New columns not added to heats table
**Solution**:
1. Run migration: `update_athletics_heats_add_gender_division.sql`
2. Verify columns exist in athletics_heats
3. Regenerate heats
4. Regenerate finals

#### Cause 2: Old Heat Data
**Check**: Heats generated before migration
**Solution**:
1. Delete existing heats
2. Run migration
3. Regenerate heats (will include gender/division)
4. Generate finals

---

## Issue 10: Button Enabled But Shouldn't Be

### Symptoms
- Button is blue/enabled
- Not all heats have timing
- Clicking causes error

### Possible Causes & Solutions

#### Cause 1: Logic Error
**Check**: Validation logic not working
**Solution**:
1. This is a bug - report immediately
2. Do not click button
3. Ensure all timings entered
4. Contact technical support

#### Cause 2: State Not Updated
**Check**: Page state out of sync
**Solution**:
1. Click "Refresh" button
2. Re-check all timing values
3. Button state should update

---

## Database Queries for Troubleshooting

### Check Heat Data
```sql
SELECT 
  heat_number,
  lane,
  full_name,
  house,
  gender,
  division,
  timing
FROM athletics_heats
WHERE event_name = 'YOUR_EVENT'
  AND division = 'YOUR_DIVISION'
ORDER BY heat_number, lane;
```

### Check Finals Data
```sql
SELECT 
  lane,
  full_name,
  house,
  gender,
  division,
  heat_qualified_from,
  heat_performance,
  timing as finals_performance
FROM athletics_finals
WHERE event_name = 'YOUR_EVENT'
  AND division = 'YOUR_DIVISION'
ORDER BY lane;
```

### Check for Duplicates
```sql
SELECT 
  registration_id,
  COUNT(*) as count
FROM athletics_finals
WHERE event_name = 'YOUR_EVENT'
  AND division = 'YOUR_DIVISION'
GROUP BY registration_id
HAVING COUNT(*) > 1;
```

### Check Missing Timings
```sql
SELECT 
  heat_number,
  lane,
  full_name,
  timing
FROM athletics_heats
WHERE event_name = 'YOUR_EVENT'
  AND division = 'YOUR_DIVISION'
  AND timing IS NULL;
```

---

## Emergency Procedures

### If Event Cannot Proceed

1. **Document the Issue**
   - Take screenshots
   - Note error messages
   - Record what was attempted

2. **Fallback to Manual**
   - Use printed heat sheets
   - Record results on paper
   - Enter data later when system fixed

3. **Contact Support**
   - Provide screenshots
   - Describe steps taken
   - Share error messages
   - Include event and division details

4. **Preserve Data**
   - Do not delete anything
   - Do not regenerate heats/finals
   - Wait for technical support

---

## Prevention Tips

1. **Test Before Event Day**
   - Generate test heats
   - Enter test timings
   - Generate test finals
   - Verify everything works

2. **Have Backup Plan**
   - Print heat sheets
   - Have paper forms ready
   - Know manual process

3. **Train Multiple Admins**
   - Don't rely on one person
   - Have backup admin trained
   - Share quick guide

4. **Check System Status**
   - Verify internet connection
   - Test database access
   - Confirm user permissions

5. **Keep Documentation Handy**
   - Print quick guide
   - Bookmark troubleshooting guide
   - Have support contact info

---

## Getting Help

### Self-Service
1. Check this troubleshooting guide
2. Review quick guide
3. Check workflow diagram
4. Try refresh/reload

### Technical Support
- **Email**: [support email]
- **Phone**: [support phone]
- **Hours**: [support hours]

### What to Include in Support Request
1. Screenshot of issue
2. Error message (exact text)
3. Event name and division
4. Steps you've tried
5. Your user role
6. Browser and version

---

## Quick Reference

### Button Won't Enable
→ Check all heats have timing → Refresh page

### Finals Won't Generate
→ Check network → Verify permissions → Try again

### Wrong Athletes in Finals
→ Regenerate finals → Verify heat timings

### Cannot Edit Finals
→ Check admin role → Refresh page

### Data Not Saving
→ Check format → Check network → Try again

### House Column Missing
→ Check screen → Clear cache → Redeploy

---

## Version History

- v1.0 - Initial troubleshooting guide
- Date: [Current Date]
- Author: Development Team
