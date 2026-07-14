import 'package:flutter/material.dart';

class AboutBusinessOSScreen extends StatelessWidget {
  const AboutBusinessOSScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('About BusinessOS'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: const [
          Text(
            'BusinessOS Community Edition',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
          ),
          SizedBox(height: 8),
          Text('Version 0.9.2'),
          SizedBox(height: 24),
          Text(
            'Offline First',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          SizedBox(height: 8),
          Text(
            'Built to help small businesses manage inventory, sales, expenses, and daily operations with confidence, clarity, and control.',
          ),
          SizedBox(height: 28),
          Text(
            'Special Thanks',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
          ),
          SizedBox(height: 12),
          Text('🏆 Jay'),
          SizedBox(height: 8),
          Text(
            'For testing every build,\nfinding bugs,\nand helping improve BusinessOS.\n\n❤️',
          ),
        ],
      ),
    );
  }
}
