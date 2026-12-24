import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config.dart';
import '../widgets/info_card.dart';

class AboutTab extends StatelessWidget {
  const AboutTab({super.key});

  @override
  Widget build(BuildContext context) {
    return CardPage(
      children: [
        InfoCard(
          title: 'SVPCET Bus Tracker',
          children: [
            const Text(
              'Shows a college bus on a map, with the next stop and a rough arrival time. '
              'It was a student project and is not an official college app.',
              style: TextStyle(height: 1.5),
            ),
            if (demoMode) ...[
              const SizedBox(height: 12),
              const Text(
                '$demoNotice The bus here drives the morning route at 20 times normal speed. '
                'Press Cut GPS on the map to see how the app guesses the position without it.',
                style: TextStyle(height: 1.5),
              ),
            ],
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => launchUrl(Uri.parse('https://github.com/sagarkatakwar/college-bus-tracker')),
              child: const Text('View the code'),
            ),
          ],
        ),
        const InfoCard(
          title: 'Privacy',
          children: [
            Text(
              'The app has no accounts and does not use your location. With real data, it only saves the '
              'last bus position on your phone.',
              style: TextStyle(height: 1.5),
            ),
          ],
        ),
      ],
    );
  }
}
