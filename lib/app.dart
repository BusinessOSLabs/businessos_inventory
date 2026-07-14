import 'dart:async';

import 'package:flutter/material.dart';

import 'screens/dashboard/dashboard_screen.dart';
import 'screens/startup/setup_screen.dart';
import 'screens/startup/startup_screen.dart';
import 'services/businessos_services.dart';

class BusinessOSApp extends StatefulWidget {
  const BusinessOSApp({super.key});

  @override
  State<BusinessOSApp> createState() => _BusinessOSAppState();
}

class _BusinessOSAppState extends State<BusinessOSApp> {
  bool _isReady = false;
  bool _startupComplete = false;
  bool _setupCompleted = false;
  String? _businessName;

  @override
  void initState() {
    super.initState();
    _loadApp();
  }

  Future<void> _loadApp() async {
    final minimumWelcomeTime = Future<void>.delayed(
      const Duration(milliseconds: 900),
    );

    try {
      await Future.wait([BusinessOSServices.initialize(), minimumWelcomeTime]);
    } catch (error, stackTrace) {
      debugPrint('BusinessOS startup failed: $error');
      debugPrintStack(stackTrace: stackTrace);

      await minimumWelcomeTime;
    }

    if (!mounted) return;

    final onboardingCompleted = BusinessOSServices.settings.onboardingCompleted;

    setState(() {
      _setupCompleted = onboardingCompleted;
      _businessName = BusinessOSServices.businessProfile.profile?.businessName;
      _startupComplete = true;
    });

    if (onboardingCompleted) {
      await Future<void>.delayed(const Duration(milliseconds: 650));
    }

    if (!mounted) return;

    setState(() {
      _isReady = true;
    });
  }

  void _handleSetupComplete() {
    setState(() {
      _setupCompleted = true;
      _businessName = BusinessOSServices.businessProfile.profile?.businessName;
    });
  }

  ThemeData get _theme {
    return ThemeData(
      colorSchemeSeed: Colors.deepPurple,
      useMaterial3: true,
      scaffoldBackgroundColor: const Color(0xFFF7F7FA),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BusinessOS Inventory',
      debugShowCheckedModeBanner: false,
      theme: _theme,
      home: !_isReady
          ? StartupScreen(
              businessName: _businessName,
              isReturningUser: _setupCompleted,
              startupComplete: _startupComplete,
            )
          : _setupCompleted
          ? const DashboardScreen()
          : SetupScreen(onSetupComplete: _handleSetupComplete),
    );
  }
}
