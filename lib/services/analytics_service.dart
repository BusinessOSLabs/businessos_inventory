import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/app_constants.dart';
import 'settings_service.dart';

class AnalyticsService {
  static const String _installIdKey = 'businessos_analytics_install_id';
  static const String _firstInstallDateKey =
      'businessos_analytics_first_install_date';
  static const String _lastActiveDateKey =
      'businessos_analytics_last_active_date';
  static const String _sessionCountKey = 'businessos_analytics_session_count';

  final SettingsService settingsService;
  final FirebaseAnalytics _firebaseAnalytics = FirebaseAnalytics.instance;

  String? _installId;
  DateTime? _firstInstallDate;
  DateTime? _lastActiveDate;
  int _sessionCount = 0;

  AnalyticsService({required this.settingsService});

  String get appVersion => AppConstants.appVersion;
  String? get installId => _installId;
  DateTime? get firstInstallDate => _firstInstallDate;
  DateTime? get lastActiveDate => _lastActiveDate;
  int get sessionCount => _sessionCount;

  String get deviceType {
    if (kIsWeb) return 'web';

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'android';
      case TargetPlatform.iOS:
        return 'ios';
      case TargetPlatform.windows:
        return 'windows';
      case TargetPlatform.linux:
        return 'linux';
      case TargetPlatform.macOS:
        return 'macos';
      default:
        return 'unknown';
    }
  }

  bool get canTrack => settingsService.anonymousAnalyticsEnabled;

  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();

    _installId = prefs.getString(_installIdKey);
    _firstInstallDate = DateTime.tryParse(
      prefs.getString(_firstInstallDateKey) ?? '',
    );
    _lastActiveDate = DateTime.tryParse(
      prefs.getString(_lastActiveDateKey) ?? '',
    );
    _sessionCount = prefs.getInt(_sessionCountKey) ?? 0;

    _installId ??= 'bos_${now.microsecondsSinceEpoch}';
    _firstInstallDate ??= now;
    _lastActiveDate = now;
    _sessionCount += 1;

    await prefs.setString(_installIdKey, _installId!);
    await prefs.setString(
      _firstInstallDateKey,
      _firstInstallDate!.toIso8601String(),
    );
    await prefs.setString(
      _lastActiveDateKey,
      _lastActiveDate!.toIso8601String(),
    );
    await prefs.setInt(_sessionCountKey, _sessionCount);

    await _firebaseAnalytics.setAnalyticsCollectionEnabled(canTrack);

    if (canTrack) {
      await trackAppOpened();
    }
  }

  Map<String, Object> get _safeParameters {
    return {'app_version': appVersion, 'device_type': deviceType};
  }

  Future<void> _trackEvent(String eventName) async {
    if (!canTrack) return;

    await _firebaseAnalytics.logEvent(
      name: eventName,
      parameters: _safeParameters,
    );
  }

  Future<void> updateCollectionPreference() async {
    await _firebaseAnalytics.setAnalyticsCollectionEnabled(canTrack);
  }

  Future<void> trackAppOpened() async {
    await _trackEvent('businessos_app_opened');
  }

  Future<void> trackBusinessProfileCreated() async {
    await _trackEvent('business_profile_created');
  }

  Future<void> trackInventoryAdded() async {
    await _trackEvent('inventory_added');
  }

  Future<void> trackSaleRecorded() async {
    await _trackEvent('sale_recorded');
  }

  Future<void> trackExpenseRecorded() async {
    await _trackEvent('expense_recorded');
  }

  Future<void> trackExpenseEdited() async {
    await _trackEvent('expense_edited');
  }

  Future<void> trackExpenseDeleted() async {
    await _trackEvent('expense_deleted');
  }

  Future<void> trackReportsOpened() async {
    await _trackEvent('reports_opened');
  }

  Future<void> trackExpensesOpened() async {
    await _trackEvent('expenses_opened');
  }

  Future<void> trackCurrencyChanged() async {
    await _trackEvent('currency_changed');
  }

  Map<String, dynamic>? buildAnonymousPing({String? countryRegion}) {
    if (!canTrack || _installId == null) return null;

    return {
      'install_id': _installId,
      'app_version': appVersion,
      'first_install_date': _firstInstallDate?.toIso8601String(),
      'last_active_date': _lastActiveDate?.toIso8601String(),
      'session_count': _sessionCount,
      'country_region': countryRegion,
      'device_type': deviceType,
    };
  }

  Future<void> resetAnalyticsId() async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();

    _installId = 'bos_${now.microsecondsSinceEpoch}';
    _firstInstallDate = now;
    _lastActiveDate = now;
    _sessionCount = 1;

    await prefs.setString(_installIdKey, _installId!);
    await prefs.setString(
      _firstInstallDateKey,
      _firstInstallDate!.toIso8601String(),
    );
    await prefs.setString(
      _lastActiveDateKey,
      _lastActiveDate!.toIso8601String(),
    );
    await prefs.setInt(_sessionCountKey, _sessionCount);
  }

  Future<void> deleteAnalyticsData() async {
    final prefs = await SharedPreferences.getInstance();

    _installId = null;
    _firstInstallDate = null;
    _lastActiveDate = null;
    _sessionCount = 0;

    await prefs.remove(_installIdKey);
    await prefs.remove(_firstInstallDateKey);
    await prefs.remove(_lastActiveDateKey);
    await prefs.remove(_sessionCountKey);

    await _firebaseAnalytics.setAnalyticsCollectionEnabled(false);
  }
}
