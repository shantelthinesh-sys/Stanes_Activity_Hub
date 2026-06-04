import 'package:flutter/material.dart';
import '../../../widgets/app_header.dart';
import '../../../theme/app_theme.dart';
import 'language_events_screen.dart';

class LanguageHomeScreen extends StatelessWidget {
  const LanguageHomeScreen({super.key});

  void _openLanguage(BuildContext context, String language) {
    Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => LanguageEventsScreen(language: language)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            AppHeader(
              title: 'Language Activities',
              leading: IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back_ios_new,
                    color: Colors.white, size: 20),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: ListView(
                  children: [
                    const SizedBox(height: 6),
                    _buildLanguageCard(context, 'English', Icons.language),
                    _buildLanguageCard(context, 'Tamil', Icons.translate),
                    _buildLanguageCard(context, 'French', Icons.menu_book),
                    _buildLanguageCard(context, 'Hindi', Icons.menu_book),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLanguageCard(BuildContext context, String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: ActivityCard(
        title: title,
        icon: icon,
        subtitle: 'Open $title events',
        onTap: () => _openLanguage(context, title),
      ),
    );
  }
}
