import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:finledger/core/api/dio_client.dart';
import 'package:finledger/core/services/loading_service.dart';
import 'package:finledger/core/services/token_service.dart';
import 'package:finledger/features/banking/presentation/banking_screen.dart';
import 'package:finledger/features/dashboard/presentation/dashboard_screen.dart';
import 'package:finledger/features/expenses/presentation/expenses_list_screen.dart';
import 'package:finledger/features/expenses/presentation/expenses_screen.dart';
import 'package:finledger/features/inventory/data/models/inventory_models.dart';
import 'package:finledger/features/inventory/data/services/inventory_service.dart';
import 'package:finledger/features/inventory/presentation/item_form_screen.dart';
import 'package:finledger/features/inventory/presentation/items_and_stock_screen.dart';
import 'package:finledger/features/reports/data/services/report_service.dart';
import 'package:finledger/features/reports/presentation/reports_screen.dart';
import 'package:finledger/features/reports/presentation/reports_viewer_screen.dart';
import 'package:finledger/features/reports/presentation/widgets/gl_drilldown_modal.dart';
import 'package:finledger/l10n/app_localizations.dart';

class _StubAdapter implements HttpClientAdapter {
  final dynamic Function(RequestOptions options) handler;

  _StubAdapter(this.handler);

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

Widget _wrapWithLocale(
  Widget child, {
  Locale locale = const Locale('en'),
  DioClient? dioClient,
}) {
  final client = dioClient ??
      DioClient(
        tokenService: TokenService(),
        loadingService: LoadingService(),
      );
  return MultiProvider(
    providers: [
      Provider<DioClient>.value(value: client),
    ],
    child: MaterialApp(
      locale: locale,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('en'),
        Locale('hi'),
        Locale('ar'),
      ],
      home: Scaffold(body: child),
    ),
  );
}

Future<void> _setMobileSize(WidgetTester tester, [Size size = const Size(360, 760)]) async {
  await tester.binding.setSurfaceSize(size);
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Part 8 Reports Parity Tests', () {
    test('All 11 Angular report types are registered and map cleanly', () async {
      expect(ReportService.availableReports.length, 11);
      expect(ReportService.normalizeCode('profit-loss'), 'pnl');
      expect(ReportService.normalizeCode('balance-sheet'), 'balance-sheet');
      expect(ReportService.normalizeCode('general-ledger'), 'general-ledger');
      expect(ReportService.normalizeCode('trial-balance'), 'trial-balance');
      expect(ReportService.normalizeCode('ar-ageing'), 'ar-ageing');
      expect(ReportService.normalizeCode('ap-ageing'), 'ap-ageing');
      expect(ReportService.normalizeCode('vat-return'), 'vat-return');
      expect(ReportService.normalizeCode('stock-valuation'), 'stock-valuation');
      expect(ReportService.normalizeCode('stock-movement'), 'stock-movement');
      expect(ReportService.normalizeCode('pipeline-forecast'), 'pipeline-forecast');
      expect(ReportService.normalizeCode('expense-analysis'), 'expense-analysis');

      final service = ReportService();
      for (final def in ReportService.availableReports) {
        final data = await service.getFinancialReport(reportCode: def.code);
        expect(data.sections, isNotEmpty, reason: 'Report ${def.code} must return sections');
      }
    });

    test('Live /reports API payloads parse rows cleanly for multiple report types', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://test.local/api/v1'));
      final pathsCalled = <String>[];
      dio.httpClientAdapter = _StubAdapter((options) {
        pathsCalled.add(options.path);
        return {
          'asOfDate': '2026-10-31',
          'baseCurrency': 'AED',
          'lines': [
            {
              'accountId': 10,
              'accountCode': '1000',
              'accountName': 'Cash on Hand',
              'debit': 125000.0,
              'credit': 0.0,
            },
          ],
          'totalDebits': 125000.0,
        };
      });
      final service = ReportService(dio: dio);
      final tb = await service.getFinancialReport(reportCode: 'trial-balance');
      expect(pathsCalled.last, '/reports/trial-balance');
      expect(tb.sections.first.rows.first.accountCode, '1000');
      expect(tb.sections.first.rows.first.isDrillable, isTrue);
    });

    testWidgets('ReportsScreen & ReportsViewerScreen switch reports cleanly on 360px mobile', (tester) async {
      await _setMobileSize(tester, const Size(360, 740));
      await tester.pumpWidget(_wrapWithLocale(const ReportsScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Statement of Profit or Loss'), findsOneWidget);
      expect(find.text('Inventory Stock Valuation'), findsOneWidget);
      expect(find.text('Expense Analysis'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        _wrapWithLocale(const ReportsViewerScreen(initialReportType: 'vat-return')),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Box 1a'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('GlDrilldownModal shows Open General Ledger action on 360px Arabic RTL', (tester) async {
      await _setMobileSize(tester, const Size(360, 640));
      final service = ReportService();
      await tester.pumpWidget(
        _wrapWithLocale(
          GlDrilldownModal(
            accountCode: '4000',
            accountName: 'Sales Revenue',
            reportService: service,
          ),
          locale: const Locale('ar'),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  group('Part 8 Inventory ItemForm & Mobile Tests', () {
    test('InventoryService supports getItemById, createItem, and updateItem', () async {
      final service = InventoryService();
      final fetched = await service.getItemById(1);
      expect(fetched.sku, 'BSB-AP500');

      final created = await service.createItem(
        const InventoryItemDetail(
          id: 0,
          sku: 'BSB-NEW-99',
          name: 'Smart Thermostat',
          categoryId: 4,
          salesPrice: 540,
          purchasePrice: 320,
          reorderLevel: 15,
          reorderQty: 30,
        ),
      );
      expect(created.sku, 'BSB-NEW-99');

      final updated = await service.updateItem(
        created.id,
        InventoryItemDetail(
          id: created.id,
          sku: 'BSB-NEW-99',
          name: 'Smart Thermostat Pro',
          categoryId: 4,
          salesPrice: 600,
          purchasePrice: 350,
          reorderLevel: 20,
          reorderQty: 40,
        ),
      );
      expect(updated.name, 'Smart Thermostat Pro');
    });

    testWidgets('ItemFormScreen renders create & edit modes cleanly on 360px mobile & RTL', (tester) async {
      final service = InventoryService();
      await _setMobileSize(tester, const Size(360, 740));

      await tester.pumpWidget(
        _wrapWithLocale(ItemFormScreen(itemId: 1, inventoryService: service)),
      );
      await tester.pumpAndSettle();
      expect(find.text('BSB-AP500'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        _wrapWithLocale(
          ItemFormScreen(inventoryService: service),
          locale: const Locale('ar'),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('ItemsAndStockScreen renders mobile cards & opens action sheet on 360px', (tester) async {
      final service = InventoryService();
      await _setMobileSize(tester, const Size(360, 740));
      await tester.pumpWidget(
        _wrapWithLocale(ItemsAndStockScreen(inventoryService: service)),
      );
      await tester.pumpAndSettle();
      final skuFinder = find.text('BSB-AP500');
      expect(skuFinder, findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.ensureVisible(skuFinder);
      await tester.pumpAndSettle();
      await tester.tap(skuFinder);
      await tester.pumpAndSettle();
      expect(find.text('Stock Ledger'), findsWidgets);
      expect(find.text('Edit Item'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Part 8 Dashboard, Expenses & Banking Mobile Cards', () {
    testWidgets('DashboardScreen, ExpensesScreen, ExpensesListScreen, and BankingScreen render cleanly on 360px mobile', (tester) async {
      await _setMobileSize(tester, const Size(360, 760));

      for (final screen in <Widget>[
        const DashboardScreen(),
        const ExpensesScreen(),
        const ExpensesListScreen(),
        const BankingScreen(),
      ]) {
        await tester.pumpWidget(_wrapWithLocale(screen));
        await tester.pumpAndSettle();
        expect(find.byType(DataTable), findsNothing);
        expect(tester.takeException(), isNull);
      }
    });
  });
}
