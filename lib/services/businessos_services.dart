import 'activity_service.dart';
import 'analytics_service.dart';
import 'business_profile_service.dart';
import 'engine_storage_service.dart';
import 'expenses_service.dart';
import 'inventory_service.dart';
import 'reports_service.dart';
import 'sales_service.dart';
import 'settings_service.dart';
import 'sync_service.dart';

class BusinessOSServices {
  BusinessOSServices._();

  static final SettingsService settings = SettingsService();

  static final ActivityService activity = ActivityService();

  static final BusinessProfileService businessProfile =
      BusinessProfileService();

  static final ExpensesService expenses = ExpensesService();

  static final EngineStorageService engineStorage = EngineStorageService();

  static final InventoryService inventory = InventoryService();

  static final SalesService sales = SalesService();

  static final ReportsService reports = ReportsService();

  static final AnalyticsService analytics = AnalyticsService(
    settingsService: settings,
  );

  static final SyncService sync = SyncService();

  static Future<void> initialize() async {
    await settings.loadSettings();
    await businessProfile.loadProfile();

    // Restore the newer BusinessOS domain engines before the legacy
    // inventory and sales services are loaded.
    await engineStorage.initialize();

    await inventory.loadItems();
    await sales.loadSales();
    await activity.loadEvents();
    await expenses.loadExpenses();
    await analytics.initialize();
  }
}
