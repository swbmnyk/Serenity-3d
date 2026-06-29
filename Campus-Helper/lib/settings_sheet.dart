import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import 'theme_provider.dart';

class SettingsSheet extends StatelessWidget {
  const SettingsSheet({super.key});

  Future<void> _launchUrl(String urlString) async {
    final uri = Uri.parse(urlString);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 48),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            const Center(
              child: Text(
                'Settings',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            const SizedBox(height: 24),

            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.dark_mode_rounded),
              title: const Text('Dark Mode'),
              subtitle: const Text('Light / Dark appearance'),
              trailing: Switch(
                value: themeProvider.isDark,
                onChanged: (v) {
                  v ? themeProvider.setDark() : themeProvider.setLight();
                },
              ),
            ),

            const Divider(height: 16),

            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8.0),
              child: Text(
                'Contact Us',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey,
                ),
              ),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.email_rounded, color: Color(0xFF6366F1)),
              title: const Text('Email Support'),
              subtitle: const Text('campus.helper.iitkgp@gmail.com'),
              onTap: () => _launchUrl('mailto:campus.helper.iitkgp@gmail.com'),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.chat_rounded, color: Colors.green),
              title: const Text('WhatsApp Support'),
              subtitle: const Text('+91 90386 23636'),
              onTap: () => _launchUrl('https://wa.me/919038623636'),
            ),
          ],
        ),
      ),
    );
  }
}
