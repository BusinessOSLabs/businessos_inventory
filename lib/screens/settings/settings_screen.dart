import 'package:flutter/material.dart';

import '../../core/app_constants.dart';
import '../help/install_businessos_screen.dart';
import 'about_businessos_screen.dart';
import 'business_profile_screen.dart';
import 'currency_settings_screen.dart';
import 'privacy_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text(AppConstants.appName),
            subtitle: const Text(
              '${AppConstants.appEdition} • Version ${AppConstants.appVersion}',
            ),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.storefront_outlined),
            title: const Text('Business Profile'),
            subtitle: const Text('Set your business name and industry'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const BusinessProfileScreen(),
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.payments_outlined),
            title: const Text('Currency'),
            subtitle: const Text('Choose how money appears in the app'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const CurrencySettingsScreen(),
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.install_mobile_outlined),
            title: const Text('Install BusinessOS'),
            subtitle: const Text(
              'Add BusinessOS to your Android or iPhone home screen',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const InstallBusinessOSScreen(),
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: const Text('Privacy'),
            subtitle: const Text('Anonymous analytics and data controls'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const PrivacyScreen()));
            },
          ),
          ListTile(
            leading: const Icon(Icons.favorite_outline),
            title: const Text('About BusinessOS'),
            subtitle: const Text(
              'Version, community, changelog and acknowledgements',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const AboutBusinessOSScreen(),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
