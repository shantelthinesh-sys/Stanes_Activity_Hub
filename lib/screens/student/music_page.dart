import 'package:flutter/material.dart';
import '../../widgets/app_header.dart';
import '../../theme/app_theme.dart';
import 'activity_detail_page.dart';

class MusicPage extends StatelessWidget {
  const MusicPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            AppHeader(
              title: 'Music',
              subtitle: 'Instrumental performances & competitions',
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
                    title: 'Instruments',
                    subtitle:
                        'Keyboard, guitar, violin, flute, tabla and more',
                    icon: Icons.music_note,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ActivityDetailPage(
                          category: 'Music',
                          title: 'Instruments',
                          description:
                              'Showcase your instrumental talent in solo or ensemble performances. All instruments welcome.',
                          icon: Icons.music_note,
                          details: [
                            'Keyboard / Piano',
                            'Guitar (Acoustic & Electric)',
                            'Violin',
                            'Flute',
                            'Tabla / Mridangam',
                            'Veena',
                            'Drums / Percussion',
                          ],
                        ),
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
