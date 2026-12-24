import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../widgets/info_card.dart';

class ContactsTab extends StatelessWidget {
  const ContactsTab({super.key});

  @override
  Widget build(BuildContext context) {
    return const CardPage(
      children: [
        InfoCard(
          title: 'Emergency services',
          note: 'Real numbers in India. Tapping one opens your dialler.',
          children: [_Contact('Police', '100'), _Contact('Fire', '101'), _Contact('Ambulance', '102')],
        ),
        InfoCard(
          title: 'College',
          note: 'Sample numbers. The real ones are not published here.',
          children: [
            _Contact('Campus security', '00000 00000', sample: true),
            _Contact('Transport office', '00000 00000', sample: true),
          ],
        ),
      ],
    );
  }
}

class _Contact extends StatelessWidget {
  const _Contact(this.name, this.number, {this.sample = false});

  final String name;
  final String number;
  final bool sample;

  Future<void> _call(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    var opened = false;
    try {
      opened = await launchUrl(Uri(scheme: 'tel', path: number));
    } catch (_) {
      // Shown below. Many desktop browsers have no dialler.
    }
    if (!opened) {
      messenger.showSnackBar(SnackBar(content: Text('Could not open the dialler. The number is $number.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(name),
      subtitle: Text(number),
      trailing: IconButton.filledTonal(
        tooltip: sample ? 'Sample number' : 'Call $name',
        onPressed: sample ? null : () => _call(context),
        icon: const Icon(Icons.call),
      ),
    );
  }
}
