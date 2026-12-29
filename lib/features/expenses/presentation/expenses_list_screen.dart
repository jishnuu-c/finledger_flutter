import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/api/dio_client.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/has_permission.dart';
import '../../auth/presentation/providers/auth_provider.dart';
import '../data/models/expense_models.dart';
import '../data/services/expense_service.dart';

class ExpensesListScreen extends ConsumerStatefulWidget {
  final ExpenseService? expenseService;
  final String? initialTab;

  const ExpensesListScreen({super.key, this.expenseService, this.initialTab});

  @override
  ConsumerState<ExpensesListScreen> createState() => _ExpensesListScreenState();
}

class _ExpensesListScreenState extends ConsumerState<ExpensesListScreen> {
  late ExpenseService _expenseService;
  bool _serviceInitialized = false;

  String _activeTab = 'all'; // 'all', 'mine', 'approvals', 'reimburse'
  String _filterStatus = '';
  DateTime? _filterFrom;
  DateTime? _filterTo;
  final TextEditingController _searchController = TextEditingController();

  List<Expense> _expenses = [];
  List<ExpenseCategory> _categories = [];
  List<ExpenseBankAccountOption> _bankAccounts = [];
  final Set<int> _selectedIds = {};
  final Set<int> _approvingIds = {};

  bool _loading = true;
  String? _errorMessage;
  int _currentPage = 0;
  int _totalPages = 1;
  static const int _pageSize = 15;

  final NumberFormat _currencyFormat = NumberFormat('#,##0.00', 'en_US');
  final DateFormat _apiDateFormat = DateFormat('yyyy-MM-dd');
  final DateFormat _displayDateFormat = DateFormat('dd-MMM-yyyy');
  final DateFormat _inputDateFormat = DateFormat('dd - MM - yyyy');

  static const List<String> _statuses = [
    'DRAFT',
    'SUBMITTED',
    'APPROVED',
    'POSTED',
    'REIMBURSED',
    'REJECTED',
    'VOID',
  ];

  @override
  void initState() {
    super.initState();
    _activeTab = _normalizeTab(widget.initialTab);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_serviceInitialized) {
      _serviceInitialized = true;
      DioClient? dioClient;
      try {
        dioClient = ref.read(dioClientProvider);
      } catch (_) {}
      _expenseService =
          widget.expenseService ?? ExpenseService(dioClient: dioClient);
      _loadInitialData();
    }
  }

  String _resolveBaseCurrency() {
    try {
      final c = ref.watch(authNotifierProvider).user?.company.currency;
      if (c != null && c.isNotEmpty) return c;
    } catch (_) {}
    return 'AED';
  }

  String _extractError(Object error) {
    if (error is DioException) {
      final status = error.response?.statusCode;
      final data = error.response?.data;
      String? msg;
      if (data is Map && data['message'] != null) {
        msg = data['message'].toString();
      } else if (error.message != null && error.message!.isNotEmpty) {
        msg = error.message;
      }
      if (status != null && msg != null) return 'HTTP $status: $msg';
      if (msg != null) return msg;
    }
    return error.toString();
  }

  @override
  void didUpdateWidget(ExpensesListScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextTab = _normalizeTab(widget.initialTab);
    if (widget.initialTab != oldWidget.initialTab && nextTab != _activeTab) {
      setState(() {
        _activeTab = nextTab;
        _selectedIds.clear();
      });
      _loadExpenses();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _normalizeTab(String? raw) {
    if (raw == 'my' || raw == 'mine') return 'mine';
    if (raw == 'approvals') return 'approvals';
    if (raw == 'reimburse') return 'reimburse';
    return 'all';
  }

  int? get _currentUserId {
    try {
      return int.tryParse(ref.read(tokenServiceProvider).currentUser?.id ?? '');
    } catch (_) {
      return null;
    }
  }

  bool _canApproveExpense(Expense exp) {
    if (exp.status != 'SUBMITTED') return false;
    final uid = _currentUserId;
    if (uid != null && exp.employeeUserId == uid) return false;
    return true;
  }

  Future<void> _loadInitialData() async {
    await Future.wait([_loadLookups(), _loadExpenses()]);
  }

  Future<void> _loadLookups() async {
    try {
      final results = await Future.wait([
        _expenseService.getAllActiveCategories(),
        _expenseService.getBankAccounts(),
      ]);
      if (!mounted) return;
      setState(() {
        _categories = results[0] as List<ExpenseCategory>;
        _bankAccounts = results[1] as List<ExpenseBankAccountOption>;
      });
    } catch (_) {
      // Non-fatal
    }
  }

  Future<void> _loadExpenses({int? page}) async {
    final targetPage = page ?? _currentPage;
    if (mounted) {
      setState(() {
        _loading = true;
        _errorMessage = null;
      });
    }
    try {
      final result = await _expenseService.getExpensesPage(
        tab: _activeTab,
        status: _filterStatus.isNotEmpty ? _filterStatus : null,
        from: _filterFrom != null ? _apiDateFormat.format(_filterFrom!) : null,
        to: _filterTo != null ? _apiDateFormat.format(_filterTo!) : null,
        page: targetPage,
        size: _pageSize,
      );

      if (!mounted) return;
      var items = result.content;

      final q = _searchController.text.trim().toLowerCase();
      if (q.isNotEmpty) {
        items = items.where((exp) {
          return exp.expenseNo.toLowerCase().contains(q) ||
              exp.employeeName.toLowerCase().contains(q) ||
              (exp.payeeName?.toLowerCase().contains(q) ?? false) ||
              exp.lines.any((l) => l.description.toLowerCase().contains(q));
        }).toList();
      }

      if (_activeTab == 'approvals') {
        items = items.where((exp) => exp.status == 'SUBMITTED').toList();
      } else if (_activeTab == 'reimburse') {
        items = items
            .where(
              (exp) =>
                  exp.paidBy == 'EMPLOYEE' &&
                  (exp.status == 'POSTED' || exp.status == 'APPROVED'),
            )
            .toList();
      }

      setState(() {
        _expenses = items;
        _currentPage = result.page;
        _totalPages = result.totalPages < 1 ? 1 : result.totalPages;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _expenses = [];
        _loading = false;
        _errorMessage = _extractError(e);
      });
    }
  }

  // Computed KPIs matching Angular ExpenseService.computeSummaryCards
  double get _postedSpend => _expenses
      .where((e) => e.status == 'POSTED' || e.status == 'REIMBURSED')
      .fold(0.0, (s, e) => s + e.total);

  List<Expense> get _awaitingApprovalList =>
      _expenses.where((e) => e.status == 'SUBMITTED').toList();

  double get _awaitingApprovalAmount =>
      _awaitingApprovalList.fold(0.0, (s, e) => s + e.total);

  List<Expense> get _owedToEmployeesList => _expenses
      .where(
        (e) =>
            e.paidBy == 'EMPLOYEE' &&
            (e.status == 'APPROVED' || e.status == 'POSTED'),
      )
      .toList();

  double get _owedToEmployeesAmount =>
      _owedToEmployeesList.fold(0.0, (s, e) => s + e.total);

  (String, double) get _topCategory {
    final totals = <String, double>{};
    for (final exp in _expenses) {
      if (exp.status == 'REJECTED' || exp.status == 'VOID') continue;
      if (exp.lines.isNotEmpty) {
        for (final line in exp.lines) {
          final name = line.categoryName.isNotEmpty
              ? line.categoryName
              : 'General';
          totals[name] = (totals[name] ?? 0.0) + line.amount;
        }
      } else if (exp.categorySummary.isNotEmpty) {
        totals[exp.categorySummary] =
            (totals[exp.categorySummary] ?? 0.0) + exp.total;
      }
    }
    if (totals.isEmpty) return ('None', 0.0);
    final top = totals.entries.reduce((a, b) => a.value >= b.value ? a : b);
    return (top.key, top.value);
  }

  bool _isMissingReceipt(Expense exp) {
    if (exp.attachments.isNotEmpty || exp.attachmentCount > 0) return false;
    if (exp.lines.isEmpty) return exp.hasMissingReceipt;
    return exp.lines.any((line) {
      final cat = _categories.where((c) => c.id == line.categoryId).firstOrNull;
      return cat != null ? cat.receiptRequired : true;
    });
  }

  int _getAttachmentCount(Expense exp) =>
      exp.attachments.isNotEmpty ? exp.attachments.length : exp.attachmentCount;

  String _formatDate(String raw) {
    final dt = DateTime.tryParse(raw);
    if (dt == null) return raw;
    return _displayDateFormat.format(dt);
  }

  Future<void> _pickDate({required bool isFrom}) async {
    final initial = isFrom
        ? (_filterFrom ?? DateTime.now().subtract(const Duration(days: 30)))
        : (_filterTo ?? DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      setState(() {
        if (isFrom) {
          _filterFrom = picked;
        } else {
          _filterTo = picked;
        }
      });
      _loadExpenses();
    }
  }

  Future<void> _approveSingle(Expense exp) async {
    if (_approvingIds.contains(exp.id)) return;
    setState(() => _approvingIds.add(exp.id));
    try {
      final updated = await _expenseService.approveExpense(
        exp.id,
        comment: 'Approved inline',
      );
      if (!mounted) return;
      setState(() {
        _approvingIds.remove(exp.id);
        final idx = _expenses.indexWhere((e) => e.id == exp.id);
        if (idx != -1) _expenses[idx] = updated;
      });
      _showSnack(context.l10n.claimApproved, isError: false);
    } catch (_) {
      if (!mounted) return;
      setState(() => _approvingIds.remove(exp.id));
      _showSnack(context.l10n.error, isError: true);
    }
  }

  Future<void> _bulkApprove() async {
    final eligible = _expenses
        .where((e) => _selectedIds.contains(e.id) && e.status == 'SUBMITTED')
        .toList();
    if (eligible.isEmpty) {
      _showSnack('No SUBMITTED expenses selected for approval.', isError: true);
      return;
    }

    int count = 0;
    for (final exp in eligible) {
      try {
        final updated = await _expenseService.approveExpense(
          exp.id,
          comment: 'Bulk approved',
        );
        if (mounted) {
          setState(() {
            final idx = _expenses.indexWhere((e) => e.id == exp.id);
            if (idx != -1) _expenses[idx] = updated;
          });
        }
        count++;
      } catch (_) {}
    }
    if (!mounted) return;
    setState(() => _selectedIds.clear());
    _showSnack('$count expense(s) approved.', isError: false);
  }

  Future<void> _promptReject(List<int> targetIds) async {
    if (targetIds.isEmpty) return;
    final reasonCtrl = TextEditingController();
    final l = context.l10n;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        title: Text(
          l.rejectExpenseClaim,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0F172A),
          ),
        ),
        content: SizedBox(
          width: 440,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Please provide a reason for rejecting ${targetIds.length} expense claim(s). The employee will be notified to revise or cancel the claim.',
                style: const TextStyle(fontSize: 13, color: Color(0xFF475569)),
              ),
              const SizedBox(height: 14),
              Text.rich(
                TextSpan(
                  text: l.rejectionReasonLabel,
                  children: const [
                    TextSpan(
                      text: ' *',
                      style: TextStyle(color: Color(0xFFEF4444)),
                    ),
                  ],
                ),
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF334155),
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: reasonCtrl,
                maxLines: 3,
                style: const TextStyle(fontSize: 13.5),
                decoration: InputDecoration(
                  hintText: l.rejectionReasonHint,
                  hintStyle: const TextStyle(
                    fontSize: 12.5,
                    color: Color(0xFF94A3B8),
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l.cancel),
          ),
          ElevatedButton(
            onPressed: () {
              if (reasonCtrl.text.trim().isNotEmpty) {
                Navigator.pop(ctx, true);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
            ),
            child: Text(l.rejectClaim),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    final reason = reasonCtrl.text.trim();
    int count = 0;
    for (final id in targetIds) {
      try {
        final updated = await _expenseService.rejectExpense(id, reason: reason);
        if (mounted) {
          setState(() {
            final idx = _expenses.indexWhere((e) => e.id == id);
            if (idx != -1) _expenses[idx] = updated;
          });
        }
        count++;
      } catch (_) {}
    }
    if (!mounted) return;
    setState(() => _selectedIds.clear());
    _showSnack('$count expense(s) rejected.', isError: false);
  }

  Future<void> _promptReimburse() async {
    final eligible = _expenses
        .where(
          (e) =>
              _selectedIds.contains(e.id) &&
              e.paidBy == 'EMPLOYEE' &&
              (e.status == 'POSTED' || e.status == 'APPROVED'),
        )
        .toList();
    if (eligible.isEmpty) {
      _showSnack(
        'No approved employee claims selected for reimbursement.',
        isError: true,
      );
      return;
    }

    int? bankId = _bankAccounts.isNotEmpty ? _bankAccounts.first.id : null;
    DateTime payDate = DateTime.now();
    final l = context.l10n;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          title: Text(
            l.reimburseModalTitle,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0F172A),
            ),
          ),
          content: SizedBox(
            width: 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'You are processing reimbursement for ${eligible.length} approved claim(s). A payment journal entry will be generated to clear the employee payable balance.',
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF475569),
                  ),
                ),
                const SizedBox(height: 14),
                Text.rich(
                  TextSpan(
                    text: l.paymentBankCashAccount,
                    children: const [
                      TextSpan(
                        text: ' *',
                        style: TextStyle(color: Color(0xFFEF4444)),
                      ),
                    ],
                  ),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF334155),
                  ),
                ),
                const SizedBox(height: 6),
                DropdownButtonFormField<int>(
                  isExpanded: true,
                  initialValue: bankId,
                  decoration: InputDecoration(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  items: _bankAccounts
                      .map(
                        (acc) => DropdownMenuItem<int>(
                          value: acc.id,
                          child: Text(
                            '${acc.name} (${acc.currencyCode}) [${acc.accountKind}]',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (val) => setDialogState(() => bankId = val),
                ),
                const SizedBox(height: 14),
                Text(
                  l.paymentDateLabel,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF334155),
                  ),
                ),
                const SizedBox(height: 6),
                InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: payDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) setDialogState(() => payDate = picked);
                  },
                  child: Container(
                    height: 40,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFFCBD5E1)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _inputDateFormat.format(payDate),
                          style: const TextStyle(fontSize: 13.5),
                        ),
                        const Icon(
                          Icons.calendar_today_outlined,
                          size: 16,
                          color: Color(0xFF475569),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            OutlinedButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l.cancel),
            ),
            ElevatedButton(
              onPressed: bankId == null ? null : () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF16A34A),
                foregroundColor: Colors.white,
              ),
              child: Text(l.confirmAndReimburse),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true || bankId == null || !mounted) return;
    try {
      final res = await _expenseService.reimburseExpensesBatch(
        expenseIds: eligible.map((e) => e.id).toList(),
        bankAccountId: bankId!,
        paymentDate: _apiDateFormat.format(payDate),
      );
      if (!mounted) return;
      final count = res['processedCount'] ?? eligible.length;
      final total = (res['totalAmount'] as num?)?.toDouble() ?? 0.0;
      setState(() => _selectedIds.clear());
      _showSnack(
        'Reimbursed $count claims (Total: ${_resolveBaseCurrency()} ${total.toStringAsFixed(2)})',
        isError: false,
      );
      _loadExpenses();
    } catch (_) {
      if (!mounted) return;
      _showSnack('Failed to process reimbursement.', isError: true);
    }
  }

  void _showDetailModal(Expense exp) {
    final l = context.l10n;
    final isMobile = MediaQuery.of(context).size.width < 768;

    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        insetPadding: EdgeInsets.symmetric(
          horizontal: isMobile ? 12 : 32,
          vertical: 20,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 820,
            maxHeight: MediaQuery.of(context).size.height * 0.88,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Modal Header
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 12, 14),
                child: Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 10,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            'Expense Claim: ${exp.expenseNo}',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          _AngularExpenseStatusBadge(status: exp.status),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close, color: Color(0xFF94A3B8)),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: Color(0xFFE2E8F0)),

              // Modal Body
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Metadata Grid
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Wrap(
                          spacing: 24,
                          runSpacing: 12,
                          children: [
                            _DetailMeta(
                              label: l.date,
                              value: _formatDate(exp.expenseDate),
                            ),
                            _DetailMeta(
                              label: l.paymentMethod,
                              value: exp.paidBy == 'COMPANY'
                                  ? '🏢 Company Paid'
                                  : '👤 Employee Reimbursable',
                            ),
                            _DetailMeta(
                              label: exp.paidBy == 'EMPLOYEE'
                                  ? l.claimant
                                  : 'Payee / Account',
                              value: exp.paidBy == 'EMPLOYEE'
                                  ? exp.employeeName
                                  : (exp.bankAccountName ??
                                        exp.payeeName ??
                                        'Company Expense'),
                            ),
                            _DetailMeta(
                              label: 'Journal Entry',
                              value: exp.journalEntryNo ?? 'Pending Approval',
                            ),
                          ],
                        ),
                      ),

                      if (_isMissingReceipt(exp)) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFFBEB),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: const Color(0xFFFDE68A)),
                          ),
                          child: const Text(
                            '⚠️ Missing Receipt: This claim contains expense categories that require a receipt attachment according to corporate policy.',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Color(0xFF92400E),
                            ),
                          ),
                        ),
                      ],

                      if (exp.rejectionReason != null &&
                          exp.rejectionReason!.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF2F2),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: const Color(0xFFFECACA)),
                          ),
                          child: Text(
                            '✕ Rejection Reason: ${exp.rejectionReason}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: Color(0xFF991B1B),
                            ),
                          ),
                        ),
                      ],

                      const SizedBox(height: 18),
                      const Text(
                        'Expense Items',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                      const SizedBox(height: 8),
                      ...exp.lines.asMap().entries.map((entry) {
                        final idx = entry.key + 1;
                        final line = entry.value;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Wrap(
                                      spacing: 6,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        Text(
                                          '#$idx',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: Color(0xFF64748B),
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFF1F5F9),
                                            borderRadius: BorderRadius.circular(
                                              4,
                                            ),
                                          ),
                                          child: Text(
                                            line.categoryName.isNotEmpty
                                                ? line.categoryName
                                                : 'General',
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                        if (line.isBillable)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 5,
                                              vertical: 1,
                                            ),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFFEF3C7),
                                              borderRadius:
                                                  BorderRadius.circular(3),
                                            ),
                                            child: const Text(
                                              'Billable',
                                              style: TextStyle(
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w600,
                                                color: Color(0xFFB45309),
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      line.description,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: Color(0xFF1E293B),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    '${_resolveBaseCurrency()} ${_currencyFormat.format(line.amount + line.taxAmount)}',
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF0F172A),
                                    ),
                                  ),
                                  Text(
                                    'Net ${_currencyFormat.format(line.amount)} + VAT ${_currencyFormat.format(line.taxAmount)}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: Color(0xFF64748B),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      }),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${l.claimTotalLabel} (${_resolveBaseCurrency()}):',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              '${_resolveBaseCurrency()} ${_currencyFormat.format(exp.total)}',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF2563EB),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 18),
                      Text(
                        l.attachedReceiptsTitle,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (exp.attachments.isEmpty)
                        const Text(
                          'No receipts attached to this claim.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: Color(0xFF64748B),
                          ),
                        )
                      else
                        ...exp.attachments.map(
                          (att) => Container(
                            margin: const EdgeInsets.only(bottom: 6),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: const Color(0xFFE2E8F0),
                              ),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              children: [
                                const Text(
                                  '📄',
                                  style: TextStyle(fontSize: 16),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        att.fileName,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      Text(
                                        '${(att.sizeBytes / 1024).toStringAsFixed(1)} KB',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: Color(0xFF64748B),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                      if (exp.approvals.isNotEmpty) ...[
                        const SizedBox(height: 18),
                        Text(
                          l.approvalHistoryTitle,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                        const SizedBox(height: 8),
                        ...exp.approvals.map(
                          (app) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                CircleAvatar(
                                  radius: 11,
                                  backgroundColor: app.decision == 'APPROVED'
                                      ? const Color(0xFFDCFCE7)
                                      : const Color(0xFFFEE2E2),
                                  child: Text(
                                    app.decision == 'APPROVED' ? '✓' : '✕',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: app.decision == 'APPROVED'
                                          ? const Color(0xFF166534)
                                          : const Color(0xFF991B1B),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Step ${app.step}: ${app.approverName} (${app.decision})',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      if (app.comment != null &&
                                          app.comment!.isNotEmpty)
                                        Text(
                                          '${l.commentLabel}: "${app.comment}"',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: Color(0xFF475569),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              const Divider(height: 1, color: Color(0xFFE2E8F0)),
              Container(
                color: const Color(0xFFF8FAFC),
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: Text(l.close),
                    ),
                    if (_canApproveExpense(exp))
                      HasPermission(
                        permission: 'EXPENSE_APPROVE',
                        child: Row(
                          children: [
                            const SizedBox(width: 8),
                            ElevatedButton(
                              onPressed: () {
                                Navigator.pop(ctx);
                                _promptReject([exp.id]);
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFDC2626),
                                foregroundColor: Colors.white,
                              ),
                              child: Text(l.reject),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton(
                              onPressed: () {
                                Navigator.pop(ctx);
                                _approveSingle(exp);
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF16A34A),
                                foregroundColor: Colors.white,
                              ),
                              child: Text(l.approve),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSnack(String msg, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError
            ? const Color(0xFFDC2626)
            : const Color(0xFF16A34A),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 768;

    return Scaffold(
      backgroundColor: AppColors.contentBackground,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadInitialData,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.symmetric(
              horizontal: isMobile ? 14 : 24,
              vertical: isMobile ? 14 : 24,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeader(),
                const SizedBox(height: 20),
                _buildKpiCards(),
                const SizedBox(height: 20),
                _buildTabsNav(),
                const SizedBox(height: 16),
                _buildToolbarCard(isMobile),
                if (_selectedIds.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _buildBulkActionsBar(),
                ],
                const SizedBox(height: 16),
                _buildExpensesContent(isMobile),
                if (!_loading && _errorMessage == null && _totalPages > 1) ...[
                  const SizedBox(height: 14),
                  _buildPaginationBar(),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPaginationBar() {
    final l = context.l10n;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        OutlinedButton(
          onPressed: _currentPage > 0
              ? () => _loadExpenses(page: _currentPage - 1)
              : null,
          child: Text(l.previousLabel),
        ),
        const SizedBox(width: 12),
        Text('${_currentPage + 1} / $_totalPages'),
        const SizedBox(width: 12),
        OutlinedButton(
          onPressed: _currentPage + 1 < _totalPages
              ? () => _loadExpenses(page: _currentPage + 1)
              : null,
          child: Text(l.next),
        ),
      ],
    );
  }

  Widget _buildHeader() {
    final l = context.l10n;
    return Wrap(
      spacing: 16,
      runSpacing: 12,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l.expenseClaimsTitle,
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0F172A),
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              l.expenseClaimsSubtitle,
              style: const TextStyle(fontSize: 13.5, color: Color(0xFF64748B)),
            ),
          ],
        ),
        HasPermission(
          permission: 'EXPENSE_CREATE',
          child: ElevatedButton.icon(
            onPressed: () =>
                GoRouter.maybeOf(context)?.push(AppRoutes.expensesNew),
            icon: const Icon(Icons.add, size: 16, color: Colors.white),
            label: Text(
              l.newExpenseClaimBtn,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2563EB),
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildKpiCards() {
    final l = context.l10n;
    final baseCurrency = _resolveBaseCurrency();
    final topCat = _topCategory;

    final cards = [
      _KpiItem(
        emoji: '💸',
        iconBg: const Color(0xFFEFF6FF),
        label: l.postedSpendLabel,
        value: '$baseCurrency ${_currencyFormat.format(_postedSpend)}',
        valueColor: const Color(0xFF2563EB),
        subtext: l.recognizedGlExpense,
      ),
      _KpiItem(
        emoji: '⏳',
        iconBg: const Color(0xFFFFFBEB),
        label: l.awaitingApprovalLabel,
        value: '$baseCurrency ${_currencyFormat.format(_awaitingApprovalAmount)}',
        valueColor: const Color(0xFFD97706),
        subtext:
            '${_awaitingApprovalList.length} ${l.claimsPendingReviewSuffix}',
      ),
      _KpiItem(
        emoji: '👥',
        iconBg: const Color(0xFFF5F3FF),
        label: l.owedToEmployeesLabel,
        value: '$baseCurrency ${_currencyFormat.format(_owedToEmployeesAmount)}',
        valueColor: const Color(0xFF7C3AED),
        subtext: '${_owedToEmployeesList.length} ${l.approvedClaimsSuffix}',
      ),
      _KpiItem(
        emoji: '🏷️',
        iconBg: const Color(0xFFECFDF5),
        label: l.topExpenseCategoryLabel,
        value: topCat.$1,
        valueColor: const Color(0xFF059669),
        subtext: '$baseCurrency ${_currencyFormat.format(topCat.$2)} ${l.total}',
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final cols = w >= 1024 ? 4 : (w >= 540 ? 2 : 1);
        const gap = 16.0;
        final cardW = (w - gap * (cols - 1)) / cols;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: cards
              .map(
                (c) => SizedBox(
                  width: cardW,
                  child: Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x0D000000),
                          blurRadius: 3,
                          offset: Offset(0, 1),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: c.iconBg,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            c.emoji,
                            style: const TextStyle(fontSize: 22),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                c.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                              const SizedBox(height: 3),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: AlignmentDirectional.centerStart,
                                child: Text(
                                  c.value,
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                    color: c.valueColor,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                c.subtext,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: Color(0xFF94A3B8),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
              .toList(),
        );
      },
    );
  }

  Widget _buildTabsNav() {
    final l = context.l10n;
    final tabs = [
      ('all', '📋', l.allExpenses),
      ('mine', '👤', l.myExpenses),
      ('approvals', '⏳', l.awaitingMyApproval),
      ('reimburse', '💳', l.toReimburse),
    ];

    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0), width: 2)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: tabs.map((t) {
            final isActive = _activeTab == t.$1;
            return InkWell(
              onTap: () {
                if (_activeTab != t.$1) {
                  setState(() {
                    _activeTab = t.$1;
                    _selectedIds.clear();
                  });
                  _loadExpenses();
                }
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: isActive
                      ? const Color(0xFFF8FAFC)
                      : Colors.transparent,
                  border: Border(
                    bottom: BorderSide(
                      color: isActive
                          ? const Color(0xFF2563EB)
                          : Colors.transparent,
                      width: 2,
                    ),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(t.$2, style: const TextStyle(fontSize: 14)),
                    const SizedBox(width: 8),
                    Text(
                      t.$3,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: isActive
                            ? const Color(0xFF2563EB)
                            : const Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildToolbarCard(bool isMobile) {
    final l = context.l10n;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Wrap(
        spacing: 14,
        runSpacing: 10,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(
            width: isMobile ? double.infinity : 280,
            height: 36,
            child: TextField(
              controller: _searchController,
              onChanged: (_) => _loadExpenses(),
              style: const TextStyle(fontSize: 13.5),
              decoration: InputDecoration(
                hintText: l.searchExpenseHint,
                hintStyle: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFF94A3B8),
                ),
                prefixIcon: const Icon(
                  Icons.search,
                  size: 17,
                  color: Color(0xFF64748B),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 0,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(6),
                  borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(6),
                  borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                ),
              ),
            ),
          ),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              // Status dropdown
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${l.status}:',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF475569),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    height: 36,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFFCBD5E1)),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _filterStatus,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF1E293B),
                        ),
                        items: [
                          DropdownMenuItem(
                            value: '',
                            child: Text(l.allStatuses),
                          ),
                          ..._statuses.map(
                            (st) =>
                                DropdownMenuItem(value: st, child: Text(st)),
                          ),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            setState(() => _filterStatus = val);
                            _loadExpenses();
                          }
                        },
                      ),
                    ),
                  ),
                ],
              ),
              _DateFilterBox(
                label: '${l.fromLabel}:',
                date: _filterFrom,
                format: _apiDateFormat,
                onTap: () => _pickDate(isFrom: true),
                onClear: _filterFrom != null
                    ? () {
                        setState(() => _filterFrom = null);
                        _loadExpenses();
                      }
                    : null,
              ),
              _DateFilterBox(
                label: '${l.toLabel}:',
                date: _filterTo,
                format: _apiDateFormat,
                onTap: () => _pickDate(isFrom: false),
                onClear: _filterTo != null
                    ? () {
                        setState(() => _filterTo = null);
                        _loadExpenses();
                      }
                    : null,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBulkActionsBar() {
    final l = context.l10n;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 8,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            '${_selectedIds.length} expense(s) selected',
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              HasPermission(
                permission: 'EXPENSE_APPROVE',
                child: ElevatedButton(
                  onPressed: _bulkApprove,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF16A34A),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  child: Text(
                    '✓ ${l.approveSelected}',
                    style: const TextStyle(fontSize: 12.5),
                  ),
                ),
              ),
              HasPermission(
                permission: 'EXPENSE_APPROVE',
                child: ElevatedButton(
                  onPressed: () {
                    final eligible = _expenses
                        .where(
                          (e) =>
                              _selectedIds.contains(e.id) &&
                              e.status == 'SUBMITTED',
                        )
                        .map((e) => e.id)
                        .toList();
                    if (eligible.isEmpty) {
                      _showSnack(
                        'No SUBMITTED expenses selected for rejection.',
                        isError: true,
                      );
                      return;
                    }
                    _promptReject(eligible);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFDC2626),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  child: Text(
                    '✕ ${l.rejectSelectedBtn}',
                    style: const TextStyle(fontSize: 12.5),
                  ),
                ),
              ),
              HasPermission(
                permission: 'EXPENSE_REIMBURSE',
                child: ElevatedButton(
                  onPressed: _promptReimburse,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF7C3AED),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  child: Text(
                    '💳 ${l.reimburse}',
                    style: const TextStyle(fontSize: 12.5),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildExpensesContent(bool isMobile) {
    final l = context.l10n;
    if (_loading) {
      return Container(
        padding: const EdgeInsets.all(48),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_errorMessage != null) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Center(
          child: Column(
            children: [
              const Icon(Icons.error_outline, size: 36, color: Color(0xFFDC2626)),
              const SizedBox(height: 10),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13.5, color: Color(0xFF475569)),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => _loadExpenses(),
                icon: const Icon(Icons.refresh, size: 17),
                label: Text(l.retryLabel),
              ),
            ],
          ),
        ),
      );
    }

    if (_expenses.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Center(
          child: Column(
            children: [
              const Text('🧾', style: TextStyle(fontSize: 34)),
              const SizedBox(height: 10),
              Text(
                l.noExpensesFoundTitle,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                l.noExpensesFoundDesc,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: () =>
                    GoRouter.maybeOf(context)?.push(AppRoutes.expensesNew),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2563EB),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                child: Text(
                  l.createNewClaimBtn,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (isMobile) {
      return ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: _expenses.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) =>
            _buildMobileExpenseCard(_expenses[index]),
      );
    }

    final allSelected =
        _expenses.isNotEmpty &&
        _expenses.every((e) => _selectedIds.contains(e.id));

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, constraints) {
          const minW = 1080.0;
          final tableW = constraints.maxWidth < minW
              ? minW
              : constraints.maxWidth;
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: tableW,
              child: Column(
                children: [
                  Container(
                    color: const Color(0xFFF8FAFC),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 36,
                          child: Checkbox(
                            value: allSelected,
                            onChanged: (checked) {
                              setState(() {
                                if (checked == true) {
                                  _selectedIds.addAll(
                                    _expenses.map((e) => e.id),
                                  );
                                } else {
                                  _selectedIds.clear();
                                }
                              });
                            },
                          ),
                        ),
                        Expanded(flex: 2, child: Text('#', style: _thStyle)),
                        Expanded(flex: 2, child: Text(l.date, style: _thStyle)),
                        Expanded(
                          flex: 2,
                          child: Text(l.paidBy, style: _thStyle),
                        ),
                        Expanded(
                          flex: 3,
                          child: Text(l.claimantPayeeCol, style: _thStyle),
                        ),
                        Expanded(
                          flex: 4,
                          child: Text(
                            l.categoryDescriptionCol,
                            style: _thStyle,
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Center(
                            child: Text('📎 ${l.receipt}', style: _thStyle),
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            l.netCol,
                            textAlign: TextAlign.end,
                            style: _thStyle,
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            l.vat,
                            textAlign: TextAlign.end,
                            style: _thStyle,
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            '${l.total} (${_resolveBaseCurrency()})',
                            textAlign: TextAlign.end,
                            style: _thStyle,
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Center(child: Text(l.status, style: _thStyle)),
                        ),
                        Expanded(
                          flex: 2,
                          child: Center(
                            child: Text(l.actions, style: _thStyle),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1, color: Color(0xFFE2E8F0)),
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _expenses.length,
                    separatorBuilder: (_, _) =>
                        const Divider(height: 1, color: Color(0xFFF1F5F9)),
                    itemBuilder: (context, index) =>
                        _buildDesktopRow(_expenses[index]),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildDesktopRow(Expense exp) {
    final isSelected = _selectedIds.contains(exp.id);
    final missingReceipt = _isMissingReceipt(exp);
    final attCount = _getAttachmentCount(exp);

    return Container(
      decoration: BoxDecoration(
        color: isSelected ? const Color(0xFFEFF6FF) : Colors.white,
        border: missingReceipt
            ? const Border(left: BorderSide(color: Color(0xFFF59E0B), width: 3))
            : null,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          SizedBox(
            width: 36,
            child: Checkbox(
              value: isSelected,
              onChanged: (checked) {
                setState(() {
                  if (checked == true) {
                    _selectedIds.add(exp.id);
                  } else {
                    _selectedIds.remove(exp.id);
                  }
                });
              },
            ),
          ),
          Expanded(
            flex: 2,
            child: InkWell(
              onTap: () => _showDetailModal(exp),
              child: Text(
                exp.expenseNo,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF2563EB),
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              _formatDate(exp.expenseDate),
              style: const TextStyle(fontSize: 13, color: Color(0xFF334155)),
            ),
          ),
          Expanded(
            flex: 2,
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: _PaidByBadge(paidBy: exp.paidBy),
            ),
          ),
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  exp.paidBy == 'EMPLOYEE'
                      ? (exp.employeeName.isNotEmpty
                            ? exp.employeeName
                            : 'Staff')
                      : (exp.payeeName ?? 'Company Expense'),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1E293B),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                if (exp.bankAccountName != null &&
                    exp.bankAccountName!.isNotEmpty)
                  Text(
                    'Paid from: ${exp.bankAccountName}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFF64748B),
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
          Expanded(
            flex: 4,
            child: exp.lines.isEmpty
                ? Text(
                    exp.categorySummary,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: Color(0xFF475569),
                    ),
                  )
                : Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          exp.lines.first.categoryName.isNotEmpty
                              ? exp.lines.first.categoryName
                              : 'Expense',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF334155),
                          ),
                        ),
                      ),
                      Text(
                        exp.lines.first.description,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: Color(0xFF334155),
                        ),
                      ),
                      if (exp.lines.length > 1)
                        Text(
                          '+${exp.lines.length - 1} more',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontStyle: FontStyle.italic,
                            color: Color(0xFF64748B),
                          ),
                        ),
                    ],
                  ),
          ),
          Expanded(
            flex: 2,
            child: Center(
              child: _ReceiptIndicator(
                missingReceipt: missingReceipt,
                count: attCount,
                onTap: () => _showDetailModal(exp),
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              _currencyFormat.format(exp.subtotal),
              textAlign: TextAlign.end,
              style: const TextStyle(fontSize: 13, color: Color(0xFF334155)),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              _currencyFormat.format(exp.taxTotal),
              textAlign: TextAlign.end,
              style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              _currencyFormat.format(exp.total),
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0F172A),
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Center(
              child: _AngularExpenseStatusBadge(status: exp.status),
            ),
          ),
          Expanded(
            flex: 2,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_canApproveExpense(exp))
                  HasPermission(
                    permission: 'EXPENSE_APPROVE',
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _IconActionBtn(
                          label: '✓',
                          color: const Color(0xFF16A34A),
                          borderColor: const Color(0xFF86EFAC),
                          onTap: () => _approveSingle(exp),
                        ),
                        const SizedBox(width: 4),
                        _IconActionBtn(
                          label: '✕',
                          color: const Color(0xFFDC2626),
                          borderColor: const Color(0xFFFCA5A5),
                          onTap: () => _promptReject([exp.id]),
                        ),
                        const SizedBox(width: 4),
                      ],
                    ),
                  ),
                _IconActionBtn(
                  label: '👁️',
                  color: const Color(0xFF475569),
                  borderColor: const Color(0xFFCBD5E1),
                  onTap: () => _showDetailModal(exp),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileExpenseCard(Expense exp) {
    final isSelected = _selectedIds.contains(exp.id);
    final missingReceipt = _isMissingReceipt(exp);
    final attCount = _getAttachmentCount(exp);

    return Container(
      decoration: BoxDecoration(
        color: isSelected ? const Color(0xFFEFF6FF) : Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: missingReceipt
              ? const Color(0xFFF59E0B)
              : const Color(0xFFE2E8F0),
        ),
      ),
      child: InkWell(
        onTap: () => _showDetailModal(exp),
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: Checkbox(
                      value: isSelected,
                      onChanged: (checked) {
                        setState(() {
                          if (checked == true) {
                            _selectedIds.add(exp.id);
                          } else {
                            _selectedIds.remove(exp.id);
                          }
                        });
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      exp.expenseNo,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF2563EB),
                      ),
                    ),
                  ),
                  _AngularExpenseStatusBadge(status: exp.status),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: _PaidByBadge(paidBy: exp.paidBy),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _formatDate(exp.expenseDate),
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                exp.paidBy == 'EMPLOYEE'
                    ? exp.employeeName
                    : (exp.payeeName ?? 'Company Expense'),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1E293B),
                ),
              ),
              if (exp.lines.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  '${exp.lines.first.categoryName}: ${exp.lines.first.description}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: Color(0xFF475569),
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: _ReceiptIndicator(
                        missingReceipt: missingReceipt,
                        count: attCount,
                        onTap: () => _showDetailModal(exp),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerEnd,
                      child: Text(
                        '${_resolveBaseCurrency()} ${_currencyFormat.format(exp.total)}',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (_canApproveExpense(exp))
                HasPermission(
                  permission: 'EXPENSE_APPROVE',
                  child: Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => _promptReject([exp.id]),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFFDC2626),
                              side: const BorderSide(color: Color(0xFFFCA5A5)),
                            ),
                            child: Text(context.l10n.reject),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () => _approveSingle(exp),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF16A34A),
                              foregroundColor: Colors.white,
                            ),
                            child: Text(context.l10n.approve),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  static const TextStyle _thStyle = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    color: Color(0xFF475569),
  );
}

class _KpiItem {
  final String emoji;
  final Color iconBg;
  final String label;
  final String value;
  final Color valueColor;
  final String subtext;

  const _KpiItem({
    required this.emoji,
    required this.iconBg,
    required this.label,
    required this.value,
    required this.valueColor,
    required this.subtext,
  });
}

class _DateFilterBox extends StatelessWidget {
  final String label;
  final DateTime? date;
  final DateFormat format;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  const _DateFilterBox({
    required this.label,
    required this.date,
    required this.format,
    required this.onTap,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Color(0xFF475569),
          ),
        ),
        const SizedBox(width: 6),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(6),
          child: Container(
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: const Color(0xFFCBD5E1)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  date != null ? format.format(date!) : 'dd - mm - yyyy',
                  style: TextStyle(
                    fontSize: 13,
                    color: date != null
                        ? const Color(0xFF0F172A)
                        : const Color(0xFF475569),
                  ),
                ),
                const SizedBox(width: 8),
                if (onClear != null)
                  GestureDetector(
                    onTap: onClear,
                    child: const Icon(
                      Icons.close,
                      size: 14,
                      color: Color(0xFF64748B),
                    ),
                  )
                else
                  const Icon(
                    Icons.calendar_today_outlined,
                    size: 14,
                    color: Color(0xFF475569),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _PaidByBadge extends StatelessWidget {
  final String paidBy;
  const _PaidByBadge({required this.paidBy});

  @override
  Widget build(BuildContext context) {
    final isCompany = paidBy == 'COMPANY';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isCompany ? const Color(0xFFE0F2FE) : const Color(0xFFF3E8FF),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        isCompany ? '🏢 Company' : '👤 Employee',
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: isCompany ? const Color(0xFF0369A1) : const Color(0xFF7E22CE),
        ),
      ),
    );
  }
}

class _ReceiptIndicator extends StatelessWidget {
  final bool missingReceipt;
  final int count;
  final VoidCallback onTap;

  const _ReceiptIndicator({
    required this.missingReceipt,
    required this.count,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (missingReceipt) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: const Color(0xFFFEF2F2),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: const Color(0xFFFECACA)),
        ),
        child: const Text(
          '⚠️ Missing',
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: Color(0xFFB91C1C),
          ),
        ),
      );
    }
    if (count > 0) {
      return InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: const Color(0xFFF0FDF4),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: const Color(0xFFBBF7D0)),
          ),
          child: Text(
            '📎 $count',
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: Color(0xFF166534),
            ),
          ),
        ),
      );
    }
    return const Text(
      '—',
      style: TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
    );
  }
}

class _AngularExpenseStatusBadge extends StatelessWidget {
  final String status;
  const _AngularExpenseStatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    Color? border;
    switch (status.toUpperCase()) {
      case 'SUBMITTED':
        bg = const Color(0xFFFEF3C7);
        fg = const Color(0xFF92400E);
        border = const Color(0xFFFDE68A);
        break;
      case 'APPROVED':
        bg = const Color(0xFFDBEAFE);
        fg = const Color(0xFF1E40AF);
        break;
      case 'POSTED':
        bg = const Color(0xFFDCFCE7);
        fg = const Color(0xFF166534);
        break;
      case 'REIMBURSED':
        bg = const Color(0xFFF3E8FF);
        fg = const Color(0xFF6B21A8);
        break;
      case 'REJECTED':
        bg = const Color(0xFFFEE2E2);
        fg = const Color(0xFF991B1B);
        break;
      case 'VOID':
      case 'DRAFT':
      default:
        bg = const Color(0xFFF1F5F9);
        fg = status.toUpperCase() == 'VOID'
            ? const Color(0xFF94A3B8)
            : const Color(0xFF475569);
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: border != null ? Border.all(color: border) : null,
      ),
      child: Text(
        status,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: status == 'REIMBURSED'
              ? FontWeight.w700
              : FontWeight.w600,
          color: fg,
          decoration: status == 'VOID' ? TextDecoration.lineThrough : null,
        ),
      ),
    );
  }
}

class _IconActionBtn extends StatelessWidget {
  final String label;
  final Color color;
  final Color borderColor;
  final VoidCallback onTap;

  const _IconActionBtn({
    required this.label,
    required this.color,
    required this.borderColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Container(
        width: 28,
        height: 28,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: borderColor),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            color: color,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}

class _DetailMeta extends StatelessWidget {
  final String label;
  final String value;
  const _DetailMeta({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: Color(0xFF64748B),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: Color(0xFF1E293B),
          ),
        ),
      ],
    );
  }
}
