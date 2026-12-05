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
import 'package:finledger/features/auth/presentation/providers/auth_provider.dart';
import 'package:finledger/features/sales/data/models/sales_models.dart';
import 'package:finledger/features/sales/data/services/sales_service.dart';
import 'package:finledger/features/sales/presentation/create_tax_invoice_screen.dart';
import 'package:finledger/features/sales/presentation/customer_list_screen.dart';
import 'package:finledger/features/sales/presentation/record_customer_receipt_screen.dart';
import 'package:finledger/features/sales/presentation/sales_invoices_list_screen.dart';
import 'package:finledger/features/sales/presentation/sales_screen.dart';
import 'package:finledger/l10n/app_localizations.dart';
import 'package:finledger/shared/models/user_profile.dart';

typedef _StubSalesHandler = dynamic Function(
  RequestOptions options,
  Map<String, dynamic>? payload,
);

class _StubSalesAdapter implements HttpClientAdapter {
  final _StubSalesHandler handler;
  final List<({String method, String path, Map<String, dynamic>? payload})>
      recordedRequests = [];

  _StubSalesAdapter(this.handler);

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

Future<(TokenService, DioClient)> _createSalesHarness(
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
        'CUSTOMER_VIEW',
        'CUSTOMER_CREATE',
        'CUSTOMER_EDIT',
        'INVOICE_VIEW',
        'INVOICE_CREATE',
        'INVOICE_SEND',
        'INVOICE_VOID',
        'RECEIPT_VIEW',
        'RECEIPT_CREATE',
        'RECEIPT_VOID',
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

final List<Map<String, dynamic>> _sampleCustomers = [
  {
    'id': 1,
    'companyId': 1,
    'code': 'CUST-001',
    'name': 'Al Noor Facilities Mgmt',
    'trn': '100234567800003',
    'email': 'billing@alnoor.ae',
    'phone': '+971 4 200 1100',
    'billingAddress': 'Dubai, UAE',
    'countryCode': 'AE',
    'currencyCode': 'AED',
    'paymentTermsDays': 30,
    'creditLimit': 100000.0,
    'arAccountId': 12,
    'isActive': true,
  },
];

final List<Map<String, dynamic>> _sampleAccounts = [
  {
    'id': 12,
    'code': '1200',
    'name': 'Accounts Receivable',
    'accountType': 'ASSET',
    'subType': 'RECEIVABLE',
    'isGroup': false,
    'isActive': true,
  },
  {
    'id': 40,
    'code': '4000',
    'name': 'Product Sales Revenue',
    'accountType': 'INCOME',
    'isGroup': false,
    'isActive': true,
  },
  {
    'id': 41,
    'code': '4100',
    'name': 'Service Income',
    'accountType': 'INCOME',
    'isGroup': false,
    'isActive': true,
  },
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Part 4 SalesLineCalculator Parity', () {
    test('calculates single line with discount & 5% VAT matching Angular', () {
      final line = SalesLineCalculator.calculateLine(
        quantity: 10,
        unitPrice: 3200.0,
        discountPct: 5.0,
        taxRatePct: 5.0,
      );
      expect(line.grossAmount, 32000.0);
      expect(line.discountAmount, 1600.0);
      expect(line.netAmount, 30400.0);
      expect(line.taxAmount, 1520.0);
      expect(line.lineTotal, 31920.0);
    });

    test('computes multi-line summary with rounding per line', () {
      final summary = SalesLineCalculator.calculateInvoiceTotals([
        (quantity: 10, unitPrice: 3200.0, discountPct: 5.0, taxRatePct: 5.0),
        (quantity: 20, unitPrice: 450.0, discountPct: 0.0, taxRatePct: 5.0),
        (quantity: 1, unitPrice: 1100.0, discountPct: 0.0, taxRatePct: 5.0),
      ]);
      expect(summary.subtotal, 40500.0);
      expect(summary.discountTotal, 1600.0);
      expect(summary.taxTotal, 2025.0);
      expect(summary.total, 42525.0);
    });
  });

  group('Part 4 Widget Parity Tests', () {
    testWidgets(
        'CustomerListScreen loads customers & creates customer via POST /customers',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(412, 915));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final adapter = _StubSalesAdapter((options, payload) {
        if (options.path == '/customers' && options.method == 'GET') {
          return {
            'content': _sampleCustomers,
            'page': 0,
            'size': 10,
            'totalElements': 1,
            'totalPages': 1,
          };
        }
        if (options.path == '/customers' && options.method == 'POST') {
          return {
            ..._sampleCustomers.first,
            'id': 2,
            'code': payload?['code'] ?? 'CUST-002',
            'name': payload?['name'] ?? 'Emirates Supplies',
          };
        }
        if (options.path == '/accounts') {
          return {'content': _sampleAccounts};
        }
        return {'content': []};
      });

      final (tokenService, dioClient) = await _createSalesHarness(adapter);
      await tester.pumpWidget(
        _wrapApp(
          tokenService,
          dioClient,
          CustomerListScreen(
            embedded: true,
            salesServiceOverride: SalesService(dioClient: dioClient),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Al Noor Facilities Mgmt'), findsOneWidget);
      await tester.tap(find.text('New Customer'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Customer Code *'),
        'cust-002',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Customer Legal / Trade Name *'),
        'Emirates Supplies LLC',
      );

      final saveBtn = find.widgetWithText(ElevatedButton, 'Save');
      await tester.ensureVisible(saveBtn);
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();

      final postCalls = adapter.recordedRequests
          .where((r) => r.method == 'POST' && r.path == '/customers')
          .toList();
      expect(postCalls.length, 1);
      expect(postCalls.first.payload?['code'], 'CUST-002');
      expect(postCalls.first.payload?['name'], 'Emirates Supplies LLC');
      expect(postCalls.first.payload?['arAccountId'], 12);
    });

    testWidgets(
        'SalesInvoicesListScreen sends DRAFT invoice via POST /invoices/{id}/send',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(412, 915));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      String currentStatus = 'DRAFT';
      final adapter = _StubSalesAdapter((options, payload) {
        if (options.path == '/invoices' && options.method == 'GET') {
          return {
            'content': [
              {
                'id': 501,
                'invoiceNo': 'INV-2026-0501',
                'customerId': 1,
                'customerName': 'Al Noor Facilities Mgmt',
                'invoiceDate': '2026-10-30',
                'dueDate': '2026-11-29',
                'currencyCode': 'AED',
                'subtotal': 1000.0,
                'taxTotal': 50.0,
                'total': 1050.0,
                'balanceDue': 1050.0,
                'status': currentStatus,
              }
            ],
            'page': 0,
            'size': 15,
            'totalElements': 1,
            'totalPages': 1,
          };
        }
        if (options.path == '/invoices/501/send' && options.method == 'POST') {
          currentStatus = 'SENT';
          return {'id': 501, 'invoiceNo': 'INV-2026-0501', 'status': 'SENT'};
        }
        return {'content': []};
      });

      final (tokenService, dioClient) = await _createSalesHarness(adapter);
      await tester.pumpWidget(
        _wrapApp(
          tokenService,
          dioClient,
          SalesInvoicesListScreen(
            embedded: true,
            salesService: SalesService(dioClient: dioClient),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('INV-2026-0501'), findsOneWidget);
      final sendBtn = find.text('Send to Customer');
      await tester.ensureVisible(sendBtn);
      await tester.pumpAndSettle();
      await tester.tap(sendBtn);
      await tester.pumpAndSettle();

      final sendCalls = adapter.recordedRequests
          .where((r) => r.method == 'POST' && r.path == '/invoices/501/send');
      expect(sendCalls.length, 1);
    });

    testWidgets(
        'CreateTaxInvoiceScreen filters Revenue accounts, adds billable expense, computes line totals, and posts POST /invoices',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 932));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final adapter = _StubSalesAdapter((options, payload) {
        if (options.path == '/customers') return {'content': _sampleCustomers};
        if (options.path == '/accounts') return {'content': _sampleAccounts};
        if (options.path == '/tax-rates') {
          return [
            {
              'id': 5,
              'code': 'VAT5',
              'name': 'UAE Standard VAT 5%',
              'rate': 5.0,
              'isActive': true,
            }
          ];
        }
        if (options.path == '/warehouses') return [];
        if (options.path == '/items') return {'content': []};
        if (options.path == '/expenses/billable') {
          return [
            {
              'id': 88,
              'categoryName': 'Travel',
              'description': 'Site Inspection Flight',
              'amount': 500.0,
              'taxRateId': 5,
            }
          ];
        }
        if (options.path == '/invoices' && options.method == 'POST') {
          return {
            'id': 601,
            'invoiceNo': 'INV-2026-0601',
            'customerId': 1,
            'customerName': 'Al Noor Facilities Mgmt',
            'invoiceDate': '2026-10-30',
            'dueDate': '2026-11-29',
            'subtotal': 500.0,
            'taxTotal': 25.0,
            'total': 525.0,
            'balanceDue': 525.0,
            'status': 'SENT',
          };
        }
        return {};
      });

      final (tokenService, dioClient) = await _createSalesHarness(adapter);
      await tester.pumpWidget(
        _wrapApp(
          tokenService,
          dioClient,
          CreateTaxInvoiceScreen(
            salesService: SalesService(dioClient: dioClient),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Select customer -> reveals Billable Expenses banner
      await tester.tap(find.byKey(const Key('invoice_customer_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Al Noor Facilities Mgmt').last);
      await tester.pumpAndSettle();

      expect(find.textContaining('Site Inspection Flight'), findsOneWidget);
      await tester.tap(find.text('Add All'));
      await tester.pumpAndSettle();

      // Open Revenue Account picker -> verifies only INCOME accounts shown by default
      final listFinder = find.byType(ListView).first;
      await tester.drag(listFinder, const Offset(0, -420));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('invoice_line_account_0')));
      await tester.pumpAndSettle();

      expect(find.text('4000 - Product Sales Revenue'), findsOneWidget);
      expect(find.text('4100 - Service Income'), findsOneWidget);
      expect(find.text('1200 - Accounts Receivable'), findsNothing);

      await tester.tap(find.text('4100 - Service Income'));
      await tester.pumpAndSettle();

      // Verify exact line calculation: 500 + 5% = 525.00
      expect(find.text('AED 525.00'), findsWidgets);

      await tester.tap(find.text('Save & Send'));
      await tester.pumpAndSettle();

      final createCalls = adapter.recordedRequests
          .where((r) => r.method == 'POST' && r.path == '/invoices')
          .toList();
      expect(createCalls.length, 1);
      expect(createCalls.first.payload?['customerId'], 1);
      expect(createCalls.first.payload?['send'], isTrue);
      final lines = createCalls.first.payload?['lines'] as List;
      expect((lines.first as Map)['accountId'], 41);
    });

    testWidgets(
        'RecordCustomerReceiptScreen allocates oldest first and posts POST /receipts',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 932));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final adapter = _StubSalesAdapter((options, payload) {
        if (options.path == '/customers') return {'content': _sampleCustomers};
        if (options.path == '/bank-accounts') {
          return [
            {
              'id': 3,
              'name': 'Emirates NBD Current',
              'accountNumber': 'AE88026000101',
              'currencyCode': 'AED',
              'isActive': true,
            }
          ];
        }
        if (options.path == '/customers/1/open-invoices') {
          return [
            {
              'id': 415,
              'invoiceNo': 'INV-2026-0415',
              'invoiceDate': '2026-10-30',
              'dueDate': '2026-11-29',
              'currencyCode': 'AED',
              'total': 500.0,
              'balanceDue': 500.0,
            },
            {
              'id': 410,
              'invoiceNo': 'INV-2026-0410',
              'invoiceDate': '2026-09-01',
              'dueDate': '2026-10-01',
              'currencyCode': 'AED',
              'total': 1000.0,
              'balanceDue': 1000.0,
            },
          ];
        }
        if (options.path == '/receipts' && options.method == 'POST') {
          return {
            'id': 91,
            'receiptNo': 'RCT-2026-0091',
            'customerId': 1,
            'customerName': 'Al Noor Facilities Mgmt',
            'receiptDate': '2026-11-01',
            'bankAccountId': 3,
            'bankAccountName': 'Emirates NBD Current',
            'paymentMethod': 'BANK_TRANSFER',
            'amount': 1200.0,
            'status': 'POSTED',
          };
        }
        return {};
      });

      final (tokenService, dioClient) = await _createSalesHarness(adapter);
      await tester.pumpWidget(
        _wrapApp(
          tokenService,
          dioClient,
          RecordCustomerReceiptScreen(
            salesService: SalesService(dioClient: dioClient),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('receipt_customer_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Al Noor Facilities Mgmt').last);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('receipt_amount_field')),
        '1200',
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const Key('alloc_inv_410')),
        120,
        scrollable: find.byType(Scrollable).first,
      );
      final oldest = tester.widget<TextFormField>(
        find.byKey(const Key('alloc_inv_410')),
      );
      await tester.scrollUntilVisible(
        find.byKey(const Key('alloc_inv_415')),
        120,
        scrollable: find.byType(Scrollable).first,
      );
      final newer = tester.widget<TextFormField>(
        find.byKey(const Key('alloc_inv_415')),
      );
      expect(oldest.controller?.text, '1000.00');
      expect(newer.controller?.text, '200.00');

      final submitBtn = find.byKey(const Key('receipt_submit_btn'));
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      final receiptCalls = adapter.recordedRequests
          .where((r) => r.method == 'POST' && r.path == '/receipts')
          .toList();
      expect(receiptCalls.length, 1);
      final allocs = receiptCalls.first.payload?['allocations'] as List;
      expect(allocs.length, 2);
      expect((allocs[0] as Map)['invoiceId'], 410);
      expect((allocs[0] as Map)['amount'], 1000.0);
    });

    testWidgets('SalesScreen renders receipts tab and voids receipt',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(412, 915));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final adapter = _StubSalesAdapter((options, payload) {
        if (options.path == '/receipts' && options.method == 'GET') {
          return {
            'content': [
              {
                'id': 88,
                'receiptNo': 'RCT-2026-0088',
                'customerId': 1,
                'customerName': 'Al Noor Facilities Mgmt',
                'customerCode': 'CUST-001',
                'receiptDate': '2026-10-30',
                'bankAccountId': 3,
                'bankAccountName': 'Emirates NBD Current',
                'paymentMethod': 'BANK_TRANSFER',
                'currencyCode': 'AED',
                'amount': 500.0,
                'status': 'POSTED',
              }
            ],
            'page': 0,
            'size': 15,
            'totalElements': 1,
            'totalPages': 1,
          };
        }
        if (options.path == '/receipts/88/void' && options.method == 'POST') {
          return {'id': 88, 'status': 'VOID'};
        }
        return {'content': []};
      });

      final (tokenService, dioClient) = await _createSalesHarness(adapter);
      await tester.pumpWidget(
        _wrapApp(
          tokenService,
          dioClient,
          SalesScreen(
            initialTab: 'receipts',
            salesServiceOverride: SalesService(dioClient: dioClient),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('RCT-2026-0088'), findsOneWidget);
      await tester.tap(find.text('Void').last);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ElevatedButton, 'Void'));
      await tester.pumpAndSettle();

      final voidCalls = adapter.recordedRequests
          .where((r) => r.method == 'POST' && r.path == '/receipts/88/void');
      expect(voidCalls.length, 1);
    });
  });
}
