import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../data/models/expense_models.dart';
import '../data/services/expense_service.dart';
import 'widgets/mobile_camera_modal.dart';

class _ExpenseFormLine {
  int? categoryId;
  int? costCenterId;
  int? customerId;
  bool isBillable = false;
  int? taxRateId;
  final TextEditingController descriptionController = TextEditingController();
  final TextEditingController amountController = TextEditingController();

  double get amount => double.tryParse(amountController.text.trim()) ?? 0.0;

  void dispose() {
    descriptionController.dispose();
    amountController.dispose();
  }
}

class _PolicyWarning {
  final String type; // 'RECEIPT' | 'LIMIT'
  final String message;

  const _PolicyWarning({required this.type, required this.message});
}

class _JournalLine {
  final String accountCode;
  final String accountName;
  final String description;
  final double debit;
  final double credit;

  const _JournalLine({
    required this.accountCode,
    required this.accountName,
    required this.description,
    required this.debit,
    required this.credit,
  });
}

class NewExpenseClaimScreen extends StatefulWidget {
  final ExpenseService? expenseService;

  const NewExpenseClaimScreen({super.key, this.expenseService});

  @override
  State<NewExpenseClaimScreen> createState() => _NewExpenseClaimScreenState();
}

class _NewExpenseClaimScreenState extends State<NewExpenseClaimScreen> {
  late final ExpenseService _expenseService;

  String _paidBy = 'EMPLOYEE';
  int? _employeeUserId;
  int? _bankAccountId;
  DateTime _expenseDate = DateTime.now();
  final TextEditingController _payeeController = TextEditingController();
  final String _currencyCode = 'AED';

  List<ExpenseCategory> _categories = [];
  List<ExpenseBankAccountOption> _bankAccounts = [];
  List<Map<String, dynamic>> _taxRates = [];
  List<Map<String, dynamic>> _costCenters = [];
  List<Map<String, dynamic>> _customers = [];
  List<Map<String, dynamic>> _employees = [];

  final List<_ExpenseFormLine> _lines = [];
  final List<ExpenseAttachment> _stagedAttachments = [];

  bool _loading = true;
  bool _savingDraft = false;
  bool _submitting = false;
  bool _touched = false;

  static const double _financeThreshold = 2000.0;

  final DateFormat _displayDateFormat = DateFormat('dd - MM - yyyy');
  final DateFormat _apiDateFormat = DateFormat('yyyy-MM-dd');
  final NumberFormat _currencyFormat = NumberFormat('#,##0.00', 'en_US');

  @override
  void initState() {
    super.initState();
    _expenseService = widget.expenseService ?? ExpenseService();
    _loadDependencies();
  }

  @override
  void dispose() {
    _payeeController.dispose();
    for (final l in _lines) {
      l.dispose();
    }
    super.dispose();
  }

  Future<void> _loadDependencies() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        _expenseService.getAllActiveCategories(),
        _expenseService.getBankAccounts(),
        _expenseService.getExpenseTaxRates(),
        _expenseService.getExpenseCostCenters(),
        _expenseService.getExpenseCustomers(),
        _expenseService.getEmployees(),
      ]);

      if (!mounted) return;
      final cats = results[0] as List<ExpenseCategory>;
      final banks = results[1] as List<ExpenseBankAccountOption>;
      final rates = results[2] as List<Map<String, dynamic>>;
      final ccs = results[3] as List<Map<String, dynamic>>;
      final custs = results[4] as List<Map<String, dynamic>>;
      final emps = results[5] as List<Map<String, dynamic>>;

      final firstLine = _ExpenseFormLine();
      if (cats.isNotEmpty) {
        firstLine.categoryId = cats.first.id;
        firstLine.taxRateId = cats.first.defaultTaxRateId ??
            (rates.isNotEmpty ? (rates.first['id'] as num?)?.toInt() : null);
      } else if (rates.isNotEmpty) {
        firstLine.taxRateId = (rates.first['id'] as num?)?.toInt();
      }

      setState(() {
        _categories = cats;
        _bankAccounts = banks;
        _taxRates = rates;
        _costCenters = ccs;
        _customers = custs;
        _employees = emps;
        if (emps.isNotEmpty) {
          _employeeUserId = (emps.first['id'] as num?)?.toInt();
        }
        if (banks.isNotEmpty) {
          _bankAccountId = banks.first.id;
        }
        _lines.add(firstLine);
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        if (_lines.isEmpty) _lines.add(_ExpenseFormLine());
        _loading = false;
      });
    }
  }

  void _addLine() {
    final line = _ExpenseFormLine();
    if (_categories.isNotEmpty) {
      line.categoryId = _categories.first.id;
      line.taxRateId = _categories.first.defaultTaxRateId ??
          (_taxRates.isNotEmpty ? (_taxRates.first['id'] as num?)?.toInt() : null);
    } else if (_taxRates.isNotEmpty) {
      line.taxRateId = (_taxRates.first['id'] as num?)?.toInt();
    }
    setState(() => _lines.add(line));
  }

  void _removeLine(int index) {
    if (_lines.length > 1) {
      setState(() {
        final removed = _lines.removeAt(index);
        removed.dispose();
      });
    } else {
      _showSnack('An expense must contain at least one line item.', isError: true);
    }
  }

  ExpenseCategory? _findCategory(int? id) {
    if (id == null) return null;
    return _categories.where((c) => c.id == id).firstOrNull;
  }

  double _taxRatePctForId(int? taxRateId) {
    if (taxRateId == null) return 0.0;
    final found = _taxRates.where((r) => (r['id'] as num?)?.toInt() == taxRateId).firstOrNull;
    return (found?['rate'] as num?)?.toDouble() ?? 0.0;
  }

  double get _subtotal => _lines.fold(0.0, (sum, l) => sum + l.amount);

  double get _taxTotal => _lines.fold(0.0, (sum, l) {
        final pct = _taxRatePctForId(l.taxRateId);
        return sum + (l.amount * pct / 100.0);
      });

  double get _grandTotal => _subtotal + _taxTotal;

  List<_PolicyWarning> get _policyWarnings {
    final warnings = <_PolicyWarning>[];
    final hasAnyAttachment = _stagedAttachments.isNotEmpty;

    for (int i = 0; i < _lines.length; i++) {
      final line = _lines[i];
      final cat = _findCategory(line.categoryId);
      if (cat == null) continue;

      if (cat.receiptRequired && !hasAnyAttachment) {
        warnings.add(_PolicyWarning(
          type: 'RECEIPT',
          message: 'Category "${cat.name}" (Line #${i + 1}) requires a receipt attachment before approval.',
        ));
      }
      if (cat.limitPerClaim != null && line.amount > cat.limitPerClaim!) {
        warnings.add(_PolicyWarning(
          type: 'LIMIT',
          message:
              'Line #${i + 1} (${cat.name}) exceeds the per-claim limit of $_currencyCode ${_currencyFormat.format(cat.limitPerClaim!)}.',
        ));
      }
    }
    return warnings;
  }

  bool _isLineOverLimit(int index) {
    final line = _lines[index];
    final cat = _findCategory(line.categoryId);
    return cat?.limitPerClaim != null && line.amount > cat!.limitPerClaim!;
  }

  List<_JournalLine> get _journalPreviewLines {
    final result = <_JournalLine>[];
    for (final line in _lines) {
      if (line.amount > 0) {
        final cat = _findCategory(line.categoryId);
        final desc = line.descriptionController.text.trim();
        result.add(_JournalLine(
          accountCode: cat?.accountCode ?? '5300',
          accountName: cat?.name ?? 'General Expense',
          description: desc.isNotEmpty ? desc : 'Expense item',
          debit: line.amount,
          credit: 0,
        ));
      }
    }
    if (_taxTotal > 0) {
      result.add(_JournalLine(
        accountCode: '1400',
        accountName: 'Input VAT Recoverable (5%)',
        description: 'Recoverable input VAT on expenses',
        debit: _taxTotal,
        credit: 0,
      ));
    }
    if (_grandTotal > 0) {
      if (_paidBy == 'COMPANY') {
        final bank = _bankAccounts.where((b) => b.id == _bankAccountId).firstOrNull;
        result.add(_JournalLine(
          accountCode: '1110',
          accountName: bank != null ? '${bank.name} (${bank.accountKind})' : 'Bank / Cash Account',
          description: 'Payment for company expense',
          debit: 0,
          credit: _grandTotal,
        ));
      } else {
        final emp = _employees.where((e) => (e['id'] as num?)?.toInt() == _employeeUserId).firstOrNull;
        final empName = (emp?['fullName'] as String?) ?? (emp?['name'] as String?) ?? 'Employee';
        result.add(_JournalLine(
          accountCode: '2150',
          accountName: 'Employee Reimbursements Payable',
          description: 'Reimbursement claim: $empName',
          debit: 0,
          credit: _grandTotal,
        ));
      }
    }
    return result;
  }

  Future<void> _openReceiptModal() async {
    await MobileCameraModal.show(
      context,
      expenseService: _expenseService,
      onReceiptCaptured: (att) {
        if (!mounted) return;
        setState(() => _stagedAttachments.add(att));
      },
    );
  }

  bool _validateFormBasic() {
    setState(() => _touched = true);
    if (_paidBy == 'EMPLOYEE' && _employeeUserId == null) {
      _showSnack('Please select an employee claimant.', isError: true);
      return false;
    }
    if (_paidBy == 'COMPANY' && _bankAccountId == null) {
      _showSnack('Please select a payment bank/cash account.', isError: true);
      return false;
    }
    if (_lines.isEmpty) {
      _showSnack('Please add at least one expense line.', isError: true);
      return false;
    }
    for (int i = 0; i < _lines.length; i++) {
      final l = _lines[i];
      if (l.categoryId == null) {
        _showSnack('Line #${i + 1} category is required.', isError: true);
        return false;
      }
      if (l.descriptionController.text.trim().isEmpty) {
        _showSnack('Line #${i + 1} description is required.', isError: true);
        return false;
      }
      if (l.amount <= 0) {
        _showSnack('Line #${i + 1} amount must be greater than zero.', isError: true);
        return false;
      }
    }
    return true;
  }

  Map<String, dynamic> _buildPayload() {
    final payee = _payeeController.text.trim();
    return {
      'expenseDate': _apiDateFormat.format(_expenseDate),
      'paidBy': _paidBy,
      'employeeUserId': _paidBy == 'EMPLOYEE' ? _employeeUserId : null,
      'bankAccountId': _paidBy == 'COMPANY' ? _bankAccountId : null,
      if (payee.isNotEmpty) 'payeeName': payee,
      'currencyCode': _currencyCode,
      'exchangeRate': 1.0,
      'lines': _lines.asMap().entries.map((e) {
        final l = e.value;
        return {
          'lineNo': e.key + 1,
          'categoryId': l.categoryId,
          'description': l.descriptionController.text.trim(),
          'amount': l.amount,
          'taxRateId': l.taxRateId,
          'costCenterId': l.costCenterId,
          'customerId': l.customerId,
          'isBillable': l.customerId != null && l.isBillable,
        };
      }).toList(),
    };
  }

  Future<void> _saveDraft() async {
    if (!_validateFormBasic()) return;
    setState(() => _savingDraft = true);
    try {
      final saved = await _expenseService.createExpensePayload(_buildPayload());
      if (!mounted) return;
      setState(() => _savingDraft = false);
      _showSnack('Expense ${saved.expenseNo} saved as draft.', isError: false);
      _navigateBack();
    } catch (_) {
      if (!mounted) return;
      setState(() => _savingDraft = false);
      _showSnack(context.l10n.error, isError: true);
    }
  }

  Future<void> _submitForApproval() async {
    if (!_validateFormBasic()) return;
    if (_policyWarnings.any((w) => w.type == 'RECEIPT')) {
      _showSnack(
        'Cannot submit claim: Corporate policy requires at least one receipt attachment for the selected categories.',
        isError: true,
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final saved = await _expenseService.createExpensePayload(_buildPayload());
      if (_paidBy != 'COMPANY') {
        await _expenseService.submitExpenseById(saved.id);
      }
      if (!mounted) return;
      setState(() => _submitting = false);
      _showSnack(
        _paidBy == 'COMPANY'
            ? 'Company-paid expense ${saved.expenseNo} saved and posted!'
            : 'Expense claim ${saved.expenseNo} submitted for approval!',
        isError: false,
      );
      _navigateBack();
    } catch (_) {
      if (!mounted) return;
      setState(() => _submitting = false);
      _showSnack(context.l10n.error, isError: true);
    }
  }

  void _navigateBack() {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.go(AppRoutes.expenses);
    } else {
      Navigator.of(context).maybePop(true);
    }
  }

  void _showSnack(String msg, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? const Color(0xFFDC2626) : const Color(0xFF16A34A),
      ),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _expenseDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      setState(() => _expenseDate = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isMobile = width < 768;
    final isWide = width >= 1024;

    return Scaffold(
      backgroundColor: AppColors.contentBackground,
      bottomNavigationBar: isMobile ? _buildMobileBottomBar() : null,
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  isMobile ? 12 : 24,
                  isMobile ? 12 : 24,
                  isMobile ? 12 : 24,
                  isMobile ? 24 : 32,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildHeader(isMobile),
                    const SizedBox(height: 18),
                    if (_policyWarnings.isNotEmpty) ...[
                      _buildPolicyNoticeBanner(),
                      const SizedBox(height: 18),
                    ],
                    if (isWide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 18, child: _buildLeftColumn(isMobile)),
                          const SizedBox(width: 20),
                          Expanded(flex: 10, child: _buildRightColumn()),
                        ],
                      )
                    else ...[
                      _buildLeftColumn(isMobile),
                      const SizedBox(height: 18),
                      _buildRightColumn(),
                    ],
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildHeader(bool isMobile) {
    final l = context.l10n;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InkWell(
                onTap: _navigateBack,
                child: Text(
                  '← ${l.backToExpenses}',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Color(0xFF2563EB)),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                l.newExpenseClaimBtn,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F172A),
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                l.claimSubtitle,
                style: const TextStyle(fontSize: 13.5, color: Color(0xFF64748B)),
              ),
            ],
          ),
        ),
        if (!isMobile) ...[
          const SizedBox(width: 16),
          _buildActionsRow(isMobile: false),
        ],
      ],
    );
  }

  Widget _buildActionsRow({required bool isMobile}) {
    final l = context.l10n;
    final busy = _loading || _savingDraft || _submitting;

    final draftBtn = OutlinedButton(
      onPressed: busy ? null : _saveDraft,
      style: OutlinedButton.styleFrom(
        backgroundColor: Colors.white,
        side: const BorderSide(color: Color(0xFFCBD5E1)),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
      child: Text(
        _savingDraft ? l.savingDraft : '💾 ${l.saveDraft}',
        style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: Color(0xFF334155)),
      ),
    );

    final submitBtn = ElevatedButton(
      onPressed: busy ? null : _submitForApproval,
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF2563EB),
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
      child: Text(
        _submitting ? l.loading : '🚀 ${l.submitForApproval}',
        style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: Colors.white),
      ),
    );

    if (isMobile) {
      return Row(
        children: [
          Expanded(child: draftBtn),
          const SizedBox(width: 10),
          Expanded(child: submitBtn),
        ],
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        draftBtn,
        const SizedBox(width: 10),
        submitBtn,
      ],
    );
  }

  Widget _buildMobileBottomBar() {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: SafeArea(
        top: false,
        child: _buildActionsRow(isMobile: true),
      ),
    );
  }

  Widget _buildPolicyNoticeBanner() {
    final l = context.l10n;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFFDE68A)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('⚠️', style: TextStyle(fontSize: 18)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.policyNoticeTitle,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF92400E)),
                ),
                const SizedBox(height: 6),
                ..._policyWarnings.map(
                  (w) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: '• ${w.type == 'RECEIPT' ? l.missingReceiptNotice : l.perClaimLimitNotice} ',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          TextSpan(text: w.message),
                        ],
                      ),
                      style: const TextStyle(fontSize: 12.5, color: Color(0xFF92400E)),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l.policyAlertHint,
                  style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: Color(0xFFB45309)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLeftColumn(bool isMobile) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildPaymentAndHeaderCard(isMobile),
        const SizedBox(height: 18),
        _buildLinesCard(isMobile),
      ],
    );
  }

  Widget _buildPaymentAndHeaderCard(bool isMobile) {
    final l = context.l10n;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l.expensePaymentTypeLabel,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF475569)),
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              final narrow = constraints.maxWidth < 500;
              final empBtn = _SegmentOptionCard(
                emoji: '👤',
                title: l.employeeReimbursableTitle,
                subtitle: l.employeeReimbursableDesc,
                selected: _paidBy == 'EMPLOYEE',
                onTap: () => setState(() => _paidBy = 'EMPLOYEE'),
              );
              final compBtn = _SegmentOptionCard(
                emoji: '🏢',
                title: l.companyPaidTitle,
                subtitle: l.companyPaidDesc,
                selected: _paidBy == 'COMPANY',
                onTap: () => setState(() => _paidBy = 'COMPANY'),
              );

              if (narrow) {
                return Column(
                  children: [
                    empBtn,
                    const SizedBox(height: 10),
                    compBtn,
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: empBtn),
                  const SizedBox(width: 12),
                  Expanded(child: compBtn),
                ],
              );
            },
          ),
          const SizedBox(height: 20),
          LayoutBuilder(
            builder: (context, constraints) {
              final w = constraints.maxWidth;
              final cols = w >= 660 ? 3 : (w >= 420 ? 2 : 1);
              const gap = 14.0;
              final fieldW = (w - gap * (cols - 1)) / cols;

              return Wrap(
                spacing: gap,
                runSpacing: 14,
                children: [
                  if (_paidBy == 'EMPLOYEE')
                    SizedBox(
                      width: fieldW,
                      child: _FieldWrapper(
                        label: l.employeeClaimantLabel,
                        required: true,
                        child: Container(
                          height: 40,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          decoration: _inputBoxDecoration(isError: _touched && _employeeUserId == null),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<int?>(
                              isExpanded: true,
                              value: _employees.any((e) => (e['id'] as num?)?.toInt() == _employeeUserId)
                                  ? _employeeUserId
                                  : null,
                              icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: Color(0xFF475569)),
                              style: const TextStyle(fontSize: 13.5, color: Color(0xFF1E293B)),
                              items: _employees.map((emp) {
                                final id = (emp['id'] as num?)?.toInt();
                                final name = (emp['fullName'] as String?) ?? (emp['name'] as String?) ?? 'User';
                                final email = (emp['email'] as String?) ?? '';
                                return DropdownMenuItem<int?>(
                                  value: id,
                                  child: Text(
                                    email.isNotEmpty ? '$name ($email)' : name,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                );
                              }).toList(),
                              onChanged: (val) => setState(() => _employeeUserId = val),
                            ),
                          ),
                        ),
                      ),
                    )
                  else
                    SizedBox(
                      width: fieldW,
                      child: _FieldWrapper(
                        label: l.paidFromAccountLabel,
                        required: true,
                        child: Container(
                          height: 40,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          decoration: _inputBoxDecoration(isError: _touched && _bankAccountId == null),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<int?>(
                              isExpanded: true,
                              value: _bankAccounts.any((b) => b.id == _bankAccountId) ? _bankAccountId : null,
                              icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: Color(0xFF475569)),
                              style: const TextStyle(fontSize: 13.5, color: Color(0xFF1E293B)),
                              items: _bankAccounts
                                  .map(
                                    (b) => DropdownMenuItem<int?>(
                                      value: b.id,
                                      child: Text(
                                        '${b.name} (${b.currencyCode}) [${b.accountKind}]',
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (val) => setState(() => _bankAccountId = val),
                            ),
                          ),
                        ),
                      ),
                    ),
                  SizedBox(
                    width: fieldW,
                    child: _FieldWrapper(
                      label: l.merchantPayeeLabel,
                      required: false,
                      child: SizedBox(
                        height: 40,
                        child: TextField(
                          controller: _payeeController,
                          style: const TextStyle(fontSize: 13.5, color: Color(0xFF1E293B)),
                          decoration: InputDecoration(
                            hintText: l.merchantPlaceholder,
                            hintStyle: const TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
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
                    ),
                  ),
                  SizedBox(
                    width: fieldW,
                    child: _FieldWrapper(
                      label: l.expenseDateLabel,
                      required: true,
                      child: InkWell(
                        onTap: _pickDate,
                        borderRadius: BorderRadius.circular(6),
                        child: Container(
                          height: 40,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: _inputBoxDecoration(),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(_displayDateFormat.format(_expenseDate), style: const TextStyle(fontSize: 13.5)),
                              const Icon(Icons.calendar_today_outlined, size: 16, color: Color(0xFF475569)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: fieldW,
                    child: _FieldWrapper(
                      label: l.currency,
                      required: false,
                      child: Container(
                        height: 40,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        alignment: AlignmentDirectional.centerStart,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: const Color(0xFFCBD5E1)),
                        ),
                        child: Text(
                          _currencyCode,
                          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500, color: Color(0xFF334155)),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildLinesCard(bool isMobile) {
    final l = context.l10n;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.expenseLineItemsTitle,
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Color(0xFF0F172A)),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l.expenseLineItemsSubtitle,
                      style: const TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
                    ),
                  ],
                ),
              ),
              OutlinedButton(
                onPressed: _addLine,
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: Color(0xFFCBD5E1)),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                ),
                child: Text(
                  '+ ${l.addLineBtn}',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF334155)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (isMobile)
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _lines.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) => _buildMobileLineCard(index),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                const minW = 760.0;
                final tableW = constraints.maxWidth < minW ? minW : constraints.maxWidth;
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: tableW,
                    child: Column(
                      children: [
                        Container(
                          color: const Color(0xFFF8FAFC),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                          child: Row(
                            children: [
                              Expanded(flex: 3, child: Text('${l.category} *', style: _thStyle)),
                              Expanded(flex: 3, child: Text('${l.description} *', style: _thStyle)),
                              Expanded(flex: 2, child: Text(l.costCenter, style: _thStyle)),
                              Expanded(flex: 2, child: Text(l.billableCustomerCol, style: _thStyle)),
                              Expanded(flex: 2, child: Text('${l.netCol} ($_currencyCode) *', textAlign: TextAlign.end, style: _thStyle)),
                              Expanded(flex: 2, child: Text(l.vatCodeCol, style: _thStyle)),
                              const SizedBox(width: 36),
                            ],
                          ),
                        ),
                        const Divider(height: 1, color: Color(0xFFE2E8F0)),
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _lines.length,
                          separatorBuilder: (_, _) => const Divider(height: 1, color: Color(0xFFF1F5F9)),
                          itemBuilder: (context, index) => _buildDesktopLineRow(index),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(l.subtotalNetLabel, style: const TextStyle(fontSize: 13, color: Color(0xFF475569))),
                    ),
                    const SizedBox(width: 12),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerEnd,
                        child: Text('$_currencyCode ${_currencyFormat.format(_subtotal)}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: Text(l.recoverableVatLabel, style: const TextStyle(fontSize: 13, color: Color(0xFF475569))),
                    ),
                    const SizedBox(width: 12),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerEnd,
                        child: Text('$_currencyCode ${_currencyFormat.format(_taxTotal)}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      ),
                    ),
                  ],
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Divider(height: 1, color: Color(0xFFCBD5E1)),
                ),
                Row(
                  children: [
                    Expanded(
                      child: Text(l.grandTotalLabel, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF0F172A))),
                    ),
                    const SizedBox(width: 12),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerEnd,
                        child: Text(
                          '$_currencyCode ${_currencyFormat.format(_grandTotal)}',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFF2563EB)),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopLineRow(int index) {
    final l = context.l10n;
    final line = _lines[index];
    final overLimit = _isLineOverLimit(index);

    return Container(
      color: overLimit ? const Color(0xFFFEF2F2) : Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Category
          Expanded(
            flex: 3,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: Container(
                height: 36,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: _inputBoxDecoration(isError: _touched && line.categoryId == null),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int?>(
                    isExpanded: true,
                    value: _categories.any((c) => c.id == line.categoryId) ? line.categoryId : null,
                    style: const TextStyle(fontSize: 12.5, color: Color(0xFF1E293B)),
                    items: _categories.map((cat) {
                      final limitLabel = cat.limitPerClaim != null
                          ? '$_currencyCode ${_currencyFormat.format(cat.limitPerClaim!)}'
                          : 'No limit';
                      return DropdownMenuItem<int?>(
                        value: cat.id,
                        child: Text('${cat.name} (${l.maxLabel}: $limitLabel)', overflow: TextOverflow.ellipsis),
                      );
                    }).toList(),
                    onChanged: (val) {
                      setState(() {
                        line.categoryId = val;
                        final cat = _findCategory(val);
                        if (cat?.defaultTaxRateId != null) {
                          line.taxRateId = cat!.defaultTaxRateId;
                        }
                      });
                    },
                  ),
                ),
              ),
            ),
          ),
          // Description
          Expanded(
            flex: 3,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: SizedBox(
                height: 36,
                child: TextField(
                  controller: line.descriptionController,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(fontSize: 12.5),
                  decoration: InputDecoration(
                    hintText: l.description,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                  ),
                ),
              ),
            ),
          ),
          // Cost Center
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: Container(
                height: 36,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: _inputBoxDecoration(),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int?>(
                    isExpanded: true,
                    value: _costCenters.any((c) => (c['id'] as num?)?.toInt() == line.costCenterId)
                        ? line.costCenterId
                        : null,
                    style: const TextStyle(fontSize: 12.5, color: Color(0xFF1E293B)),
                    items: [
                      DropdownMenuItem<int?>(value: null, child: Text(context.l10n.noneLabel)),
                      ..._costCenters.map((cc) => DropdownMenuItem<int?>(
                            value: (cc['id'] as num?)?.toInt(),
                            child: Text((cc['name'] as String?) ?? '', overflow: TextOverflow.ellipsis),
                          )),
                    ],
                    onChanged: (val) => setState(() => line.costCenterId = val),
                  ),
                ),
              ),
            ),
          ),
          // Billable Customer
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 36,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: _inputBoxDecoration(),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<int?>(
                        isExpanded: true,
                        value: _customers.any((c) => (c['id'] as num?)?.toInt() == line.customerId)
                            ? line.customerId
                            : null,
                        style: const TextStyle(fontSize: 12.5, color: Color(0xFF1E293B)),
                        items: [
                          DropdownMenuItem<int?>(value: null, child: Text(l.nonBillableLabel)),
                          ..._customers.map((c) => DropdownMenuItem<int?>(
                                value: (c['id'] as num?)?.toInt(),
                                child: Text((c['name'] as String?) ?? '', overflow: TextOverflow.ellipsis),
                              )),
                        ],
                        onChanged: (val) => setState(() {
                          line.customerId = val;
                          if (val == null) line.isBillable = false;
                        }),
                      ),
                    ),
                  ),
                  if (line.customerId != null)
                    Row(
                      children: [
                        Checkbox(
                          value: line.isBillable,
                          onChanged: (v) => setState(() => line.isBillable = v ?? false),
                          visualDensity: VisualDensity.compact,
                        ),
                        Text(l.billableLabel, style: const TextStyle(fontSize: 11)),
                      ],
                    ),
                ],
              ),
            ),
          ),
          // Net Amount
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: SizedBox(
                height: 36,
                child: TextField(
                  controller: line.amountController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  textAlign: TextAlign.end,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                  decoration: InputDecoration(
                    hintText: '0.00',
                    contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(6),
                      borderSide: BorderSide(color: overLimit ? const Color(0xFFDC2626) : const Color(0xFFCBD5E1)),
                    ),
                  ),
                ),
              ),
            ),
          ),
          // VAT Code
          Expanded(
            flex: 2,
            child: Container(
              height: 36,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: _inputBoxDecoration(),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<int?>(
                  isExpanded: true,
                  value: _taxRates.any((t) => (t['id'] as num?)?.toInt() == line.taxRateId)
                      ? line.taxRateId
                      : null,
                  style: const TextStyle(fontSize: 12, color: Color(0xFF1E293B)),
                  items: [
                    DropdownMenuItem<int?>(value: null, child: Text(l.noTaxLabel)),
                    ..._taxRates.map((tr) {
                      final rate = (tr['rate'] as num?)?.toDouble() ?? 0.0;
                      return DropdownMenuItem<int?>(
                        value: (tr['id'] as num?)?.toInt(),
                        child: Text('${tr['code'] ?? ''} (${rate.toStringAsFixed(0)}%)', overflow: TextOverflow.ellipsis),
                      );
                    }),
                  ],
                  onChanged: (val) => setState(() => line.taxRateId = val),
                ),
              ),
            ),
          ),
          SizedBox(
            width: 36,
            child: IconButton(
              onPressed: _lines.length <= 1 ? null : () => _removeLine(index),
              icon: const Text('🗑️', style: TextStyle(fontSize: 14)),
              visualDensity: VisualDensity.compact,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileLineCard(int index) {
    final l = context.l10n;
    final line = _lines[index];
    final overLimit = _isLineOverLimit(index);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: overLimit ? const Color(0xFFFEF2F2) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: overLimit ? const Color(0xFFFCA5A5) : const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('${l.lineLabel} #${index + 1}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF64748B))),
              const Spacer(),
              if (_lines.length > 1)
                IconButton(
                  onPressed: () => _removeLine(index),
                  icon: const Text('🗑️', style: TextStyle(fontSize: 14)),
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
          const SizedBox(height: 6),
          Container(
            height: 38,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: _inputBoxDecoration(),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int?>(
                isExpanded: true,
                value: _categories.any((c) => c.id == line.categoryId) ? line.categoryId : null,
                style: const TextStyle(fontSize: 13, color: Color(0xFF1E293B)),
                items: _categories
                    .map((cat) => DropdownMenuItem<int?>(value: cat.id, child: Text(cat.name, overflow: TextOverflow.ellipsis)))
                    .toList(),
                onChanged: (val) => setState(() => line.categoryId = val),
              ),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: line.descriptionController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontSize: 13),
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.white,
              hintText: '${l.description} *',
              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: line.amountController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  textAlign: TextAlign.end,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: Colors.white,
                    hintText: '${l.netCol} ($_currencyCode) *',
                    contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  height: 40,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: _inputBoxDecoration(),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<int?>(
                      isExpanded: true,
                      value: _taxRates.any((t) => (t['id'] as num?)?.toInt() == line.taxRateId)
                          ? line.taxRateId
                          : null,
                      style: const TextStyle(fontSize: 12.5, color: Color(0xFF1E293B)),
                      items: [
                        DropdownMenuItem<int?>(value: null, child: Text(l.noTaxLabel)),
                        ..._taxRates.map((tr) {
                          final rate = (tr['rate'] as num?)?.toDouble() ?? 0.0;
                          return DropdownMenuItem<int?>(
                            value: (tr['id'] as num?)?.toInt(),
                            child: Text('${tr['code'] ?? ''} (${rate.toStringAsFixed(0)}%)', overflow: TextOverflow.ellipsis),
                          );
                        }),
                      ],
                      onChanged: (val) => setState(() => line.taxRateId = val),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRightColumn() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildReceiptUploadCard(),
        const SizedBox(height: 18),
        _buildApprovalFlowCard(),
        const SizedBox(height: 18),
        _buildJournalPreviewCard(),
      ],
    );
  }

  Widget _buildReceiptUploadCard() {
    final l = context.l10n;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '📎 ${l.receiptUploadTitle}',
            style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: Color(0xFF0F172A)),
          ),
          const SizedBox(height: 4),
          Text(
            l.receiptUploadSubtitle,
            style: const TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFCBD5E1), style: BorderStyle.solid),
            ),
            child: Column(
              children: [
                const Text('📸', style: TextStyle(fontSize: 28)),
                const SizedBox(height: 8),
                Text(
                  l.dragDropReceiptText,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    OutlinedButton(
                      onPressed: _openReceiptModal,
                      style: OutlinedButton.styleFrom(
                        backgroundColor: Colors.white,
                        side: const BorderSide(color: Color(0xFFCBD5E1)),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                      child: Text('📁 ${l.browseFilesBtn}', style: const TextStyle(fontSize: 12.5, color: Color(0xFF334155))),
                    ),
                    OutlinedButton(
                      onPressed: _openReceiptModal,
                      style: OutlinedButton.styleFrom(
                        backgroundColor: Colors.white,
                        side: const BorderSide(color: Color(0xFFCBD5E1)),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                      child: Text('📷 ${l.takePhoto}', style: const TextStyle(fontSize: 12.5, color: Color(0xFF334155))),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (_stagedAttachments.isNotEmpty) ...[
            const SizedBox(height: 12),
            ..._stagedAttachments.asMap().entries.map((e) {
              final att = e.value;
              return Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  children: [
                    const Text('📄', style: TextStyle(fontSize: 16)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(att.fileName, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis),
                          Text('${(att.sizeBytes / 1024).toStringAsFixed(1)} KB', style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => setState(() => _stagedAttachments.removeAt(e.key)),
                      icon: const Icon(Icons.close, size: 16, color: Color(0xFF94A3B8)),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  Widget _buildApprovalFlowCard() {
    final l = context.l10n;
    final requiresFinance = _grandTotal > _financeThreshold;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '🚦 ${l.approvalFlowTitle}',
            style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: Color(0xFF0F172A)),
          ),
          const SizedBox(height: 4),
          Text(
            l.approvalFlowSubtitle,
            style: const TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 16),
          _StepperRow(
            badge: '1',
            circleColor: const Color(0xFF2563EB),
            title: l.lineManagerApprovalTitle,
            subtitle: l.lineManagerApprovalDesc,
          ),
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 14),
            child: Container(
              width: 2,
              height: 18,
              color: requiresFinance ? const Color(0xFF2563EB) : const Color(0xFFE2E8F0),
            ),
          ),
          _StepperRow(
            badge: requiresFinance ? '2' : '—',
            circleColor: requiresFinance ? const Color(0xFFD97706) : const Color(0xFF94A3B8),
            title: l.financeReviewTitle,
            subtitle: requiresFinance ? l.financeRequiredDesc : l.financeNotRequiredDesc,
            subtitleColor: requiresFinance ? const Color(0xFFD97706) : const Color(0xFF64748B),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 14),
            child: Container(width: 2, height: 18, color: const Color(0xFFE2E8F0)),
          ),
          _StepperRow(
            badge: '✓',
            circleColor: const Color(0xFF16A34A),
            title: l.postingSettlementTitle,
            subtitle: _paidBy == 'COMPANY' ? l.postDirectGlDesc : l.batchReimbursementDesc,
          ),
        ],
      ),
    );
  }

  Widget _buildJournalPreviewCard() {
    final l = context.l10n;
    final rows = _journalPreviewLines;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '📖 ${l.journalEntryPreview}',
                style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: Color(0xFF0F172A)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFDCFCE7),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '⚖️ ${l.balanced}',
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF166534)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(l.simulatedGlSubtitle, style: const TextStyle(fontSize: 12.5, color: Color(0xFF64748B))),
          const SizedBox(height: 12),
          if (rows.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                l.enterItemsToPreview,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
              ),
            )
          else
            Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0)))),
                  child: Row(
                    children: [
                      Expanded(flex: 4, child: Text(l.colAccount, style: _thStyle)),
                      Expanded(flex: 2, child: Text(l.debit, textAlign: TextAlign.end, style: _thStyle)),
                      Expanded(flex: 2, child: Text(l.credit, textAlign: TextAlign.end, style: _thStyle)),
                    ],
                  ),
                ),
                ...rows.map(
                  (j) => Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFFF1F5F9)))),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 4,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${j.accountCode} - ${j.accountName}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                              Text(j.description, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)), overflow: TextOverflow.ellipsis),
                            ],
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            j.debit > 0 ? _currencyFormat.format(j.debit) : '',
                            textAlign: TextAlign.end,
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            j.credit > 0 ? _currencyFormat.format(j.credit) : '',
                            textAlign: TextAlign.end,
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  color: const Color(0xFFF8FAFC),
                  child: Row(
                    children: [
                      Expanded(flex: 4, child: Text('${l.total} ($_currencyCode):', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700))),
                      Expanded(flex: 2, child: Text(_currencyFormat.format(_grandTotal), textAlign: TextAlign.end, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700))),
                      Expanded(flex: 2, child: Text(_currencyFormat.format(_grandTotal), textAlign: TextAlign.end, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700))),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  static final BoxDecoration _cardDecoration = BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(10),
    border: Border.all(color: const Color(0xFFE2E8F0)),
    boxShadow: const [BoxShadow(color: Color(0x0D000000), blurRadius: 3, offset: Offset(0, 1))],
  );

  static BoxDecoration _inputBoxDecoration({bool isError = false}) => BoxDecoration(
        color: isError ? const Color(0xFFFFF5F5) : Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: isError ? const Color(0xFFEF4444) : const Color(0xFFCBD5E1)),
      );

  static const TextStyle _thStyle = TextStyle(
    fontSize: 11.5,
    fontWeight: FontWeight.w600,
    color: Color(0xFF64748B),
  );
}

class _SegmentOptionCard extends StatelessWidget {
  final String emoji;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _SegmentOptionCard({
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFEFF6FF) : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? const Color(0xFF2563EB) : const Color(0xFFCBD5E1),
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 20)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: Color(0xFF0F172A)),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FieldWrapper extends StatelessWidget {
  final String label;
  final bool required;
  final Widget child;

  const _FieldWrapper({
    required this.label,
    required this.required,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            text: label,
            children: required
                ? const [TextSpan(text: ' *', style: TextStyle(color: Color(0xFFEF4444)))]
                : const [],
          ),
          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF334155)),
        ),
        const SizedBox(height: 6),
        child,
      ],
    );
  }
}

class _StepperRow extends StatelessWidget {
  final String badge;
  final Color circleColor;
  final String title;
  final String subtitle;
  final Color subtitleColor;

  const _StepperRow({
    required this.badge,
    required this.circleColor,
    required this.title,
    required this.subtitle,
    this.subtitleColor = const Color(0xFF64748B),
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: circleColor, shape: BoxShape.circle),
          child: Text(badge, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Colors.white)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: Color(0xFF0F172A))),
              const SizedBox(height: 2),
              Text(subtitle, style: TextStyle(fontSize: 12, color: subtitleColor)),
            ],
          ),
        ),
      ],
    );
  }
}
