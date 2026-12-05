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
import 'package:finledger/features/purchases/data/models/purchase_models.dart';
import 'package:finledger/features/purchases/data/services/bill_service.dart';
import 'package:finledger/features/purchases/data/services/payment_service.dart';
import 'package:finledger/features/purchases/data/services/purchase_lookup_service.dart';
import 'package:finledger/features/purchases/data/services/vendor_service.dart';
import 'package:finledger/features/purchases/presentation/bill_form_screen.dart';
import 'package:finledger/features/purchases/presentation/bill_list_screen.dart';
import 'package:finledger/features/purchases/presentation/payment_form_screen.dart';
import 'package:finledger/features/purchases/presentation/purchases_screen.dart';
import 'package:finledger/features/purchases/presentation/vendor_list_screen.dart';
import 'package:finledger/l10n/app_localizations.dart';
import 'package:finledger/shared/models/user_profile.dart';

typedef _StubHandler = dynamic Function(
  RequestOptions options,
  Map<String, dynamic>? payload,
);

class _StubPurchaseAdapter implements HttpClientAdapter {
  final _StubHandler handler;
  final List<({String method, String path, Map<String, dynamic>? payload})>
      recordedRequests = [];

  _StubPurchaseAdapter(this.handler);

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

Future<(TokenService, DioClient)> _createTestHarness(
  HttpClientAdapter adapter, {
  List<String> permissions = const [
    'VENDOR_VIEW',
    'VENDOR_CREATE',
    'VENDOR_EDIT',
    'BILL_VIEW',
    'BILL_CREATE',
    'BILL_APPROVE',
    'BILL_VOID',
    'PAYMENT_VIEW',
    'PAYMENT_CREATE',
    'PAYMENT_VOID',
  ],
}) async {
  final tokenService = TokenService();
  await tokenService.saveTokens(
    accessToken: 'test-access',
    refreshToken: 'test-refresh',
    user: UserProfile(
      id: '1',
      email: 'admin@finledger.ae',
      fullName: 'Test Admin',
      role: 'ADMIN',
      permissions: permissions,
      company: const Company(
        id: '1',
        name: 'BSB Trading LLC',
        trn: '100234891000003',
      ),
    ),
  );
  final loadingService = LoadingService();
  final dioClient = DioClient(
    tokenService: tokenService,
    loadingService: loadingService,
  );
  dioClient.dio.httpClientAdapter = adapter;
  return (tokenService, dioClient);
}

Widget _wrapWithApp(
  TokenService tokenService,
  DioClient dioClient,
  Widget child,
) {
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

final List<Map<String, dynamic>> _sampleVendorsJson = [
  {
    'id': 1,
    'companyId': 1,
    'code': 'VEND-001',
    'name': 'Al Futtaim Office Supplies',
    'trn': '100234567890003',
    'email': 'billing@alfuttaim.example',
    'currencyCode': 'AED',
    'paymentTermsDays': 30,
    'bankIban': 'AE070331234567890123456',
    'apAccountId': 20,
    'isActive': true,
  },
];

final List<Map<String, dynamic>> _sampleAccountsJson = [
  {
    'id': 10,
    'code': '1300',
    'name': 'Inventory Asset',
    'accountType': 'ASSET',
    'subType': 'INVENTORY',
    'isGroup': false,
    'isActive': true,
  },
  {
    'id': 20,
    'code': '2100',
    'name': 'Accounts Payable',
    'accountType': 'LIABILITY',
    'subType': 'PAYABLE',
    'isGroup': false,
    'isActive': true,
  },
  {
    'id': 30,
    'code': '5100',
    'name': 'Office Supplies Expense',
    'accountType': 'EXPENSE',
    'subType': 'OPERATING_EXPENSE',
    'isGroup': false,
    'isActive': true,
  },
  {
    'id': 31,
    'code': '5200',
    'name': 'IT & Cloud Services',
    'accountType': 'EXPENSE',
    'subType': 'OPERATING_EXPENSE',
    'isGroup': false,
    'isActive': true,
  },
];

final List<Map<String, dynamic>> _sampleTaxRatesJson = [
  {
    'id': 5,
    'code': 'VAT5',
    'name': 'UAE Standard VAT 5%',
    'rate': 5.0,
    'isActive': true,
  },
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Part 3 Models & Line Calculator', () {
    test('Vendor, Bill, OpenBill, and VendorPayment JSON round-trip cleanly', () {
      final vendor = Vendor.fromJson(_sampleVendorsJson.first);
      expect(vendor.code, 'VEND-001');
      expect(vendor.apAccountId, 20);
      expect(vendor.paymentTermsDays, 30);

      final vendorReq = VendorRequest(
        code: ' vend-002 ',
        name: ' Emirates Logistics ',
        currencyCode: 'AED',
        paymentTermsDays: 15,
        apAccountId: 20,
      ).toJson();
      expect(vendorReq['code'], 'VEND-002');
      expect(vendorReq['name'], 'Emirates Logistics');
      expect(vendorReq['apAccountId'], 20);

      final bill = Bill.fromJson({
        'id': 101,
        'billNo': 'BILL-2026-0001',
        'vendorId': 1,
        'vendorName': 'Al Futtaim Office Supplies',
        'billDate': '2026-01-10',
        'dueDate': '2026-02-09',
        'total': 1050,
        'balanceDue': 1050,
        'status': 'DRAFT',
        'lines': [
          {
            'id': 1,
            'description': 'Laptops',
            'quantity': 2,
            'unitPrice': 500,
            'taxAmount': 50,
            'lineTotal': 1050,
            'accountId': 30,
          },
        ],
      });
      expect(bill.total, 1050.0);
      expect(bill.lines.length, 1);
      expect(bill.isOverdue('2026-02-10'), isTrue);

      final payment = VendorPayment.fromJson({
        'id': 50,
        'paymentNo': 'PAY-2026-0001',
        'vendorId': 1,
        'vendorName': 'Al Futtaim Office Supplies',
        'paymentDate': '2026-02-01',
        'bankAccountId': 7,
        'bankAccountName': 'Emirates NBD Current',
        'paymentMethod': 'BANK_TRANSFER',
        'amount': 1050,
        'status': 'POSTED',
      });
      expect(payment.amount, 1050.0);
      expect(payment.bankAccountName, 'Emirates NBD Current');
    });

    test('PurchaseLineCalculator matches Angular LineTotalsCalculator', () {
      final line = PurchaseLineCalculator.calculateLine(
        quantity: 3,
        unitPrice: 125.55,
        taxRatePct: 5.0,
      );
      expect(line.netAmount, 376.65);
      expect(line.taxAmount, 18.83);
      expect(line.lineTotal, 395.48);

      final summary = PurchaseLineCalculator.calculateBillTotals([
        (quantity: 10, unitPrice: 100.0, taxRatePct: 5.0),
        (quantity: 2, unitPrice: 50.0, taxRatePct: 0.0),
      ]);
      expect(summary.subtotal, 1100.0);
      expect(summary.taxTotal, 50.0);
      expect(summary.total, 1150.0);
    });

    test('PurchaseAccountOption separates EXPENSE from ASSET/LIABILITY', () {
      final accounts =
          _sampleAccountsJson.map(PurchaseAccountOption.fromJson).toList();
      final expenseOnly = accounts.where((a) => a.isExpenseAccount).toList();
      expect(expenseOnly.map((e) => e.code), equals(['5100', '5200']));

      final payableOnly = accounts.where((a) => a.isPayableAccount).toList();
      expect(payableOnly.map((e) => e.code), contains('2100'));
    });
  });

  group('Part 3 Widget Parity Tests', () {
    testWidgets('VendorListScreen loads vendors & creates vendor via POST /vendors',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(412, 915));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final adapter = _StubPurchaseAdapter((options, payload) {
        if (options.path == '/vendors' && options.method == 'GET') {
          return {
            'content': _sampleVendorsJson,
            'page': 0,
            'size': 10,
            'totalElements': 1,
            'totalPages': 1,
          };
        }
        if (options.path == '/vendors' && options.method == 'POST') {
          return {
            ..._sampleVendorsJson.first,
            'id': 2,
            'code': payload?['code'] ?? 'VEND-002',
            'name': payload?['name'] ?? 'New Supplier',
          };
        }
        if (options.path == '/accounts') {
          return {'content': _sampleAccountsJson};
        }
        return {'content': []};
      });

      final (tokenService, dioClient) = await _createTestHarness(adapter);
      await tester.pumpWidget(
        _wrapWithApp(
          tokenService,
          dioClient,
          VendorListScreen(
            embedded: true,
            vendorServiceOverride: VendorService(dioClient: dioClient),
            lookupServiceOverride: PurchaseLookupService(dioClient: dioClient),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Al Futtaim Office Supplies'), findsOneWidget);
      expect(find.text('New Vendor'), findsOneWidget);

      await tester.tap(find.text('New Vendor'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Vendor Code *'),
        'vend-002',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Vendor Legal / Trade Name *'),
        'Gulf Paper Trading',
      );

      final saveBtn = find.widgetWithText(ElevatedButton, 'Save');
      await tester.ensureVisible(saveBtn);
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();

      final postCall = adapter.recordedRequests
          .where((r) => r.method == 'POST' && r.path == '/vendors')
          .toList();
      expect(postCall.length, 1);
      expect(postCall.first.payload?['code'], 'VEND-002');
      expect(postCall.first.payload?['name'], 'Gulf Paper Trading');
    });

    testWidgets('BillListScreen approves DRAFT bill via POST /bills/{id}/approve',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(412, 915));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      String currentStatus = 'DRAFT';
      final adapter = _StubPurchaseAdapter((options, payload) {
        if (options.path == '/bills' && options.method == 'GET') {
          return {
            'content': [
              {
                'id': 101,
                'billNo': 'BILL-2026-0001',
                'vendorInvoiceNo': 'SUP-101',
                'vendorId': 1,
                'vendorName': 'Al Futtaim Office Supplies',
                'billDate': '2026-01-10',
                'dueDate': '2026-02-09',
                'currencyCode': 'AED',
                'subtotal': 1000.0,
                'taxTotal': 50.0,
                'total': 1050.0,
                'amountPaid': 0.0,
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
        if (options.path == '/bills/101/approve' && options.method == 'POST') {
          currentStatus = 'APPROVED';
          return {'id': 101, 'billNo': 'BILL-2026-0001', 'status': 'APPROVED'};
        }
        return {'content': []};
      });

      final (tokenService, dioClient) = await _createTestHarness(adapter);
      await tester.pumpWidget(
        _wrapWithApp(
          tokenService,
          dioClient,
          BillListScreen(
            embedded: true,
            billServiceOverride: BillService(dioClient: dioClient),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('BILL-2026-0001'), findsOneWidget);
      expect(find.text('Approve'), findsOneWidget);

      await tester.tap(find.text('Approve'));
      await tester.pumpAndSettle();

      final approveCalls = adapter.recordedRequests
          .where((r) => r.method == 'POST' && r.path == '/bills/101/approve');
      expect(approveCalls.length, 1);
    });

    testWidgets(
        'BillFormScreen defaults to exact Expense accounts, computes VAT, and submits POST /bills',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 932));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final adapter = _StubPurchaseAdapter((options, payload) {
        if (options.path == '/vendors') {
          return {'content': _sampleVendorsJson};
        }
        if (options.path == '/accounts') {
          return {'content': _sampleAccountsJson};
        }
        if (options.path == '/tax-rates') {
          return _sampleTaxRatesJson;
        }
        if (options.path == '/warehouses') {
          return [
            {
              'id': 1,
              'code': 'DXB',
              'name': 'Dubai Main Warehouse',
              'isDefault': true,
              'isActive': true,
            }
          ];
        }
        if (options.path == '/items') {
          return {'content': []};
        }
        if (options.path == '/bills' && options.method == 'POST') {
          return {
            'id': 201,
            'billNo': 'BILL-2026-0201',
            'vendorId': 1,
            'vendorName': 'Al Futtaim Office Supplies',
            'billDate': '2026-02-01',
            'dueDate': '2026-03-03',
            'total': 1050.0,
            'balanceDue': 1050.0,
            'status': 'DRAFT',
          };
        }
        return {};
      });

      final (tokenService, dioClient) = await _createTestHarness(adapter);
      await tester.pumpWidget(
        _wrapWithApp(
          tokenService,
          dioClient,
          BillFormScreen(
            vendorServiceOverride: VendorService(dioClient: dioClient),
            billServiceOverride: BillService(dioClient: dioClient),
            lookupServiceOverride: PurchaseLookupService(dioClient: dioClient),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify exact Expense account picker filter
      final listFinder = find.byType(ListView).first;
      final accountPicker = find.byKey(const Key('bill_line_account_0'));
      await tester.drag(listFinder, const Offset(0, -450));
      await tester.pumpAndSettle();
      await tester.tap(accountPicker);
      await tester.pumpAndSettle();

      expect(find.text('5100 - Office Supplies Expense'), findsOneWidget);
      expect(find.text('5200 - IT & Cloud Services'), findsOneWidget);
      expect(find.text('1300 - Inventory Asset'), findsNothing);
      expect(find.text('2100 - Accounts Payable'), findsNothing);

      // Toggle to All Posting Accounts -> Inventory Asset appears
      await tester.tap(find.text('All Posting Accounts'));
      await tester.pumpAndSettle();
      expect(find.text('1300 - Inventory Asset'), findsOneWidget);

      // Toggle back and pick 5200
      await tester.tap(find.text('Expense Accounts'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('5200 - IT & Cloud Services'));
      await tester.pumpAndSettle();

      // Scroll up and Select Vendor
      await tester.drag(listFinder, const Offset(0, 450));
      await tester.pumpAndSettle();
      final vendorDropdown = find.byKey(const Key('bill_vendor_dropdown'));
      await tester.tap(vendorDropdown);
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Al Futtaim Office Supplies').last);
      await tester.pumpAndSettle();

      // Scroll back down and Enter line description, qty=10, price=100
      await tester.drag(listFinder, const Offset(0, -450));
      await tester.pumpAndSettle();
      final descField = find.widgetWithText(TextFormField, 'Description *');
      await tester.enterText(descField, 'Cloud Hosting Plan');
      await tester.enterText(find.byKey(const Key('bill_line_qty_0')), '10');
      await tester.enterText(find.byKey(const Key('bill_line_price_0')), '100');
      await tester.pumpAndSettle();

      expect(find.text('AED 1,050.00'), findsWidgets);

      // Save Draft
      await tester.tap(find.widgetWithText(OutlinedButton, 'Save Draft'));
      await tester.pumpAndSettle();

      final createCalls = adapter.recordedRequests
          .where((r) => r.method == 'POST' && r.path == '/bills')
          .toList();
      expect(createCalls.length, 1);
      expect(createCalls.first.payload?['vendorId'], 1);
      final lines = createCalls.first.payload?['lines'] as List;
      expect(lines.length, 1);
      expect((lines.first as Map)['accountId'], 31);
    });

    testWidgets(
        'PaymentFormScreen sorts open bills oldest first, auto-allocates, and posts POST /payments',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 932));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final adapter = _StubPurchaseAdapter((options, payload) {
        if (options.path == '/vendors') {
          return {'content': _sampleVendorsJson};
        }
        if (options.path == '/bank-accounts') {
          return [
            {
              'id': 7,
              'name': 'Emirates NBD Operating',
              'accountNumber': 'AE88026000101',
              'currencyCode': 'AED',
              'isActive': true,
            }
          ];
        }
        if (options.path == '/vendors/1/open-bills') {
          return [
            {
              'id': 12,
              'billNo': 'BILL-2026-0012',
              'billDate': '2026-02-01',
              'dueDate': '2026-03-01',
              'total': 500.0,
              'amountPaid': 0.0,
              'balanceDue': 500.0,
            },
            {
              'id': 11,
              'billNo': 'BILL-2026-0011',
              'billDate': '2026-01-01',
              'dueDate': '2026-01-31',
              'total': 1000.0,
              'amountPaid': 0.0,
              'balanceDue': 1000.0,
            },
          ];
        }
        if (options.path == '/payments' && options.method == 'POST') {
          return {
            'id': 90,
            'paymentNo': 'PAY-2026-0090',
            'vendorId': 1,
            'vendorName': 'Al Futtaim Office Supplies',
            'paymentDate': '2026-02-15',
            'bankAccountId': 7,
            'bankAccountName': 'Emirates NBD Operating',
            'paymentMethod': 'BANK_TRANSFER',
            'amount': 1200.0,
            'status': 'POSTED',
          };
        }
        return {};
      });

      final (tokenService, dioClient) = await _createTestHarness(adapter);
      await tester.pumpWidget(
        _wrapWithApp(
          tokenService,
          dioClient,
          PaymentFormScreen(
            vendorServiceOverride: VendorService(dioClient: dioClient),
            paymentServiceOverride: PaymentService(dioClient: dioClient),
            lookupServiceOverride: PurchaseLookupService(dioClient: dioClient),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('payment_vendor_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Al Futtaim Office Supplies').last);
      await tester.pumpAndSettle();

      expect(find.text('BILL-2026-0011'), findsOneWidget);
      expect(find.text('BILL-2026-0012'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('payment_amount_field')),
        '1200',
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const Key('alloc_bill_11')),
        120,
        scrollable: find.byType(Scrollable).first,
      );
      final oldestField = tester.widget<TextFormField>(
        find.byKey(const Key('alloc_bill_11')),
      );
      await tester.scrollUntilVisible(
        find.byKey(const Key('alloc_bill_12')),
        120,
        scrollable: find.byType(Scrollable).first,
      );
      final newerField = tester.widget<TextFormField>(
        find.byKey(const Key('alloc_bill_12')),
      );
      expect(oldestField.controller?.text, '1000.00');
      expect(newerField.controller?.text, '200.00');

      final submitBtn = find.byKey(const Key('payment_submit_btn'));
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      final paymentCalls = adapter.recordedRequests
          .where((r) => r.method == 'POST' && r.path == '/payments')
          .toList();
      expect(paymentCalls.length, 1);
      final allocs = paymentCalls.first.payload?['allocations'] as List;
      expect(allocs.length, 2);
      expect((allocs[0] as Map)['billId'], 11);
      expect((allocs[0] as Map)['amount'], 1000.0);
      expect((allocs[1] as Map)['billId'], 12);
      expect((allocs[1] as Map)['amount'], 200.0);
    });

    testWidgets('PurchasesScreen renders payments tab and voids payment',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(412, 915));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final adapter = _StubPurchaseAdapter((options, payload) {
        if (options.path == '/payments' && options.method == 'GET') {
          return {
            'content': [
              {
                'id': 77,
                'paymentNo': 'PAY-2026-0077',
                'vendorId': 1,
                'vendorName': 'Al Futtaim Office Supplies',
                'vendorCode': 'VEND-001',
                'paymentDate': '2026-02-05',
                'bankAccountId': 7,
                'bankAccountName': 'Emirates NBD Operating',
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
        if (options.path == '/payments/77/void' && options.method == 'POST') {
          return {'id': 77, 'status': 'VOID'};
        }
        return {'content': []};
      });

      final (tokenService, dioClient) = await _createTestHarness(adapter);
      await tester.pumpWidget(
        _wrapWithApp(
          tokenService,
          dioClient,
          PurchasesScreen(
            initialTab: 'payments',
            paymentServiceOverride: PaymentService(dioClient: dioClient),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('PAY-2026-0077'), findsOneWidget);
      await tester.tap(find.text('Void').last);
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(ElevatedButton, 'Void'));
      await tester.pumpAndSettle();

      final voidCalls = adapter.recordedRequests
          .where((r) => r.method == 'POST' && r.path == '/payments/77/void');
      expect(voidCalls.length, 1);
    });
  });
}
