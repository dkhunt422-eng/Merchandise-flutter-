import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'core/app_shell.dart';
import 'core/auth/auth_controller.dart';
import 'core/auth/auth_repository.dart';
import 'core/auth/token_store.dart';
import 'core/network/api_client.dart';
import 'core/theme/app_colors.dart';
import 'features/auth/login_screen.dart';
import 'features/dashboard/dashboard_repository.dart';
import 'features/access/access_repository.dart';
import 'features/finance/finance_repository.dart';
import 'features/billing/billing_repository.dart';
import 'features/billing/sales_order_repository.dart';
import 'features/settings/app_preferences_controller.dart';
import 'features/settings/settings_repository.dart';
import 'features/reports/reports_repository.dart';
import 'features/audit/audit_log_repository.dart';
import 'features/inventory/inventory_repository.dart';
import 'features/notifications/notification_repository.dart';
import 'features/parties/party_repository.dart';
import 'features/production/production_repository.dart';
import 'features/purchasing/purchase_repository.dart';
import 'features/workforce/workforce_repository.dart';

export 'core/app_shell.dart' show AppShell;

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final tokenStore = TokenStore();
  final api = ApiClient(tokenStore);
  final settingsRepository = SettingsRepository(api);
  final preferences = AppPreferencesController(settingsRepository);
  final auth = AuthController(AuthRepository(api, tokenStore), tokenStore);
  api.onUnauthorized = auth.expireSession;
  int? observedUserId;
  auth.addListener(() {
    final userId = auth.user?.id;
    if (userId != observedUserId) {
      observedUserId = userId;
      unawaited(preferences.loadForUser(userId));
    }
  });
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthController>.value(value: auth),
        Provider<ApiClient>.value(value: api),
        Provider<InventoryRepository>(create: (_) => InventoryRepository(api)),
        Provider<DashboardRepository>(create: (_) => DashboardRepository(api)),
        Provider<PartyRepository>(create: (_) => PartyRepository(api)),
        Provider<WorkforceRepository>(create: (_) => WorkforceRepository(api)),
        Provider<ProductionRepository>(
          create: (_) => ProductionRepository(api),
        ),
        Provider<BillingRepository>(create: (_) => BillingRepository(api)),
        Provider<SalesOrderRepository>(
          create: (_) => SalesOrderRepository(api),
        ),
        Provider<PurchaseRepository>(create: (_) => PurchaseRepository(api)),
        Provider<FinanceRepository>(create: (_) => FinanceRepository(api)),
        Provider<AccessRepository>(create: (_) => AccessRepository(api)),
        Provider<SettingsRepository>.value(value: settingsRepository),
        Provider<ReportsRepository>(create: (_) => ReportsRepository(api)),
        Provider<AuditLogRepository>(create: (_) => AuditLogRepository(api)),
        ChangeNotifierProvider<AppPreferencesController>.value(
          value: preferences,
        ),
        Provider<NotificationRepository>(
          create: (_) => NotificationRepository(api),
        ),
      ],
      child: const RajSilverApp(),
    ),
  );
  auth.restoreSession();
}

class RajSilverApp extends StatelessWidget {
  const RajSilverApp({super.key});

  @override
  Widget build(BuildContext context) {
    final preferences = context.watch<AppPreferencesController>();
    final platformBrightness =
        WidgetsBinding.instance.platformDispatcher.platformBrightness;
    final brightness = switch (preferences.themeMode) {
      ThemeMode.light => Brightness.light,
      ThemeMode.dark => Brightness.dark,
      ThemeMode.system => platformBrightness,
    };
    setAppColorMode(brightness);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'merchandise',
      theme: ThemeData(
        useMaterial3: true,
        visualDensity: preferences.compactMode
            ? VisualDensity.compact
            : VisualDensity.standard,
        scaffoldBackgroundColor: page,
        colorScheme: ColorScheme.fromSeed(seedColor: blue),
        fontFamily: 'Roboto',
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: ink,
          elevation: 0,
          systemOverlayStyle: SystemUiOverlayStyle.dark,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: page,
          hintStyle: const TextStyle(color: Colors.grey, fontSize: 14),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 15,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: const BorderSide(color: line),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: const BorderSide(color: line),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: const BorderSide(color: blue),
          ),
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        visualDensity: preferences.compactMode
            ? VisualDensity.compact
            : VisualDensity.standard,
        scaffoldBackgroundColor: const Color(0xFF14161A),
        colorScheme: ColorScheme.fromSeed(
          seedColor: blue,
          brightness: Brightness.dark,
          surface: const Color(0xFF1D2026),
        ),
        fontFamily: 'Roboto',
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF1D2026),
          foregroundColor: Color(0xFFF1F3F6),
          systemOverlayStyle: SystemUiOverlayStyle.light,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFF1D2026),
          hintStyle: const TextStyle(color: Color(0xFFADB5C2), fontSize: 14),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 15,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: const BorderSide(color: Color(0xFF454B56)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: const BorderSide(color: Color(0xFF454B56)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: const BorderSide(color: blue),
          ),
        ),
      ),
      themeMode: preferences.themeMode,
      home: Consumer<AuthController>(
        builder: (context, auth, _) => switch (auth.status) {
          AuthStatus.initializing => const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          ),
          AuthStatus.signedIn => const AppShell(),
          AuthStatus.signedOut => const LoginScreen(),
        },
      ),
    );
  }
}

// ============================================================
