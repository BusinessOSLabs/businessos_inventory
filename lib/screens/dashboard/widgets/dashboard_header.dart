import 'package:flutter/material.dart';

import '../../settings/settings_screen.dart';

class DashboardHeader extends StatelessWidget {
  final String? businessName;
  final int lowStockCount;
  final int todaySalesCount;
  final int pendingDeliveriesCount;

  const DashboardHeader({
    super.key,
    this.businessName,
    required this.lowStockCount,
    required this.todaySalesCount,
    this.pendingDeliveriesCount = 0,
  });

  String get greeting {
    final hour = DateTime.now().hour;

    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  String get emoji {
    final hour = DateTime.now().hour;

    if (hour < 12) return '☀️';
    if (hour < 17) return '🌤️';
    return '🌙';
  }

  String get displayName {
    final cleanName = businessName?.trim();

    if (cleanName == null || cleanName.isEmpty) {
      return '$emoji $greeting 👋';
    }

    return '$emoji $greeting, $cleanName 👋';
  }

  String get message {
    if (pendingDeliveriesCount > 0) {
      return pendingDeliveriesCount == 1
          ? 'You have 1 delivery waiting to be received.'
          : 'You have $pendingDeliveriesCount deliveries waiting to be received.';
    }

    if (lowStockCount > 0) {
      return lowStockCount == 1
          ? '1 item needs your attention today.'
          : '$lowStockCount items need your attention today.';
    }

    if (todaySalesCount > 0) {
      return 'Your business is off to a great start today.';
    }

    return 'Here’s what’s happening today.';
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 520;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                displayName,
                maxLines: isMobile ? 2 : 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: isMobile ? 22 : 30,
                  height: 1.15,
                  fontWeight: FontWeight.w900,
                ),
              ),
              SizedBox(height: isMobile ? 4 : 6),
              Text(
                message,
                maxLines: isMobile ? 2 : 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.grey.shade700,
                  fontSize: isMobile ? 14 : 16,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
        SizedBox(width: isMobile ? 6 : 12),
        IconButton(
          tooltip: 'Settings',
          visualDensity: isMobile
              ? VisualDensity.compact
              : VisualDensity.standard,
          iconSize: isMobile ? 22 : 24,
          icon: const Icon(Icons.settings_outlined),
          onPressed: () {
            Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const SettingsScreen()));
          },
        ),
      ],
    );
  }
}
