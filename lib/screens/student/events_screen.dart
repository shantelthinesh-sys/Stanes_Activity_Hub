import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../models/event_model.dart';
import '../../widgets/dashboard_widgets.dart';
import '../../services/supabase_service.dart';
import 'registration/registration_screen.dart';

class EventsScreen extends StatefulWidget {
  final String category;
  final String subcategory;

  const EventsScreen({
    super.key,
    required this.category,
    required this.subcategory,
  });

  @override
  State<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen> {
  bool _loading = true;
  List<EventModel> _events = [];

  static List<String> _defaultEventTitlesFor(
      String category, String subcategory) {
    final key = '${category.toLowerCase()}::${subcategory.toLowerCase()}';
    switch (key) {
      case 'language::english':
      case 'language::tamil':
      case 'language::hindi':
      case 'language::french':
      case 'language::language':
        return [
          'Debate',
          'Elocution',
          'Drama',
          'Essay Writing',
          'Report Writing',
          'Poetry Writing',
        ];
      case 'sports::games':
      case 'sports::basketball':
      case 'sports::volleyball':
      case 'sports::chess':
      case 'sports::table tennis':
        return ['Basketball', 'Volleyball', 'Chess', 'Table Tennis'];
      case 'music::piano':
      case 'music::guitar':
      case 'music::vocal music':
      case 'music::music':
        return [
          'Singing',
          'Instrumental',
          'Band Performance',
          'Solo Performance'
        ];
      case 'extra curricular::singing':
      case 'extra curricular::dance':
      case 'extra curricular::art':
      case 'extra curricular::extra curricular':
        return ['NSS', 'NCC', 'Eco Club', 'Cultural Club', 'Art Club'];
      default:
        return ['Event A', 'Event B'];
    }
  }

  @override
  void initState() {
    super.initState();
    _loadEvents();
  }

  Future<List<EventModel>> _buildFallbackEvents() async {
    final titles = _defaultEventTitlesFor(widget.category, widget.subcategory);
    return titles.map((title) {
      return EventModel(
        id: '${widget.category}_${widget.subcategory}_$title',
        title: title,
        category: widget.category,
        subcategory: widget.subcategory,
        description:
            '$title event for ${widget.subcategory} students. Register now to participate.',
        venue: 'Campus Hall',
        eventDate: 'TBA',
      );
    }).toList();
  }

  Future<void> _loadEvents() async {
    setState(() => _loading = true);
    final studentId = SupabaseService.currentUser?.id;
    final fetchedEvents = await SupabaseService.fetchEventsByCategory(
      widget.category,
      widget.subcategory,
    );
    final registrations = studentId != null
        ? await SupabaseService.fetchMyRegistrations(studentId)
        : <Map<String, dynamic>>[];
    final registeredEventIds = registrations
        .map((r) => r['event_id']?.toString() ?? '')
        .where((id) => id.isNotEmpty)
        .toSet();

    if (fetchedEvents.isEmpty) {
      final fallback = await _buildFallbackEvents();
      setState(() {
        _events = fallback
            .map((event) => EventModel(
                  id: event.id,
                  title: event.title,
                  category: event.category,
                  subcategory: event.subcategory,
                  description: event.description,
                  venue: event.venue,
                  eventDate: event.eventDate,
                  isRegistered: registeredEventIds.contains(event.id),
                ))
            .toList();
        _loading = false;
      });
      return;
    }

    setState(() {
      _events = fetchedEvents
          .map((event) => EventModel(
                id: event.id,
                title: event.title,
                category: event.category,
                subcategory: event.subcategory,
                description: event.description,
                venue: event.venue,
                eventDate: event.eventDate,
                isRegistered: registeredEventIds.contains(event.id),
              ))
          .toList();
      _loading = false;
    });
  }

  Future<void> _register(EventModel event) async {
    // Open the unified registration form for all events.
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => RegistrationScreen(event: event)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        title: Text(widget.subcategory,
            style: const TextStyle(fontWeight: FontWeight.w700)),
        centerTitle: false,
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadEvents,
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _events.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        const SizedBox(height: 120),
                        Icon(Icons.event_busy,
                            size: 72, color: Colors.grey.shade300),
                        const SizedBox(height: 18),
                        const Center(
                          child: Text('No events available yet',
                              style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 15)),
                        ),
                      ],
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(20),
                      itemCount: _events.length,
                      itemBuilder: (context, index) {
                        final event = _events[index];
                        return StudentEventCard(
                          title: event.title,
                          date: event.eventDate,
                          venue: event.venue,
                          category: event.category,
                          description: event.description,
                          isRegistered: event.isRegistered,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => RegistrationScreen(event: event),
                            ),
                          ),
                          onRegister: () => _register(event),
                        );
                      },
                    ),
        ),
      ),
    );
  }
}
