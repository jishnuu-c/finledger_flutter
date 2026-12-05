import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as legacy_provider;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:finledger/core/api/dio_client.dart';
import 'package:finledger/core/router/app_router.dart';
import 'package:finledger/core/router/app_routes.dart';
import 'package:finledger/core/services/loading_service.dart';
import 'package:finledger/core/services/token_service.dart';
import 'package:finledger/features/auth/data/auth_service.dart';
import 'package:finledger/features/auth/presentation/login_screen.dart';
import 'package:finledger/features/auth/presentation/providers/auth_provider.dart';
import 'package:finledger/features/auth/presentation/unauthorized_screen.dart';
import 'package:finledger/features/auth/presentation/widgets/change_password_modal.dart';
import 'package:finledger/l10n/app_localizations.dart';
import 'package:finledger/shared/models/user_profile.dart';

class _StubPasswordAdapter implements HttpClientAdapter {
  final int statusCode;
  final Map<String, dynamic>? responseBody;
  RequestOptions? lastRequest;
  Map<String, dynamic>? lastPayload;

  _StubPasswordAdapter({
    this.statusCode = 204,
    this.responseBody,
  });

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastRequest = options;
    if (requestStream != null) {
      final chunks = await requestStream.toList();
      final bytes = chunks.expand((e) => e).toList();
      if (bytes.isNotEmpty) {
        lastPayload = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
      }
    }
    return ResponseBody.fromString(
      responseBody != null ? jsonEncode(responseBody) : '',
      statusCode,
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

  Widget buildAppWrapper({
    required TokenService tokenService,
    required DioClient dioClient,
    required Widget child,
    Locale locale = const Locale('en'),
  }) {
    final loadingService = LoadingService();
    return legacy_provider.MultiProvider(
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
        child: MaterialApp(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: child),
        ),
      ),
    );
  }

  group('Part 2 Auth Parity Tests', () {
    testWidgets('LoginScreen validates email/password and renders cleanly on 360x640 mobile', (tester) async {
      const mobileSize = Size(360, 640);
      await tester.binding.setSurfaceSize(mobileSize);
      tester.view.physicalSize = mobileSize;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final tokenService = TokenService();
      final dioClient = DioClient(
        tokenService: tokenService,
        loadingService: LoadingService(),
      );

      await tester.pumpWidget(
        buildAppWrapper(
          tokenService: tokenService,
          dioClient: dioClient,
          child: const LoginScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Clear email to trigger empty validation
      await tester.enterText(find.byType(TextFormField).first, 'invalid-email');
      await tester.tap(find.byType(ElevatedButton));
      await tester.pumpAndSettle();

      expect(find.text('Please enter a valid email address'), findsOneWidget);
      expect(find.text('Password is required'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ChangePasswordModal validates and calls POST /auth/change-password', (tester) async {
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
      final dioClient = DioClient(
        tokenService: tokenService,
        loadingService: LoadingService(),
      );
      final stub = _StubPasswordAdapter(statusCode: 204);
      dioClient.dio.httpClientAdapter = stub;
      final authService = AuthService(
        dioClient: dioClient,
        tokenService: tokenService,
      );

      await tester.pumpWidget(
        buildAppWrapper(
          tokenService: tokenService,
          dioClient: dioClient,
          child: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () => ChangePasswordModal.show(
                  context,
                  authServiceOverride: authService,
                ),
                child: const Text('OPEN_MODAL'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('OPEN_MODAL'));
      await tester.pumpAndSettle();

      // Enter invalid short new password and mismatched confirmation
      final fields = find.byType(TextFormField);
      expect(fields, findsNWidgets(3));
      await tester.enterText(fields.at(0), 'oldPass123');
      await tester.enterText(fields.at(1), 'short');
      await tester.enterText(fields.at(2), 'mismatch');
      await tester.tap(find.text('Save Changes'));
      await tester.pumpAndSettle();

      expect(find.text('New password must be at least 8 characters'), findsOneWidget);
      expect(find.text('New passwords do not match'), findsOneWidget);

      // Now enter valid values matching Spring Boot ChangePasswordRequest (>= 8 chars)
      await tester.enterText(fields.at(1), 'NewSecure123!');
      await tester.enterText(fields.at(2), 'NewSecure123!');
      await tester.tap(find.text('Save Changes'));
      await tester.pumpAndSettle();

      expect(stub.lastRequest?.path, '/auth/change-password');
      expect(stub.lastPayload?['currentPassword'], 'oldPass123');
      expect(stub.lastPayload?['newPassword'], 'NewSecure123!');
      expect(find.text('Password updated successfully'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ChangePasswordModal shows backend error banner on failure', (tester) async {
      final tokenService = TokenService();
      await tokenService.setDemoSession();
      final dioClient = DioClient(
        tokenService: tokenService,
        loadingService: LoadingService(),
      );
      final stub = _StubPasswordAdapter(
        statusCode: 400,
        responseBody: {'message': 'Current password is incorrect'},
      );
      dioClient.dio.httpClientAdapter = stub;
      final authService = AuthService(
        dioClient: dioClient,
        tokenService: tokenService,
      );

      await tester.pumpWidget(
        buildAppWrapper(
          tokenService: tokenService,
          dioClient: dioClient,
          child: ChangePasswordModal(authServiceOverride: authService),
        ),
      );
      await tester.pumpAndSettle();

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'wrongPass');
      await tester.enterText(fields.at(1), 'NewSecure123!');
      await tester.enterText(fields.at(2), 'NewSecure123!');
      await tester.tap(find.text('Save Changes'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Current password is incorrect'), findsOneWidget);
    });

    testWidgets('UnauthorizedScreen renders 403 cleanly in English and Arabic RTL', (tester) async {
      final tokenService = TokenService();
      final dioClient = DioClient(
        tokenService: tokenService,
        loadingService: LoadingService(),
      );

      await tester.pumpWidget(
        buildAppWrapper(
          tokenService: tokenService,
          dioClient: dioClient,
          child: const UnauthorizedScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('403'), findsOneWidget);
      expect(find.text('Access Restricted'), findsOneWidget);
      expect(find.text('Return to Dashboard'), findsOneWidget);
      expect(find.text('Switch Account'), findsOneWidget);

      // Arabic RTL render check
      await tester.pumpWidget(
        buildAppWrapper(
          tokenService: tokenService,
          dioClient: dioClient,
          locale: const Locale('ar'),
          child: const UnauthorizedScreen(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('الوصول مقيد'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('AppRouter permission guard redirects restricted user to /unauthorized', (tester) async {
      final tokenService = TokenService();
      await tokenService.saveTokens(
        accessToken: 'jwt',
        refreshToken: 'ref',
        user: const UserProfile(
          id: '10',
          email: 'sales.only@finledger.com',
          fullName: 'Sales Only',
          role: 'Sales Representative',
          permissions: ['DASHBOARD_VIEW', 'INVOICE_VIEW'],
          company: Company(id: '1', name: 'BSB', trn: '123'),
        ),
      );
      final loadingService = LoadingService();
      final dioClient = DioClient(
        tokenService: tokenService,
        loadingService: LoadingService(),
      );
      final router = createAppRouter(tokenService);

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

      // Restricted user tries to open /banking -> redirected to /unauthorized
      router.go(AppRoutes.banking);
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, AppRoutes.unauthorized);
      expect(find.text('Access Restricted'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });
  });
}
