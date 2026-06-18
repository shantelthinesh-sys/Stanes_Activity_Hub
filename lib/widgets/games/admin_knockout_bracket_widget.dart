import 'package:flutter/material.dart';

class AdminKnockoutBracketWidget extends StatelessWidget {
  const AdminKnockoutBracketWidget({
    super.key,
    required this.sportName,
    required this.match1TeamA,
    required this.match1TeamB,
    required this.match2TeamA,
    required this.match2TeamB,
  });

  final String sportName;
  final String match1TeamA;
  final String match1TeamB;
  final String match2TeamA;
  final String match2TeamB;

  @override
  Widget build(BuildContext context) {
    // Layout is intentionally built using Rows/Columns.
    // CustomPainter draws the connector lines between match boxes.
    final screenWidth = MediaQuery.of(context).size.width;
    // Responsive column width: Use percentage for smaller screens, max out at 140
    final double columnWidth = screenWidth < 400 ? screenWidth * 0.35 : 140;
    final double boxWidth = columnWidth * 0.9;

    return Card(
      color: Colors.white,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              sportName,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
            ),
            const SizedBox(height: 20),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // LEFT: two semifinals
                SizedBox(
                  width: columnWidth,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _MatchWidget(
                        label: 'Match 1',
                        team1: match1TeamA,
                        team2: match1TeamB,
                      ),
                      const SizedBox(height: 24),
                      _MatchWidget(
                        label: 'Match 2',
                        team1: match2TeamA,
                        team2: match2TeamB,
                      ),
                    ],
                  ),
                ),

                // MIDDLE: connectors
                SizedBox(
                  width: screenWidth * 0.08, // Scale based on screen width
                  height: 260, // Height matching the two match columns + gap
                  child: CustomPaint(
                    painter: _BracketConnectorPainter(),
                  ),
                ),

                // RIGHT: final
                SizedBox(
                  width: columnWidth,
                  child: _FinalColumn(boxWidth: boxWidth, boxHeight: 40),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MatchWidget extends StatelessWidget {
  const _MatchWidget({
    required this.label,
    required this.team1,
    required this.team2,
  });

  final String label;
  final String team1;
  final String team2;

  @override
  Widget build(BuildContext context) {
    const double boxHeight = 40;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: 8),
        _TeamBox(team: team1, height: boxHeight),
        const SizedBox(height: 10),
        _TeamBox(team: team2, height: boxHeight),
      ],
    );
  }
}

class _FinalColumn extends StatelessWidget {
  const _FinalColumn({required this.boxWidth, required this.boxHeight});

  final double boxWidth;
  final double boxHeight;

  @override
  Widget build(BuildContext context) {
    const double verticalGap = 10;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Final',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: boxWidth,
          height: boxHeight,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.blue.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.blue.withValues(alpha: 0.35)),
            ),
            child: Center(
              child: Text(
                'Winner',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: Colors.blue.shade700,
                    ),
              ),
            ),
          ),
        ),
        const SizedBox(height: verticalGap),
        // Winner of Match 1 vs Winner of Match 2 visual placeholder.
        SizedBox(
          width: boxWidth,
          height: boxHeight,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.grey.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.withValues(alpha: 0.35)),
            ),
            child: Center(
              child: Text(
                'Winner SF1 vs Winner SF2',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: Colors.black54,
                    ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _TeamBox extends StatelessWidget {
  const _TeamBox({required this.team, required this.height});

  final String team;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.green.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.green.withValues(alpha: 0.35)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Center(
            child: Text(
              team,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: Colors.green.shade700,
                  ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BracketConnectorPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.black12
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    const double xStart = 0;
    final double xMid = size.width * 0.5;
    final double xEnd = size.width;

    // Use percentages of the available height (260) to maintain alignment
    final double sf1CenterY = size.height * 0.25;
    final double sf2CenterY = size.height * 0.78;

    final double finalUpperCenterY = size.height * 0.44;
    final double finalLowerCenterY = size.height * 0.63;

    _drawConnector(
        canvas, paint, xStart, sf1CenterY, xMid, finalUpperCenterY, xEnd);
    _drawConnector(
        canvas, paint, xStart, sf2CenterY, xMid, finalLowerCenterY, xEnd);
  }

  void _drawConnector(Canvas canvas, Paint paint, double xStart, double yStart,
      double xMid, double yEnd, double xEnd) {
    // Connector: Match 1 -> upper Final placeholder
    final path1 = Path();
    path1.moveTo(xStart, yStart);
    path1.cubicTo(xMid, yStart, xMid, yEnd, xEnd, yEnd);
    canvas.drawPath(path1, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
