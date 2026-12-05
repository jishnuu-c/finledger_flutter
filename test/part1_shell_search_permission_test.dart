import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart' as legacy_provider;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:finledger/core/api/dio_client.dart';
import 'package:finledger/core/services/global_search_service.dart';
import 'package:finledger/core/services/loading_service.dart';
import 'package:finledger/core/services/token_service.dart';
import 'package:finledger/features/auth/presentation/providers/auth_provider.dart';
import 'package:finledger/l10n/app_localizations.dart';
import 'package:finledger/shared/models/user_profile.dart';
import 'package:finledger/shared/widgets/app_shell.dart';
import 'package:finledger/shared/widgets/has_permission.dart';
import 'package:finledger/shared/widgets/language_switcher.dart';
import 'package:finledger/shared/widgets/sidebar.dart';

class _StubSearchHttpAdapter implements HttpClientAdapter {
  final List<RequestOptions> capturedRequests = [];

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    capturedRequests.add(options);
    final path = options.path;
    Map<String, dynamic> payload = {'content': []};

    if (path.endsWith('/invoices')) {
      payload = {
        'content': [
          {
            'id': 101,
            'invoiceNo': 'INV-2026-0101',
            'customerName': 'Al Noor Trading',
            'total': 15750.0,
            'currencyCode': 'AED',
          },
        ],
      };
    } else if (path.endsWith('/customers')) {
      payload = {
        'content': [
          {
            'id': 201,
            'code': 'CUS-009',
            'name': 'Al Noor Trading',
            'phone': '+971501112233',
            'currencyCode': 'AED',
          },
        ],
      };
    } else if (path.endsWith('/items')) {
      payload = {
        'content': [
          {
            'id': 301,
            'sku': 'SKU-ALN-1',
            'name': 'Al Noor Filtration Kit',
            'totalOnHand': 25,
            'unit': 'PCS',
            'salesPrice': 450,
          },
        ],
      };
    } else if (path.endsWith('/leads')) {
      payload = {
        'content': [
          {
            'id': 401,
            'contactName': 'Tariq Noor',
            'companyName': 'Noor Logistics',
            'email': 'tariq@noor.ae',
            'status': 'QUALIFIED',
          },
        ],
      };
    }

    return ResponseBody.fromString(
      jsonEncode(payload),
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

  group('HasPermission Widget Tests', () {
    Widget wrapWithToken({
      required TokenService tokenService,
      required Widget child,
    }) {
      return legacy_provider.ChangeNotifierProvider<TokenService>.value(
        value: tokenService,
        child: ProviderScope(
          overrides: [
            tokenServiceProvider.overrideWithValue(tokenService),
          ],
          child: MaterialApp(
            home: Scaffold(body: child),
          ),
        ),
      );
    }

    testWidgets('hides child when unauthenticated and permission is required', (tester) async {
      final tokenService = TokenService();

      await tester.pumpWidget(
        wrapWithToken(
          tokenService: tokenService,
          child: const HasPermission(
            permission: 'INVOICE_CREATE',
            fallback: Text('NO_ACCESS'),
            child: Text('CREATE_INVOICE_BTN'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('CREATE_INVOICE_BTN'), findsNothing);
      expect(find.text('NO_ACCESS'), findsOneWidget);
    });

    testWidgets('renders child when permissions list is empty', (tester) async {
      final tokenService = TokenService();

      await tester.pumpWidget(
        wrapWithToken(
          tokenService: tokenService,
          child: const HasPermission.any(
            permissions: [],
            child: Text('PUBLIC_CHILD'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('PUBLIC_CHILD'), findsOneWidget);
    });

    testWidgets('evaluates single & OR permissions and reacts to token updates', (tester) async {
      final tokenService = TokenService();

      await tester.pumpWidget(
        wrapWithToken(
          tokenService: tokenService,
          child: const Column(
            children: [
              HasPermission(
                permission: 'INVOICE_VIEW',
                child: Text('CAN_VIEW_INVOICE'),
              ),
              HasPermission.any(
                permissions: ['ADMIN_ONLY', 'BILL_VIEW'],
                child: Text('CAN_VIEW_BILL'),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('CAN_VIEW_INVOICE'), findsNothing);
      expect(find.text('CAN_VIEW_BILL'), findsNothing);

      // Grant INVOICE_VIEW only
      await tokenService.saveTokens(
        accessToken: 'jwt',
        refreshToken: 'ref',
        user: const UserProfile(
          id: '1',
          email: 'sales@finledger.com',
          fullName: 'Sales User',
          role: 'Sales',
          permissions: ['INVOICE_VIEW'],
          company: Company(id: '1', name: 'BSB', trn: '123'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('CAN_VIEW_INVOICE'), findsOneWidget);
      expect(find.text('CAN_VIEW_BILL'), findsNothing);

      // Grant BILL_VIEW
      await tokenService.saveTokens(
        accessToken: 'jwt',
        refreshToken: 'ref',
        user: const UserProfile(
          id: '1',
          email: 'ap@finledger.com',
          fullName: 'AP User',
          role: 'Accountant',
          permissions: ['BILL_VIEW'],
          company: Company(id: '1', name: 'BSB', trn: '123'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('CAN_VIEW_INVOICE'), findsNothing);
      expect(find.text('CAN_VIEW_BILL'), findsOneWidget);
    });
  });

  group('GlobalSearchService Tests', () {
    test('returns empty list when term < 2 chars and queries permitted modules >= 2 chars', () async {
      final tokenService = TokenService();
      await tokenService.saveTokens(
        accessToken: 'jwt',
        refreshToken: 'ref',
        user: const UserProfile(
          id: '1',
          email: 'controller@finledger.com',
          fullName: 'Controller',
          role: 'Controller',
          permissions: ['INVOICE_VIEW', 'CUSTOMER_VIEW', 'ITEM_VIEW', 'CRM_VIEW_ALL'],
          company: Company(id: '1', name: 'BSB', trn: '123', currency: 'AED'),
        ),
      );

      final dioClient = DioClient(
        tokenService: tokenService,
        loadingService: LoadingService(),
      );
      final stubAdapter = _StubSearchHttpAdapter();
      dioClient.dio.httpClientAdapter = stubAdapter;

      final service = GlobalSearchService(
        dioClient: dioClient,
        tokenService: tokenService,
      );

      final shortResults = await service.search('a');
      expect(shortResults, isEmpty);
      expect(stubAdapter.capturedRequests, isEmpty);

      final groups = await service.search('Noor');
      expect(groups.length, 4);
      expect(groups.map((g) => g.category).toList(), [
        SearchCategory.invoices,
        SearchCategory.customers,
        SearchCategory.items,
        SearchCategory.leads,
      ]);

      expect(groups[0].items.first.title, 'INV-2026-0101');
      expect(groups[0].items.first.route, '/sales/invoices');
      expect(groups[1].items.first.route, '/sales/customers');
      expect(groups[2].items.first.route, '/inventory/items');
      expect(groups[3].items.first.route, '/crm/leads');
    });

    test('skips endpoints for missing permissions', () async {
      final tokenService = TokenService();
      await tokenService.saveTokens(
        accessToken: 'jwt',
        refreshToken: 'ref',
        user: const UserProfile(
          id: '2',
          email: 'inv@finledger.com',
          fullName: 'Storekeeper',
          role: 'Storekeeper',
          permissions: ['ITEM_VIEW'],
          company: Company(id: '1', name: 'BSB', trn: '123', currency: 'AED'),
        ),
      );

      final dioClient = DioClient(
        tokenService: tokenService,
        loadingService: LoadingService(),
      );
      final stubAdapter = _StubSearchHttpAdapter();
      dioClient.dio.httpClientAdapter = stubAdapter;

      final service = GlobalSearchService(
        dioClient: dioClient,
        tokenService: tokenService,
      );

      final groups = await service.search('Noor');
      expect(groups.length, 1);
      expect(groups.first.category, SearchCategory.items);
      expect(stubAdapter.capturedRequests.length, 1);
      expect(stubAdapter.capturedRequests.first.path, '/items');
    });
  });

  group('Mobile-First AppShell & Global Search Sheet Tests', () {
    testWidgets('Mobile AppShell renders BottomNavigationBar, NavigationDrawer, LanguageSwitcher, and opens GlobalSearchSheet', (tester) async {
      const mobileSize = Size(390, 844);
      await tester.binding.setSurfaceSize(mobileSize);
      tester.view.physicalSize = mobileSize;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final tokenService = TokenService();
      await tokenService.setDemoSession();
      final loadingService = LoadingService();
      final dioClient = DioClient(
        tokenService: tokenService,
        loadingService: loadingService,
      );

      final router = GoRouter(
        initialLocation: '/dashboard',
        routes: [
          ShellRoute(
            builder: (context, state, child) => AppShell(child: child),
            routes: [
              GoRoute(
                path: '/dashboard',
                builder: (context, state) => const Center(child: Text('MOBILE_DASH')),
              ),
              GoRoute(
                path: '/sales/invoices',
                builder: (context, state) => const Center(child: Text('MOBILE_SALES')),
              ),
              GoRoute(
                path: '/purchases/bills',
                builder: (context, state) => const Center(child: Text('MOBILE_PURCHASES')),
              ),
              GoRoute(
                path: '/expenses',
                builder: (context, state) => const Center(child: Text('MOBILE_EXPENSES')),
              ),
              GoRoute(
                path: '/reports',
                builder: (context, state) => const Center(child: Text('MOBILE_REPORTS')),
              ),
            ],
          ),
        ],
      );

      await tester.pumpWidget(
        legacy_provider.MultiProvider(
          providers: [
            legacy_provider.ChangeNotifierProvider<TokenService>.value(value: tokenService),
            legacy_provider.ChangeNotifierProvider<LoadingService>.value(value: loadingService),
            legacy_provider.Provider<DioClient>.value(value: dioClient),
          ],
          child: ProviderScope(
            overrides: [
              tokenServiceProvider.overrideWithValue(tokenService),
              dioClientProvider.overrideWithValue(dioClient),
            ],
            child: MaterialApp.router(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              routerConfig: router,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // BottomNavigationBar present with 5 primary modules
      expect(find.byType(BottomNavigationBar), findsOneWidget);
      expect(find.text('MOBILE_DASH'), findsOneWidget);

      // Tap Sales bottom nav tab
      await tester.tap(find.text('Sales'));
      await tester.pumpAndSettle();
      expect(find.text('MOBILE_SALES'), findsOneWidget);

      // Open NavigationDrawer via menu icon
      await tester.tap(find.byIcon(Icons.menu_rounded));
      await tester.pumpAndSettle();
      expect(find.byType(NavigationDrawer), findsOneWidget);
      expect(find.byType(AppNavigationDrawer), findsOneWidget);
      expect(find.byType(LanguageSwitcher), findsWidgets);

      // Close drawer by tapping scrim
      await tester.tapAt(const Offset(360, 200));
      await tester.pumpAndSettle();

      // Open mobile Global Search sheet
      await tester.tap(find.byKey(const ValueKey('mobile_global_search_btn')));
      await tester.pumpAndSettle();
      expect(find.text('Type at least 2 characters to search across ERP modules'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });
  });
}
