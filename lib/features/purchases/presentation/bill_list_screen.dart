import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/has_permission.dart';
import '../../../shared/widgets/status_chip.dart';
import '../../auth/presentation/providers/auth_provider.dart';
import '../data/models/purchase_models.dart';
import '../data/services/bill_service.dart';
import 'widgets/purchase_service_resolver.dart';

class BillListScreen extends ConsumerStatefulWidget {
  final bool embedded;
  final BillService? billServiceOverride;

  const BillListScreen({
    super.key,
    this.embedded = false,
    this.billServiceOverride,
  });

  @override
  ConsumerState<BillListScreen> createState() => _BillListScreenState();
}

class _BillListScreenState extends ConsumerState<BillListScreen> {
  final TextEditingController _searchController = TextEditingController();
  final NumberFormat _amtFmt = NumberFormat('#,##0.00', 'en_US');

  late final BillService _billService;
  bool _serviceInitialized = false;

  PurchasePage<Bill> _pageData = const PurchasePage(
    content: [],
    page: 0,
    size: 15,
    totalElements: 0,
    totalPages: 0,
  );
  BillSummaryStats _summary = const BillSummaryStats();
  bool _isLoading = true;
  String? _errorMessage;
  int? _approvingBillId;

  String _selectedStatus = '';
  String _fromDate = '';
  String _toDate = '';
  int _currentPage = 0;
  static const int _pageSize = 15;

  static const List<String> _statuses = [
    '',
    'DRAFT',
    'APPROVED',
    'PARTIAL',
    'PAID',
    'OVERDUE',
    'VOID',
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_serviceInitialized) {
      _serviceInitialized = true;
      _billService = resolvePurchaseServices(
        context,
        ref,
        billOverride: widget.billServiceOverride,
      ).bills;
      _loadBills();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadBills() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final page = await _billService.getBills(
        BillQuery(
          page: _currentPage,
          size: _pageSize,
          status: _selectedStatus.isEmpty ? null : _selectedStatus,
          from: _fromDate.isEmpty ? null : _fromDate,
          to: _toDate.isEmpty ? null : _toDate,
          q: _searchController.text,
        ),
      );
      if (!mounted) return;
      setState(() {
        _pageData = page;
        _summary = BillSummaryStats.fromBills(page.content);
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Future<void> _pickDate({required bool isFrom}) async {
    final now = DateTime.now();
    final initial = DateTime.tryParse(isFrom ? _fromDate : _toDate) ?? now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked == null || !mounted) return;
    final iso = DateFormat('yyyy-MM-dd').format(picked);
    setState(() {
      if (isFrom) {
        _fromDate = iso;
      } else {
        _toDate = iso;
      }
      _currentPage = 0;
    });
    _loadBills();
  }

  Future<void> _approveBill(Bill bill) async {
    setState(() => _approvingBillId = bill.id);
    try {
      await _billService.approveBill(bill.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.l10n.billApprovedMsg),
          backgroundColor: AppColors.paid,
          behavior: SnackBarBehavior.floating,
        ),
      );
      _loadBills();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.overdue,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _approvingBillId = null);
    }
  }

  Future<void> _openVoidDialog(Bill bill) async {
    final reasonCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final l = ctx.l10n;
        return AlertDialog(
          title: Text('${l.voidBillLabel}: ${bill.billNo}'),
          content: TextField(
            controller: reasonCtrl,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: l.voidReasonHint,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l.cancel),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.overdue,
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(l.confirm),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    try {
      await _billService.voidBill(bill.id, reason: reasonCtrl.text);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.l10n.billVoidedMsg),
          backgroundColor: AppColors.paid,
          behavior: SnackBarBehavior.floating,
        ),
      );
      _loadBills();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.overdue,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _openBillDetailsSheet(Bill bill) {
    final isMobile = MediaQuery.of(context).size.width < 768;
    final sheet = _BillDetailSheet(
      bill: bill,
      amountFormat: _amtFmt,
      onApprove: () {
        Navigator.of(context).pop();
        _approveBill(bill);
      },
      onVoid: () {
        Navigator.of(context).pop();
        _openVoidDialog(bill);
      },
    );

    if (isMobile) {
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: AppColors.cardBackground,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (_) => sheet,
      );
    } else {
      showDialog<void>(
        context: context,
        builder: (_) => Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620, maxHeight: 720),
            child: sheet,
          ),
        ),
      );
    }
  }

  bool _isOpenDebitNote(Bill bill) {
    final s = bill.status.toUpperCase();
    return bill.docType.toUpperCase() == 'DEBIT_NOTE' &&
        (s == 'APPROVED' || s == 'PARTIAL') &&
        bill.balanceDue > 0;
  }

  String _localizedStatusLabel(AppLocalizations l, String status) {
    switch (status.toUpperCase()) {
      case 'DRAFT':
        return l.statusDraft;
      case 'APPROVED':
        return l.statusApproved;
      case 'PARTIAL':
        return l.statusPartial;
      case 'PAID':
        return l.statusPaid;
      case 'OVERDUE':
        return l.statusOverdue;
      case 'VOID':
        return l.statusVoid;
      default:
        return status;
    }
  }

  Future<void> _openRefundModal(Bill dn) async {
    final l = context.l10n;
    List<Map<String, dynamic>> bankAccounts = const [];
    try {
      bankAccounts = await _billService.getBankAccounts();
    } catch (_) {}
    if (!mounted) return;

    int? bankAccountId = bankAccounts.isNotEmpty
        ? (bankAccounts.first['id'] as num?)?.toInt()
        : null;
    var refundDate = DateTime.now().toIso8601String().substring(0, 10);
    final amountCtrl = TextEditingController(
      text: dn.balanceDue.toStringAsFixed(2),
    );
    var paymentMethod = 'BANK_TRANSFER';
    final refCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    var submitting = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (c, setSt) => Padding(
          padding: EdgeInsetsDirectional.only(
            start: 16,
            end: 16,
            top: 16,
            bottom: MediaQuery.of(c).viewInsets.bottom + 16,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${l.refundDebitNoteTitle} — ${dn.billNo}',
                  style: const TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int?>(
                  initialValue: bankAccountId,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: '${l.bankAccount} *',
                    border: const OutlineInputBorder(),
                  ),
                  items: bankAccounts
                      .map(
                        (b) => DropdownMenuItem<int?>(
                          value: (b['id'] as num?)?.toInt(),
                          child: Text(
                            '${b['name'] ?? ''} (${b['currencyCode'] ?? ''})',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setSt(() => bankAccountId = v),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: () async {
                          final initial =
                              DateTime.tryParse(refundDate) ?? DateTime.now();
                          final picked = await showDatePicker(
                            context: c,
                            initialDate: initial,
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2100),
                          );
                          if (picked != null) {
                            setSt(
                              () => refundDate =
                                  DateFormat('yyyy-MM-dd').format(picked),
                            );
                          }
                        },
                        child: InputDecorator(
                          decoration: InputDecoration(
                            labelText: '${l.refundDateLabel} *',
                            border: const OutlineInputBorder(),
                          ),
                          child: Text(refundDate),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: amountCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: '${l.refundAmountLabel} *',
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: paymentMethod,
                  decoration: InputDecoration(
                    labelText: '${l.paymentMethod} *',
                    border: const OutlineInputBorder(),
                  ),
                  items: const ['BANK_TRANSFER', 'CASH', 'CARD', 'CHEQUE']
                      .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setSt(() => paymentMethod = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: refCtrl,
                  decoration: InputDecoration(
                    labelText: l.reference,
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: notesCtrl,
                  decoration: InputDecoration(
                    labelText: l.notes,
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: submitting || bankAccountId == null
                      ? null
                      : () async {
                          final amt =
                              double.tryParse(amountCtrl.text.trim()) ?? 0;
                          if (amt <= 0) return;
                          setSt(() => submitting = true);
                          try {
                            final updated = await _billService.refundDebitNote(
                              dn.id,
                              bankAccountId: bankAccountId!,
                              refundDate: refundDate,
                              amount: amt,
                              paymentMethod: paymentMethod,
                              reference: refCtrl.text,
                              notes: notesCtrl.text,
                            );
                            if (ctx.mounted) Navigator.of(ctx).pop();
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  l.refundRecordedMsg(
                                    amt.toStringAsFixed(2),
                                    updated.currencyCode,
                                    updated.billNo,
                                  ),
                                ),
                                backgroundColor: AppColors.paid,
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                            await _loadBills();
                          } catch (e) {
                            setSt(() => submitting = false);
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  e.toString().replaceFirst('Exception: ', ''),
                                ),
                                backgroundColor: AppColors.overdue,
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          }
                        },
                  child: Text(submitting ? l.loading : l.refundLabel),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    try {
      ref.watch(localeNotifierProvider);
    } catch (_) {}
    String baseCurrency = 'AED';
    try {
      final c = ref.watch(authNotifierProvider).user?.company.currency;
      if (c != null && c.isNotEmpty) baseCurrency = c;
    } catch (_) {}

    final l = context.l10n;
    final isMobile = MediaQuery.of(context).size.width < 768;

    return RefreshIndicator(
      onRefresh: _loadBills,
      child: ListView(
        padding: EdgeInsetsDirectional.symmetric(
          horizontal: widget.embedded ? 0 : (isMobile ? 16 : 24),
          vertical: widget.embedded ? 4 : (isMobile ? 16 : 24),
        ),
        children: [
          if (!widget.embedded) ...[
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l.vendorBills,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l.purchasesSubtitle,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                HasPermission(
                  permission: 'BILL_CREATE',
                  child: ElevatedButton.icon(
                    onPressed: () => context.go(AppRoutes.purchasesBillsNew),
                    icon: const Icon(Icons.add, size: 17),
                    label: Text(l.newBillTitle),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],

          // KPI Summary Cards
          LayoutBuilder(
            builder: (context, constraints) {
              final cols = constraints.maxWidth >= 900 ? 4 : 2;
              const spacing = 10.0;
              final cardWidth =
                  (constraints.maxWidth - (spacing * (cols - 1))) / cols;
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  _kpiCard(
                    width: cardWidth,
                    emoji: '📝',
                    iconBg: const Color(0xFFF1F5F9),
                    label: l.draftBills,
                    value: '${_summary.draftCount}',
                    subtext: l.awaitingApprovalSub,
                    color: AppColors.draft,
                  ),
                  _kpiCard(
                    width: cardWidth,
                    emoji: '⏳',
                    iconBg: const Color(0xFFEFF6FF),
                    label: l.unpaidPayables,
                    value: '${_amtFmt.format(_summary.unpaidTotal)} $baseCurrency',
                    subtext: l.openVendorBalancesSub,
                    color: AppColors.sent,
                  ),
                  _kpiCard(
                    width: cardWidth,
                    emoji: '⚠️',
                    iconBg: const Color(0xFFFEF2F2),
                    label: l.overdueBills,
                    value: '${_amtFmt.format(_summary.overdueTotal)} $baseCurrency',
                    subtext: l.pastDueTermsSub,
                    color: AppColors.overdue,
                  ),
                  _kpiCard(
                    width: cardWidth,
                    emoji: '💳',
                    iconBg: const Color(0xFFECFDF5),
                    label: l.paidThisMonth,
                    value: '${_amtFmt.format(_summary.paidThisMonthTotal)} $baseCurrency',
                    subtext: l.monthlyDisbursementsSub,
                    color: AppColors.paid,
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 14),

          // Search + Status Chips + Date Filters
          Card(
            child: Padding(
              padding: const EdgeInsetsDirectional.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) {
                      setState(() => _currentPage = 0);
                      _loadBills();
                    },
                    decoration: InputDecoration(
                      hintText: l.search,
                      prefixIcon: const Icon(Icons.search_rounded, size: 18),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _currentPage = 0);
                                _loadBills();
                              },
                              icon: const Icon(Icons.close_rounded, size: 17),
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _statuses.map((st) {
                        final selected = _selectedStatus == st;
                        return Padding(
                          padding: const EdgeInsetsDirectional.only(end: 6),
                          child: FilterChip(
                            selected: selected,
                            label: Text(
                              st.isEmpty ? l.all : _localizedStatusLabel(l, st),
                            ),
                            onSelected: (_) {
                              setState(() {
                                _selectedStatus = st;
                                _currentPage = 0;
                              });
                              _loadBills();
                            },
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.spaceBetween,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () => _pickDate(isFrom: true),
                            icon: const Icon(Icons.calendar_today, size: 14),
                            label: Text(
                              _fromDate.isEmpty ? l.billDate : _fromDate,
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => _pickDate(isFrom: false),
                            icon: const Icon(Icons.event_outlined, size: 14),
                            label: Text(_toDate.isEmpty ? l.dueDate : _toDate),
                          ),
                          if (_fromDate.isNotEmpty ||
                              _toDate.isNotEmpty ||
                              _selectedStatus.isNotEmpty ||
                              _searchController.text.isNotEmpty)
                            TextButton(
                              onPressed: () {
                                _searchController.clear();
                                setState(() {
                                  _selectedStatus = '';
                                  _fromDate = '';
                                  _toDate = '';
                                  _currentPage = 0;
                                });
                                _loadBills();
                              },
                              child: Text(l.reset),
                            ),
                        ],
                      ),
                      if (widget.embedded)
                        HasPermission(
                          permission: 'BILL_CREATE',
                          child: ElevatedButton.icon(
                            onPressed: () =>
                                context.go(AppRoutes.purchasesBillsNew),
                            icon: const Icon(Icons.add, size: 17),
                            label: Text(l.newBillTitle),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(40),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_errorMessage != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      color: AppColors.error,
                      size: 36,
                    ),
                    const SizedBox(height: 10),
                    Text(_errorMessage!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: _loadBills,
                      icon: const Icon(Icons.refresh, size: 16),
                      label: Text(l.retryLabel),
                    ),
                  ],
                ),
              ),
            )
          else if (_pageData.content.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  children: [
                    const Icon(
                      Icons.receipt_long_outlined,
                      size: 42,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      l.noBillsFound,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    HasPermission(
                      permission: 'BILL_CREATE',
                      child: ElevatedButton.icon(
                        onPressed: () =>
                            context.go(AppRoutes.purchasesBillsNew),
                        icon: const Icon(Icons.add, size: 17),
                        label: Text(l.newBillTitle),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else ...[
            for (final bill in _pageData.content)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: InkWell(
                    onTap: () => _openBillDetailsSheet(bill),
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsetsDirectional.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Wrap(
                                  spacing: 8,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(
                                      bill.billNo.isNotEmpty
                                          ? bill.billNo
                                          : 'DRAFT',
                                      style: const TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.draftBg,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        bill.docType == 'DEBIT_NOTE'
                                            ? l.debitNoteLabel
                                            : l.typeBill,
                                        style: const TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              StatusChip.fromStatusString(bill.status),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            bill.vendorName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 12,
                            runSpacing: 4,
                            children: [
                              if (bill.vendorInvoiceNo != null &&
                                  bill.vendorInvoiceNo!.isNotEmpty)
                                Text(
                                  '${l.vendorInvNoLabel}: ${bill.vendorInvoiceNo}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              Text(
                                '${l.billDate}: ${bill.billDate}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              Text(
                                '${l.dueDate}: ${bill.dueDate}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: bill.isOverdue()
                                      ? AppColors.overdue
                                      : AppColors.textSecondary,
                                  fontWeight: bill.isOverdue()
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          const Divider(height: 1),
                          const SizedBox(height: 10),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      l.total,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment:
                                          AlignmentDirectional.centerStart,
                                      child: Text(
                                        '${_amtFmt.format(bill.total)} ${bill.currencyCode}',
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          fontFeatures: [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Text(
                                      l.amountPaidCol,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: AlignmentDirectional.center,
                                      child: Text(
                                        _amtFmt.format(bill.amountPaid),
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.paid,
                                          fontFeatures: [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      l.balanceDue,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: AlignmentDirectional.centerEnd,
                                      child: Text(
                                        '${_amtFmt.format(bill.balanceDue)} ${bill.currencyCode}',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: bill.balanceDue > 0
                                              ? AppColors.overdue
                                              : AppColors.paid,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              alignment: WrapAlignment.end,
                              children: [
                                OutlinedButton(
                                  onPressed: () => _openBillDetailsSheet(bill),
                                  child: Text(l.view),
                                ),
                                if (bill.status == 'DRAFT')
                                  HasPermission(
                                    permission: 'BILL_APPROVE',
                                    child: ElevatedButton(
                                      onPressed: _approvingBillId == bill.id
                                          ? null
                                          : () => _approveBill(bill),
                                      child: Text(
                                        _approvingBillId == bill.id
                                            ? l.loading
                                            : l.approve,
                                      ),
                                    ),
                                  ),
                                if (_isOpenDebitNote(bill))
                                  HasPermission(
                                    permission: 'BILL_APPROVE',
                                    child: ElevatedButton(
                                      onPressed: () => _openRefundModal(bill),
                                      child: Text(l.refundLabel),
                                    ),
                                  ),
                                if (bill.docType.toUpperCase() == 'BILL' &&
                                    bill.status != 'DRAFT' &&
                                    bill.status != 'VOID')
                                  HasPermission(
                                    permission: 'BILL_CREATE',
                                    child: OutlinedButton(
                                      onPressed: () => context.go(
                                        '${AppRoutes.purchasesBillsNew}?debitNoteFor=${bill.id}',
                                      ),
                                      child: Text(l.returnDnBtn),
                                    ),
                                  ),
                                if (bill.status != 'VOID')
                                  HasPermission(
                                    permission: 'BILL_VOID',
                                    child: OutlinedButton(
                                      onPressed: () => _openVoidDialog(bill),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: AppColors.overdue,
                                      ),
                                      child: Text(l.voidBillLabel),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

            if (_pageData.totalPages > 1)
              Padding(
                padding: const EdgeInsets.only(top: 6, bottom: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    OutlinedButton(
                      onPressed: _pageData.page > 0
                          ? () {
                              setState(() => _currentPage--);
                              _loadBills();
                            }
                          : null,
                      child: Text(l.back),
                    ),
                    Text(
                      '${_pageData.page + 1} / ${_pageData.totalPages}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    OutlinedButton(
                      onPressed: _pageData.page < _pageData.totalPages - 1
                          ? () {
                              setState(() => _currentPage++);
                              _loadBills();
                            }
                          : null,
                      child: Text(l.next),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _kpiCard({
    required double width,
    required String emoji,
    required Color iconBg,
    required String label,
    required String value,
    required String subtext,
    required Color color,
  }) {
    return SizedBox(
      width: width,
      child: Card(
        child: Padding(
          padding: const EdgeInsetsDirectional.all(12),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                alignment: Alignment.center,
                child: Text(emoji, style: const TextStyle(fontSize: 17)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        value,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: color,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtext,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: AppColors.textSecondary,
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
}

class _BillDetailSheet extends StatelessWidget {
  final Bill bill;
  final NumberFormat amountFormat;
  final VoidCallback onApprove;
  final VoidCallback onVoid;

  const _BillDetailSheet({
    required this.bill,
    required this.amountFormat,
    required this.onApprove,
    required this.onVoid,
  });

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(20, 14, 12, 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          bill.billNo.isNotEmpty ? bill.billNo : 'DRAFT',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        StatusChip.fromStatusString(bill.status),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      bill.vendorName,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsetsDirectional.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsetsDirectional.all(12),
                    child: Column(
                      children: [
                        _row(l.billDate, bill.billDate),
                        const SizedBox(height: 6),
                        _row(l.dueDate, bill.dueDate),
                        if (bill.vendorInvoiceNo != null &&
                            bill.vendorInvoiceNo!.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          _row(l.vendorInvNoLabel, bill.vendorInvoiceNo!),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  l.lineItems,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                for (final line in bill.lines)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Card(
                      child: ListTile(
                        title: Text(
                          line.description,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          '${line.quantity} × ${amountFormat.format(line.unitPrice)} (+${amountFormat.format(line.taxAmount)} VAT)',
                          style: const TextStyle(fontSize: 12),
                        ),
                        trailing: Text(
                          '${amountFormat.format(line.lineTotal)} ${bill.currencyCode}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                Card(
                  child: Padding(
                    padding: const EdgeInsetsDirectional.all(12),
                    child: Column(
                      children: [
                        _row(
                          l.subtotal,
                          '${amountFormat.format(bill.subtotal)} ${bill.currencyCode}',
                        ),
                        const SizedBox(height: 6),
                        _row(
                          l.vat,
                          '${amountFormat.format(bill.taxTotal)} ${bill.currencyCode}',
                        ),
                        const Divider(height: 16),
                        _row(
                          l.total,
                          '${amountFormat.format(bill.total)} ${bill.currencyCode}',
                          bold: true,
                        ),
                        const SizedBox(height: 6),
                        _row(
                          l.paidAmount,
                          '${amountFormat.format(bill.amountPaid)} ${bill.currencyCode}',
                          valueColor: AppColors.paid,
                        ),
                        const SizedBox(height: 6),
                        _row(
                          l.balanceDue,
                          '${amountFormat.format(bill.balanceDue)} ${bill.currencyCode}',
                          bold: true,
                          valueColor: AppColors.overdue,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsetsDirectional.all(14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (bill.status == 'DRAFT')
                HasPermission(
                  permission: 'BILL_APPROVE',
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ElevatedButton(
                      onPressed: onApprove,
                      child: Text(l.postAndApproveBill),
                    ),
                  ),
                ),
              if (bill.status != 'VOID')
                HasPermission(
                  permission: 'BILL_VOID',
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: OutlinedButton(
                      onPressed: onVoid,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.overdue,
                      ),
                      child: Text(l.voidBillLabel),
                    ),
                  ),
                ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(l.close),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _row(
    String label,
    String value, {
    bool bold = false,
    Color? valueColor,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: AppColors.textSecondary),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
              color: valueColor ?? AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
