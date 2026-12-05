import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:finledger/core/api/dio_client.dart';
import 'package:finledger/core/services/loading_service.dart';
import 'package:finledger/core/services/token_service.dart';
import 'package:finledger/features/banking/data/services/banking_service.dart';
import 'package:finledger/features/banking/presentation/bank_reconciliation_screen.dart';
import 'package:finledger/features/reports/data/services/report_service.dart';
import 'package:finledger/features/reports/presentation/reports_viewer_screen.dart';
import 'package:finledger/features/settings/data/models/settings_models.dart';
import 'package:finledger/features/settings/data/services/settings_service.dart';
import 'package:finledger/features/settings/presentation/company_settings_screen.dart';
import 'package:finledger/l10n/app_localizations.dart';

class _SettingsStubAdapter implements HttpClientAdapter {
  final dynamic Function(RequestOptions options) handler;

  _SettingsStubAdapter(this.handler);

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final result = handler(options);
    return ResponseBody.fromString(
      jsonEncode(result),
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }
}

void main() {
  group('Bank Reconciliation Logic & Service Tests', () {
    late BankingService service;

    setUp(() {
      service = BankingService();
    });

    test('Initial session matches Figure 15 (Page 24) exact values', () async {
      final session = await service.getReconciliationSession(1);

      expect(session.statementDate, equals('31-Oct-2026'));
      expect(session.statementEndingBalance, equals(705850.00));
      expect(session.clearedBookBalance, equals(702300.00));
      expect(session.difference, equals(3550.00));
      expect(session.canFinishReconciliation, isFalse);

      // Verify statement lines
      expect(session.statementLines.length, equals(4));
      expect(session.statementLines[0].description, equals('TT IN GULF HOSPITALITY'));
      expect(session.statementLines[0].isChecked, isTrue);
      expect(session.statementLines[0].matchRef, equals('RCT-0219'));

      expect(session.statementLines[2].description, equals('BANK CHARGES OCT'));
      expect(session.statementLines[2].requiresCreateEntry, isTrue);

      expect(session.statementLines[3].isSuggested, isTrue);
      expect(session.statementLines[3].matchRef, equals('RCT-0220'));

      // Verify book transactions
      expect(session.bookTransactions.length, equals(4));
      expect(session.bookTransactions[0].reference, equals('RCT-2026-0219'));
      expect(session.bookTransactions[0].isChecked, isTrue);
    });

    test('Cannot finish reconciliation when difference != 0.00', () async {
      final session = await service.getReconciliationSession(1);
      expect(session.difference, equals(3550.00));

      expect(
        () => service.finishReconciliation(session),
        throwsA(isA<Exception>()),
      );
    });

    test('Accepting Suggestion matches statement line and clears book transaction', () async {
      final session = await service.getReconciliationSession(1);
      expect(session.statementLines[3].isChecked, isFalse);

      service.acceptSuggestion(session, 'stmt-4');

      expect(session.statementLines[3].isChecked, isTrue);
      expect(session.statementLines[3].isSuggested, isFalse);

      final bookTx = session.bookTransactions.firstWhere((t) => t.reference == 'RCT-2026-0220');
      expect(bookTx.isChecked, isTrue);
      expect(bookTx.isCleared, isTrue);
    });

    test('Creating entry for Bank Charges updates statement line and adds book transaction', () async {
      final session = await service.getReconciliationSession(1);
      final initialBookCount = session.bookTransactions.length;

      await service.createBankEntry(
        session: session,
        stmtLineId: 'stmt-3',
        accountCode: '6150',
        accountName: 'Bank Charges',
        amount: 150.00,
        reference: 'JE-2026-0188',
        narration: 'Monthly bank service charge',
      );

      expect(session.statementLines[2].requiresCreateEntry, isFalse);
      expect(session.statementLines[2].isChecked, isTrue);
      expect(session.statementLines[2].matchRef, equals('JE-2026-0188'));
      expect(session.bookTransactions.length, equals(initialBookCount + 1));
    });

    test('Reconciliation finishes successfully when Difference is 0.00', () async {
      final session = await service.getReconciliationSession(1);

      // Set statement ending balance equal to cleared book balance (702,300.00)
      session.statementEndingBalance = 702300.00;
      expect(session.difference, equals(0.00));
      expect(session.canFinishReconciliation, isTrue);

      final result = await service.finishReconciliation(session);
      expect(result, isTrue);
      expect(session.isFinished, isTrue);
    });

    test('Importing CSV bank statement parses rows and creates lines', () async {
      final session = await service.getReconciliationSession(1);
      final initialCount = session.statementLines.length;

      const csv = '''Date,Description,Amount,Reference
31-Oct,TEST DEPOSIT,5000.00,REF-123
31-Oct,TEST WITHDRAWAL,-1200.00,''';

      final added = service.importCsvStatement(session, csv);
      expect(added, equals(2));
      expect(session.statementLines.length, equals(initialCount + 2));
    });
  });

  group('Reports Service & Logic Tests', () {
    late ReportService reportService;

    setUp(() {
      final dioClient = DioClient(
        tokenService: TokenService(),
        loadingService: LoadingService(),
      );
      dioClient.dio.httpClientAdapter = _SettingsStubAdapter((req) {
        if (req.path == '/reports/profit-loss') {
          return {
            'baseCurrency': 'AED',
            'fromDate': '2026-01-01',
            'toDate': '2026-10-31',
            'revenueLines': [
              {
                'accountId': 4100,
                'accountCode': '4100',
                'accountName': 'Product Sales',
                'amount': 2215800.00,
                'compareAmount': 1968200.00,
                'changePct': 12.6,
              },
            ],
            'totalRevenue': 2485300.00,
            'totalRevenueCompare': 2211200.00,
            'cogsLines': [
              {
                'accountId': 5100,
                'accountCode': '5100',
                'accountName': 'Cost of Goods Sold',
                'amount': 1120800.00,
              },
            ],
            'totalCogs': 1120800.00,
            'grossProfit': 1364500.00,
            'expenseLines': [
              {
                'accountId': 6100,
                'accountCode': '6100',
                'accountName': 'Payroll',
                'amount': 571340.00,
              },
            ],
            'totalExpenses': 571340.00,
            'netProfit': 793160.00,
          };
        }
        if (req.path == '/reports/general-ledger') {
          return {
            'accountId': 4100,
            'accountCode': '4100',
            'accountName': 'Product Sales',
            'lines': [
              {
                'date': '2026-10-25',
                'entryNo': 'JE-2026-0142',
                'reference': 'INV-2026-0895',
                'description': 'Customer invoice posting',
                'debit': 0.0,
                'credit': 42525.00,
                'runningBalance': 2215800.00,
              },
            ],
          };
        }
        return {};
      });
      reportService = ReportService(dioClient: dioClient);
    });

    test('P&L report parses real API response', () async {
      final report = await reportService.getFinancialReport(reportCode: 'pnl');

      expect(report.reportTitle, equals('Statement of Profit or Loss'));
      expect(report.currentColumnHeader, equals('Current Period'));
      expect(report.comparativeColumnHeader, equals('Comparative Period'));
      expect(report.showComparative, isFalse);

      // Revenue Section
      final revSection = report.sections[0];
      expect(revSection.title, equals('OPERATING REVENUE'));
      expect(revSection.rows[0].accountName, equals('4100 Product Sales'));
      expect(revSection.rows[0].currentAmount, equals(2215800.00));
      expect(revSection.rows[0].comparativeAmount, equals(1968200.00));
      expect(revSection.rows[0].changePercentage, equals(12.6));
      expect(revSection.rows[1].accountName, equals('Total Revenue'));
      expect(revSection.rows[1].currentAmount, equals(2485300.00));
    });

    test('GL drilldown returns transactions for account', () async {
      final txs = await reportService.getGlTransactionsForAccount(accountId: 4100);
      expect(txs.isNotEmpty, isTrue);
      expect(txs[0].reference, equals('INV-2026-0895'));
      expect(txs[0].entryNo, equals('JE-2026-0142'));
    });
  });

  group('Company Settings Service Tests', () {
    late SettingsService settingsService;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      final dioClient = DioClient(
        tokenService: TokenService(),
        loadingService: LoadingService(),
      );
      dioClient.dio.httpClientAdapter = _SettingsStubAdapter((req) {
        if (req.path == '/companies/current' && req.method == 'GET') {
          return {
            'id': 1,
            'code': 'BSB',
            'legalName': 'BSB Trading LLC',
            'trn': '100234891000003',
            'countryCode': 'AE',
            'baseCurrency': 'AED',
            'fiscalYearStartMonth': 1,
            'isActive': true,
          };
        }
        if (req.path == '/companies/current' && req.method == 'PUT') {
          return {
            'id': 1,
            'code': 'BSB',
            'legalName': 'BSB Trading & Technologies LLC',
            'trn': '100234891000003',
            'countryCode': 'AE',
            'baseCurrency': 'AED',
            'fiscalYearStartMonth': 1,
            'isActive': true,
          };
        }
        if (req.path == '/fiscal-years') {
          return [
            {
              'id': 1,
              'name': 'FY2026',
              'startDate': '2026-01-01',
              'endDate': '2026-12-31',
              'status': 'OPEN',
              'periods': [],
            },
          ];
        }
        if (req.path == '/tax-rates') {
          return [
            {'id': 1, 'code': 'VAT5', 'name': 'Standard 5%', 'rate': 5.0, 'taxType': 'STANDARD'},
            {'id': 2, 'code': 'VAT0', 'name': 'Zero Rated', 'rate': 0.0, 'taxType': 'ZERO'},
          ];
        }
        return {};
      });
      settingsService = SettingsService(dioClient: dioClient);
    });

    test('Returns live BSB Trading LLC profile from /companies/current', () async {
      final profile = await settingsService.getCompanyProfile();
      expect(profile.legalName, equals('BSB Trading LLC'));
      expect(profile.trn, equals('100234891000003'));
      expect(profile.baseCurrency, equals('AED'));
      expect(profile.countryCode, equals('AE'));
    });

    test('Updates company profile successfully', () async {
      final updated = await settingsService.updateCompanyProfile(
        const CompanyUpdateRequest(
          legalName: 'BSB Trading & Technologies LLC',
          trn: '100234891000003',
          countryCode: 'AE',
          baseCurrency: 'AED',
          fiscalYearStartMonth: 1,
        ),
      );
      expect(updated.legalName, equals('BSB Trading & Technologies LLC'));
    });

    test('Fiscal years and tax rates parse live UAE FTA items', () async {
      final fy = await settingsService.getFiscalYears();
      expect(fy.any((y) => y.name == 'FY2026' && y.status == 'OPEN'), isTrue);

      final taxes = await settingsService.getTaxRates();
      expect(taxes.any((t) => t.rate == 5.0), isTrue);
      expect(taxes.any((t) => t.taxType == 'ZERO'), isTrue);
    });
  });

  group('Widget Integration Tests', () {
    testWidgets('BankReconciliationScreen renders header, split tables, and summary bar (Figure 15)', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: BankReconciliationScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Check header
      expect(find.text('Bank Reconciliation'), findsOneWidget);
      expect(find.text('CSV'), findsOneWidget);
      expect(find.text('Auto-Match Transactions'), findsOneWidget);
      expect(find.text('Finalize & Lock Reconciliation'), findsOneWidget);

      // Check split panels
      expect(find.text('Statement Transactions'), findsOneWidget);
      expect(find.text('Book Transactions'), findsOneWidget);
      expect(find.text('TT IN GULF HOSPITALITY'), findsOneWidget);

      // Check KPI strip
      expect(find.text('STATEMENT BALANCE'), findsOneWidget);
      expect(find.text('CLEARED BOOK BALANCE'), findsOneWidget);
      expect(find.text('RECONCILIATION DIFFERENCE'), findsOneWidget);
      expect(find.text('3,550.00'), findsOneWidget);
      expect(find.text('RECONCILIATION STATUS'), findsOneWidget);
    });

    testWidgets('ReportsViewerScreen renders toolbar, export buttons, and statement paper (Figure 16)', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ReportsViewerScreen(initialReportType: 'pnl'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Check Angular-aligned header, filter bar & export buttons
      expect(find.text('Statement of Profit or Loss'), findsWidgets);
      expect(find.text('Run Report'), findsOneWidget);
      expect(find.text('Export PDF'), findsOneWidget);
      expect(find.text('Export Excel'), findsOneWidget);
      expect(find.text('FROM DATE'), findsOneWidget);
      expect(find.text('TO DATE'), findsOneWidget);
      expect(find.text('COMPARE PERIOD'), findsOneWidget);
      expect(find.text('COST CENTER'), findsOneWidget);

      // Check statement content (2-column mode by default when Compare Period = None)
      expect(find.text('Current Period'), findsOneWidget);
      expect(find.text('Comparative Period'), findsNothing);
      expect(find.text('OPERATING REVENUE'), findsOneWidget);
      expect(find.text('COST OF GOODS SOLD'), findsOneWidget);
      expect(find.text('Total Cost of Goods Sold'), findsOneWidget);
      expect(find.text('2,215,800.00'), findsOneWidget);
      expect(find.text('Gross Profit'), findsOneWidget);
      expect(find.text('Net Profit / (Loss)'), findsOneWidget);
      expect(find.text('793,160.00'), findsOneWidget);
    });

    testWidgets('ReportsViewerScreen renders Balance Sheet with Classification & Account, all 5 sections, and balanced equation badge', (tester) async {
      tester.view.physicalSize = const Size(1280, 1100);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ReportsViewerScreen(initialReportType: 'balance-sheet'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Statement of Financial Position (Balance Sheet)'), findsWidgets);
      expect(find.text('AS OF DATE'), findsOneWidget);
      expect(find.text('COMPARE PERIOD'), findsOneWidget);
      expect(find.text('Classification & Account'), findsOneWidget);
      expect(find.text('Balance (AED)'), findsOneWidget);
      expect(find.text('Current Assets'), findsOneWidget);
      expect(find.text('Non-Current Assets'), findsOneWidget);
      expect(find.text('Total Assets'), findsOneWidget);
      expect(find.text('Current Liabilities'), findsOneWidget);
      expect(find.text('Non-Current Liabilities'), findsOneWidget);
      expect(find.text('EQUITY & RESERVES'), findsOneWidget);
      expect(find.text('Total Equity'), findsOneWidget);
      expect(find.text('Total Liabilities & Equity'), findsOneWidget);
      expect(
        find.text('✓ Statement of Financial Position is balanced (Assets = Liabilities + Equity)'),
        findsOneWidget,
      );
    });

    testWidgets('ReportsViewerScreen renders VAT 201 Return with Box # columns and all UAE FTA boxes', (tester) async {
      tester.view.physicalSize = const Size(1280, 1100);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ReportsViewerScreen(initialReportType: 'vat-return'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('VAT 201 Return'), findsWidgets);
      expect(find.text('FROM DATE'), findsOneWidget);
      expect(find.text('TO DATE'), findsOneWidget);
      expect(find.text('Box #'), findsOneWidget);
      expect(find.text('Description'), findsOneWidget);
      expect(find.text('Taxable Amount (AED)'), findsOneWidget);
      expect(find.text('Tax (AED)'), findsOneWidget);
      expect(find.text('VAT ON SALES AND ALL OTHER OUTPUTS'), findsOneWidget);
      expect(find.text('Box 1a'), findsOneWidget);
      expect(find.text('Box 2'), findsOneWidget);
      expect(find.text('Box 3'), findsOneWidget);
      expect(find.text('Box 4'), findsOneWidget);
      expect(find.text('Total Output Tax Due'), findsOneWidget);
      expect(find.text('VAT ON EXPENSES AND ALL OTHER INPUTS'), findsOneWidget);
      expect(find.text('Box 1g'), findsOneWidget);
      expect(find.text('Total Recoverable Input Tax'), findsOneWidget);
      expect(find.text('BOX 13: NET VAT PAYABLE / (RECOVERABLE)'), findsOneWidget);
    });

    testWidgets('ReportsViewerScreen renders Inventory Stock Valuation with 7 columns and grand total', (tester) async {
      tester.view.physicalSize = const Size(1280, 1100);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ReportsViewerScreen(initialReportType: 'stock-valuation'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Inventory Stock Valuation'), findsWidgets);
      expect(find.text('AS OF DATE'), findsOneWidget);
      expect(find.text('WAREHOUSE'), findsOneWidget);
      expect(find.text('SKU Code'), findsOneWidget);
      expect(find.text('Item Name'), findsOneWidget);
      expect(find.text('Category'), findsOneWidget);
      expect(find.text('Warehouse'), findsOneWidget);
      expect(find.text('Qty On Hand'), findsOneWidget);
      expect(find.text('Avg Cost'), findsOneWidget);
      expect(find.text('Total Stock Valuation (AED)'), findsOneWidget);
      expect(find.text('GRAND TOTAL INVENTORY VALUATION (2 items)'), findsOneWidget);
    });

    testWidgets('CompanySettingsScreen renders tabs and profile form on mobile viewport (360x640)', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final dioClient = DioClient(
        tokenService: TokenService(),
        loadingService: LoadingService(),
      );
      dioClient.dio.httpClientAdapter = _SettingsStubAdapter((req) {
        if (req.path == '/companies/current') {
          return {
            'id': 1,
            'legalName': 'BSB Trading LLC',
            'trn': '100234891000003',
            'countryCode': 'AE',
            'baseCurrency': 'AED',
            'fiscalYearStartMonth': 1,
          };
        }
        return {};
      });

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: CompanySettingsScreen(
                settingsService: SettingsService(dioClient: dioClient),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Company Profile'), findsOneWidget);
      expect(find.text('Fiscal Years'), findsOneWidget);
      expect(find.text('BSB Trading LLC'), findsOneWidget);
    });
  });
}
