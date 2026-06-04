# Athletics Module - Quick Reference & Examples

## Quick Start - 3 Steps

### Step 1: Import the Module
```dart
import 'lib/screens/athletics/athletics_module_screen.dart';
```

### Step 2: Add Navigation Button
```dart
ElevatedButton(
  onPressed: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const AthleticsModuleScreen(
          userRole: 'student', // Change based on user role
        ),
      ),
    );
  },
  child: const Text('Register for Athletics'),
)
```

### Step 3: Run Database Setup
Execute `supabase_athletics.sql` in your Supabase SQL Editor

---

## Usage Examples

### For Students
```dart
// Navigate to registration screen
Navigator.push(
  context,
  MaterialPageRoute(
    builder: (context) => const AthleticsRegistrationScreen(),
  ),
);
```

### For Admin
```dart
// Show admin dashboard
Navigator.push(
  context,
  MaterialPageRoute(
    builder: (context) => const AthleticsModuleScreen(
      userRole: 'admin',
    ),
  ),
);
```

### For Faculty
```dart
// Show faculty view (read-only)
Navigator.push(
  context,
  MaterialPageRoute(
    builder: (context) => const AthleticsModuleScreen(
      userRole: 'faculty',
    ),
  ),
);
```

---

## Service Layer Usage

### Register a Student
```dart
final athleticsService = AthleticsService();

final registration = AthleticsRegistration(
  fullName: 'John Doe',
  dateOfBirth: DateTime(2010, 5, 15),
  division: 'Under 14',
  gender: 'Male',
  house: 'Fritchley',
  eventName: '100 mts',
);

try {
  final result = await athleticsService.registerStudent(registration);
  print('Registration successful: ${result?.id}');
} catch (e) {
  print('Error: $e');
}
```

### Check Slot Availability
```dart
final isAvailable = await athleticsService.checkEventSlotAvailability(
  eventName: '100 mts',
  division: 'Under 14',
  house: 'Fritchley',
);

if (isAvailable) {
  // Allow registration
} else {
  // Show "Slots Already Filled" message
}
```

### Filter Registrations
```dart
final registrations = await athleticsService.filterRegistrations(
  eventName: '100 mts',
  division: 'Under 14',
  house: 'Fritchley',
  gender: 'Male',
);

// Use filtered registrations
```

### Get Event Statistics
```dart
final stats = await athleticsService.getEventStatistics('100 mts');

for (final entry in stats.entries) {
  print('${entry.key}: ${entry.value} students');
}
// Output:
// Under 14-Fritchley: 2 students
// Under 14-David: 1 student
```

---

## Data Models

### Creating Registration Object
```dart
final registration = AthleticsRegistration(
  fullName: 'Aarav Sharma',
  dateOfBirth: DateTime(2010, 3, 20),
  division: 'Under 14',
  gender: 'Male',
  house: 'Stanes',
  eventName: 'Long Jump',
  role: 'Athlete',
  status: 'registered',
);

// Convert to Supabase format
final mapData = registration.toMap();
```

### Working with Divisions
```dart
// Get all available divisions
final divisions = AthleticsDivision.divisions;

// Check eligibility
final division = AthleticsDivision.fromString('Under 14');
final isEligible = division?.isEligible(DateTime(2010, 5, 15));

// Age-based eligibility
for (final div in AthleticsDivision.divisions) {
  if (div.isEligible(DateTime(2012, 3, 10))) {
    print('Eligible for: ${div.name}');
  }
}
```

### Working with Events
```dart
// Get all track events
final trackEvents = AthleticEvent.getEventsByCategory('Track');

// Get all field events
final fieldEvents = AthleticEvent.getEventsByCategory('Field');

// Get all relay events
final relayEvents = AthleticEvent.getEventsByCategory('Relay');

// Find specific event
final event = AthleticEvent.fromString('100 mts');
```

### Working with Houses
```dart
// Get all houses
final houses = House.houses;

// Find house by name
final house = House.fromString('Fritchley');

// Display with color
Text('${house?.name} (${house?.color})')
```

---

## UI Components

### Custom Text Field
```dart
CustomTextField(
  label: 'Full Name',
  hintText: 'Enter your name',
  controller: nameController,
  keyboardType: TextInputType.name,
  validator: (value) {
    if (value?.isEmpty ?? true) {
      return 'Name is required';
    }
    return null;
  },
)
```

### Custom Dropdown
```dart
CustomDropdown<String>(
  label: 'Division',
  value: selectedDivision,
  items: AthleticsDivision.divisions
      .map((d) => DropdownMenuItem(
        value: d.name,
        child: Text(d.name),
      ))
      .toList(),
  onChanged: (value) {
    setState(() => selectedDivision = value);
  },
  validator: (value) {
    if (value == null) return 'Select a division';
    return null;
  },
)
```

### Date Picker
```dart
CustomDatePicker(
  label: 'Date of Birth',
  selectedDate: dateOfBirth,
  onDateChanged: (date) {
    setState(() => dateOfBirth = date);
  },
  validator: (value) {
    if (value == null) return 'Date is required';
    return null;
  },
)
```

### Info Card
```dart
InfoCard(
  title: 'Total Registrations',
  value: '45',
  icon: Icons.people,
  backgroundColor: Colors.blue.withOpacity(0.1),
)
```

### Registration Summary Card
```dart
RegistrationSummaryCard(
  studentName: 'Aarav Sharma',
  division: 'Under 14',
  house: 'Stanes',
  event: '100 mts',
  gender: 'Male',
  isEditable: true,
  onEdit: () { /* Edit logic */ },
  onDelete: () { /* Delete logic */ },
)
```

---

## Common Patterns

### Form Validation Pattern
```dart
if (!_formKey.currentState!.validate()) {
  return;
}

// All validations passed
// Proceed with submission
```

### Loading State Pattern
```dart
// Show loading
setState(() => _isLoading = true);

try {
  // Perform async operation
  await athleticsService.registerStudent(registration);
  
  // Show success
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(content: Text('Success!')),
  );
} catch (e) {
  // Show error
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text('Error: $e')),
  );
} finally {
  // Hide loading
  setState(() => _isLoading = false);
}
```

### Filter Application Pattern
```dart
void _applyFilters() {
  _filteredRegistrations = _registrations.where((reg) {
    if (_selectedEventFilter != null && 
        reg.eventName != _selectedEventFilter) {
      return false;
    }
    if (_selectedDivisionFilter != null && 
        reg.division != _selectedDivisionFilter) {
      return false;
    }
    return true;
  }).toList();
  
  setState(() {});
}
```

---

## Common Errors & Solutions

### Error: "Student is not eligible for this division"
**Cause:** Age doesn't match division range
**Solution:** 
```dart
// Check age calculation
final division = AthleticsDivision.fromString('Under 14');
final age = _calculateAge(dateOfBirth); // Should be 11-14
```

### Error: "Slots Already Filled"
**Cause:** Maximum 2 registrations already exist
**Solution:** 
```dart
// Check before submitting
final count = await athleticsService.getEventRegistrationCount(
  eventName: eventName,
  division: division,
  house: house,
);
if (count >= 2) {
  // Disable submission
}
```

### Error: Registrations not showing in admin
**Cause:** RLS policies blocking access
**Solution:**
- Verify user has 'admin' role in auth
- Check RLS policies in Supabase
- Ensure user is authenticated

---

## Advanced Customization

### Add New Division
```dart
// In athletics_model.dart, add to AthleticsDivision.divisions:
AthleticsDivision(name: 'Under 13', minAge: 12, maxAge: 13),
```

### Add New Event
```dart
// In athletics_model.dart, add to AthleticEvent.events:
AthleticEvent(name: 'Javelin Throw', category: 'Field'),
```

### Add New House
```dart
// In athletics_model.dart, add to House.houses:
House(name: 'New House', color: 'Purple'),
```

### Change Slot Limit
```dart
// In athletics_service.dart, modify checkEventSlotAvailability:
return (response as List).length < 3; // Was 2, now 3
```

### Change Base Year for Age Calculation
```dart
// In athletics_model.dart, _calculateAge method:
final now = DateTime(2027); // Was 2026, now 2027
```

---

## Integration Checklist

- [ ] Copy all files to lib/ directory
- [ ] Run supabase_athletics.sql in SQL Editor
- [ ] Verify table created in Supabase
- [ ] Test with sample registrations
- [ ] Configure user roles (student/admin/faculty)
- [ ] Add navigation button to your dashboard
- [ ] Test student registration flow
- [ ] Test admin management features
- [ ] Test faculty read-only access
- [ ] Verify all filters work
- [ ] Test error handling
- [ ] Check responsive design on mobile
- [ ] Performance test with large dataset

---

## Performance Tips

1. **Index Queries:** Use the provided indexes for fast filtering
2. **Pagination:** Implement pagination for large datasets
3. **Caching:** Cache frequently accessed lists
4. **Batch Operations:** Use batch updates for multiple registrations
5. **Lazy Loading:** Load registrations on demand

---

## Security

✅ **Implemented Security Features:**
- Row Level Security (RLS) in database
- Role-based access control
- User authentication checks
- Admin-only operations protected
- Faculty read-only access enforced

---

## File Checklist

Ensure you have all these files:

```
lib/
├── models/athletics_model.dart ✓
├── services/athletics_service.dart ✓
├── screens/athletics/
│   ├── athletics_module_screen.dart ✓
│   ├── athletics_registration_screen.dart ✓
│   ├── admin_athletics_screen.dart ✓
│   └── faculty_athletics_view_screen.dart ✓
└── widgets/athletics_widgets.dart ✓

Root/
├── supabase_athletics.sql ✓
├── ATHLETICS_MODULE_GUIDE.md ✓
└── ATHLETICS_QUICK_REFERENCE.md ✓ (this file)
```

---

## Support

For issues:
1. Check ATHLETICS_MODULE_GUIDE.md for detailed documentation
2. Review error messages in console
3. Verify Supabase connection
4. Check RLS policies
5. Test with sample data

---

**Last Updated:** 2026
**Module Version:** 1.0.0
**Flutter Version:** 3.0+
**Dart Version:** 3.0+
