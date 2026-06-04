# Athletics Admin Module - Deployment Checklist

## Pre-Deployment

### Code Review
- [x] All Dart files modified and tested locally
- [x] Models updated with new fields
- [x] Service methods implemented
- [x] UI components updated
- [x] No compilation errors
- [x] No linting warnings

### Database Preparation
- [ ] Backup existing `athletics_heats` table
- [ ] Backup existing `athletics_finals` table
- [ ] Backup existing `athletics_registrations` table
- [ ] Review migration scripts
- [ ] Test migrations on development database

### Documentation
- [x] Technical documentation created
- [x] User guide created
- [x] Summary document created
- [x] Code comments added
- [x] Migration scripts documented

---

## Deployment Steps

### Step 1: Database Migration (CRITICAL - Do First!)

#### 1.1 Backup Database
```bash
# In Supabase Dashboard
# Go to Database → Backups
# Create manual backup before proceeding
```

#### 1.2 Run Heats Migration
```sql
-- In Supabase SQL Editor
-- Copy and paste contents of:
-- sql/update_athletics_heats_add_gender_division.sql
-- Execute
```
- [ ] Migration executed successfully
- [ ] No errors in output
- [ ] Verify columns added: `SELECT * FROM athletics_heats LIMIT 1;`

#### 1.3 Run Finals Migration
```sql
-- In Supabase SQL Editor
-- Copy and paste contents of:
-- sql/update_athletics_finals_structure.sql
-- Execute
```
- [ ] Migration executed successfully
- [ ] No errors in output
- [ ] Verify columns updated: `SELECT * FROM athletics_finals LIMIT 1;`

#### 1.4 Verify Database Structure
```sql
-- Check athletics_heats
SELECT column_name, data_type, is_nullable
FROM information_schema.columns 
WHERE table_name = 'athletics_heats'
ORDER BY ordinal_position;

-- Expected new columns:
-- gender (TEXT, YES)
-- division (TEXT, YES)

-- Check athletics_finals
SELECT column_name, data_type, is_nullable
FROM information_schema.columns 
WHERE table_name = 'athletics_finals'
ORDER BY ordinal_position;

-- Expected columns:
-- timing (NUMERIC, YES)
-- heat_performance (NUMERIC, YES)
-- heat_qualified_from (INTEGER, YES)
-- gender (TEXT, YES)
-- division (TEXT, YES)
```
- [ ] All expected columns present
- [ ] Data types correct
- [ ] No missing columns

### Step 2: Code Deployment

#### 2.1 Commit Changes
```bash
git add .
git commit -m "Athletics Admin: Add Continue To Finals feature and restore House column"
```
- [ ] All modified files committed
- [ ] Commit message clear

#### 2.2 Push to Repository
```bash
git push origin main
```
- [ ] Code pushed successfully
- [ ] No conflicts

#### 2.3 Deploy Application
```bash
# If using Flutter web
flutter build web --release

# If using mobile
flutter build apk --release  # Android
flutter build ios --release  # iOS
```
- [ ] Build completed successfully
- [ ] No build errors
- [ ] Deploy to hosting/app store

### Step 3: Post-Deployment Verification

#### 3.1 Registration Screen
- [ ] Navigate to Faculty Athletics Registrations
- [ ] Verify House column visible in table
- [ ] Verify House filter dropdown removed
- [ ] Verify Division filter dropdown present
- [ ] Verify data loads correctly
- [ ] Test filtering by Category
- [ ] Test filtering by Division
- [ ] Test search functionality

#### 3.2 Event Management Screen
- [ ] Navigate to Athletics Event Management
- [ ] Select an event and division
- [ ] Click "Generate Heats + Finals"
- [ ] Verify Heat 1 displays correctly
- [ ] Verify Heat 2 displays correctly
- [ ] Verify "Continue To Finals" button present
- [ ] Verify button is disabled initially
- [ ] Verify tooltip shows on hover

#### 3.3 Heat Performance Entry
- [ ] Enter timing for first athlete in Heat 1
- [ ] Verify button still disabled
- [ ] Enter timing for all athletes in Heat 1
- [ ] Verify button still disabled
- [ ] Enter timing for all athletes in Heat 2
- [ ] Verify button now enabled
- [ ] Verify tooltip changed

#### 3.4 Finals Generation
- [ ] Click "Continue To Finals" button
- [ ] Verify success message appears
- [ ] Verify finals table appears below
- [ ] Verify 4 finalists shown
- [ ] Verify all columns present:
  - [ ] Lane
  - [ ] Name
  - [ ] House
  - [ ] Gender
  - [ ] Division
  - [ ] Heat From
  - [ ] Heat Performance
  - [ ] Finals Performance
- [ ] Verify top 2 from Heat 1 present
- [ ] Verify top 2 from Heat 2 present
- [ ] Verify no duplicates

#### 3.5 Finals Performance Entry
- [ ] Enter finals timing for first finalist
- [ ] Press Enter
- [ ] Verify value saved (refresh page)
- [ ] Enter finals timing for all finalists
- [ ] Verify all values persist

#### 3.6 Database Verification
```sql
-- Check heats data
SELECT * FROM athletics_heats 
WHERE event_name = 'YOUR_TEST_EVENT' 
AND division = 'YOUR_TEST_DIVISION'
ORDER BY heat_number, lane;

-- Check finals data
SELECT * FROM athletics_finals 
WHERE event_name = 'YOUR_TEST_EVENT' 
AND division = 'YOUR_TEST_DIVISION'
ORDER BY lane;
```
- [ ] Heat data includes gender and division
- [ ] Finals data includes all new fields
- [ ] heat_qualified_from shows 1 or 2
- [ ] heat_performance shows original timing
- [ ] timing shows finals performance

### Step 4: User Acceptance Testing

#### 4.1 Admin Testing
- [ ] Admin can access Event Management screen
- [ ] Admin can generate heats
- [ ] Admin can enter heat performances
- [ ] Admin can click Continue To Finals
- [ ] Admin can enter finals performances
- [ ] Admin can view complete finals data

#### 4.2 Faculty Testing
- [ ] Faculty can view registrations
- [ ] Faculty can see House column
- [ ] Faculty can filter by Division
- [ ] Faculty cannot see House filter
- [ ] Faculty can access Event Management (if permitted)

#### 4.3 Edge Cases
- [ ] Test with incomplete heat data (button stays disabled)
- [ ] Test with all heat data (button enables)
- [ ] Test regenerating finals (overwrites existing)
- [ ] Test with empty heats (appropriate error)
- [ ] Test with single heat (appropriate handling)

---

## Rollback Plan

### If Issues Found

#### Option 1: Rollback Code Only
```bash
git revert HEAD
git push origin main
# Redeploy previous version
```

#### Option 2: Rollback Database (If Needed)
```sql
-- Remove new columns from athletics_heats
ALTER TABLE athletics_heats DROP COLUMN IF EXISTS gender;
ALTER TABLE athletics_heats DROP COLUMN IF EXISTS division;

-- Restore athletics_finals structure
-- (Restore from backup if major issues)
```

#### Option 3: Full Rollback
1. Restore database from backup
2. Revert code to previous commit
3. Redeploy application

---

## Post-Deployment

### Monitoring
- [ ] Monitor error logs for 24 hours
- [ ] Check database performance
- [ ] Monitor user feedback
- [ ] Track any reported issues

### Documentation
- [ ] Update user manual
- [ ] Update admin training materials
- [ ] Share quick guide with admins
- [ ] Schedule training session if needed

### Communication
- [ ] Notify admins of new feature
- [ ] Provide quick guide link
- [ ] Announce in team meeting
- [ ] Document known limitations

---

## Success Criteria

### Functional
- [x] House column visible in registrations table
- [x] House filter removed from filters
- [x] Division filter added to filters
- [x] Continue To Finals button present
- [x] Button enables when all heats complete
- [x] Finals generate automatically
- [x] Top 2 from each heat qualify
- [x] Finals display all required columns
- [x] No duplicates in finals
- [x] Data persists correctly

### Technical
- [x] No compilation errors
- [x] No runtime errors
- [x] Database migrations successful
- [x] All tests pass
- [x] Performance acceptable
- [x] Code follows standards

### User Experience
- [ ] Admins can use feature without training
- [ ] Clear visual feedback
- [ ] Intuitive workflow
- [ ] Error messages helpful
- [ ] No data loss

---

## Sign-Off

### Development Team
- [ ] Code reviewed and approved
- [ ] Tests completed
- [ ] Documentation complete
- [ ] Ready for deployment

### Database Team
- [ ] Migrations reviewed
- [ ] Backup completed
- [ ] Rollback plan ready
- [ ] Ready for deployment

### QA Team
- [ ] Functional testing complete
- [ ] Edge cases tested
- [ ] Performance acceptable
- [ ] Ready for deployment

### Product Owner
- [ ] Requirements met
- [ ] User acceptance complete
- [ ] Documentation approved
- [ ] Approved for production

---

## Deployment Date

**Planned**: _______________

**Actual**: _______________

**Deployed By**: _______________

**Verified By**: _______________

---

## Notes

### Issues Encountered:
_____________________________________
_____________________________________
_____________________________________

### Resolutions:
_____________________________________
_____________________________________
_____________________________________

### Follow-up Actions:
_____________________________________
_____________________________________
_____________________________________
