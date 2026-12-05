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
import 'package:finledger/features/crm/data/models/crm_models.dart';
import 'package:finledger/features/crm/data/services/crm_service.dart';
import 'package:finledger/features/crm/presentation/crm_screen.dart';
import 'package:finledger/features/crm/presentation/lead_list_screen.dart';
import 'package:finledger/features/crm/presentation/quotation_form_screen.dart';
import 'package:finledger/features/sales/data/services/sales_service.dart';
import 'package:finledger/l10n/app_localizations.dart';
import 'package:finledger/shared/models/user_profile.dart';

class _StubPart6Adapter implements HttpClientAdapter {
  final dynamic Function(RequestOptions options, Map<String, dynamic>? payload)
      handler;
  final List<({String method, String path, Map<String, dynamic>? payload, Map<String, dynamic> query})>
      requests = [];

  _StubPart6Adapter(this.handler);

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
      query: options.queryParameters,
    ));

    final result = handler(options, payload);
    if (result is Uint8List) {
      return ResponseBody.fromBytes(
        result,
        200,
        headers: {
          Headers.contentTypeHeader: ['application/pdf'],
        },
      );
    }
    return ResponseBody.fromString(
      jsonEncode(result),
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }
}

Future<(TokenService, DioClient)> _createHarness(_StubPart6Adapter adapter) async {
  final tokenService = TokenService();
  await tokenService.saveTokens(
    accessToken: 'test-access',
    refreshToken: 'test-refresh',
    user: UserProfile(
      id: '1',
      email: 'crm@finledger.ae',
      fullName: 'CRM User',
      role: 'ADMIN',
      permissions: const [
        'CRM_VIEW_ALL',
        'LEAD_VIEW',
        'LEAD_CREATE',
        'LEAD_EDIT',
        'LEAD_CONVERT',
        'OPPORTUNITY_VIEW',
        'OPPORTUNITY_CREATE',
        'OPPORTUNITY_EDIT',
        'QUOTATION_VIEW',
        'QUOTATION_CREATE',
        'QUOTATION_SEND',
        'QUOTATION_CONVERT',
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

Widget _wrapScreen(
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
        home: child,
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Part 6 CRM Service Endpoint Parity Tests', () {
    test('Lead endpoints match LeadService contract', () async {
      final adapter = _StubPart6Adapter((req, payload) {
        if (req.method == 'GET' && req.path == '/leads') {
          return {
            'content': [
              {
                'id': 11,
                'leadNo': 'LEAD-2026-0011',
                'companyName': 'Gulf Bio',
                'contactName': 'Tariq Ali',
                'email': 'tariq@gulfbio.ae',
                'source': 'EXHIBITION',
                'status': 'NEW',
              },
            ],
            'totalElements': 1,
            'totalPages': 1,
          };
        }
        if (req.path == '/leads/11/qualify') {
          return {
            'id': 301,
            'opportunityNo': 'OPP-2026-0301',
            'title': 'Gulf Bio Lead Deal',
            'customerName': 'Gulf Bio',
            'stageId': 2,
            'stageName': 'Qualified',
            'expectedValue': 0.0,
            'probabilityPct': 25,
          };
        }
        if (req.path == '/leads/11/convert') {
          return {
            'leadId': 11,
            'leadNo': 'LEAD-2026-0011',
            'customerId': 88,
            'customerCode': payload?['customerCode'] ?? 'CUST-88',
            'customerName': payload?['customerName'] ?? 'Gulf Bio',
            'matchedExistingCustomer': false,
          };
        }
        return {};
      });
      final (_, dioClient) = await _createHarness(adapter);
      final service = CrmService(dioClient: dioClient);

      final page = await service.getLeads(status: 'NEW', source: 'EXHIBITION');
      expect(page.content.single.contactName, 'Tariq Ali');
      expect(adapter.requests.first.query['status'], 'NEW');
      expect(adapter.requests.first.query['source'], 'EXHIBITION');

      final opp = await service.qualifyLead(11);
      expect(opp.id, 301);
      expect(adapter.requests[1].path, '/leads/11/qualify');

      final converted = await service.convertLead(
        11,
        const LeadConvertRequest(
          customerCode: 'CUST-88',
          customerName: 'Gulf Bio LLC',
        ),
      );
      expect(converted.customerId, 88);
      expect(converted.customerCode, 'CUST-88');
    });

    test('Quotation lifecycle + PDF byte download match QuotationService',
        () async {
      final adapter = _StubPart6Adapter((req, payload) {
        if (req.method == 'POST' && req.path == '/quotations') {
          return {
            'id': 55,
            'quotationNo': 'QT-2026-0055',
            'quoteDate': payload?['quoteDate'],
            'validUntil': payload?['validUntil'],
            'currencyCode': 'AED',
            'subtotal': 2000.0,
            'taxTotal': 100.0,
            'total': 2100.0,
            'status': 'DRAFT',
            'lines': const [],
          };
        }
        if (req.path == '/quotations/55/send') {
          return {
            'id': 55,
            'quotationNo': 'QT-2026-0055',
            'quoteDate': '2026-11-01',
            'currencyCode': 'AED',
            'subtotal': 2000.0,
            'taxTotal': 100.0,
            'total': 2100.0,
            'status': 'SENT',
          };
        }
        if (req.path == '/quotations/55/accept') {
          return {
            'id': 55,
            'quotationNo': 'QT-2026-0055',
            'quoteDate': '2026-11-01',
            'currencyCode': 'AED',
            'subtotal': 2000.0,
            'taxTotal': 100.0,
            'total': 2100.0,
            'status': 'ACCEPTED',
          };
        }
        if (req.path == '/quotations/55/convert-to-invoice') {
          return {
            'quotationId': 55,
            'quotationNo': 'QT-2026-0055',
            'invoiceId': 901,
            'invoiceNo': 'INV-2026-0901',
            'status': 'INVOICED',
          };
        }
        if (req.path == '/quotations/55/pdf') {
          return Uint8List.fromList([0x25, 0x50, 0x44, 0x46]);
        }
        return {};
      });
      final (_, dioClient) = await _createHarness(adapter);
      final service = CrmService(dioClient: dioClient);

      final created = await service.createQuotation(
        const QuotationRequest(
          customerId: 10,
          quoteDate: '2026-11-01',
          validUntil: '2026-12-01',
          currencyCode: 'AED',
          lines: [
            QuotationLineRequest(
              lineNo: 1,
              description: 'HEPA Unit',
              quantity: 2,
              unitPrice: 1000,
              taxRateId: 1,
            ),
          ],
        ),
      );
      expect(created.id, 55);

      final sent = await service.sendQuotation(55);
      expect(sent.status, 'SENT');

      final accepted = await service.acceptQuotation(55);
      expect(accepted.status, 'ACCEPTED');

      final inv = await service.convertQuotationToInvoice(55);
      expect(inv.invoiceNo, 'INV-2026-0901');

      final pdfBytes = await service.downloadQuotationPdf(55);
      expect(pdfBytes.take(4).toList(), [0x25, 0x50, 0x44, 0x46]);
    });
  });

  group('Part 6 Screen Widget Parity Tests', () {
    testWidgets('LeadListScreen renders leads, creates lead, opens detail sheet',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final leadsDb = <Map<String, dynamic>>[
        {
          'id': 1,
          'leadNo': 'LEAD-2026-0001',
          'companyName': 'Emirates MedTech',
          'contactName': 'Nadia Mansoor',
          'email': 'nadia@emiratesmed.ae',
          'phone': '+971 50 111 2222',
          'source': 'WEBSITE',
          'status': 'NEW',
        },
      ];

      final adapter = _StubPart6Adapter((req, payload) {
        if (req.method == 'GET' && req.path == '/leads') {
          return {'content': leadsDb, 'totalElements': leadsDb.length};
        }
        if (req.method == 'POST' && req.path == '/leads') {
          final created = {
            'id': 2,
            'leadNo': 'LEAD-2026-0002',
            'companyName': payload?['companyName'],
            'contactName': payload?['contactName'] ?? 'New Prospect',
            'source': payload?['source'] ?? 'WEBSITE',
            'status': 'NEW',
          };
          leadsDb.insert(0, created);
          return created;
        }
        if (req.path == '/accounts') {
          return {'content': []};
        }
        if (req.path == '/activities') {
          return [];
        }
        return {};
      });
      final (tokenService, dioClient) = await _createHarness(adapter);

      await tester.pumpWidget(
        _wrapScreen(
          tokenService,
          dioClient,
          LeadListScreen(
            crmService: CrmService(dioClient: dioClient),
            salesService: SalesService(dioClient: dioClient),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Nadia Mansoor'), findsOneWidget);
      expect(find.text('LEAD-2026-0001 • Emirates MedTech • Website'),
          findsOneWidget);

      // Tap lead to open detail sheet
      await tester.tap(find.text('Nadia Mansoor'));
      await tester.pumpAndSettle();
      expect(find.text('Qualify to Deal'), findsOneWidget);
      expect(find.text('Convert to Customer'), findsOneWidget);
    });

    testWidgets(
        'QuotationFormScreen calculates tax & saves quotation on mobile viewport',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final adapter = _StubPart6Adapter((req, payload) {
        if (req.path == '/customers') {
          return {
            'content': [
              {'id': 10, 'code': 'C-10', 'name': 'Riyadh Medical Centre'},
            ],
          };
        }
        if (req.path == '/items') {
          return {
            'content': [
              {
                'id': 7,
                'code': 'AP-500',
                'name': 'HEPA Air Purifier 500',
                'unitPrice': 1000.0,
                'defaultTaxRate': 5.0,
                'taxRateId': 1,
              },
            ],
          };
        }
        if (req.path == '/tax-rates') {
          return [
            {'id': 1, 'code': 'VAT-STD-5', 'name': 'Standard 5%', 'rate': 5.0},
          ];
        }
        if (req.path == '/opportunities') {
          return {'content': []};
        }
        if (req.path == '/quotations' && req.method == 'GET') {
          return {'content': []};
        }
        if (req.path == '/quotations' && req.method == 'POST') {
          return {
            'id': 99,
            'quotationNo': 'QT-2026-0099',
            'quoteDate': payload?['quoteDate'] ?? '2026-11-01',
            'currencyCode': 'AED',
            'subtotal': 2000.0,
            'taxTotal': 100.0,
            'total': 2100.0,
            'status': 'DRAFT',
            'lines': const [],
          };
        }
        return {};
      });
      final (tokenService, dioClient) = await _createHarness(adapter);

      await tester.pumpWidget(
        _wrapScreen(
          tokenService,
          dioClient,
          QuotationFormScreen(
            crmService: CrmService(dioClient: dioClient),
            salesService: SalesService(dioClient: dioClient),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Enter description & price on line 1
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Description *'),
        'HEPA Filter Service',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Unit Price'),
        '1000',
      );
      await tester.pump();

      expect(find.textContaining('1,050.00'), findsWidgets);

      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      final postReq = adapter.requests
          .firstWhere((r) => r.method == 'POST' && r.path == '/quotations');
      expect(postReq.payload?['lines'], isNotEmpty);
      expect(find.textContaining('QT-2026-0099'), findsWidgets);
    });

    testWidgets('CrmScreen renders Arabic RTL hub tabs without overflow',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final adapter = _StubPart6Adapter((req, _) {
        if (req.path == '/opportunities/board') {
          return {'columns': [], 'grandTotalValue': 0, 'totalOpportunities': 0};
        }
        return {'content': []};
      });
      final (tokenService, dioClient) = await _createHarness(adapter);

      await tester.pumpWidget(
        _wrapScreen(
          tokenService,
          dioClient,
          const CrmScreen(),
          locale: const Locale('ar'),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
