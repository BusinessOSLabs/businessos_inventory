import 'package:flutter/material.dart';

import '../../models/business_profile.dart';
import '../../services/businessos_services.dart';

class BusinessProfileScreen extends StatefulWidget {
  const BusinessProfileScreen({super.key});

  @override
  State<BusinessProfileScreen> createState() => _BusinessProfileScreenState();
}

class _BusinessProfileScreenState extends State<BusinessProfileScreen> {
  late final TextEditingController _businessNameController;
  late final TextEditingController _industryController;

  @override
  void initState() {
    super.initState();

    final profile = BusinessOSServices.businessProfile.profile;

    _businessNameController = TextEditingController(
      text: profile?.businessName ?? '',
    );

    _industryController = TextEditingController(text: profile?.industry ?? '');
  }

  @override
  void dispose() {
    _businessNameController.dispose();
    _industryController.dispose();
    super.dispose();
  }

  Future<void> saveProfile() async {
    final businessName = _businessNameController.text.trim();

    if (businessName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Business name is required.')),
      );
      return;
    }

    final existingProfile = BusinessOSServices.businessProfile.profile;
    final isNewProfile = existingProfile == null;
    final now = DateTime.now();

    await BusinessOSServices.businessProfile.saveProfile(
      BusinessProfile(
        businessName: businessName,
        industry: _industryController.text.trim().isEmpty
            ? null
            : _industryController.text.trim(),
        createdAt: existingProfile?.createdAt ?? now,
        updatedAt: now,
      ),
    );

    if (isNewProfile) {
      await BusinessOSServices.analytics.trackBusinessProfileCreated();
    }

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isNewProfile
              ? 'Business profile created.'
              : 'Business profile updated.',
        ),
      ),
    );

    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final profile = BusinessOSServices.businessProfile.profile;

    return Scaffold(
      appBar: AppBar(title: const Text('Business Profile')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Personalize BusinessOS for your business.',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 12),
          Text(
            'This stays on this device and helps BusinessOS greet you properly.',
            style: TextStyle(color: Colors.grey.shade700, fontSize: 15),
          ),
          const SizedBox(height: 24),
          TextField(
            controller: _businessNameController,
            decoration: const InputDecoration(
              labelText: 'Business name',
              hintText: 'Example: Your Shop Name',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _industryController,
            decoration: const InputDecoration(
              labelText: 'Industry optional',
              hintText: 'Example: Retail, Pharmacy, Food, Electronics',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: saveProfile,
            icon: const Icon(Icons.save_outlined),
            label: const Text('Save Profile'),
          ),
          if (profile != null) ...[
            const SizedBox(height: 24),
            ListTile(
              leading: const Icon(Icons.storefront_outlined),
              title: const Text('Current business'),
              subtitle: Text(profile.businessName),
            ),
          ],
        ],
      ),
    );
  }
}
