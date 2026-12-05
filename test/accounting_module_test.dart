import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:finledger/core/api/dio_client.dart';
import 'package:finledger/core/services/loading_service.dart';
import 'package:finledger/core/services/token_service.dart';
import 'package:finledger/features/accounting/data/models/account_model.dart';
import 'package:finledger/features/accounting/data/models/journal_entry_model.dart';
import 'package:finledger/features/accounting/data/services/accounting_service.dart';

class _AccountingStubAdapter implements HttpClientAdapter {
  final dynamic Function(RequestOptions options) onRequest;

  _AccountingStubAdapter(this.onRequest);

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

AccountingService _buildService(_AccountingStubAdapter adapter) {
  final dio = DioClient(
    tokenService: TokenService(),
    loadingService: LoadingService(),
  );
  dio.dio.httpClientAdapter = adapter;
  return AccountingService(dioClient: dio);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Chart of Accounts & Model Tests', () {
    test('getAccountsTree flattens hierarchy & filters active posting accounts',
        () async {
      final service = _buildService(
        _AccountingStubAdapter((options) {
          if (options.path == '/accounts/tree') {
            return [
              {
                'id': 1,
                'code': '1000',
                'name': 'Assets',
                'accountType': 'ASSET',
                'isGroup': true,
                'isActive': true,
                'currentBalance': 2145870.00,
                'children': [
                  {
                    'id': 3,
                    'code': '1110',
                    'name': 'Emirates NBD – Current',
                    'accountType': 'ASSET',
                    'isGroup': false,
                    'isActive': true,
                    'currentBalance': 702300.00,
                  }
                ],
              }
            ];
          }
          if (options.path == '/accounts') {
            return {
              'content': [
                {
                  'id': 1,
                  'code': '1000',
                  'name': 'Assets',
                  'accountType': 'ASSET',
                  'isGroup': true,
                  'isActive': true,
                  'currentBalance': 2145870.00,
                },
                {
                  'id': 15,
                  'code': '5210',
                  'name': 'Rent Expense',
                  'accountType': 'EXPENSE',
                  'isGroup': false,
                  'isActive': true,
                  'currentBalance': 180000.00,
                },
              ],
            };
          }
          return [];
        }),
      );

      final tree = await service.getAccountsTree();
      expect(tree.length, 2);
      expect(tree.first.code, '1000');
      expect(tree.first.isGroup, isTrue);

      final posting = await service.getPostingAccounts();
      expect(posting.every((a) => !a.isGroup), isTrue);
      expect(posting.any((a) => a.code == '5210'), isTrue);
    });

    test('createAccount posts payload to /accounts', () async {
      final service = _buildService(
        _AccountingStubAdapter((options) {
          return {
            'id': 25,
            'code': '5230',
            'name': 'Cloud Hosting & Servers',
            'accountType': 'EXPENSE',
            'subType': 'IT_EXPENSE',
            'parentId': 13,
            'parentCode': '5000',
            'isGroup': false,
            'isActive': true,
            'currentBalance': 0.0,
            'level': 1,
          };
        }),
      );

      const newAccount = Account(
        id: 0,
        code: '5230',
        name: 'Cloud Hosting & Servers',
        accountType: AccountType.expense,
        subType: 'IT_EXPENSE',
        parentId: 13,
        isGroup: false,
        currentBalance: 0.0,
      );

      final created = await service.createAccount(newAccount);
      expect(created.id, 25);
      expect(created.code, '5230');
      expect(created.parentCode, '5000');
    });
  });

  group('Journal Entry Double-Entry Validation Tests', () {
    test('Validates balanced entry and posts via POST /journal-entries',
        () async {
      final service = _buildService(
        _AccountingStubAdapter((_) => {
              'id': 88,
              'entryNo': 'JV-2026-0088',
              'entryDate': '2026-10-30',
              'reference': 'Accrual – Oct rent',
              'narration': 'Monthly accrual',
              'currencyCode': 'AED',
              'totalDebit': 25000.0,
              'totalCredit': 25000.0,
              'status': 'POSTED',
            }),
      );

      final entry = await service.createJournalEntry(
        const CreateJournalEntryRequest(
          entryDate: '2026-10-30',
          reference: 'Accrual – Oct rent',
          narration: 'Monthly accrual',
          postImmediately: true,
          lines: [
            JournalLineRequest(accountId: 15, debit: 25000, credit: 0),
            JournalLineRequest(accountId: 10, debit: 0, credit: 25000),
          ],
        ),
      );

      expect(entry.status, 'POSTED');
      expect(entry.isBalanced, isTrue);
    });

    test('Throws when posting unbalanced or single-line entry', () async {
      final service = _buildService(_AccountingStubAdapter((_) => {}));

      expect(
        () => service.createJournalEntry(
          const CreateJournalEntryRequest(
            entryDate: '2026-10-30',
            postImmediately: true,
            lines: [
              JournalLineRequest(accountId: 15, debit: 25000, credit: 0),
              JournalLineRequest(accountId: 10, debit: 0, credit: 20000),
            ],
          ),
        ),
        throwsA(isA<Exception>()),
      );

      expect(
        () => service.createJournalEntry(
          const CreateJournalEntryRequest(
            entryDate: '2026-10-30',
            postImmediately: true,
            lines: [
              JournalLineRequest(accountId: 15, debit: 25000, credit: 0),
            ],
          ),
        ),
        throwsA(isA<Exception>()),
      );
    });
  });
}
