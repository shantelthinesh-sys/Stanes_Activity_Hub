import 'package:flutter/material.dart';
import '../../widgets/app_header.dart';
import '../../theme/app_theme.dart';
import 'activity_detail_page.dart';

class ExtracurricularPage extends StatelessWidget {
  const ExtracurricularPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            AppHeader(
              title: 'Extracurricular',
              subtitle: 'Explore arts and performance',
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
                    title: 'Dance',
                    subtitle: 'Classical, folk and contemporary dance forms',
                    icon: Icons.self_improvement,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ActivityDetailPage(
                          category: 'Extracurricular',
                          title: 'Dance',
                          description:
                              'Express yourself through various dance forms. Open to all skill levels from beginners to advanced performers.',
                          icon: Icons.self_improvement,
                          details: [
                            'Bharatanatyam',
                            'Folk Dance',
                            'Western / Contemporary',
                            'Group Choreography',
                            'Solo Performance',
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  ActivityCard(
                    title: 'Singing',
                    subtitle: 'Vocal performances, choir and competitions',
                    icon: Icons.mic,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ActivityDetailPage(
                          category: 'Extracurricular',
                          title: 'Singing',
                          description:
                              'Showcase your vocal talent in solo, duet or group singing events across multiple genres.',
                          icon: Icons.mic,
                          details: [
                            'Solo Vocal',
                            'Duet / Group Singing',
                            'Light Music',
                            'Classical Carnatic',
                            'Western Choir',
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  ActivityCard(
                    title: 'Art',
                    subtitle: 'Drawing, painting, craft and visual arts',
                    icon: Icons.palette,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ActivityDetailPage(
                          category: 'Extracurricular',
                          title: 'Art',
                          description:
                              'Unleash your creativity through drawing, painting, sculpture and other visual art forms.',
                          icon: Icons.palette,
                          details: [
                            'Pencil Sketching',
                            'Watercolour Painting',
                            'Oil / Acrylic Painting',
                            'Collage & Craft',
                            'Poster Making',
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
