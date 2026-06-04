import 'package:flutter/material.dart';
import '../../widgets/app_header.dart';
import '../../theme/app_theme.dart';
import 'activity_detail_page.dart';
import 'games/games_home.dart';

class SportsPage extends StatelessWidget {
  const SportsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            AppHeader(
              title: 'Sports',
              subtitle: 'Choose your sport category',
              leading: IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back_ios_new,
                    color: Colors.white, size: 20),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  const SizedBox(height: 4),
                  ActivityCard(
                    title: 'Athletics',
                    subtitle: 'Track & field events, running, jumping and more',
                    icon: Icons.directions_run,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ActivityDetailPage(
                          category: 'Sports',
                          title: 'Athletics',
                          description:
                              'Participate in track and field events including sprints, long distance, high jump, long jump, shot put and relay races.',
                          icon: Icons.directions_run,
                          details: [
                            '100m / 200m / 400m Sprint',
                            '800m / 1500m Long Distance',
                            'High Jump & Long Jump',
                            'Shot Put & Discus Throw',
                            '4×100m Relay',
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  ActivityCard(
                    title: 'Games',
                    subtitle: 'Team and individual sports competitions',
                    icon: Icons.sports_soccer,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const GamesHomeScreen(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
