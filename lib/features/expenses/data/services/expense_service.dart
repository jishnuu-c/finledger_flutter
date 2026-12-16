import 'package:dio/dio.dart';
import '../../../../core/api/dio_client.dart';
import '../../../../core/api/endpoints.dart';
import '../models/expense_models.dart';

class ExpenseService {
  final DioClient? dioClient;
  final Dio? _dio;

  ExpenseService({this.dioClient, Dio? dio}) : _dio = dio ?? dioClient?.dio;

  Dio _requireDio() {
    final dio = _dio;
    if (dio == null) throw StateError('API client is not initialized.');
    return dio;
  }

  /// Compute summary KPIs from real expenses matching Angular ExpenseService.computeSummaryCards
  Future<ExpenseKpis> getExpenseKpis() async {
    final page = await getExpensesPage(tab: 'all', page: 0, size: 100);
    double postedSpend = 0;
    double awaitingApprovalAmount = 0;
    int awaitingClaimsCount = 0;
    double owedToEmployees = 0;
    int owedToEmployeesCount = 0;
    final categoryTotals = <String, double>{};

    for (final exp in page.content) {
      if (exp.status == 'POSTED' || exp.status == 'REIMBURSED') {
        postedSpend += exp.total;
      }
      if (exp.status == 'SUBMITTED') {
        awaitingApprovalAmount += exp.total;
        awaitingClaimsCount++;
      }
      if (exp.paidBy == 'EMPLOYEE' &&
          (exp.status == 'APPROVED' || exp.status == 'POSTED')) {
        owedToEmployees += exp.total;
        owedToEmployeesCount++;
      }
      for (final line in exp.lines) {
        final catName =
            line.categoryName.isNotEmpty ? line.categoryName : 'General';
        categoryTotals[catName] = (categoryTotals[catName] ?? 0) + line.amount;
      }
    }

    String topCategory = '—';
    double topCategoryAmount = 0;
    for (final entry in categoryTotals.entries) {
      if (entry.value > topCategoryAmount) {
        topCategory = entry.key;
        topCategoryAmount = entry.value;
      }
    }

    return ExpenseKpis(
      thisMonthPosted: postedSpend,
      vsPreviousMonthPct: 0.0,
      awaitingApproval: awaitingApprovalAmount,
      awaitingClaimsCount: awaitingClaimsCount,
      toReimburse: owedToEmployees,
      toReimburseClaimsCount: owedToEmployeesCount,
      topCategory: topCategory,
      topCategoryAmount: topCategoryAmount,
    );
  }

  /// Fetch Categories (GET /api/v1/expense-categories)
  Future<List<ExpenseCategory>> getCategories() async {
    final dio = _requireDio();
    final response = await dio.get(Endpoints.expenseCategories);
    final raw = response.data;
    final list = raw is List
        ? raw
        : (raw is Map && raw['data'] is List
            ? raw['data'] as List
            : (raw is Map && raw['content'] is List
                ? raw['content'] as List
                : const []));
    return list
        .whereType<Map>()
        .map((json) => ExpenseCategory.fromJson(Map<String, dynamic>.from(json)))
        .toList();
  }

  /// Fetch Expenses by tab (GET /api/v1/expenses?tab=)
  Future<List<Expense>> getExpenses({
    String tab = 'all',
    String? search,
    String? from,
    String? to,
  }) async {
    final dio = _requireDio();
    final response = await dio.get(
      Endpoints.expenses,
      queryParameters: {
        'tab': tab,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        if (from != null && from.isNotEmpty) 'from': from,
        if (to != null && to.isNotEmpty) 'to': to,
      },
    );
    final raw = response.data;
    final list = raw is List
        ? raw
        : (raw is Map && raw['content'] is List
            ? raw['content'] as List
            : (raw is Map && raw['data'] is List
                ? raw['data'] as List
                : const []));
    return list
        .whereType<Map>()
        .map((json) => Expense.fromJson(Map<String, dynamic>.from(json)))
        .toList();
  }

  /// Fetch paged expenses (GET /api/v1/expenses) matching Angular ExpenseListComponent
  Future<ExpensePageResult> getExpensesPage({
    String tab = 'all',
    String? status,
    String? from,
    String? to,
    int page = 0,
    int size = 15,
  }) async {
    final dio = _requireDio();
    final queryParams = <String, dynamic>{
      'tab': tab,
      'page': page,
      'size': size,
      if (status != null && status.isNotEmpty) 'status': status,
      if (from != null && from.isNotEmpty) 'from': from,
      if (to != null && to.isNotEmpty) 'to': to,
    };

    final response = await dio.get(Endpoints.expenses, queryParameters: queryParams);
    final raw = response.data;
    if (raw is Map<String, dynamic>) {
      final rawList = (raw['content'] ?? raw['data'] ?? <dynamic>[]) as List<dynamic>;
      final items = rawList
          .whereType<Map>()
          .map((e) => Expense.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      return ExpensePageResult(
        content: items,
        page: (raw['page'] as num?)?.toInt() ?? page,
        size: (raw['size'] as num?)?.toInt() ?? size,
        totalElements: (raw['totalElements'] as num?)?.toInt() ?? items.length,
        totalPages: (raw['totalPages'] as num?)?.toInt() ?? 1,
      );
    } else if (raw is List) {
      final items = raw
          .whereType<Map>()
          .map((e) => Expense.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      return ExpensePageResult(
        content: items,
        page: 0,
        size: items.length,
        totalElements: items.length,
        totalPages: 1,
      );
    }
    return const ExpensePageResult(
      content: [],
      page: 0,
      size: 15,
      totalElements: 0,
      totalPages: 0,
    );
  }

  /// Fetch single expense (GET /api/v1/expenses/{id})
  Future<Expense> getExpenseById(int id) async {
    final dio = _requireDio();
    final response = await dio.get('${Endpoints.expenses}/$id');
    final raw = response.data is Map<String, dynamic>
        ? (response.data['data'] ?? response.data)
        : response.data;
    return Expense.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  /// Update expense (PUT /api/v1/expenses/{id})
  Future<Expense> updateExpense(int id, Map<String, dynamic> payload) async {
    final dio = _requireDio();
    final response = await dio.put('${Endpoints.expenses}/$id', data: payload);
    final raw = response.data is Map<String, dynamic>
        ? (response.data['data'] ?? response.data)
        : response.data;
    return Expense.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  /// Fetch all active expense categories (GET /api/v1/expense-categories/all)
  Future<List<ExpenseCategory>> getAllActiveCategories() async {
    final dio = _requireDio();
    final response = await dio.get(Endpoints.expenseCategoriesAll);
    final raw = response.data;
    final list = raw is List
        ? raw
        : (raw is Map && raw['data'] is List ? raw['data'] as List : <dynamic>[]);
    return list
        .whereType<Map>()
        .map((e) => ExpenseCategory.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  /// Fetch bank/cash accounts for reimbursement modal (GET /api/v1/bank-accounts)
  Future<List<ExpenseBankAccountOption>> getBankAccounts() async {
    final dio = _requireDio();
    final response = await dio.get(Endpoints.bankAccounts);
    final raw = response.data;
    final list = raw is List
        ? raw
        : (raw is Map && raw['content'] is List
            ? raw['content'] as List
            : (raw is Map && raw['data'] is List ? raw['data'] as List : <dynamic>[]));
    return list
        .whereType<Map>()
        .map((e) => ExpenseBankAccountOption.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  /// Batch reimburse approved employee claims (POST /api/v1/expenses/reimburse)
  Future<Map<String, dynamic>> reimburseExpensesBatch({
    required List<int> expenseIds,
    required int bankAccountId,
    required String paymentDate,
  }) async {
    final dio = _requireDio();
    final response = await dio.post(
      '${Endpoints.expenses}/reimburse',
      data: {
        'expenseIds': expenseIds,
        'bankAccountId': bankAccountId,
        'paymentDate': paymentDate,
      },
    );
    if (response.data is Map<String, dynamic>) {
      return response.data as Map<String, dynamic>;
    }
    return {'processedCount': expenseIds.length, 'totalAmount': 0.0};
  }

  /// Fetch tax rates for expense form (GET /api/v1/tax-rates)
  Future<List<Map<String, dynamic>>> getExpenseTaxRates() async {
    final dio = _requireDio();
    final response = await dio.get(Endpoints.taxRates);
    final raw = response.data;
    final list = raw is List
        ? raw
        : (raw is Map && raw['data'] is List ? raw['data'] as List : <dynamic>[]);
    return list.whereType<Map<String, dynamic>>().toList();
  }

  /// Fetch cost centers for expense form (GET /api/v1/cost-centers)
  Future<List<Map<String, dynamic>>> getExpenseCostCenters() async {
    final dio = _requireDio();
    final response = await dio.get(Endpoints.costCenters);
    final raw = response.data;
    final list = raw is List
        ? raw
        : (raw is Map && raw['data'] is List ? raw['data'] as List : <dynamic>[]);
    return list.whereType<Map<String, dynamic>>().toList();
  }

  /// Fetch active customers for billable expense lines (GET /api/v1/customers?isActive=true)
  Future<List<Map<String, dynamic>>> getExpenseCustomers() async {
    final dio = _requireDio();
    final response = await dio.get(
      Endpoints.customers,
      queryParameters: {'isActive': true},
    );
    final raw = response.data;
    final list = raw is List
        ? raw
        : (raw is Map && raw['content'] is List
            ? raw['content'] as List
            : (raw is Map && raw['data'] is List ? raw['data'] as List : <dynamic>[]));
    return list.whereType<Map<String, dynamic>>().toList();
  }

  /// Fetch employees/users for claimant dropdown (GET /api/v1/users)
  Future<List<Map<String, dynamic>>> getEmployees() async {
    final dio = _requireDio();
    final response = await dio.get(Endpoints.users);
    final raw = response.data;
    final list = raw is List
        ? raw
        : (raw is Map && raw['content'] is List
            ? raw['content'] as List
            : (raw is Map && raw['data'] is List ? raw['data'] as List : <dynamic>[]));
    return list.whereType<Map<String, dynamic>>().toList();
  }

  /// Create expense from Angular CreateExpenseRequest payload (POST /api/v1/expenses)
  Future<Expense> createExpensePayload(Map<String, dynamic> payload) async {
    final dio = _requireDio();
    final response = await dio.post(Endpoints.expenses, data: payload);
    final raw = response.data is Map<String, dynamic>
        ? (response.data['data'] ?? response.data)
        : response.data;
    return Expense.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  /// Submit draft expense for approval (POST /api/v1/expenses/{id}/submit)
  Future<Expense> submitExpenseById(int id) async {
    final dio = _requireDio();
    final response = await dio.post(
      '${Endpoints.expenses}/$id/submit',
      data: <String, dynamic>{},
    );
    final raw = response.data is Map<String, dynamic>
        ? (response.data['data'] ?? response.data)
        : response.data;
    return Expense.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  /// Approve expense (POST /api/v1/expenses/{id}/approve)
  Future<Expense> approveExpense(int id, {String comment = 'Approved'}) async {
    final dio = _requireDio();
    final response = await dio.post(
      '${Endpoints.expenses}/$id/approve',
      data: {'comment': comment},
    );
    final raw = response.data is Map<String, dynamic>
        ? (response.data['data'] ?? response.data)
        : response.data;
    return Expense.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  /// Reject expense (POST /api/v1/expenses/{id}/reject)
  Future<Expense> rejectExpense(int id, {required String reason}) async {
    final dio = _requireDio();
    final response = await dio.post(
      '${Endpoints.expenses}/$id/reject',
      data: {'reason': reason},
    );
    final raw = response.data is Map<String, dynamic>
        ? (response.data['data'] ?? response.data)
        : response.data;
    return Expense.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  /// Reimburse single expense (POST /api/v1/expenses/reimburse)
  Future<Expense> reimburseExpense(
    int id, {
    required int bankAccountId,
    String? paymentDate,
  }) async {
    final date = paymentDate ?? DateTime.now().toIso8601String().substring(0, 10);
    await reimburseExpensesBatch(
      expenseIds: [id],
      bankAccountId: bankAccountId,
      paymentDate: date,
    );
    return getExpenseById(id);
  }

  /// Bulk Approve selected claims via POST /api/v1/expenses/{id}/approve
  Future<int> bulkApprove(List<int> ids, {String comment = 'Bulk approved'}) async {
    int count = 0;
    for (final id in ids) {
      await approveExpense(id, comment: comment);
      count++;
    }
    return count;
  }

  /// Bulk Reimburse selected claims via POST /api/v1/expenses/reimburse
  Future<int> bulkReimburse(
    List<int> ids, {
    required int bankAccountId,
    String? paymentDate,
  }) async {
    if (ids.isEmpty) return 0;
    final date = paymentDate ?? DateTime.now().toIso8601String().substring(0, 10);
    await reimburseExpensesBatch(
      expenseIds: ids,
      bankAccountId: bankAccountId,
      paymentDate: date,
    );
    return ids.length;
  }

  /// Create new Expense Claim (POST /api/v1/expenses, then /{id}/submit if requested)
  Future<Expense> createExpenseClaim(
    Expense expense, {
    bool submitForApproval = false,
  }) async {
    if (expense.lines.isEmpty) {
      throw Exception('Expense claim must contain at least one line item.');
    }
    final created = await createExpensePayload(expense.toJson());
    if (submitForApproval && created.id > 0) {
      return submitExpenseById(created.id);
    }
    return created;
  }

  /// Fetch attachments for an entity (GET /api/v1/attachments?entityType=...&entityId=...)
  Future<List<ExpenseAttachment>> getAttachments(
    String entityType,
    int entityId,
  ) async {
    final dio = _requireDio();
    final response = await dio.get(
      Endpoints.attachments,
      queryParameters: {
        'entityType': entityType,
        'entityId': entityId,
      },
    );
    final raw = response.data;
    final list = raw is List
        ? raw
        : (raw is Map && raw['data'] is List ? raw['data'] as List : const []);
    return list
        .whereType<Map>()
        .map((e) => ExpenseAttachment.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  /// Delete attachment (DELETE /api/v1/attachments/{id})
  Future<void> deleteAttachment(int id) async {
    final dio = _requireDio();
    await dio.delete('${Endpoints.attachments}/$id');
  }

  /// Upload attachment (POST /api/v1/attachments)
  Future<ExpenseAttachment> uploadAttachment(
    String fileName, {
    required int entityId,
    String entityType = 'EXPENSE',
    String? localPath,
    List<int>? bytes,
  }) async {
    final dio = _requireDio();
    final MultipartFile filePart;
    if (localPath != null && localPath.isNotEmpty) {
      filePart = await MultipartFile.fromFile(localPath, filename: fileName);
    } else if (bytes != null) {
      filePart = MultipartFile.fromBytes(bytes, filename: fileName);
    } else {
      throw ArgumentError('Either localPath or bytes must be provided.');
    }
    final formData = FormData.fromMap({
      'entityType': entityType,
      'entityId': entityId,
      'file': filePart,
    });
    final response = await dio.post(Endpoints.attachments, data: formData);
    final raw = response.data is Map<String, dynamic>
        ? (response.data['data'] ?? response.data)
        : response.data;
    return ExpenseAttachment.fromJson(Map<String, dynamic>.from(raw as Map));
  }
}
