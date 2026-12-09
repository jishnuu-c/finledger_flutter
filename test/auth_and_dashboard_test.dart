import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:finledger/core/api/dio_client.dart';
import 'package:finledger/core/services/token_service.dart';
import 'package:finledger/core/services/loading_service.dart';
import 'package:finledger/features/auth/data/auth_service.dart';
import 'package:finledger/features/auth/presentation/providers/auth_provider.dart';
import 'package:finledger/shared/models/user_profile.dart';
import 'package:finledger/features/dashboard/data/dashboard_models.dart';
import 'package:finledger/features/dashboard/data/dashboard_service.dart';

class _DashboardStubAdapter implements HttpClientAdapter {
  final dynamic Function(RequestOptions options) handler;

  _DashboardStubAdapter(this.handler);

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final payload = handler(options);
    final bytes = utf8.encode(jsonEncode(payload));
    return ResponseBody.fromBytes(
      bytes,
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('AuthService Lockout & Login Tests', () {
    test('Records failed attempts and locks out after 5 failures', () async {
      final tokenService = TokenService();
      final loadingService = LoadingService();
      final dioClient = DioClient(
        tokenService: tokenService,
        loadingService: loadingService,
      );

      final authService = AuthService(
        dioClient: dioClient,
        tokenService: tokenService,
      );

      // Attempt 1 to 4 should not be locked out
      for (int i = 1; i <= 4; i++) {
        final result = await authService.recordFailedAttempt();
        expect(result.success, false);
        expect(result.isLockedOut, false);
        expect(result.message, contains('${5 - i} attempt'));
      }

      // Attempt 5 should trigger lockout
      final lockoutResult = await authService.recordFailedAttempt();
      expect(lockoutResult.success, false);
      expect(lockoutResult.isLockedOut, true);
      expect(
        lockoutResult.message,
        contains('Account temporarily locked after 5 failed attempts'),
      );

      // Check remaining lockout seconds is non-null
      final remaining = await authService.getRemainingLockoutSeconds();
      expect(remaining, isNotNull);
      expect(remaining! > 0, true);
    });

    test('Saves and retrieves remembered email', () async {
      final tokenService = TokenService();
      final loadingService = LoadingService();
      final dioClient = DioClient(
        tokenService: tokenService,
        loadingService: loadingService,
      );

      final authService = AuthService(
        dioClient: dioClient,
        tokenService: tokenService,
      );

      await authService.login(
        email: 'admin@finledger.com',
        password: 'password',
        rememberMe: true,
      );

      final saved = await authService.getRememberedEmail();
      expect(saved, 'admin@finledger.com');
    });

    test('UserProfile parses Spring Boot AuthResponse payload correctly', () {
      final authResponseJson = {
        "accessToken": "test_access_token",
        "refreshToken": "test_refresh_token",
        "user": {
          "id": 1,
          "companyId": 1,
          "email": "admin@finledger.com",
          "fullName": "System Administrator",
          "status": "ACTIVE",
          "roles": ["ADMIN"],
          "lastLoginAt": "2026-11-16T08:57:10.682312300Z",
          "createdAt": "2026-11-13T05:49:46.207Z",
        },
        "permissions": ["USER_VIEW", "ITEM_EDIT", "INVOICE_CREATE"],
      };

      final profile = UserProfile.fromJson(authResponseJson);
      expect(profile.id, '1');
      expect(profile.email, 'admin@finledger.com');
      expect(profile.fullName, 'System Administrator');
      expect(profile.role, 'System Administrator');
      expect(profile.permissions, contains('USER_VIEW'));
      expect(profile.permissions, contains('ITEM_EDIT'));
    });

    test('UserProfile parses Spring Boot MeResponse payload correctly', () {
      final meResponseJson = {
        "user": {
          "id": 2,
          "companyId": 1,
          "email": "controller@bsbtrading.ae",
          "fullName": "Financial Controller",
          "roles": ["CONTROLLER"],
        },
        "company": {
          "id": 1,
          "legalName": "BSB Trading LLC",
          "trn": "100234567800003",
          "countryCode": "AE",
          "baseCurrency": "AED",
        },
        "permissions": ["DASHBOARD_VIEW", "LEDGER_VIEW"],
      };

      final profile = UserProfile.fromJson(meResponseJson);
      expect(profile.id, '2');
      expect(profile.email, 'controller@bsbtrading.ae');
      expect(profile.role, 'Financial Controller');
      expect(profile.company.name, 'BSB Trading LLC');
      expect(profile.company.trn, '100234567800003');
      expect(profile.company.currency, 'AED');
    });

    test('Riverpod AuthNotifier builds initial state from TokenService', () {
      final tokenService = TokenService();
      final loadingService = LoadingService();
      final dioClient = DioClient(
        tokenService: tokenService,
        loadingService: loadingService,
      );

      final container = ProviderContainer(
        overrides: [
          tokenServiceProvider.overrideWithValue(tokenService),
          dioClientProvider.overrideWithValue(dioClient),
        ],
      );
      addTearDown(container.dispose);

      final authState = container.read(authNotifierProvider);
      expect(authState.status, AuthStatus.unauthenticated);
      expect(authState.isLoading, false);
      expect(authState.isLockedOut, false);
    });
  });

  group('Dashboard Models & Service Tests', () {
    test(
      'DashboardService fetches and parses /dashboard/summary API payload',
      () async {
        final tokenService = TokenService();
        final loadingService = LoadingService();
        final dioClient = DioClient(
          tokenService: tokenService,
          loadingService: loadingService,
        );
        dioClient.dio.httpClientAdapter = _DashboardStubAdapter((req) {
          if (req.path == '/dashboard/summary') {
            return {
              'totalRevenueYtd': 2485300.00,
              'totalExpensesYtd': 1692140.00,
              'accountsReceivable': 384920.00,
              'cashAndBank': 918450.00,
              'accountsPayable': 213640.00,
              'openPipelineValue': 1264000.00,
              'openPipelineCount': 31,
              'totalInventoryValue': 612500.00,
              'lowStockItemCount': 7,
              'expensesAwaitingApprovalCount': 9,
              'expensesAwaitingApprovalAmount': 14860.00,
              'overdueActivitiesCount': 2,
              'monthlyRevenueExpenses': [
                {'month': 'May', 'revenue': 350000.0, 'expenses': 220000.0},
                {'month': 'Oct', 'revenue': 420000.0, 'expenses': 260000.0},
              ],
              'receivablesAgeing': {
                'current': 184200.00,
                'days1To30': 98400.00,
                'days31To60': 62100.00,
                'days61To90': 28620.00,
                'over90': 11600.00,
              },
              'recentTransactions': [
                {
                  'id': 1,
                  'date': '2026-10-31',
                  'type': 'INVOICE',
                  'reference': 'INV-2026-0412',
                  'description': 'Enterprise sale',
                  'amount': 42525.00,
                  'status': 'POSTED',
                },
              ],
            };
          }
          return {};
        });

        final service = DashboardService(dioClient: dioClient);
        final result = await service.getSummary();

        expect(result.financial.revenueYtd, 2485300.00);
        expect(result.financial.accountsPayable, 213640.00);
        expect(result.operational.totalInventoryValue, 612500.00);
        expect(result.monthlyRevenueExpenses.length, 2);
        expect(result.recentTransactions.length, 1);
        expect(result.recentTransactions.first.reference, 'INV-2026-0412');
      },
    );

    test(
      'DashboardSummary.fromJson parses flat Spring Boot / Angular payload',
      () {
        final summary = DashboardSummary.fromJson({
          'totalRevenueYtd': 31470.00,
          'totalExpensesYtd': 33900.00,
          'accountsReceivable': 0.00,
          'cashAndBank': 52750.00,
          'accountsPayable': 256200.00,
          'openPipelineValue': 0.00,
          'openPipelineCount': 0,
          'totalInventoryValue': 265600.00,
          'lowStockItemCount': 0,
          'expensesAwaitingApprovalCount': 0,
          'expensesAwaitingApprovalAmount': 0.00,
          'overdueActivitiesCount': 2,
          'monthlyRevenueExpenses': [
            {'month': 'Dec 2026', 'revenue': 31470.00, 'expenses': 33900.00},
          ],
          'receivablesAgeing': {
            'current': 0.0,
            'days1To30': 0.0,
            'days31To60': 0.0,
            'days61To90': 0.0,
            'over90': 0.0,
          },
          'recentTransactions': [
            {
              'date': '2026-12-01',
              'type': 'INVOICE',
              'reference': 'INV-001',
              'description': 'Test sale',
              'amount': 31470.00,
              'status': 'POSTED',
            },
          ],
        });

        expect(summary.financial.revenueYtd, 31470.00);
        expect(summary.financial.expensesYtd, 33900.00);
        expect(summary.financial.cashAndBank, 52750.00);
        expect(summary.financial.accountsPayable, 256200.00);
        expect(summary.operational.totalInventoryValue, 265600.00);
        expect(summary.operational.overdueActivitiesCount, 2);
        expect(summary.monthlyRevenueExpenses.first.month, 'Dec 2026');
        expect(summary.recentTransactions.first.status, 'POSTED');
      },
    );
  });
}
