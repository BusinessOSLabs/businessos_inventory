import 'package:shared_preferences/shared_preferences.dart';

import '../core/app_constants.dart';

class SettingsService {
  static const String _analyticsKey = 'businessos_anonymous_analytics_enabled';
  static const String _currencySymbolKey = 'businessos_currency_symbol';
  static const String _currencyCodeKey = 'businessos_currency_code';
  static const String _currencyNameKey = 'businessos_currency_name';
  static const String _onboardingCompletedKey =
      'businessos_onboarding_completed';

  bool _anonymousAnalyticsEnabled = AppConstants.analyticsEnabledByDefault;
  bool _onboardingCompleted = false;

  String _currencySymbol = '';
  String _currencyCode = '';
  String _currencyName = '';

  bool get anonymousAnalyticsEnabled => _anonymousAnalyticsEnabled;
  bool get onboardingCompleted => _onboardingCompleted;

  bool get hasCurrency =>
      _currencyCode.isNotEmpty &&
      _currencyName.isNotEmpty &&
      _currencySymbol.isNotEmpty;

  String get currencySymbol => _currencySymbol;
  String get currencyCode => _currencyCode;
  String get currencyName => _currencyName;

  Future<void> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();

    _anonymousAnalyticsEnabled =
        prefs.getBool(_analyticsKey) ?? AppConstants.analyticsEnabledByDefault;

    _currencySymbol = prefs.getString(_currencySymbolKey) ?? '';
    _currencyCode = prefs.getString(_currencyCodeKey) ?? '';
    _currencyName = prefs.getString(_currencyNameKey) ?? '';

    final savedOnboardingStatus = prefs.getBool(_onboardingCompletedKey);

    if (savedOnboardingStatus != null) {
      _onboardingCompleted = savedOnboardingStatus;
    } else {
      // Existing users who already selected a currency should not be forced
      // through first-time setup after this update.
      _onboardingCompleted = hasCurrency;

      if (_onboardingCompleted) {
        await prefs.setBool(_onboardingCompletedKey, true);
      }
    }
  }

  Future<void> setAnonymousAnalyticsEnabled(bool enabled) async {
    _anonymousAnalyticsEnabled = enabled;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_analyticsKey, enabled);
  }

  Future<void> setCurrency({
    required String code,
    required String name,
    required String symbol,
  }) async {
    if (code.trim().isEmpty || name.trim().isEmpty || symbol.trim().isEmpty) {
      return;
    }

    _currencyCode = code.trim().toUpperCase();
    _currencyName = name.trim();
    _currencySymbol = symbol.trim();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_currencyCodeKey, _currencyCode);
    await prefs.setString(_currencyNameKey, _currencyName);
    await prefs.setString(_currencySymbolKey, _currencySymbol);
  }

  Future<void> completeOnboarding() async {
    if (!hasCurrency) return;

    _onboardingCompleted = true;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_onboardingCompletedKey, true);
  }

  Future<void> resetOnboarding() async {
    _onboardingCompleted = false;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_onboardingCompletedKey, false);
  }

  Future<void> setCurrencySymbol(String symbol) async {
    if (symbol.trim().isEmpty) return;

    _currencySymbol = symbol.trim();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_currencySymbolKey, _currencySymbol);
  }

  Future<void> resetPrivacyChoices() async {
    _anonymousAnalyticsEnabled = AppConstants.analyticsEnabledByDefault;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_analyticsKey, _anonymousAnalyticsEnabled);
  }
}
