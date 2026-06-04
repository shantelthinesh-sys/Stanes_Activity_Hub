import 'package:flutter/material.dart';
import '../../../services/games_service.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/app_header.dart';
import 'games_registration_screen.dart';
import 'games_widgets.dart';

class GamesHomeScreen extends StatelessWidget {
  const GamesHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final bool isStudent = GamesService.isStudentUser();

    return Scaffold(
      backgroundColor: AppColors.primary,
      body: SafeArea(
        child: Column(
          children: [
            AppHeader(
              title: 'Games Registration',
              subtitle:
                  'Register for Basketball, Volleyball, Chess, or Table Tennis',
              leading: IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back_ios_new,
                    color: Colors.white, size: 20),
              ),
            ),
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                ),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const GameSectionHeader(
                        title: 'Pick your sport',
                        subtitle:
                            'Choose one game to open its registration form.',
                      ),
                      const SizedBox(height: 20),
                      Expanded(
                        child: ListView(
                          physics: const BouncingScrollPhysics(),
                          children: [
                            GamesModuleCard(
                              title: 'Basketball',
                              subtitle: 'Team of 5–12 players',
                              icon: Icons.sports_basketball,
                              onTap: isStudent
                                  ? () => Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              const GamesRegistrationScreen(
                                                  initialGame: 'Basketball'),
                                        ),
                                      )
                                  : null,
                              enabled: isStudent,
                            ),
                            const SizedBox(height: 14),
                            GamesModuleCard(
                              title: 'Volleyball',
                              subtitle: 'Team of 6–12 players',
                              icon: Icons.sports_volleyball,
                              onTap: isStudent
                                  ? () => Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              const GamesRegistrationScreen(
                                                  initialGame: 'Volleyball'),
                                        ),
                                      )
                                  : null,
                              enabled: isStudent,
                            ),
                            const SizedBox(height: 14),
                            GamesModuleCard(
                              title: 'Chess',
                              subtitle: 'Individual strategic competition',
                              icon: Icons.emoji_events,
                              onTap: isStudent
                                  ? () => Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              const GamesRegistrationScreen(
                                                  initialGame: 'Chess'),
                                        ),
                                      )
                                  : null,
                              enabled: isStudent,
                            ),
                            const SizedBox(height: 14),
                            GamesModuleCard(
                              title: 'Table Tennis',
                              subtitle: 'Single and doubles events',
                              icon: Icons.sports_tennis,
                              onTap: isStudent
                                  ? () => Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              const GamesRegistrationScreen(
                                                  initialGame: 'Table Tennis'),
                                        ),
                                      )
                                  : null,
                              enabled: isStudent,
                            ),
                            if (!isStudent) ...[
                              const SizedBox(height: 30),
                              Card(
                                color: AppColors.accent.withAlpha(41),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: const Padding(
                                  padding: EdgeInsets.all(18),
                                  child: Text(
                                    'Registration is available for Student accounts only. Faculty and Admin users can review registrations from the dashboard.',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: AppColors.textPrimary,
                                      height: 1.4,
                                    ),
                                  ),
                                ),
                              ),
                            ]
                          ],
                        ),
                      ),
                    ],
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
