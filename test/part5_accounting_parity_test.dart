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
import 'package:finledger/features/accounting/data/models/journal_entry_model.dart';
import 'package:finledger/features/accounting/data/services/accounting_service.dart';
import 'package:finledger/features/accounting/presentation/accounting_screen.dart';
import 'package:finledger/features/accounting/presentation/journal_entries_list_screen.dart';
import 'package:finledger/features/accounting/presentation/ledger_screen.dart';
import 'package:finledger/features/accounting/presentation/new_journal_entry_screen.dart';
import 'package:finledger/features/auth/presentation/providers/auth_provider.dart';
import 'package:finledger/l10n/app_localizations.dart';
import 'package:finledger/shared/models/user_profile.dart';

typedef _StubAccHandler = dynamic Function(
  RequestOptions options,
  Map<String, dynamic>? payload,
);

class _StubAccountingAdapter implements HttpClientAdapter {
  final _StubAccHandler handler;
  final List<({String method, String path, Map<String, dynamic>? payload})>
      recordedRequests = [];

  _StubAccountingAdapter(this.handler);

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
        final decoded = jsonDecode(utf8.decode(bytes));
        if (decoded is Map<String, dynamic>) {
          payload = decoded;
        }
      }
    }

    recordedRequests.add((
      method: options.method.toUpperCase(),
      path: options.path,
      payload: payload,
    ));

    final result = handler(options, payload);
    return ResponseBody.fromString(
      jsonEncode(result),
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }
}

Future<(TokenService, DioClient)> _createAccountingHarness(
  HttpClientAdapter adapter,
) async {
  final tokenService = TokenService();
  await tokenService.saveTokens(
    accessToken: 'test-access',
    refreshToken: 'test-refresh',
    user: UserProfile(
      id: '1',
      email: 'admin@finledger.ae',
      fullName: 'Test Admin',
      role: 'ADMIN',
      permissions: const [
        'ACCOUNT_VIEW',
        'ACCOUNT_CREATE',
        'JOURNAL_VIEW',
        'JOURNAL_CREATE',
        'JOURNAL_POST',
        'JOURNAL_VOID',
        'LEDGER_VIEW',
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

Widget _wrapApp(TokenService tokenService, DioClient dioClient, Widget child) {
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
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: child),
      ),
    ),
  );
}

final List<Map<String, dynamic>> _sampleAccounts = [
  {
    'id': 3,
    'code': '1110',
    'name': 'Emirates NBD Current',
    'accountType': 'ASSET',
    'subType': 'BANK',
    'isGroup': false,
    'isActive': true,
    'currentBalance': 500000.0,
  },
  {
    'id': 15,
    'code': '5210',
    'name': 'Rent Expense',
    'accountType': 'EXPENSE',
    'isGroup': false,
    'isActive': true,
    'currentBalance': 180000.0,
  },
  {
    'id': 10,
    'code': '2300',
    'name': 'Accrued Expenses',
    'accountType': 'LIABILITY',
    'isGroup': false,
    'isActive': true,
    'currentBalance': 25000.0,
  },
];

final List<Map<String, dynamic>> _sampleCostCenters = [
  {'id': 1, 'companyId': 1, 'code': 'HQ', 'name': 'Dubai HQ', 'isActive': true},
  {
    'id': 2,
    'companyId': 1,
    'code': 'DXB-WH',
    'name': 'Dubai Warehouse',
    'isActive': true
  },
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Part 5 BalancedLinesValidator Unit Tests', () {
    test('detects minLines, negativeAmounts, invalidLineAmounts, unbalanced', () {
      expect(
        BalancedLinesValidator.validate([(debit: 100, credit: 0)]).minLines,
        isTrue,
      );
      expect(
        BalancedLinesValidator.validate([
          (debit: -50, credit: 0),
          (debit: 0, credit: 50),
        ]).negativeAmounts,
        isTrue,
      );
      expect(
        BalancedLinesValidator.validate([
          (debit: 100, credit: 100),
          (debit: 0, credit: 100),
        ]).invalidLineAmounts,
        isTrue,
      );
      expect(
        BalancedLinesValidator.validate([
          (debit: 0, credit: 0),
          (debit: 0, credit: 100),
        ]).invalidLineAmounts,
        isTrue,
      );
      final unbal = BalancedLinesValidator.validate([
        (debit: 100, credit: 0),
        (debit: 0, credit: 90),
      ]);
      expect(unbal.unbalanced, isTrue);
      expect(unbal.difference, 10.0);

      final bal = BalancedLinesValidator.validate([
        (debit: 100.25, credit: 0),
        (debit: 0, credit: 100.25),
      ]);
      expect(bal.isValid, isTrue);
      expect(bal.totalDebit, 100.25);
    });
  });

  group('Part 5 Widget Parity Tests', () {
    testWidgets(
        'LedgerScreen fetches /reports/general-ledger and renders expandable transaction cards',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(412, 915));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final adapter = _StubAccountingAdapter((options, payload) {
        if (options.path == '/accounts') {
          return {'content': _sampleAccounts};
        }
        if (options.path == '/reports/general-ledger') {
          return {
            'accountId': 3,
            'accountCode': '1110',
            'accountName': 'Emirates NBD Current',
            'accountType': 'ASSET',
            'normalBalance': 'DEBIT',
            'fromDate': '2026-01-01',
            'toDate': '2026-10-31',
            'openingBalance': 100000.0,
            'totalDebit': 50000.0,
            'totalCredit': 20000.0,
            'closingBalance': 130000.0,
            'lines': [
              {
                'date': '2026-10-15',
                'entryNo': 'RCT-2026-0201',
                'reference': 'WIRE-01',
                'description': 'Customer receipt settlement',
                'debit': 50000.0,
                'credit': 0.0,
                'runningBalance': 150000.0,
              },
              {
                'date': '2026-10-20',
                'entryNo': 'PAY-2026-0105',
                'reference': 'CHQ-882',
                'description': 'Supplier wire disbursement',
                'debit': 0.0,
                'credit': 20000.0,
                'runningBalance': 130000.0,
              },
            ],
          };
        }
        return {};
      });

      final (tokenService, dioClient) = await _createAccountingHarness(adapter);
      await tester.pumpWidget(
        _wrapApp(
          tokenService,
          dioClient,
          LedgerScreen(
            embedded: true,
            accountingServiceOverride: AccountingService(dioClient: dioClient),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('1110 - Emirates NBD Current'), findsOneWidget);
      expect(find.text('RCT-2026-0201'), findsOneWidget);
      expect(find.text('130,000.00'), findsWidgets);

      // Expand transaction card to verify Reference & Description inside ExpansionTile
      await tester.drag(find.byType(ListView).first, const Offset(0, -250));
      await tester.pumpAndSettle();
      await tester.tap(find.text('RCT-2026-0201'));
      await tester.pumpAndSettle();

      expect(find.text('WIRE-01'), findsOneWidget);
      expect(find.text('Customer receipt settlement'), findsOneWidget);
    });

    testWidgets(
        'NewJournalEntryScreen validates balanced lines, picks Cost Center, and posts POST /journal-entries',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 932));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final adapter = _StubAccountingAdapter((options, payload) {
        if (options.path == '/accounts') return {'content': _sampleAccounts};
        if (options.path == '/cost-centers') return _sampleCostCenters;
        if (options.path == '/journal-entries' && options.method == 'POST') {
          return {
            'id': 95,
            'entryNo': 'JV-2026-0095',
            'entryDate': payload?['entryDate'] ?? '2026-10-31',
            'totalDebit': 5000.0,
            'totalCredit': 5000.0,
            'status': 'POSTED',
          };
        }
        return {};
      });

      final (tokenService, dioClient) = await _createAccountingHarness(adapter);
      await tester.pumpWidget(
        _wrapApp(
          tokenService,
          dioClient,
          NewJournalEntryScreen(
            accountingServiceOverride: AccountingService(dioClient: dioClient),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Initially invalid -> Post button disabled
      final postBtnFinder = find.byKey(const Key('journal_post_btn'));
      expect(tester.widget<ElevatedButton>(postBtnFinder).onPressed, isNull);

      final listFinder = find.byType(ListView).first;
      await tester.drag(listFinder, const Offset(0, -320));
      await tester.pumpAndSettle();

      // Line 1: Pick Rent Expense (5210), Cost Center DXB-WH, Debit 5000
      await tester.tap(find.byKey(const Key('journal_line_account_0')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('5210 - Rent Expense'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('journal_line_cc_0')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('DXB-WH - Dubai Warehouse').last);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('journal_line_debit_0')),
        '5000',
      );
      await tester.pumpAndSettle();

      // Still unbalanced
      expect(tester.widget<ElevatedButton>(postBtnFinder).onPressed, isNull);

      // Scroll to Line 2: Pick Accrued Expenses (2300), Credit 5000
      await tester.scrollUntilVisible(
        find.byKey(const Key('journal_line_account_1')),
        120,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.byKey(const Key('journal_line_account_1')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('2300 - Accrued Expenses'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const Key('journal_line_credit_1')),
        120,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(
        find.byKey(const Key('journal_line_credit_1')),
        '5000',
      );
      await tester.pumpAndSettle();

      // Balanced! Post button now enabled
      expect(tester.widget<ElevatedButton>(postBtnFinder).onPressed, isNotNull);

      await tester.tap(postBtnFinder);
      await tester.pumpAndSettle();

      final postCalls = adapter.recordedRequests
          .where((r) => r.method == 'POST' && r.path == '/journal-entries')
          .toList();
      expect(postCalls.length, 1);
      expect(postCalls.first.payload?['postImmediately'], isTrue);
      final lines = postCalls.first.payload?['lines'] as List;
      expect((lines[0] as Map)['accountId'], 15);
      expect((lines[0] as Map)['costCenterId'], 2);
      expect((lines[1] as Map)['accountId'], 10);
    });

    testWidgets(
        'JournalEntriesListScreen renders cards, posts DRAFT, and reverses POSTED',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(412, 915));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final adapter = _StubAccountingAdapter((options, payload) {
        if (options.path == '/journal-entries' && options.method == 'GET') {
          return {
            'content': [
              {
                'id': 88,
                'entryNo': 'JV-2026-0088',
                'entryDate': '2026-10-30',
                'reference': 'Accrual',
                'narration': 'Oct accrual',
                'sourceType': 'MANUAL',
                'currencyCode': 'AED',
                'totalDebit': 5000.0,
                'totalCredit': 5000.0,
                'status': 'DRAFT',
              },
              {
                'id': 87,
                'entryNo': 'JV-2026-0087',
                'entryDate': '2026-10-29',
                'reference': 'Depreciation',
                'narration': 'Monthly depreciation',
                'sourceType': 'MANUAL',
                'currencyCode': 'AED',
                'totalDebit': 1200.0,
                'totalCredit': 1200.0,
                'status': 'POSTED',
              },
            ],
            'page': 0,
            'size': 15,
            'totalElements': 2,
            'totalPages': 1,
          };
        }
        if (options.path == '/journal-entries/88/post' &&
            options.method == 'POST') {
          return {'id': 88, 'entryNo': 'JV-2026-0088', 'status': 'POSTED'};
        }
        if (options.path == '/journal-entries/87/reverse' &&
            options.method == 'POST') {
          return {'id': 89, 'entryNo': 'JV-2026-0089', 'status': 'POSTED'};
        }
        return {};
      });

      final (tokenService, dioClient) = await _createAccountingHarness(adapter);
      await tester.pumpWidget(
        _wrapApp(
          tokenService,
          dioClient,
          JournalEntriesListScreen(
            embedded: true,
            accountingServiceOverride: AccountingService(dioClient: dioClient),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('JV-2026-0088'), findsOneWidget);
      expect(find.text('JV-2026-0087'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Post Journal'),
        120,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Post Journal'));
      await tester.pumpAndSettle();

      expect(
        adapter.recordedRequests.any(
          (r) => r.method == 'POST' && r.path == '/journal-entries/88/post',
        ),
        isTrue,
      );

      await tester.scrollUntilVisible(
        find.text('Reverse Entry'),
        120,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Reverse Entry'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ElevatedButton, 'Reverse Entry'));
      await tester.pumpAndSettle();

      expect(
        adapter.recordedRequests.any(
          (r) => r.method == 'POST' && r.path == '/journal-entries/87/reverse',
        ),
        isTrue,
      );
    });

    testWidgets('AccountingScreen switches tabs cleanly', (tester) async {
      await tester.binding.setSurfaceSize(const Size(412, 915));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final adapter = _StubAccountingAdapter((options, payload) {
        if (options.path == '/journal-entries') {
          return {'content': [], 'page': 0, 'size': 15, 'totalElements': 0, 'totalPages': 0};
        }
        if (options.path == '/accounts') return {'content': _sampleAccounts};
        if (options.path == '/reports/general-ledger') {
          return {
            'accountId': 3,
            'accountCode': '1110',
            'accountName': 'Emirates NBD Current',
            'accountType': 'ASSET',
            'normalBalance': 'DEBIT',
            'fromDate': '2026-01-01',
            'toDate': '2026-10-31',
            'openingBalance': 0,
            'totalDebit': 0,
            'totalCredit': 0,
            'closingBalance': 0,
            'lines': [],
          };
        }
        return [];
      });

      final (tokenService, dioClient) = await _createAccountingHarness(adapter);
      await tester.pumpWidget(
        _wrapApp(
          tokenService,
          dioClient,
          AccountingScreen(
            accountingServiceOverride: AccountingService(dioClient: dioClient),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('No Journal Entries Found'), findsOneWidget);

      final ledgerTab = find.text('General Ledger');
      await tester.ensureVisible(ledgerTab);
      await tester.pumpAndSettle();
      await tester.tap(ledgerTab);
      await tester.pumpAndSettle();
      expect(find.text('1110 - Emirates NBD Current'), findsOneWidget);
    });
  });
}
