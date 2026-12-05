import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/dio_client.dart';
import '../../../../core/api/endpoints.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../models/account_model.dart';
import '../models/journal_entry_model.dart';

final accountingServiceProvider = Provider<AccountingService>((ref) {
  return AccountingService(dioClient: ref.read(dioClientProvider));
});

class AccountingService {
  final DioClient dioClient;

  AccountingService({required this.dioClient});

  /// GET /api/v1/accounts
  Future<AccountingPage<Account>> getAccountsPage({
    int page = 0,
    int size = 500,
    String? type,
    bool? active,
    String? q,
  }) async {
    final resp = await dioClient.dio.get(
      Endpoints.accounts,
      queryParameters: {
        'page': page,
        'size': size,
        if (type != null && type.isNotEmpty && type != 'All Types')
          'type': type.toUpperCase(),
        'active': ?active,
        if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
      },
    );
    return AccountingPage.fromDynamic(
      resp.data,
      (json) => Account.fromJson(json),
      defaultPageSize: size,
    );
  }

  /// GET /api/v1/accounts/tree flattened cleanly for Chart of Accounts list.
  Future<List<Account>> getAccountsTree({
    String? search,
    String? type,
    String? status,
  }) async {
    final resp = await dioClient.dio.get(
      Endpoints.accountTree,
      queryParameters: {
        if (search != null && search.trim().isNotEmpty) 'q': search.trim(),
        if (type != null && type != 'All Types') 'type': type.toUpperCase(),
        if (status != null && status != 'All') 'active': status == 'Active',
      },
    );

    final raw = resp.data;
    final nodes = <Account>[];
    if (raw is List) {
      for (final item in raw.whereType<Map<String, dynamic>>()) {
        nodes.add(Account.fromJson(item));
      }
    } else if (raw is Map<String, dynamic> && raw['content'] is List) {
      for (final item
          in (raw['content'] as List).whereType<Map<String, dynamic>>()) {
        nodes.add(Account.fromJson(item));
      }
    }

    final flat = <Account>[];
    void flatten(Account node) {
      flat.add(node);
      for (final child in node.children) {
        flatten(child);
      }
    }

    for (final n in nodes) {
      flatten(n);
    }

    var filtered = flat;
    if (search != null && search.trim().isNotEmpty) {
      final q = search.trim().toLowerCase();
      filtered = filtered
          .where(
            (a) =>
                a.code.toLowerCase().contains(q) ||
                a.name.toLowerCase().contains(q),
          )
          .toList();
    }
    if (type != null && type != 'All Types') {
      filtered = filtered
          .where(
            (a) => a.accountType.code.toUpperCase() == type.toUpperCase(),
          )
          .toList();
    }
    if (status != null && status != 'All') {
      final wantActive = status == 'Active';
      filtered = filtered.where((a) => a.isActive == wantActive).toList();
    }
    return filtered;
  }

  /// Returns only active leaf posting accounts (`!isGroup && isActive`).
  Future<List<Account>> getPostingAccounts() async {
    final page = await getAccountsPage(page: 0, size: 500, active: true);
    return page.content.where((a) => !a.isGroup && a.isActive).toList();
  }

  /// POST /api/v1/accounts
  Future<Account> createAccount(Account account) async {
    final resp = await dioClient.dio.post(
      Endpoints.accounts,
      data: {
        'code': account.code.trim(),
        'name': account.name.trim(),
        'accountType': account.accountType.code,
        if (account.subType != null && account.subType!.isNotEmpty)
          'subType': account.subType,
        'parentId': ?account.parentId,
        'isGroup': account.isGroup,
        'normalBalance': account.normalBalance,
        'currencyCode': account.currencyCode,
        'openingBalance': account.openingBalance,
        'isActive': account.isActive,
      },
    );
    return Account.fromJson(resp.data as Map<String, dynamic>);
  }

  /// PUT /api/v1/accounts/{id}
  Future<Account> updateAccount(int id, Account account) async {
    final resp = await dioClient.dio.put(
      '${Endpoints.accounts}/$id',
      data: {
        'code': account.code.trim(),
        'name': account.name.trim(),
        'accountType': account.accountType.code,
        if (account.subType != null && account.subType!.isNotEmpty)
          'subType': account.subType,
        'parentId': ?account.parentId,
        'isGroup': account.isGroup,
        'normalBalance': account.normalBalance,
        'currencyCode': account.currencyCode,
        'openingBalance': account.openingBalance,
        'isActive': account.isActive,
      },
    );
    return Account.fromJson(resp.data as Map<String, dynamic>);
  }

  /// DELETE /api/v1/accounts/{id}
  Future<void> deleteAccount(int id) async {
    await dioClient.dio.delete('${Endpoints.accounts}/$id');
  }

  /// GET /api/v1/cost-centers?activeOnly=...
  Future<List<CostCenter>> getCostCenters({bool activeOnly = true}) async {
    final resp = await dioClient.dio.get(
      Endpoints.costCenters,
      queryParameters: {'activeOnly': activeOnly},
    );
    return AccountingPage.fromDynamic(
      resp.data,
      CostCenter.fromJson,
      defaultPageSize: 100,
    ).content;
  }

  /// GET /api/v1/journal-entries
  Future<AccountingPage<JournalEntry>> getJournalEntriesPage({
    int page = 0,
    int size = 15,
    String? from,
    String? to,
    String? status,
    String? sourceType,
  }) async {
    final resp = await dioClient.dio.get(
      Endpoints.journalEntries,
      queryParameters: {
        'page': page,
        'size': size,
        if (from != null && from.isNotEmpty) 'from': from,
        if (to != null && to.isNotEmpty) 'to': to,
        if (status != null && status.isNotEmpty) 'status': status.toUpperCase(),
        if (sourceType != null && sourceType.isNotEmpty)
          'sourceType': sourceType.toUpperCase(),
      },
    );
    return AccountingPage.fromDynamic(
      resp.data,
      JournalEntry.fromJson,
      defaultPageSize: size,
    );
  }

  /// Convenience list wrapper.
  Future<List<JournalEntry>> getJournalEntries() async {
    final page = await getJournalEntriesPage(page: 0, size: 50);
    return page.content;
  }

  /// GET /api/v1/journal-entries/{id}
  Future<JournalEntry> getJournalEntryById(int id) async {
    final resp = await dioClient.dio.get('${Endpoints.journalEntries}/$id');
    return JournalEntry.fromJson(resp.data as Map<String, dynamic>);
  }

  /// POST /api/v1/journal-entries
  Future<JournalEntry> createJournalEntry(
    CreateJournalEntryRequest request,
  ) async {
    final linesValidation = BalancedLinesValidator.validate(
      request.lines.map((l) => (debit: l.debit, credit: l.credit)).toList(),
    );
    if (!linesValidation.isValid && request.postImmediately) {
      throw Exception('Journal lines are invalid or unbalanced.');
    }

    final resp = await dioClient.dio.post(
      Endpoints.journalEntries,
      data: request.toJson(),
    );
    return JournalEntry.fromJson(resp.data as Map<String, dynamic>);
  }

  /// PUT /api/v1/journal-entries/{id}
  Future<JournalEntry> updateJournalEntry(
    int id,
    CreateJournalEntryRequest request,
  ) async {
    final resp = await dioClient.dio.put(
      '${Endpoints.journalEntries}/$id',
      data: request.toJson(),
    );
    return JournalEntry.fromJson(resp.data as Map<String, dynamic>);
  }

  /// POST /api/v1/journal-entries/{id}/post
  Future<JournalEntry> postJournalEntryById(int id) async {
    final resp = await dioClient.dio.post(
      '${Endpoints.journalEntries}/$id/post',
      data: const {},
    );
    return JournalEntry.fromJson(resp.data as Map<String, dynamic>);
  }

  /// POST /api/v1/journal-entries/{id}/reverse
  Future<JournalEntry> reverseJournalEntry(int id, {String? reason}) async {
    final resp = await dioClient.dio.post(
      '${Endpoints.journalEntries}/$id/reverse',
      data: {
        if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
      },
    );
    return JournalEntry.fromJson(resp.data as Map<String, dynamic>);
  }

  /// GET /api/v1/reports/general-ledger?accountId=...&from=...&to=...
  Future<GeneralLedgerReport> getGeneralLedgerReport({
    required int accountId,
    String? from,
    String? to,
  }) async {
    final resp = await dioClient.dio.get(
      Endpoints.generalLedger,
      queryParameters: {
        'accountId': accountId,
        if (from != null && from.isNotEmpty) 'from': from,
        if (to != null && to.isNotEmpty) 'to': to,
      },
    );
    return GeneralLedgerReport.fromJson(resp.data as Map<String, dynamic>);
  }
}
