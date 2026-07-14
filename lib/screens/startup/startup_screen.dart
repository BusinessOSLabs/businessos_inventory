import 'package:flutter/material.dart';

import '../../core/app_constants.dart';

class StartupScreen extends StatelessWidget {
  final String? businessName;
  final bool isReturningUser;
  final bool startupComplete;

  const StartupScreen({
    super.key,
    this.businessName,
    this.isReturningUser = false,
    this.startupComplete = false,
  });

  String get greeting {
    final hour = DateTime.now().hour;

    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  String get greetingEmoji {
    final hour = DateTime.now().hour;

    if (hour < 12) return '☀️';
    if (hour < 17) return '🌤️';
    return '🌙';
  }

  String get cleanBusinessName => businessName?.trim() ?? '';

  @override
  Widget build(BuildContext context) {
    final hasBusinessName = cleanBusinessName.isNotEmpty;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.inventory_2_outlined,
                    size: 72,
                    color: Colors.deepPurple,
                  ),
                  const SizedBox(height: 22),
                  Text(
                    isReturningUser
                        ? '$greeting $greetingEmoji'
                        : 'Welcome to BusinessOS Inventory',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 30,
                      height: 1.15,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  if (isReturningUser) ...[
                    const SizedBox(height: 10),
                    Text(
                      hasBusinessName
                          ? 'Welcome back, $cleanBusinessName'
                          : 'Welcome back to BusinessOS Inventory',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.grey.shade800,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  const Text(
                    '${AppConstants.appEdition} • v${AppConstants.appVersion}',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 28),
                  if (!startupComplete)
                    const CircularProgressIndicator()
                  else
                    const Icon(
                      Icons.check_circle,
                      color: Colors.green,
                      size: 38,
                    ),
                  const SizedBox(height: 16),
                  Text(
                    startupComplete
                        ? 'Your business is ready.'
                        : 'Loading your business...',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey.shade700, fontSize: 15),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
