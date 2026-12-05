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
import 'package:finledger/features/crm/data/services/crm_service.dart';
import 'package:finledger/features/crm/presentation/opportunity_detail_screen.dart';
import 'package:finledger/features/crm/presentation/pipeline_board_screen.dart';
import 'package:finledger/l10n/app_localizations.dart';
import 'package:finledger/shared/models/user_profile.dart';

class _StubCrmAdapter implements HttpClientAdapter {
  final dynamic Function(RequestOptions options, Map<String, dynamic>? payload)
      handler;
  final List<({String method, String path, Map<String, dynamic>? payload})>
      requests = [];

  _StubCrmAdapter(this.handler);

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
        final text = utf8.decode(bytes);
        if (text.trim().startsWith('{')) {
          payload = Map<String, dynamic>.from(jsonDecode(text) as Map);
        }
      }
    }
    requests.add((
      method: options.method.toUpperCase(),
      path: options.path,
      payload: payload,
    ));
    final body = handler(options, payload);
    return ResponseBody.fromString(
      jsonEncode(body),
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }
}

Future<(TokenService, DioClient, CrmService)> _createCrmHarness(
  _StubCrmAdapter adapter,
) async {
  final tokenService = TokenService();
  await tokenService.saveTokens(
    accessToken: 'test-access',
    refreshToken: 'test-refresh',
    user: UserProfile(
      id: '1',
      email: 'sales@finledger.ae',
      fullName: 'Sara Admin',
      role: 'ADMIN',
      permissions: const [
        'CRM_VIEW_ALL',
        'OPPORTUNITY_VIEW',
        'OPPORTUNITY_CREATE',
        'OPPORTUNITY_EDIT',
        'LEAD_VIEW',
        'LEAD_CREATE',
        'LEAD_EDIT',
        'LEAD_CONVERT',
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
  return (tokenService, dioClient, CrmService(dioClient: dioClient));
}

Widget _wrapCrmApp(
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
        home: child,
      ),
    ),
  );
}

final _sampleStages = [
  {
    'id': 1,
    'name': 'New',
    'sortOrder': 1,
    'probabilityPct': 10,
    'stageType': 'OPEN',
  },
  {
    'id': 3,
    'name': 'Proposal',
    'sortOrder': 3,
    'probabilityPct': 50,
    'stageType': 'OPEN',
  },
  {
    'id': 5,
    'name': 'Won',
    'sortOrder': 5,
    'probabilityPct': 100,
    'stageType': 'WON',
  },
];

final _sampleBoardJson = {
  'columns': [
    {
      'stageId': 1,
      'stageName': 'New',
      'sortOrder': 1,
      'probabilityPct': 10,
      'stageType': 'OPEN',
      'totalValue': 50000.0,
      'count': 1,
      'opportunities': [
        {
          'id': 101,
          'opportunityNo': 'OPP-2026-0101',
          'title': 'Clinic air quality upgrade',
          'customerName': 'Al Zahra Clinic',
          'stageId': 1,
          'stageName': 'New',
          'expectedValue': 50000.0,
          'currencyCode': 'AED',
          'probabilityPct': 10,
          'expectedCloseDate': '2026-12-15',
          'ownerUserName': 'Sara',
        },
      ],
    },
    {
      'stageId': 3,
      'stageName': 'Proposal',
      'sortOrder': 3,
      'probabilityPct': 50,
      'stageType': 'OPEN',
      'totalValue': 126000.0,
      'count': 1,
      'opportunities': [
        {
          'id': 142,
          'opportunityNo': 'OPP-2026-0142',
          'title': 'Hospital ward units',
          'customerName': 'Riyadh Medical Centre',
          'customerId': 10,
          'stageId': 3,
          'stageName': 'Proposal',
          'expectedValue': 126000.0,
          'currencyCode': 'AED',
          'probabilityPct': 50,
          'expectedCloseDate': '2026-12-20',
          'ownerUserName': 'Raj',
        },
      ],
    },
    {
      'stageId': 5,
      'stageName': 'Won',
      'sortOrder': 5,
      'probabilityPct': 100,
      'stageType': 'WON',
      'totalValue': 180000.0,
      'count': 1,
      'opportunities': [
        {
          'id': 501,
          'opportunityNo': 'OPP-2026-0501',
          'title': 'Hotel filtration rollout',
          'customerName': 'Gulf Hospitality',
          'customerId': 22,
          'stageId': 5,
          'stageName': 'Won',
          'expectedValue': 180000.0,
          'currencyCode': 'AED',
          'probabilityPct': 100,
          'expectedCloseDate': '2026-11-30',
          'ownerUserName': 'Sara',
        },
      ],
    },
  ],
  'grandTotalValue': 356000.0,
  'totalOpportunities': 3,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('CRM Service Real API Integration Tests', () {
    test('getBoardData parses Spring Boot board DTO and computes KPIs',
        () async {
      final adapter = _StubCrmAdapter((req, _) {
        if (req.path == '/opportunities/board') return _sampleBoardJson;
        return {};
      });
      final (_, _, crm) = await _createCrmHarness(adapter);

      final board = await crm.getBoardData();
      expect(board.stages, ['New', 'Proposal', 'Won']);
      expect(board.kpis.openPipeline, 176000.0);
      expect(board.kpis.weightedForecast, 68000.0);
      expect(board.kpis.wonThisQuarter, 180000.0);
      expect(board.kpis.winRatePct, 100.0);
    });

    test('getBoardData applies search & owner filters cleanly', () async {
      final adapter = _StubCrmAdapter((req, _) => _sampleBoardJson);
      final (_, _, crm) = await _createCrmHarness(adapter);

      final filtered = await crm.getBoardData(search: 'ward units', owner: 'Raj');
      expect(filtered.totalOpportunities, 1);
      expect(filtered.stageOpportunities['Proposal']!.first.opportunityNo,
          'OPP-2026-0142');
    });

    test('updateOpportunityStage sends PATCH /opportunities/{id}/stage',
        () async {
      final adapter = _StubCrmAdapter((req, payload) {
        return {
          'id': 142,
          'opportunityNo': 'OPP-2026-0142',
          'title': 'Hospital ward units',
          'customerName': 'Riyadh Medical Centre',
          'stageId': payload?['stageId'] ?? 6,
          'stageName': 'Lost',
          'expectedValue': 126000.0,
          'probabilityPct': 0,
          'lostReason': payload?['lostReason'],
        };
      });
      final (_, _, crm) = await _createCrmHarness(adapter);

      final updated = await crm.updateOpportunityStage(
        opportunityId: 142,
        stageId: 6,
        lostReason: 'Budget constraints',
      );
      expect(updated.lostReason, 'Budget constraints');
      final patchReq = adapter.requests.last;
      expect(patchReq.method, 'PATCH');
      expect(patchReq.path, '/opportunities/142/stage');
      expect(patchReq.payload?['stageId'], 6);
    });
  });

  group('CRM Widget Tests', () {
    testWidgets('PipelineBoardScreen renders board KPIs and mobile tabs',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final adapter = _StubCrmAdapter((req, _) {
        if (req.path == '/opportunities/board') return _sampleBoardJson;
        if (req.path == '/crm/stages') return _sampleStages;
        if (req.path == '/customers') return {'content': []};
        return {};
      });
      final (tokenService, dioClient, crm) = await _createCrmHarness(adapter);

      await tester.pumpWidget(
        _wrapCrmApp(
          tokenService,
          dioClient,
          PipelineBoardScreen(crmService: crm),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('New (1)'), findsOneWidget);
      expect(find.text('Clinic air quality upgrade'), findsOneWidget);
      expect(find.byType(PipelineBoardScreen), findsOneWidget);
    });

    testWidgets('OpportunityDetailScreen renders detail, tasks & quotations',
        (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final adapter = _StubCrmAdapter((req, _) {
        if (req.path == '/opportunities/142') {
          return {
            'id': 142,
            'opportunityNo': 'OPP-2026-0142',
            'title': 'Hospital ward units',
            'customerName': 'Riyadh Medical Centre',
            'customerId': 10,
            'stageId': 3,
            'stageName': 'Proposal',
            'expectedValue': 126000.0,
            'currencyCode': 'AED',
            'probabilityPct': 50,
            'expectedCloseDate': '2026-12-20',
            'ownerUserName': 'Raj',
          };
        }
        if (req.path == '/crm/stages') return _sampleStages;
        if (req.path == '/activities') {
          return [
            {
              'id': 1,
              'activityType': 'TASK',
              'subject': 'Send revised quote',
              'relatedType': 'OPPORTUNITY',
              'relatedId': 142,
              'createdAt': '2026-11-01T10:00:00Z',
            },
            {
              'id': 2,
              'activityType': 'MEETING',
              'subject': 'Ward 3 site survey',
              'relatedType': 'OPPORTUNITY',
              'relatedId': 142,
              'createdAt': '2026-11-01T09:00:00Z',
            },
          ];
        }
        if (req.path == '/quotations') {
          return {
            'content': [
              {
                'id': 98,
                'quotationNo': 'QT-2026-0098',
                'opportunityId': 142,
                'quoteDate': '2026-11-01',
                'currencyCode': 'AED',
                'subtotal': 120000.0,
                'taxTotal': 6000.0,
                'total': 126000.0,
                'status': 'SENT',
              },
            ],
            'totalElements': 1,
          };
        }
        if (req.path == '/contacts') {
          return [
            {
              'id': 10,
              'fullName': 'Dr. Khalid Al-Harbi',
              'jobTitle': 'Head of Facilities',
              'email': 'k@rmc.sa',
              'isPrimary': true,
            },
          ];
        }
        return {};
      });
      final (tokenService, dioClient, crm) = await _createCrmHarness(adapter);

      await tester.pumpWidget(
        _wrapCrmApp(
          tokenService,
          dioClient,
          OpportunityDetailScreen(opportunityId: 142, crmService: crm),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Hospital ward units'), findsOneWidget);
      expect(find.text('Dr. Khalid Al-Harbi'), findsOneWidget);
      expect(find.text('QT-2026-0098'), findsOneWidget);
      expect(find.text('Send revised quote'), findsOneWidget);
      expect(find.text('Ward 3 site survey'), findsOneWidget);
    });
  });
}
