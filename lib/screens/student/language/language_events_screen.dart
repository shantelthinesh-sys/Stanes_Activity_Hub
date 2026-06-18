import 'package:flutter/material.dart';
import '../../../widgets/app_header.dart';
import '../../../theme/app_theme.dart';
import '../../../models/event_model.dart';
import '../registration/registration_screen.dart';

class LanguageEventsScreen extends StatelessWidget {
  final String language;

  const LanguageEventsScreen({super.key, required this.language});

  void _openEvent(BuildContext context, String event) {
    final e = EventModel(
        id: 'language_${language}_$event',
        title: event,
        category: 'Language',
        subcategory: language,
        description: '$event for $language students',
        venue: 'Campus Hall',
        eventDate: 'TBA');
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => RegistrationScreen(event: e)));
  }

  @override
  Widget build(BuildContext context) {
    final events = [
      'Debate',
      'Elocution',
      'Drama',
      'Essay Writing',
      'Report Writing',
      'Poetry Writing'
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            AppHeader(title: '$language Events'),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: ListView.separated(
                  itemCount: events.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final e = events[index];
                    return Card(
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                      child: InkWell(
                        onTap: () => _openEvent(context, e),
                        borderRadius: BorderRadius.circular(14),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 18, vertical: 18),
                          child: Row(
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color:
                                      AppColors.primary.withValues(alpha: 0.06),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(Icons.school,
                                    color: AppColors.primary),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Text(e,
                                    style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textPrimary)),
                              ),
                              const Icon(Icons.arrow_forward_ios,
                                  size: 14, color: AppColors.textSecondary),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
