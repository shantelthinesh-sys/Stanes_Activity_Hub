# Athletics Event Registration Module - Integration Guide

## Overview
This is a complete Flutter Athletics Event Registration Module for "Stanes Activity Hub" using Flutter + Supabase. The module includes student registration, admin management, and faculty view-only access.

## Project Structure

```
lib/
├── models/
│   └── athletics_model.dart          # Data models and enums
├── services/
│   └── athletics_service.dart        # Supabase service layer
├── screens/
│   └── athletics/
│       ├── athletics_module_screen.dart          # Main hub
│       ├── athletics_registration_screen.dart    # Student registration
│       ├── admin_athletics_screen.dart          # Admin dashboard
│       └── faculty_athletics_view_screen.dart   # Faculty read-only view
└── widgets/
    └── athletics_widgets.dart       # Reusable UI components
```

## Features

### 1. Student Registration
- Full name input
- Date of birth picker with age calculation
- Division eligibility validation (based on DOB and year 2026)
- Gender selection (Male/Female)
- House selection with color indicators
- Event categorization (Track, Field, Relay)
- Event slot availability checking (max 2 per house per division)
- Real-time validation and error messages
- Success confirmation with navigation

### 2. Admin Dashboard
- View all registrations
- Edit registrations
- Delete registrations
- Filter by:
  - Event
  - Division
  - House
  - Gender
- Statistics cards showing:
  - Total registrations
  - Number of divisions
  - Number of events

### 3. Faculty View
- Read-only access to all registrations
- View mode for list display
- Statistics view for breakdown analysis
- Same filtering options as admin (but no edit/delete)
- Event-wise, division-wise, and house-wise statistics

## Database Setup

### 1. Create Supabase Table
Run the SQL from `supabase_athletics.sql`:

```sql
CREATE TABLE athletics_registrations (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  full_name VARCHAR(255) NOT NULL,
  date_of_birth DATE NOT NULL,
  division VARCHAR(20) NOT NULL,
  gender VARCHAR(20) NOT NULL,
  house VARCHAR(50) NOT NULL,
  event_name VARCHAR(100) NOT NULL,
  role VARCHAR(50) DEFAULT 'Runner',
  status VARCHAR(20) DEFAULT 'registered',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  created_by UUID REFERENCES auth.users(id),
  updated_by UUID REFERENCES auth.users(id)
);
```

### 2. Enable Row Level Security (RLS)
The SQL file includes RLS policies:
- Students can view their own registrations
- Faculty and admins can view all
- Only admins can insert/update/delete

## Integration Steps

### Step 1: Add Files to Your Project
Copy the following files to your project:
1. `lib/models/athletics_model.dart`
2. `lib/services/athletics_service.dart`
3. `lib/screens/athletics/athletics_module_screen.dart`
4. `lib/screens/athletics/athletics_registration_screen.dart`
5. `lib/screens/athletics/admin_athletics_screen.dart`
6. `lib/screens/athletics/faculty_athletics_view_screen.dart`
7. `lib/widgets/athletics_widgets.dart`

### Step 2: Navigation Integration
Add to your main dashboard/navigation:

```dart
// In your sports screen or dashboard
GestureDetector(
  onTap: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const AthleticsModuleScreen(
          userRole: 'student', // or 'admin', 'faculty'
        ),
      ),
    );
  },
  child: const AthleticsLaunchCard(
    title: 'Track & Field Athletics',
    description: 'Register for Top Inter House Athletic Meet 2026-27',
    icon: Icons.sports_gymnastics,
  ),
)
```

### Step 3: Supabase Configuration
1. Log in to Supabase dashboard
2. Go to your project
3. Navigate to SQL Editor
4. Paste the entire content of `supabase_athletics.sql`
5. Execute the script
6. Verify the table and indexes are created

### Step 4: Update pubspec.yaml (if needed)
Ensure these dependencies are included:
```yaml
dependencies:
  flutter:
    sdk: flutter
  supabase_flutter: ^1.10.0
  google_fonts: ^5.1.0
  intl: ^0.19.0
```

## Division Eligibility Logic

The division eligibility is automatically calculated based on:
- Date of Birth
- Current Year: 2026

**Age Calculation:**
```
Age = Current Year (2026) - Birth Year
If (current month < birth month) or (current month == birth month and current day < birth day):
    Age -= 1
```

**Division Ranges:**
- Under 11: 0-11 years
- Under 14: 11-14 years
- Under 17: 14-17 years
- Under 19: 17-19 years

## Event Slot Limitation Logic

**Business Rule:** Maximum 2 students per house per division per event

**Query Logic:**
```
SELECT COUNT(*) FROM athletics_registrations
WHERE event_name = ? 
  AND division = ? 
  AND house = ? 
  AND status = 'registered'

If count >= 2: BLOCK registration
Else: ALLOW registration
```

## Theme Integration

The module uses your existing theme:
- **Primary Color:** #003087 (Pepsi Dark Blue)
- **Accent Color:** #FFD700 (Yellow)
- **Font:** Google Fonts - Poppins
- **Material Design:** Version 3

## API Reference

### AthleticsService Methods

```dart
// Register a student
Future<AthleticsRegistration?> registerStudent(
  AthleticsRegistration registration
)

// Check slot availability
Future<bool> checkEventSlotAvailability({
  required String eventName,
  required String division,
  required String house,
})

// Get registration count
Future<int> getEventRegistrationCount({
  required String eventName,
  required String division,
  required String house,
})

// Get all registrations
Future<List<AthleticsRegistration>> getAllRegistrations()

// Filter registrations
Future<List<AthleticsRegistration>> filterRegistrations({
  String? eventName,
  String? division,
  String? house,
  String? gender,
})

// Update registration (admin)
Future<AthleticsRegistration?> updateRegistration(
  String id,
  AthleticsRegistration registration,
)

// Delete registration (admin)
Future<bool> deleteRegistration(String id)

// Get statistics
Future<Map<String, int>> getEventStatistics(String eventName)
```

## Models

### AthleticsRegistration
```dart
AthleticsRegistration(
  id: String?,
  fullName: String,
  dateOfBirth: DateTime,
  division: String,
  gender: String,
  house: String,
  eventName: String,
  role: String = 'Runner',
  status: String = 'registered',
  createdAt: DateTime?,
  updatedAt: DateTime?,
  createdBy: String?,
)
```

### AthleticsDivision
```dart
AthleticsDivision(
  name: String,
  minAge: int,
  maxAge: int,
)

// Static list available:
AthleticsDivision.divisions
```

### House
```dart
House(
  name: String,
  color: String,
)

// Predefined houses:
- Fritchley (Red)
- David (Yellow)
- Groves (Green)
- Stanes (Blue)
```

### AthleticEvent
```dart
AthleticEvent(
  name: String,
  category: String, // 'Track', 'Field', or 'Relay'
)

// Get events by category:
AthleticEvent.getEventsByCategory(String category)
```

## Customization

### Add More Events
Edit `athletics_model.dart` - `AthleticEvent.events`:
```dart
static const List<AthleticEvent> events = [
  AthleticEvent(name: 'Your Event', category: 'Category'),
];
```

### Change Division Age Ranges
Edit `athletics_model.dart` - `AthleticsDivision.divisions`:
```dart
AthleticsDivision(
  name: 'Your Division',
  minAge: 0,
  maxAge: 20,
)
```

### Add More Houses
Edit `athletics_model.dart` - `House.houses`:
```dart
House(name: 'Your House', color: 'Your Color'),
```

### Modify Slot Limit
Edit `athletics_service.dart` - `checkEventSlotAvailability()`:
```dart
return (response as List).length < 3; // Change 2 to any number
```

## Error Handling

The module handles:
1. ✅ Division eligibility validation
2. ✅ Event slot availability checking
3. ✅ Duplicate registration prevention
4. ✅ Network errors
5. ✅ Supabase authentication errors
6. ✅ Form validation errors

## Testing Checklist

- [ ] Student registration form displays correctly
- [ ] Date picker works and calculates age properly
- [ ] Division eligibility validation works
- [ ] Event slot limitation is enforced
- [ ] Registration is saved to Supabase
- [ ] Success snackbar appears
- [ ] Navigation back on success
- [ ] Admin can view all registrations
- [ ] Admin can edit registrations
- [ ] Admin can delete registrations
- [ ] Filters work correctly
- [ ] Faculty can view registrations
- [ ] Faculty cannot edit/delete
- [ ] Statistics display correctly
- [ ] RLS policies are enforced

## Performance Optimization

- ✅ Indexed queries on event, division, house
- ✅ Efficient filtering on the client side
- ✅ Minimal database calls
- ✅ Lazy loading of registrations
- ✅ Optimistic UI updates

## Future Enhancements

1. Export registrations to CSV/PDF
2. Email confirmations for registrations
3. SMS notifications
4. Real-time sync with WebSockets
5. Batch registration import
6. Event results tracking
7. Medal calculations
8. Photo gallery for events
9. Leaderboards
10. QR code based check-in

## Troubleshooting

### Registrations not saving
- Check Supabase connection
- Verify RLS policies
- Check table exists with correct schema

### Division eligibility error not showing
- Ensure DOB is set before division selection
- Check date calculation logic in `AthleticsDivision.isEligible()`

### Filters not working
- Verify table column names match model properties
- Check filter values are exact matches

### Admin features not showing
- Verify userRole parameter is 'admin'
- Check RLS policies allow admin access

## Support & Maintenance

For issues or enhancements:
1. Check the troubleshooting section
2. Review error messages in logs
3. Verify Supabase table structure
4. Test with sample data

## License
This module is part of Stanes Activity Hub
