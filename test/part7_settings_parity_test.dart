import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart' as legacy_provider;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:finledger/core/api/dio_client.dart';
import 'package:finledger/core/services/loading_service.dart';
import 'package:finledger/core/services/token_service.dart';
import 'package:finledger/features/accounting/data/services/accounting_service.dart';
import 'package:finledger/features/accounting/presentation/chart_of_accounts_screen.dart';
import 'package:finledger/features/auth/presentation/providers/auth_provider.dart';
import 'package:finledger/features/settings/data/services/settings_service.dart';
import 'package:finledger/features/settings/presentation/company_settings_screen.dart';
import 'package:finledger/features/settings/presentation/fiscal_years_screen.dart';
import 'package:finledger/features/settings/presentation/master_setup_screen.dart';
import 'package:finledger/features/settings/presentation/role_management_screen.dart';
import 'package:finledger/features/settings/presentation/settings_screen.dart';
import 'package:finledger/features/settings/presentation/user_management_screen.dart';
import 'package:finledger/l10n/app_localizations.dart';
import 'package:finledger/shared/models/user_profile.dart';

class _StubSettingsAdapter implements HttpClientAdapter {
  final dynamic Function(RequestOptions options, Map<String, dynamic>? payload)
      handler;
  final List<({String method, String path, Map<String, dynamic>? payload})>
      requests = [];

  _StubSettingsAdapter(this.handler);

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    Map<String, dynamic>? payload;
    if (requestStream != null) {
      final chunks = await requestStream.toList();
      final bytes = chunks.expand((e) => e).toList();
      if (bytes.isNotEmpty) {
        final raw = utf8.decode(bytes, allowMalformed: true);
        if (raw.trim().startsWith('{')) {
          payload = Map<String, dynamic>.from(jsonDecode(raw) as Map);
        }
      }
    }
    requests.add((
      method: options.method.toUpperCase(),
      path: options.path,
      payload: payload,
    ));
    final body = handler(options, payload);
    return ResponseBody.fromString(
      jsonEncode(body),
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }
}

Future<(TokenService, DioClient)> _createHarness(
  _StubSettingsAdapter adapter,
) async {
  final tokenService = TokenService();
  await tokenService.saveTokens(
    accessToken: 'test-access',
    refreshToken: 'test-refresh',
    user: UserProfile(
      id: '1',
      email: 'admin@finledger.ae',
      fullName: 'Settings Admin',
      role: 'ADMIN',
      permissions: const [
        'COMPANY_VIEW',
        'COMPANY_EDIT',
        'SETTINGS_VIEW',
        'SETTINGS_EDIT',
        'USER_VIEW',
        'USER_CREATE',
        'USER_EDIT',
        'ROLE_VIEW',
        'ROLE_EDIT',
        'ACCOUNT_VIEW',
        'ACCOUNT_CREATE',
        'ACCOUNT_EDIT',
      ],
      company: const Company(
        id: '1',
        name: 'BSB Trading LLC',
        trn: '100234891000003',
      ),
    ),
  );
  final dioClient = DioClient(
    tokenService: tokenService,
    loadingService: LoadingService(),
  );
  dioClient.dio.httpClientAdapter = adapter;
  return (tokenService, dioClient);
}

Widget _wrapApp(
  TokenService tokenService,
  DioClient dioClient,
  Widget child, {
  Locale locale = const Locale('en'),
}) {
  return legacy_provider.MultiProvider(
    providers: [
      legacy_provider.ChangeNotifierProvider<TokenService>.value(
        value: tokenService,
      ),
      legacy_provider.Provider<DioClient>.value(value: dioClient),
    ],
    child: ProviderScope(
      overrides: [
        tokenServiceProvider.overrideWithValue(tokenService),
        dioClientProvider.overrideWithValue(dioClient),
      ],
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: child),
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Part 7 Settings Module Parity Tests', () {
    testWidgets('FiscalYearsScreen renders periods and closes open period',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final adapter = _StubSettingsAdapter((req, _) {
        if (req.path == '/fiscal-years' && req.method == 'GET') {
          return [
            {
              'id': 1,
              'name': 'FY2026',
              'startDate': '2026-01-01',
              'endDate': '2026-12-31',
              'status': 'OPEN',
              'periods': [
                {
                  'id': 10,
                  'fiscalYearId': 1,
                  'periodNo': 1,
                  'startDate': '2026-01-01',
                  'endDate': '2026-01-31',
                  'status': 'OPEN',
                },
              ],
            },
          ];
        }
        if (req.path == '/fiscal-periods/10/close') {
          return {
            'id': 10,
            'fiscalYearId': 1,
            'periodNo': 1,
            'startDate': '2026-01-01',
            'endDate': '2026-01-31',
            'status': 'CLOSED',
          };
        }
        return {};
      });
      final (ts, dio) = await _createHarness(adapter);

      await tester.pumpWidget(
        _wrapApp(
          ts,
          dio,
          FiscalYearsScreen(settingsService: SettingsService(dioClient: dio)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('FY2026'), findsOneWidget);
      expect(find.text('Close Period'), findsOneWidget);

      await tester.tap(find.text('Close Period'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Close Period'));
      await tester.pumpAndSettle();

      expect(
        adapter.requests.any((r) => r.path == '/fiscal-periods/10/close'),
        isTrue,
      );
    });

    testWidgets('RoleManagementScreen toggles permission and saves role',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final adapter = _StubSettingsAdapter((req, payload) {
        if (req.path == '/roles' && req.method == 'GET') {
          return [
            {
              'id': 5,
              'name': 'ACCOUNTANT',
              'description': 'GL team role',
              'permissions': ['JOURNAL_VIEW'],
            },
          ];
        }
        if (req.path == '/roles/permissions') {
          return [
            {
              'id': 1,
              'code': 'JOURNAL_VIEW',
              'module': 'ACCOUNTING',
              'description': 'View journals',
            },
            {
              'id': 2,
              'code': 'JOURNAL_POST',
              'module': 'ACCOUNTING',
              'description': 'Post journals',
            },
          ];
        }
        if (req.path == '/roles/5' && req.method == 'PUT') {
          return {
            'id': 5,
            'name': payload?['name'] ?? 'ACCOUNTANT',
            'description': payload?['description'],
            'permissions': payload?['permissionCodes'] ?? const [],
          };
        }
        return {};
      });
      final (ts, dio) = await _createHarness(adapter);

      await tester.pumpWidget(
        _wrapApp(
          ts,
          dio,
          RoleManagementScreen(settingsService: SettingsService(dioClient: dio)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('ACCOUNTANT'), findsOneWidget);
      await tester.tap(find.text('Configure Role'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('JOURNAL_POST'));
      await tester.pump();
      await tester.tap(find.text('Save Role & Permissions'));
      await tester.pumpAndSettle();

      final putReq = adapter.requests
          .firstWhere((r) => r.method == 'PUT' && r.path == '/roles/5');
      expect(putReq.payload?['permissionCodes'], contains('JOURNAL_POST'));
    });

    testWidgets('UserManagementScreen displays users and unlocks locked account',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final adapter = _StubSettingsAdapter((req, payload) {
        if (req.path == '/users' && req.method == 'GET') {
          return {
            'content': [
              {
                'id': 12,
                'fullName': 'Tariq Mansoor',
                'email': 'tariq@bsb.ae',
                'status': 'LOCKED',
                'roles': ['SALES'],
              },
            ],
            'totalElements': 1,
          };
        }
        if (req.path == '/roles') {
          return [
            {'id': 3, 'name': 'SALES', 'permissions': []},
          ];
        }
        if (req.path == '/users/12' && req.method == 'PUT') {
          return {
            'id': 12,
            'fullName': 'Tariq Mansoor',
            'email': 'tariq@bsb.ae',
            'status': 'ACTIVE',
            'roles': ['SALES'],
          };
        }
        return {};
      });
      final (ts, dio) = await _createHarness(adapter);

      await tester.pumpWidget(
        _wrapApp(
          ts,
          dio,
          UserManagementScreen(settingsService: SettingsService(dioClient: dio)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Tariq Mansoor'), findsOneWidget);
      await tester.tap(find.text('Unlock'));
      await tester.pumpAndSettle();

      final putReq = adapter.requests
          .firstWhere((r) => r.method == 'PUT' && r.path == '/users/12');
      expect(putReq.payload?['status'], 'ACTIVE');
    });

    testWidgets('MasterSetupScreen renders tabs cleanly without overflow',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final adapter = _StubSettingsAdapter((req, _) {
        if (req.path == '/bank-accounts') {
          return [
            {
              'id': 1,
              'name': 'ENBD Main',
              'bankName': 'Emirates NBD',
              'currencyCode': 'AED',
              'accountKind': 'BANK',
              'glAccountId': 2,
            },
          ];
        }
        if (req.path == '/tax-rates') {
          return [
            {'id': 1, 'code': 'VAT5', 'name': 'Standard 5%', 'rate': 5.0, 'taxType': 'STANDARD'},
          ];
        }
        if (req.path == '/currencies') {
          return [
            {'code': 'AED', 'name': 'UAE Dirham', 'symbol': 'AED', 'decimalPlaces': 2},
          ];
        }
        if (req.path == '/number-series') {
          return [
            {'id': 1, 'docType': 'INVOICE', 'prefix': 'INV-2026-', 'nextNumber': 10, 'padding': 4},
          ];
        }
        if (req.path == '/audit-logs') {
          return {'content': [], 'totalElements': 0};
        }
        if (req.path == '/accounts') return {'content': []};
        return [];
      });
      final (ts, dio) = await _createHarness(adapter);

      await tester.pumpWidget(
        _wrapApp(
          ts,
          dio,
          MasterSetupScreen(settingsService: SettingsService(dioClient: dio)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('ENBD Main'), findsOneWidget);
      await tester.tap(find.text('Tax Rates'));
      await tester.pumpAndSettle();
      expect(find.text('VAT5 - Standard 5%'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'ChartOfAccountsScreen renders accounts and submits Edit PUT /accounts/{id}',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final adapter = _StubSettingsAdapter((req, payload) {
        if (req.path == '/accounts/tree') {
          return [
            {
              'id': 20,
              'code': '5100',
              'name': 'Office Supplies',
              'accountType': 'EXPENSE',
              'normalBalance': 'DEBIT',
              'isGroup': false,
              'isActive': true,
              'currentBalance': 1250.0,
              'currencyCode': 'AED',
            },
          ];
        }
        if (req.path == '/accounts/20' && req.method == 'PUT') {
          return {
            'id': 20,
            'code': payload?['code'] ?? '5100',
            'name': payload?['name'] ?? 'Office Stationery',
            'accountType': 'EXPENSE',
            'normalBalance': 'DEBIT',
            'isGroup': false,
            'isActive': true,
            'currentBalance': 1250.0,
            'currencyCode': 'AED',
          };
        }
        return {};
      });
      final (ts, dio) = await _createHarness(adapter);

      await tester.pumpWidget(
        _wrapApp(
          ts,
          dio,
          ChartOfAccountsScreen(
            accountingService: AccountingService(dioClient: dio),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Office Supplies'), findsOneWidget);
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Account Name *'),
        'Office Stationery',
      );
      await tester.tap(find.text('Save Changes'));
      await tester.pumpAndSettle();

      final putReq = adapter.requests
          .firstWhere((r) => r.method == 'PUT' && r.path == '/accounts/20');
      expect(putReq.payload?['name'], 'Office Stationery');
    });

    testWidgets('SettingsScreen & CompanySettingsScreen render Arabic RTL cleanly',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final adapter = _StubSettingsAdapter((req, _) {
        if (req.path == '/companies/current') {
          return {
            'id': 1,
            'legalName': 'شركة النخبة للتجارة',
            'countryCode': 'AE',
            'baseCurrency': 'AED',
            'fiscalYearStartMonth': 1,
          };
        }
        return {};
      });
      final (ts, dio) = await _createHarness(adapter);

      await tester.pumpWidget(
        _wrapApp(
          ts,
          dio,
          SettingsScreen(settingsService: SettingsService(dioClient: dio)),
          locale: const Locale('ar'),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('شركة النخبة للتجارة'), findsOneWidget);

      await tester.pumpWidget(
        _wrapApp(
          ts,
          dio,
          CompanySettingsScreen(
            settingsService: SettingsService(dioClient: dio),
          ),
          locale: const Locale('ar'),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
