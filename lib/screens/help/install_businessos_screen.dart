import 'package:flutter/material.dart';

class InstallBusinessOSScreen extends StatelessWidget {
  const InstallBusinessOSScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Install BusinessOS')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Install BusinessOS',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 12),
          Text(
            'Installing BusinessOS gives you the best experience. Once installed, it opens like a normal app, starts faster, and supports offline use for many day-to-day tasks.',
            style: TextStyle(color: Colors.grey.shade700, fontSize: 16),
          ),

          const SizedBox(height: 28),

          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Row(
                    children: [
                      Icon(Icons.android, size: 30),
                      SizedBox(width: 10),
                      Text(
                        'Android',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 16),
                  Text('1. Open BusinessOS in Google Chrome.'),
                  SizedBox(height: 8),
                  Text('2. Tap the ⋮ menu in the top-right corner.'),
                  SizedBox(height: 8),
                  Text('3. Tap "Install app" or "Add to Home Screen".'),
                  SizedBox(height: 8),
                  Text('4. Tap Install.'),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),

          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Row(
                    children: [
                      Icon(Icons.phone_iphone, size: 30),
                      SizedBox(width: 10),
                      Text(
                        'iPhone / iPad',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 16),
                  Text('1. Open BusinessOS in Safari.'),
                  SizedBox(height: 8),
                  Text('2. Tap the Share button.'),
                  SizedBox(height: 8),
                  Text('3. Tap "Add to Home Screen".'),
                  SizedBox(height: 8),
                  Text('4. Tap Add.'),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          Card(
            color: Color(0xFFF5F2FF),
            child: Padding(
              padding: EdgeInsets.all(18),
              child: Column(
                children: [
                  Icon(Icons.check_circle, color: Colors.deepPurple, size: 36),
                  SizedBox(height: 12),
                  Text(
                    'Why install BusinessOS?',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                  SizedBox(height: 12),
                  Text('✓ Opens like a normal app'),
                  Text('✓ Faster startup'),
                  Text('✓ Better full-screen experience'),
                  Text('✓ Offline support for many features'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
