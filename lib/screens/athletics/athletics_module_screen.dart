import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../theme/app_theme.dart';
import 'athletics_registration_screen.dart';
import '../dashboards/admin_athletics_registrations_screen.dart';
import '../dashboards/faculty_athletics_registrations_screen.dart';
import 'athletics_event_management_screen.dart';

class AthleticsModuleScreen extends StatefulWidget {
  final String? userRole; // 'student', 'admin', 'faculty'
  const AthleticsModuleScreen({
    super.key,
    this.userRole = 'student',
  });

  @override
  State<AthleticsModuleScreen> createState() => _AthleticsModuleScreenState();
}

class _AthleticsModuleScreenState extends State<AthleticsModuleScreen> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final isAdmin = widget.userRole == 'admin';
    final isFaculty = widget.userRole == 'faculty';

    return Scaffold(
      body: widget.userRole == 'student'
          ? const AthleticsRegistrationScreen()
          : isAdmin
              ? const AdminAthleticsRegistrationsScreen()
              : widget.userRole == 'faculty'
                  ? const AthleticsEventManagementScreen(userRole: 'faculty')
                  : const AthleticsRegistrationScreen(),
    );
  }
}
