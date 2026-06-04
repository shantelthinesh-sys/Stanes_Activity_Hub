import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_header.dart';
import 'registration/registration_screen.dart';
import '../../widgets/dashboard_widgets.dart';
import '../../models/event_model.dart';
import '../../services/supabase_service.dart';
import '../auth/login_screen.dart';
import 'category_screen.dart';

class StudentHub extends StatefulWidget {
  const StudentHub({super.key});

  @override
  State<StudentHub> createState() => _StudentHubState();
}

class _StudentHubState extends State<StudentHub> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      const _HomePage(),
      const _RegistrationsPage(),
      const _NotificationsPage(),
      const _ProfilePage(),
    ];

    return Scaffold(
      body: pages[_selectedIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
        height: 70,
        backgroundColor: Colors.white,
        indicatorColor: AppColors.primary.withValues(alpha: 0.14),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home, color: AppColors.primary),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.check_circle_outline),
            selectedIcon: Icon(Icons.check_circle, color: AppColors.primary),
            label: 'Registrations',
          ),
          NavigationDestination(
            icon: Icon(Icons.notifications_outlined),
            selectedIcon: Icon(Icons.notifications, color: AppColors.primary),
            label: 'Notifications',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person, color: AppColors.primary),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

class _HomePage extends StatefulWidget {
  const _HomePage();

  @override
  State<_HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<_HomePage> {
  List<EventModel> _upcomingEvents = [];
  bool _loading = true;
  String _studentName = 'Student';

  final List<_CategoryDefinition> _categories = const [
    _CategoryDefinition(
      label: 'Sports',
      subtitle: 'Athletics & Games',
      icon: Icons.sports_soccer,
      accent: Color(0xFF1565C0),
      subcategories: ['Athletics', 'Games'],
    ),
    _CategoryDefinition(
      label: 'Language',
      subtitle: 'English, Tamil & more',
      icon: Icons.menu_book,
      accent: Color(0xFF8E24AA),
      subcategories: ['English', 'Tamil', 'Hindi', 'French'],
    ),
    _CategoryDefinition(
      label: 'Music',
      subtitle: 'Instruments & vocals',
      icon: Icons.music_note,
      accent: Color(0xFF43A047),
      subcategories: [
        'Piano',
        'Guitar',
        'Violin',
        'Drums',
        'Keyboard',
        'Flute',
        'Vocal Music'
      ],
    ),
    _CategoryDefinition(
      label: 'Extra Curricular',
      subtitle: 'Art, Debate & Drama',
      icon: Icons.star_outline,
      accent: Color(0xFFF9A825),
      subcategories: ['Singing', 'Dance', 'Art', 'Drama', 'Drawing', 'Debate'],
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  Future<void> _loadDashboard() async {
    setState(() => _loading = true);
    final student = SupabaseService.currentUser;
    if (student != null) {
      _studentName = student.fullName?.split(' ').first ?? 'Student';
    }
    _upcomingEvents = await SupabaseService.fetchUpcomingEvents(limit: 4);
    if (!mounted) return;
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.primary, AppColors.primaryLight],
          ),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Welcome back',
                            style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.8),
                                fontSize: 14)),
                        const SizedBox(height: 4),
                        Text('$_studentName 👋',
                            style: const TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w800,
                                color: Colors.white)),
                        const SizedBox(height: 8),
                        Text('Register for your house events and stay updated.',
                            style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.85),
                                fontSize: 13,
                                height: 1.5)),
                      ],
                    ),
                  ),
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.person_outline,
                        color: Colors.white, size: 26),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      onPressed: () {},
                      icon: const Icon(Icons.notifications, size: 22),
                      color: AppColors.primary,
                      tooltip: 'Notifications',
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Container(
                decoration: const BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                ),
                child: RefreshIndicator(
                  onRefresh: _loadDashboard,
                  child: _loading
                      ? const Center(child: CircularProgressIndicator())
                      : SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SectionHeader(
                                title: 'Event Categories',
                                subtitle:
                                    'Tap a block to explore event streams',
                              ),
                              const SizedBox(height: 16),
                              GridView.builder(
                                physics: const NeverScrollableScrollPhysics(),
                                shrinkWrap: true,
                                itemCount: _categories.length,
                                gridDelegate:
                                    const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  crossAxisSpacing: 16,
                                  mainAxisSpacing: 16,
                                  childAspectRatio: 0.92,
                                ),
                                itemBuilder: (context, index) {
                                  final category = _categories[index];
                                  return DashboardCategoryCard(
                                    title: category.label,
                                    subtitle: category.subtitle,
                                    icon: category.icon,
                                    accent: category.accent,
                                    onTap: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => CategoryScreen(
                                          category: category.label,
                                          icon: category.icon,
                                          accent: category.accent,
                                          subcategories: category.subcategories,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(height: 24),
                              const SectionHeader(
                                title: 'Upcoming House Events',
                                subtitle: 'Latest assignments from admin',
                                actionLabel: 'See all',
                              ),
                              const SizedBox(height: 12),
                              if (_upcomingEvents.isEmpty)
                                Center(
                                  child: Column(
                                    children: [
                                      Container(
                                        width: 120,
                                        height: 120,
                                        decoration: BoxDecoration(
                                          color: AppColors.surface,
                                          borderRadius:
                                              BorderRadius.circular(22),
                                        ),
                                        child: const Icon(Icons.event_busy,
                                            size: 54,
                                            color: AppColors.textSecondary),
                                      ),
                                      const SizedBox(height: 18),
                                      const Text('No events assigned yet',
                                          style: TextStyle(
                                              color: AppColors.textSecondary,
                                              fontSize: 15)),
                                    ],
                                  ),
                                )
                              else
                                Column(
                                  children: _upcomingEvents
                                      .map((event) => StudentEventCard(
                                            title: event.title,
                                            date: event.eventDate,
                                            venue: event.venue,
                                            category: event.category,
                                            description: event.description,
                                            isRegistered: event.isRegistered,
                                            onTap: () => Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (_) =>
                                                    RegistrationScreen(
                                                        event: event),
                                              ),
                                            ),
                                            onRegister: () => Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (_) =>
                                                    RegistrationScreen(
                                                        event: event),
                                              ),
                                            ),
                                          ))
                                      .toList(),
                                ),
                              const SizedBox(height: 40),
                            ],
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RegistrationsPage extends StatefulWidget {
  const _RegistrationsPage();

  @override
  State<_RegistrationsPage> createState() => _RegistrationsPageState();
}

class _RegistrationsPageState extends State<_RegistrationsPage> {
  bool _loading = true;
  List<Map<String, dynamic>> _registrations = [];

  @override
  void initState() {
    super.initState();
    _loadRegistrations();
  }

  Future<void> _loadRegistrations() async {
    setState(() => _loading = true);
    final studentId = SupabaseService.currentUser?.id;
    if (studentId == null) return;
    _registrations = await SupabaseService.fetchMyRegistrations(studentId);
    if (!mounted) return;
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Column(
          children: [
            const AppHeader(
              title: 'My Registrations',
              subtitle: 'Manage your event assignments',
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _loadRegistrations,
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _registrations.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.inbox_outlined,
                                    size: 56, color: Colors.grey.shade300),
                                const SizedBox(height: 14),
                                const Text('No registrations yet',
                                    style: TextStyle(
                                        color: AppColors.textSecondary,
                                        fontSize: 15)),
                              ],
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.all(20),
                            itemBuilder: (context, index) {
                              final registration = _registrations[index];
                              final event = registration['events']
                                  as Map<String, dynamic>?;
                              final status =
                                  registration['status']?.toString() ??
                                      'Pending';

                              return Card(
                                margin: EdgeInsets.zero,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(22)),
                                elevation: 2,
                                shadowColor:
                                    AppColors.primary.withValues(alpha: 0.08),
                                child: Padding(
                                  padding: const EdgeInsets.all(18),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                                event?['title'] ?? 'Event',
                                                style: const TextStyle(
                                                    fontSize: 16,
                                                    fontWeight: FontWeight.w700,
                                                    color:
                                                        AppColors.textPrimary)),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 12, vertical: 6),
                                            decoration: BoxDecoration(
                                              color: status == 'Approved'
                                                  ? AppColors.success
                                                      .withValues(alpha: 0.14)
                                                  : status == 'Rejected'
                                                      ? AppColors.error
                                                          .withValues(
                                                              alpha: 0.14)
                                                      : AppColors.accent
                                                          .withValues(
                                                              alpha: 0.14),
                                              borderRadius:
                                                  BorderRadius.circular(16),
                                            ),
                                            child: Text(status,
                                                style: TextStyle(
                                                    color: status == 'Approved'
                                                        ? AppColors.success
                                                        : status == 'Rejected'
                                                            ? AppColors.error
                                                            : AppColors
                                                                .accentDark,
                                                    fontWeight: FontWeight.w700,
                                                    fontSize: 12)),
                                          )
                                        ],
                                      ),
                                      const SizedBox(height: 12),
                                      Row(
                                        children: [
                                          _InfoChip(
                                              icon: Icons.calendar_today,
                                              label:
                                                  event?['event_date'] ?? ''),
                                          const SizedBox(width: 8),
                                          _InfoChip(
                                              icon: Icons.location_on,
                                              label: event?['venue'] ?? ''),
                                        ],
                                      ),
                                      const SizedBox(height: 12),
                                      Text(event?['description'] ?? '',
                                          maxLines: 3,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                              fontSize: 13,
                                              color: AppColors.textSecondary,
                                              height: 1.5)),
                                    ],
                                  ),
                                ),
                              );
                            },
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 16),
                            itemCount: _registrations.length,
                          ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotificationsPage extends StatefulWidget {
  const _NotificationsPage();

  @override
  State<_NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<_NotificationsPage> {
  bool _loading = true;
  List<Map<String, dynamic>> _notifications = [];

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    setState(() => _loading = true);
    final studentId = SupabaseService.currentUser?.id;
    if (studentId == null) return;
    _notifications =
        await SupabaseService.fetchNotificationsForStudent(studentId);
    if (!mounted) return;
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Column(
          children: [
            const AppHeader(
              title: 'Notifications',
              subtitle: 'Updates on your registrations',
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _loadNotifications,
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _notifications.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.notifications_off,
                                    size: 56, color: Colors.grey.shade300),
                                const SizedBox(height: 14),
                                const Text('No notifications yet',
                                    style: TextStyle(
                                        color: AppColors.textSecondary,
                                        fontSize: 15)),
                              ],
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.all(20),
                            itemCount: _notifications.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 14),
                            itemBuilder: (context, index) {
                              final notification = _notifications[index];
                              final event = notification['events']
                                  as Map<String, dynamic>?;
                              final status =
                                  notification['status']?.toString() ??
                                      'Pending';
                              return Card(
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(20)),
                                elevation: 2,
                                shadowColor:
                                    AppColors.primary.withValues(alpha: 0.08),
                                child: ListTile(
                                  contentPadding: const EdgeInsets.all(18),
                                  leading: CircleAvatar(
                                    backgroundColor: AppColors.accent
                                        .withValues(alpha: 0.16),
                                    child: const Icon(Icons.notifications,
                                        color: AppColors.accent),
                                  ),
                                  title: Text(
                                      event?['title'] ?? 'Registration update',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700)),
                                  subtitle: Text(
                                      'Your registration is now $status for ${event?['event_date'] ?? 'upcoming event'}.',
                                      style: const TextStyle(
                                          fontSize: 13, height: 1.5)),
                                ),
                              );
                            },
                          ),
              ),
            )
          ],
        ),
      ),
    );
  }
}

class _ProfilePage extends StatefulWidget {
  const _ProfilePage();

  @override
  State<_ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<_ProfilePage> {
  bool _loading = true;
  Map<String, dynamic>? _profile;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() => _loading = true);
    final studentId = SupabaseService.currentUser?.id;
    if (studentId == null) return;
    _profile = await SupabaseService.fetchProfile(studentId);
    if (!mounted) return;
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final student = SupabaseService.currentUser;
    return SafeArea(
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Column(
          children: [
            const AppHeader(
              title: 'Profile',
              subtitle: 'Student information',
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          Container(
                            width: 100,
                            height: 100,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const LinearGradient(colors: [
                                AppColors.primary,
                                AppColors.primaryLight
                              ]),
                              boxShadow: [
                                BoxShadow(
                                  color:
                                      AppColors.primary.withValues(alpha: 0.2),
                                  blurRadius: 18,
                                  offset: const Offset(0, 10),
                                )
                              ],
                            ),
                            child: const Icon(Icons.person,
                                color: Colors.white, size: 42),
                          ),
                          const SizedBox(height: 18),
                          Text(student?.fullName ?? '',
                              style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary)),
                          const SizedBox(height: 6),
                          Text(student?.phone ?? 'No contact',
                              style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 13)),
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              _ProfileChip(
                                  label: _profile?['role'] ?? 'Student'),
                              _ProfileChip(
                                  label: _profile?['class_dept'] ??
                                      'Class not set'),
                              _ProfileChip(
                                  label: _profile?['house'] ?? 'House not set'),
                            ],
                          ),
                          const SizedBox(height: 28),
                          Card(
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(24)),
                            elevation: 2,
                            shadowColor:
                                AppColors.primary.withValues(alpha: 0.08),
                            child: Padding(
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Student details',
                                      style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.textPrimary)),
                                  const SizedBox(height: 18),
                                  _ProfileInfoRow(
                                      label: 'Full name',
                                      value: student?.fullName ?? ''),
                                  const SizedBox(height: 14),
                                  _ProfileInfoRow(
                                      label: 'Phone',
                                      value: student?.phone ?? ''),
                                  const SizedBox(height: 14),
                                  _ProfileInfoRow(
                                      label: 'Role',
                                      value: _profile?['role']
                                              ?.toString()
                                              .toUpperCase() ??
                                          ''),
                                  const SizedBox(height: 14),
                                  _ProfileInfoRow(
                                      label: 'House',
                                      value:
                                          _profile?['house'] ?? 'Not assigned'),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 28),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: () async {
                                final navigatorContext = context;
                                await SupabaseService.signOut();
                                if (!mounted) return;
                                Navigator.of(navigatorContext)
                                    .pushAndRemoveUntil(
                                  MaterialPageRoute(
                                    builder: (_) => const LoginScreen(),
                                  ),
                                  (route) => false,
                                );
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.error,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16)),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 16),
                              ),
                              child: const Text('Logout'),
                            ),
                          )
                        ],
                      ),
                    ),
            )
          ],
        ),
      ),
    );
  }
}

class _ProfileChip extends StatelessWidget {
  final String label;

  const _ProfileChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Chip(
      backgroundColor: AppColors.surface,
      label: Text(label,
          style: const TextStyle(
              color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
    );
  }
}

class _ProfileInfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _ProfileInfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w600)),
        Flexible(
          child: Text(value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w700)),
        ),
      ],
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _InfoChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, size: 14, color: AppColors.textSecondary),
          const SizedBox(width: 6),
          Text(label,
              style: const TextStyle(
                  fontSize: 12, color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}

class _CategoryDefinition {
  final String label;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final List<String> subcategories;

  const _CategoryDefinition({
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.subcategories,
  });
}
