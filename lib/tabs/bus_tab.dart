import 'package:flutter/material.dart';

import '../data/bus_route.dart';
import '../widgets/info_card.dart';

class BusTab extends StatelessWidget {
  const BusTab({super.key});

  @override
  Widget build(BuildContext context) {
    return CardPage(
      children: [
        InfoCard(
          title: 'Bus',
          children: [
            const InfoRow('Bus number', busNumber),
            const InfoRow('Route', routeName),
            InfoRow('Starts at', morningStops.first.time),
            const InfoRow('Model', 'Tata LPO 1512 TC/55'),
            const InfoRow('Capacity', '66 passengers'),
          ],
        ),
        const InfoCard(
          title: 'Driver',
          note: 'Sample details, not a real person',
          children: [
            InfoRow('Name', 'Sample Driver'),
            InfoRow('Licence number', 'SAMPLE-0000'),
            InfoRow('Contact', '00000 00000'),
          ],
        ),
      ],
    );
  }
}
