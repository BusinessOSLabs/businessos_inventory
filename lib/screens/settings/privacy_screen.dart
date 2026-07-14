import 'package:flutter/material.dart';

import '../../core/app_constants.dart';
import '../../services/businessos_services.dart';

class PrivacyScreen extends StatefulWidget {
  const PrivacyScreen({super.key});

  @override
  State<PrivacyScreen> createState() => _PrivacyScreenState();
}

class _PrivacyScreenState extends State<PrivacyScreen> {
  bool get analyticsEnabled =>
      BusinessOSServices.settings.anonymousAnalyticsEnabled;

  Future<void> updateAnalyticsPreference(bool value) async {
    await BusinessOSServices.settings.setAnonymousAnalyticsEnabled(value);
    await BusinessOSServices.analytics.updateCollectionPreference();

    if (!mounted) return;

    setState(() {});

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          value
              ? 'Anonymous analytics enabled.'
              : 'Anonymous analytics disabled.',
        ),
      ),
    );
  }

  Future<void> resetAnalyticsId() async {
    await BusinessOSServices.analytics.resetAnalyticsId();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Anonymous analytics ID reset.')),
    );
  }

  Future<void> deleteAnalyticsData() async {
    await BusinessOSServices.analytics.deleteAnalyticsData();

    if (!mounted) return;

    setState(() {});

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Anonymous analytics data deleted.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Privacy')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Your business data belongs to you.',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Text(
            AppConstants.privacyPromise,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 24),
          SwitchListTile(
            title: const Text('Allow anonymous analytics'),
            subtitle: const Text(
              'Only anonymous app usage information such as app version, device type, and feature events. Inventory, sales, expenses, profit, customers, suppliers, and business records are never included.',
            ),
            value: analyticsEnabled,
            onChanged: updateAnalyticsPreference,
          ),
          const Divider(height: 32),
          ListTile(
            leading: const Icon(Icons.refresh),
            title: const Text('Reset analytics ID'),
            subtitle: const Text(
              'Creates a new anonymous installation ID for this device.',
            ),
            onTap: resetAnalyticsId,
          ),
          ListTile(
            leading: const Icon(Icons.delete_outline),
            title: const Text('Delete analytics data'),
            subtitle: const Text(
              'Clears the anonymous installation ID and activity dates stored on this device.',
            ),
            onTap: deleteAnalyticsData,
          ),
        ],
      ),
    );
  }
}
