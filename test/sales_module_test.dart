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
import 'package:finledger/features/sales/data/models/sales_models.dart';
import 'package:finledger/features/sales/data/services/sales_service.dart';
import 'package:finledger/features/sales/presentation/create_tax_invoice_screen.dart';
import 'package:finledger/features/sales/presentation/record_customer_receipt_screen.dart';
import 'package:finledger/features/sales/presentation/sales_invoices_list_screen.dart';
import 'package:finledger/l10n/app_localizations.dart';

class _SalesTestAdapter implements HttpClientAdapter {
  final dynamic Function(RequestOptions options) onRequest;

  _SalesTestAdapter(this.onRequest);

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final data = onRequest(options);
    return ResponseBody.fromString(
      jsonEncode(data),
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }
}

SalesService _createService(_SalesTestAdapter adapter) {
  final dio = DioClient(
    tokenService: TokenService(),
    loadingService: LoadingService(),
  );
  dio.dio.httpClientAdapter = adapter;
  return SalesService(dioClient: dio);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('SalesService & Line Calculator Unit Tests', () {
    test('getInvoicesPage parses paged response and InvoiceKpis computes totals',
        () async {
      final service = _createService(
        _SalesTestAdapter((options) {
          return {
            'content': [
              {
                'id': 412,
                'invoiceNo': 'INV-2026-0412',
                'customerId': 1,
                'customerName': 'Al Noor Facilities Mgmt',
                'invoiceDate': DateTime.now().toIso8601String().substring(0, 10),
                'dueDate': '2099-12-31',
                'subtotal': 40500.0,
                'taxTotal': 2025.0,
                'total': 42525.0,
                'amountPaid': 0.0,
                'balanceDue': 42525.0,
                'status': 'SENT',
              },
              {
                'id': 413,
                'invoiceNo': 'INV-2026-0413',
                'customerId': 2,
                'customerName': 'Desert Rose Hotels',
                'invoiceDate': DateTime.now().toIso8601String().substring(0, 10),
                'dueDate': '2020-01-01',
                'subtotal': 9000.0,
                'taxTotal': 450.0,
                'total': 9450.0,
                'amountPaid': 0.0,
                'balanceDue': 9450.0,
                'status': 'DRAFT',
              },
            ],
            'page': 0,
            'size': 15,
            'totalElements': 2,
            'totalPages': 1,
          };
        }),
      );

      final page = await service.getInvoicesPage();
      expect(page.content.length, 2);
      expect(page.content.first.invoiceNo, 'INV-2026-0412');

      final kpis = InvoiceKpis.fromInvoices(page.content);
      expect(kpis.draftCount, 1);
      expect(kpis.unpaidAmount, 51975.0);
      expect(kpis.overdueAmount, 9450.0);
    });

    test('createInvoice throws when lines are empty', () async {
      final service = _createService(_SalesTestAdapter((_) => {}));
      expect(
        () => service.createInvoice(
          const InvoiceRequest(
            customerId: 1,
            invoiceDate: '2026-10-30',
            lines: [],
          ),
        ),
        throwsA(isA<Exception>()),
      );
    });

    test('autoAllocateOldestFirst allocates oldest invoices first', () {
      final service = _createService(_SalesTestAdapter((_) => {}));
      final allocs = service.autoAllocateOldestFirst(
        openInvoices: const [
          CustomerOpenInvoice(
            id: 388,
            invoiceNo: 'INV-2026-0388',
            invoiceDate: '2026-08-18',
            dueDate: '2026-09-17',
            total: 12600,
            balanceDue: 3000,
          ),
          CustomerOpenInvoice(
            id: 410,
            invoiceNo: 'INV-2026-0410',
            invoiceDate: '2026-10-25',
            dueDate: '2026-11-24',
            total: 63000,
            balanceDue: 30000,
          ),
          CustomerOpenInvoice(
            id: 415,
            invoiceNo: 'INV-2026-0415',
            invoiceDate: '2026-10-30',
            dueDate: '2026-11-29',
            total: 8400,
            balanceDue: 8400,
          ),
        ],
        amountReceived: 33000,
      );

      expect(allocs[0].appliedPayment, 3000.0);
      expect(allocs[0].isSelected, isTrue);
      expect(allocs[1].appliedPayment, 30000.0);
      expect(allocs[1].isSelected, isTrue);
      expect(allocs[2].appliedPayment, 0.0);
      expect(allocs[2].isSelected, isFalse);
    });
  });

  group('Sales Screens Render Smoke Tests', () {
    Widget wrap(Widget child) {
      return ProviderScope(
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: child),
        ),
      );
    }

    testWidgets('SalesInvoicesListScreen renders loaded API invoices',
        (tester) async {
      final service = _createService(
        _SalesTestAdapter((options) {
          if (options.path == '/invoices') {
            return {
              'content': [
                {
                  'id': 412,
                  'invoiceNo': 'INV-2026-0412',
                  'customerId': 1,
                  'customerName': 'Al Noor Facilities Mgmt',
                  'invoiceDate': '2026-10-29',
                  'dueDate': '2026-11-28',
                  'currencyCode': 'AED',
                  'subtotal': 40500.0,
                  'taxTotal': 2025.0,
                  'total': 42525.0,
                  'balanceDue': 42525.0,
                  'status': 'SENT',
                },
              ],
              'page': 0,
              'size': 15,
              'totalElements': 1,
              'totalPages': 1,
            };
          }
          return {'content': []};
        }),
      );

      await tester.pumpWidget(
        wrap(
          SalesInvoicesListScreen(
            salesService: service,
            grantedPermissionsOverride: const {'INVOICE_VIEW', 'INVOICE_CREATE'},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('INV-2026-0412'), findsOneWidget);
      expect(find.text('Al Noor Facilities Mgmt'), findsOneWidget);
    });

    testWidgets('CreateTaxInvoiceScreen loads dependencies cleanly',
        (tester) async {
      final service = _createService(
        _SalesTestAdapter((options) {
          if (options.path == '/customers') {
            return {'content': []};
          }
          if (options.path == '/accounts') {
            return {'content': []};
          }
          return [];
        }),
      );

      await tester.pumpWidget(
        wrap(CreateTaxInvoiceScreen(salesService: service)),
      );
      await tester.pumpAndSettle();

      expect(find.text('New Tax Invoice'), findsOneWidget);
    });

    testWidgets('RecordCustomerReceiptScreen loads dependencies cleanly',
        (tester) async {
      final service = _createService(
        _SalesTestAdapter((options) {
          if (options.path == '/customers') return {'content': []};
          return [];
        }),
      );

      await tester.pumpWidget(
        wrap(RecordCustomerReceiptScreen(salesService: service)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Record Customer Receipt'), findsOneWidget);
    });
  });
}
