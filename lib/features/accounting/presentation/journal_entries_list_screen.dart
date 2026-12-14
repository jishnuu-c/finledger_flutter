import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/has_permission.dart';
import '../data/models/journal_entry_model.dart';
import '../data/services/accounting_api_error.dart';
import '../data/services/accounting_service.dart';
import 'widgets/accounting_service_resolver.dart';

class JournalEntriesListScreen extends ConsumerStatefulWidget {
  final bool embedded;
  final AccountingService? accountingServiceOverride;
  final Set<String>? grantedPermissionsOverride;

  const JournalEntriesListScreen({
    super.key,
    this.embedded = false,
    this.accountingServiceOverride,
    this.grantedPermissionsOverride,
  });

  @override
  ConsumerState<JournalEntriesListScreen> createState() =>
      _JournalEntriesListScreenState();
}

class _JournalEntriesListScreenState
    extends ConsumerState<JournalEntriesListScreen> {
  final NumberFormat _amtFmt = NumberFormat('#,##0.00', 'en_US');

  // Exact Angular palette tokens
  static const Color _titleColor = Color(0xFF0F172A);
  static const Color _subtitleColor = Color(0xFF64748B);
  static const Color _primaryBlue = Color(0xFF2563EB);
  static const Color _darkSlate = Color(0xFF0F172A);
  static const Color _borderColor = Color(0xFFE2E8F0);
  static const Color _inputBorder = Color(0xFFCBD5E1);
  static const Color _labelColor = Color(0xFF475569);
  static const Color _tableHeaderBg = Color(0xFFF8FAFC);
  static const Color _rowDivider = Color(0xFFF1F5F9);
  static const Color _successGreen = Color(0xFF16A34A);
  static const Color _dangerRed = Color(0xFFDC2626);

  late final AccountingService _accountingService;
  bool _serviceInitialized = false;

  AccountingPage<JournalEntry> _pageData = const AccountingPage(
    content: [],
    page: 0,
    size: 15,
    totalElements: 0,
    totalPages: 0,
  );
  bool _isLoading = true;
  String? _errorMessage;
  int? _postingId;

  String _selectedStatus = '';
  String _selectedSourceType = '';
  String _fromDate = '';
  String _toDate = '';
  int _currentPage = 0;
  static const int _pageSize = 15;

  static const List<String> _statuses = ['', 'DRAFT', 'POSTED', 'VOID'];
  static const List<String> _sourceTypes = [
    '',
    'MANUAL',
    'INVOICE',
    'BILL',
    'RECEIPT',
    'PAYMENT',
    'CREDIT_NOTE',
    'EXPENSE',
    'REIMBURSEMENT',
    'STOCK_ADJUSTMENT',
    'STOCK_TRANSFER',
    'OPENING',
    'CLOSING',
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_serviceInitialized) {
      _serviceInitialized = true;
      _accountingService = resolveAccountingService(
        context,
        ref,
        override: widget.accountingServiceOverride,
      );
      _loadEntries();
    }
  }

  Future<void> _loadEntries() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final res = await _accountingService.getJournalEntriesPage(
        page: _currentPage,
        size: _pageSize,
        from: _fromDate.isEmpty ? null : _fromDate,
        to: _toDate.isEmpty ? null : _toDate,
        status: _selectedStatus.isEmpty ? null : _selectedStatus,
        sourceType: _selectedSourceType.isEmpty ? null : _selectedSourceType,
      );
      if (!mounted) return;
      setState(() {
        _pageData = res;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = extractAccountingApiError(e);
      });
    }
  }

  Future<void> _pickDate({required bool isFrom}) async {
    final current = isFrom ? _fromDate : _toDate;
    final initial = DateTime.tryParse(current) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) return;
    final iso = picked.toIso8601String().substring(0, 10);
    setState(() {
      if (isFrom) {
        _fromDate = iso;
      } else {
        _toDate = iso;
      }
    });
  }

  void _applyFilters() {
    setState(() => _currentPage = 0);
    _loadEntries();
  }

  void _resetFilters() {
    setState(() {
      _selectedStatus = '';
      _selectedSourceType = '';
      _fromDate = '';
      _toDate = '';
      _currentPage = 0;
    });
    _loadEntries();
  }

  void _goToPage(int page) {
    if (page >= 0 && page < _pageData.totalPages) {
      setState(() => _currentPage = page);
      _loadEntries();
    }
  }

  Future<void> _confirmAndPostDraft(
    JournalEntry entry, {
    bool closeModalOnSuccess = false,
  }) async {
    final l = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        title: Text(l.postThisEntryLabel),
        content: Text(l.confirmPostJournalMsg(entry.entryNo)),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF334155),
              side: const BorderSide(color: _inputBorder),
            ),
            child: Text(l.cancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: _successGreen,
              foregroundColor: Colors.white,
            ),
            child: Text(l.postBtn),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _postingId = entry.id);
    try {
      await _accountingService.postJournalEntryById(entry.id);
      if (!mounted) return;
      setState(() => _postingId = null);
      if (closeModalOnSuccess && Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l.journalEntryPostedMsg(entry.entryNo)),
          backgroundColor: _successGreen,
        ),
      );
      await _loadEntries();
    } catch (e) {
      if (!mounted) return;
      setState(() => _postingId = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(extractAccountingApiError(e)),
          backgroundColor: _dangerRed,
        ),
      );
    }
  }

  Future<void> _openReversalModal(
    JournalEntry entry, {
    bool closeDetailOnSuccess = false,
  }) async {
    final l = context.l10n;
    final reasonCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        backgroundColor: Colors.white,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(20, 16, 12, 14),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${l.reverseJournalTitle} ${entry.entryNo}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: _titleColor,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(false),
                      icon: const Icon(
                        Icons.close,
                        color: Color(0xFF94A3B8),
                        size: 20,
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: _borderColor),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      TextSpan(
                        style: const TextStyle(
                          fontSize: 14,
                          color: Color(0xFF1E293B),
                          height: 1.45,
                        ),
                        children: [
                          TextSpan(text: '${l.reversalWarningMsg} ('),
                          TextSpan(
                            text: entry.entryNo,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const TextSpan(text: ')'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      l.reversalReasonLabel.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: _labelColor,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: reasonCtrl,
                      decoration: InputDecoration(
                        hintText: l.reversalReasonPlaceholder,
                        hintStyle: const TextStyle(
                          fontSize: 13.5,
                          color: Color(0xFF94A3B8),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(6),
                          borderSide: const BorderSide(color: _inputBorder),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(6),
                          borderSide: const BorderSide(color: _inputBorder),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(6),
                          borderSide: const BorderSide(color: _primaryBlue),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 14,
                ),
                decoration: const BoxDecoration(
                  color: _tableHeaderBg,
                  border: Border(top: BorderSide(color: _borderColor)),
                  borderRadius: BorderRadius.vertical(
                    bottom: Radius.circular(8),
                  ),
                ),
                child: Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  alignment: WrapAlignment.end,
                  children: [
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _dangerRed,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      onPressed: () => Navigator.of(ctx).pop(true),
                      child: Text(l.confirmReversalBtn),
                    ),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFF334155),
                        side: const BorderSide(color: _inputBorder),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      onPressed: () => Navigator.of(ctx).pop(false),
                      child: Text(l.cancel),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    final reason = reasonCtrl.text.trim();
    reasonCtrl.dispose();

    if (confirmed != true || !mounted) return;
    try {
      final rev = await _accountingService.reverseJournalEntry(
        entry.id,
        reason: reason.isEmpty ? null : reason,
      );
      if (!mounted) return;
      if (closeDetailOnSuccess && Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l.journalEntryReversedMsg(rev.entryNo)),
          backgroundColor: _successGreen,
        ),
      );
      await _loadEntries();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(extractAccountingApiError(e)),
          backgroundColor: _dangerRed,
        ),
      );
    }
  }

  Future<void> _openDetailSheet(JournalEntry entry) async {
    JournalEntry detailed = entry;
    try {
      detailed = await _accountingService.getJournalEntryById(entry.id);
    } catch (_) {}

    if (!mounted) return;
    final isMobile = MediaQuery.of(context).size.width < 768;
    final sheet = _JournalDetailSheet(
      entry: detailed,
      amtFmt: _amtFmt,
      sourceLabel: _sourceTypeLabel(context, detailed.sourceType),
      grantedPermissionsOverride: widget.grantedPermissionsOverride,
      onEdit: () {
        Navigator.of(context).pop();
        context.go('/accounting/journals/${detailed.id}/edit');
      },
      onPost: () => _confirmAndPostDraft(detailed, closeModalOnSuccess: true),
      onReverse: () =>
          _openReversalModal(detailed, closeDetailOnSuccess: true),
    );

    if (isMobile) {
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        builder: (_) => FractionallySizedBox(heightFactor: 0.85, child: sheet),
      );
    } else {
      showDialog<void>(
        context: context,
        builder: (_) => Dialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 880, maxHeight: 740),
            child: sheet,
          ),
        ),
      );
    }
  }

  String _statusLabel(BuildContext context, String st) {
    final l = context.l10n;
    switch (st.toUpperCase()) {
      case '':
        return l.allStatuses;
      case 'DRAFT':
        return l.statusDraft;
      case 'POSTED':
        return l.statusPosted;
      case 'VOID':
        return l.statusVoid;
      default:
        return st;
    }
  }

  String _sourceTypeLabel(BuildContext context, String src) {
    final l = context.l10n;
    switch (src.toUpperCase()) {
      case '':
        return l.allSourcesLabel;
      case 'MANUAL':
        return l.sourceTypeManual;
      case 'INVOICE':
        return l.sourceTypeInvoice;
      case 'BILL':
        return l.sourceTypeBill;
      case 'RECEIPT':
        return l.sourceTypeReceipt;
      case 'PAYMENT':
        return l.sourceTypePayment;
      case 'CREDIT_NOTE':
        return l.sourceTypeCreditNote;
      case 'EXPENSE':
        return l.sourceTypeExpense;
      case 'REIMBURSEMENT':
        return l.sourceTypeReimbursement;
      case 'STOCK_ADJUSTMENT':
        return l.sourceTypeStockAdjustment;
      case 'STOCK_TRANSFER':
        return l.sourceTypeStockTransfer;
      case 'OPENING':
        return l.sourceTypeOpening;
      case 'CLOSING':
        return l.sourceTypeClosing;
      default:
        return src;
    }
  }

  String _formatDateInput(String iso) {
    if (iso.isEmpty) return 'dd - mm - yyyy';
    final parts = iso.split('-');
    if (parts.length == 3) {
      return '${parts[2]} - ${parts[1]} - ${parts[0]}';
    }
    return iso;
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 768;

    return RefreshIndicator(
      onRefresh: _loadEntries,
      child: ListView(
        padding: EdgeInsetsDirectional.symmetric(
          horizontal: widget.embedded ? 0 : (isMobile ? 16 : 24),
          vertical: widget.embedded ? 4 : (isMobile ? 16 : 24),
        ),
        children: [
          if (!widget.embedded) ...[
            _buildHeader(context, isMobile),
            const SizedBox(height: 20),
          ],
          _buildFilterCard(context, isMobile),
          const SizedBox(height: 20),
          _buildTableCard(context, isMobile),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, bool isMobile) {
    final l = context.l10n;
    final titleBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l.journalEntries,
          style: TextStyle(
            fontSize: isMobile ? 22 : 28,
            fontWeight: FontWeight.w700,
            color: _titleColor,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          l.journalsSubtitle,
          style: const TextStyle(
            fontSize: 14,
            color: _subtitleColor,
          ),
        ),
      ],
    );

    final newBtn = HasPermission(
      permission: 'JOURNAL_CREATE',
      grantedPermissionsOverride: widget.grantedPermissionsOverride,
      child: SizedBox(
        width: isMobile ? double.infinity : null,
        child: ElevatedButton.icon(
          onPressed: () => context.go(AppRoutes.accountingJournalsNew),
          style: ElevatedButton.styleFrom(
            backgroundColor: _primaryBlue,
            foregroundColor: Colors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(6),
            ),
            textStyle: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
          icon: const Icon(Icons.add, size: 17),
          label: Text(l.newJournalEntry),
        ),
      ),
    );

    if (isMobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          titleBlock,
          const SizedBox(height: 12),
          newBtn,
        ],
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(child: titleBlock),
        const SizedBox(width: 16),
        newBtn,
      ],
    );
  }

  Widget _buildFilterCard(BuildContext context, bool isMobile) {
    final l = context.l10n;

    final fromField = _FilterField(
      label: l.fromDateLabel,
      child: _DatePickerBox(
        valueText: _formatDateInput(_fromDate),
        hasValue: _fromDate.isNotEmpty,
        onTap: () => _pickDate(isFrom: true),
        onClear: _fromDate.isNotEmpty
            ? () => setState(() => _fromDate = '')
            : null,
      ),
    );

    final toField = _FilterField(
      label: l.toDateLabel,
      child: _DatePickerBox(
        valueText: _formatDateInput(_toDate),
        hasValue: _toDate.isNotEmpty,
        onTap: () => _pickDate(isFrom: false),
        onClear:
            _toDate.isNotEmpty ? () => setState(() => _toDate = '') : null,
      ),
    );

    final statusField = _FilterField(
      label: l.status,
      child: DropdownButtonFormField<String>(
        key: ValueKey('je_status_$_selectedStatus'),
        initialValue: _selectedStatus,
        isExpanded: true,
        style: const TextStyle(fontSize: 14, color: Color(0xFF1E293B)),
        decoration: InputDecoration(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 9,
          ),
          isDense: true,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide: const BorderSide(color: _inputBorder),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide: const BorderSide(color: _inputBorder),
          ),
        ),
        items: _statuses
            .map(
              (s) => DropdownMenuItem<String>(
                value: s,
                child: Text(
                  _statusLabel(context, s),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            )
            .toList(),
        onChanged: (val) {
          if (val != null) setState(() => _selectedStatus = val);
        },
      ),
    );

    final sourceField = _FilterField(
      label: l.sourceLabel,
      child: DropdownButtonFormField<String>(
        key: ValueKey('je_src_$_selectedSourceType'),
        initialValue: _selectedSourceType,
        isExpanded: true,
        style: const TextStyle(fontSize: 14, color: Color(0xFF1E293B)),
        decoration: InputDecoration(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 9,
          ),
          isDense: true,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide: const BorderSide(color: _inputBorder),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide: const BorderSide(color: _inputBorder),
          ),
        ),
        items: _sourceTypes
            .map(
              (s) => DropdownMenuItem<String>(
                value: s,
                child: Text(
                  _sourceTypeLabel(context, s),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            )
            .toList(),
        onChanged: (val) {
          if (val != null) setState(() => _selectedSourceType = val);
        },
      ),
    );

    final filterBtn = ElevatedButton(
      onPressed: _applyFilters,
      style: ElevatedButton.styleFrom(
        backgroundColor: _darkSlate,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
      ),
      child: Text(l.filter),
    );

    final resetBtn = OutlinedButton(
      onPressed: _resetFilters,
      style: OutlinedButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF334155),
        side: const BorderSide(color: _inputBorder),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
      ),
      child: Text(l.reset),
    );

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      child: isMobile
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(child: fromField),
                    const SizedBox(width: 10),
                    Expanded(child: toField),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(flex: 2, child: statusField),
                    const SizedBox(width: 10),
                    Expanded(flex: 3, child: sourceField),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: filterBtn),
                    const SizedBox(width: 8),
                    Expanded(child: resetBtn),
                  ],
                ),
              ],
            )
          : Wrap(
              spacing: 14,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.end,
              children: [
                SizedBox(width: 155, child: fromField),
                SizedBox(width: 155, child: toField),
                SizedBox(width: 140, child: statusField),
                SizedBox(width: 200, child: sourceField),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    filterBtn,
                    const SizedBox(width: 8),
                    resetBtn,
                  ],
                ),
              ],
            ),
    );
  }

  Widget _buildTableCard(BuildContext context, bool isMobile) {
    final l = context.l10n;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: _isLoading
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(
                    width: 28,
                    height: 28,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: _primaryBlue,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l.loading,
                    style: const TextStyle(color: _subtitleColor, fontSize: 14),
                  ),
                ],
              ),
            )
          : _errorMessage != null
              ? Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.error_outline,
                        size: 36,
                        color: _dangerRed,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _errorMessage!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: _subtitleColor),
                      ),
                      const SizedBox(height: 14),
                      OutlinedButton.icon(
                        onPressed: _loadEntries,
                        icon: const Icon(Icons.refresh, size: 17),
                        label: Text(l.retryLabel),
                      ),
                    ],
                  ),
                )
              : _pageData.content.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 48,
                        horizontal: 24,
                      ),
                      child: Center(
                        child: Text(
                          l.noJournalsFound,
                          style: const TextStyle(
                            fontSize: 14,
                            color: _subtitleColor,
                          ),
                        ),
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (isMobile)
                          _buildMobileList(context)
                        else
                          _buildDesktopTable(context),
                        _buildPaginationFooter(context),
                      ],
                    ),
    );
  }

  Widget _buildDesktopTable(BuildContext context) {
    final l = context.l10n;
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: constraints.maxWidth),
            child: DataTable(
              headingRowColor: WidgetStateProperty.all(_tableHeaderBg),
              headingRowHeight: 44,
              dataRowMinHeight: 48,
              dataRowMaxHeight: 56,
              horizontalMargin: 16,
              columnSpacing: 20,
              dividerThickness: 1,
              border: const TableBorder(
                horizontalInside: BorderSide(color: _rowDivider),
              ),
              columns: [
                DataColumn(
                  label: Text(
                    l.voucherNumberCol,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: _labelColor,
                      fontSize: 13.5,
                    ),
                  ),
                ),
                DataColumn(
                  label: Text(
                    l.date,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: _labelColor,
                      fontSize: 13.5,
                    ),
                  ),
                ),
                DataColumn(
                  label: Text(
                    l.reference,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: _labelColor,
                      fontSize: 13.5,
                    ),
                  ),
                ),
                DataColumn(
                  label: Text(
                    l.type,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: _labelColor,
                      fontSize: 13.5,
                    ),
                  ),
                ),
                DataColumn(
                  label: Text(
                    l.currency,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: _labelColor,
                      fontSize: 13.5,
                    ),
                  ),
                ),
                DataColumn(
                  numeric: true,
                  label: Text(
                    l.totalDebitLabel,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: _labelColor,
                      fontSize: 13.5,
                    ),
                  ),
                ),
                DataColumn(
                  numeric: true,
                  label: Text(
                    l.totalCreditLabel,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: _labelColor,
                      fontSize: 13.5,
                    ),
                  ),
                ),
                DataColumn(
                  label: Text(
                    l.status,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: _labelColor,
                      fontSize: 13.5,
                    ),
                  ),
                ),
                DataColumn(
                  label: Center(
                    child: Text(
                      l.actions,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: _labelColor,
                        fontSize: 13.5,
                      ),
                    ),
                  ),
                ),
              ],
              rows: _pageData.content.map((j) {
                final isDraft = j.status.toUpperCase() == 'DRAFT';
                final isPosted = j.status.toUpperCase() == 'POSTED';
                return DataRow(
                  cells: [
                    DataCell(
                      InkWell(
                        onTap: () => _openDetailSheet(j),
                        child: Text(
                          j.entryNo,
                          style: const TextStyle(
                            color: _primaryBlue,
                            fontWeight: FontWeight.w600,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                    ),
                    DataCell(
                      Text(
                        j.entryDate,
                        style: const TextStyle(
                          color: Color(0xFF1E293B),
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                    DataCell(
                      Text(
                        j.reference.isEmpty ? '—' : j.reference,
                        style: const TextStyle(
                          color: Color(0xFF1E293B),
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                    DataCell(_SourceBadge(label: _sourceTypeLabel(context, j.sourceType))),
                    DataCell(
                      Text(
                        j.currencyCode,
                        style: const TextStyle(
                          color: Color(0xFF1E293B),
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                    DataCell(
                      Text(
                        _amtFmt.format(j.totalDebit),
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 13.5,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                    ),
                    DataCell(
                      Text(
                        _amtFmt.format(j.totalCredit),
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 13.5,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                    ),
                    DataCell(_AngularStatusBadge(status: j.status)),
                    DataCell(
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconButton(
                            tooltip: l.viewLinesTooltip,
                            onPressed: () => _openDetailSheet(j),
                            icon: const Icon(
                              Icons.visibility_outlined,
                              size: 18,
                              color: Color(0xFF334155),
                            ),
                            visualDensity: VisualDensity.compact,
                          ),
                          if (isDraft) ...[
                            const SizedBox(width: 4),
                            OutlinedButton(
                              onPressed: () => context.go(
                                '/accounting/journals/${j.id}/edit',
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: _primaryBlue,
                                side: const BorderSide(color: _primaryBlue),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                minimumSize: const Size(0, 28),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                textStyle: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              child: Text(l.edit),
                            ),
                            HasPermission(
                              permission: 'JOURNAL_POST',
                              grantedPermissionsOverride:
                                  widget.grantedPermissionsOverride,
                              child: Padding(
                                padding: const EdgeInsetsDirectional.only(
                                  start: 6,
                                ),
                                child: ElevatedButton(
                                  onPressed: _postingId == j.id
                                      ? null
                                      : () => _confirmAndPostDraft(j),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: _successGreen,
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    minimumSize: const Size(0, 28),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    textStyle: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  child: Text(l.postBtn),
                                ),
                              ),
                            ),
                          ],
                          if (isPosted)
                            HasPermission(
                              permission: 'JOURNAL_VOID',
                              grantedPermissionsOverride:
                                  widget.grantedPermissionsOverride,
                              child: Padding(
                                padding: const EdgeInsetsDirectional.only(
                                  start: 4,
                                ),
                                child: ElevatedButton(
                                  onPressed: () => _openReversalModal(j),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: _dangerRed,
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    minimumSize: const Size(0, 28),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    textStyle: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  child: Text(l.reverseBtn),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
          ),
        );
      },
    );
  }

  Widget _buildMobileList(BuildContext context) {
    final l = context.l10n;
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _pageData.content.length,
      separatorBuilder: (_, _) => const Divider(height: 1, color: _rowDivider),
      itemBuilder: (context, index) {
        final j = _pageData.content[index];
        final isDraft = j.status.toUpperCase() == 'DRAFT';
        final isPosted = j.status.toUpperCase() == 'POSTED';

        return InkWell(
          onTap: () => _openDetailSheet(j),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
                            j.entryNo,
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                              color: _primaryBlue,
                            ),
                          ),
                          _SourceBadge(
                            label: _sourceTypeLabel(context, j.sourceType),
                          ),
                        ],
                      ),
                    ),
                    _AngularStatusBadge(status: j.status),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    Text(
                      j.entryDate,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: _subtitleColor,
                      ),
                    ),
                    Text(
                      '${l.reference}: ${j.reference.isEmpty ? '—' : j.reference}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: Color(0xFF334155),
                      ),
                    ),
                    Text(
                      j.currencyCode,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: _labelColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: _tableHeaderBg,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l.totalDebitLabel,
                              style: const TextStyle(
                                fontSize: 11,
                                color: _subtitleColor,
                              ),
                            ),
                            Text(
                              _amtFmt.format(j.totalDebit),
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: _titleColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              l.totalCreditLabel,
                              style: const TextStyle(
                                fontSize: 11,
                                color: _subtitleColor,
                              ),
                            ),
                            Text(
                              _amtFmt.format(j.totalCredit),
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: _titleColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    IconButton(
                      tooltip: l.viewLinesTooltip,
                      onPressed: () => _openDetailSheet(j),
                      icon: const Icon(
                        Icons.visibility_outlined,
                        size: 19,
                        color: Color(0xFF334155),
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                    if (isDraft) ...[
                      const SizedBox(width: 6),
                      OutlinedButton(
                        onPressed: () =>
                            context.go('/accounting/journals/${j.id}/edit'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _primaryBlue,
                          side: const BorderSide(color: _primaryBlue),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          minimumSize: const Size(0, 30),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(4),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        child: Text(l.edit),
                      ),
                      HasPermission(
                        permission: 'JOURNAL_POST',
                        grantedPermissionsOverride:
                            widget.grantedPermissionsOverride,
                        child: Padding(
                          padding: const EdgeInsetsDirectional.only(start: 6),
                          child: ElevatedButton(
                            onPressed: _postingId == j.id
                                ? null
                                : () => _confirmAndPostDraft(j),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _successGreen,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              minimumSize: const Size(0, 30),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(4),
                              ),
                              textStyle: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            child: Text(l.postBtn),
                          ),
                        ),
                      ),
                    ],
                    if (isPosted)
                      HasPermission(
                        permission: 'JOURNAL_VOID',
                        grantedPermissionsOverride:
                            widget.grantedPermissionsOverride,
                        child: Padding(
                          padding: const EdgeInsetsDirectional.only(start: 6),
                          child: ElevatedButton(
                            onPressed: () => _openReversalModal(j),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _dangerRed,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 4,
                              ),
                              minimumSize: const Size(0, 30),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(4),
                              ),
                              textStyle: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            child: Text(l.reverseBtn),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildPaginationFooter(BuildContext context) {
    final l = context.l10n;
    final totalPages = _pageData.totalPages == 0 ? 1 : _pageData.totalPages;
    final canPrev = _currentPage > 0;
    final canNext = _currentPage < _pageData.totalPages - 1;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: _borderColor)),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 8,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            l.showingEntriesPage(
              _pageData.content.length,
              _pageData.totalElements,
              _currentPage + 1,
              totalPages,
            ),
            style: const TextStyle(fontSize: 13, color: _subtitleColor),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              OutlinedButton(
                onPressed: canPrev ? () => _goToPage(_currentPage - 1) : null,
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF334155),
                  side: const BorderSide(color: _inputBorder),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  minimumSize: const Size(0, 30),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                child: Text(l.previousLabel),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: canNext ? () => _goToPage(_currentPage + 1) : null,
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF334155),
                  side: const BorderSide(color: _inputBorder),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  minimumSize: const Size(0, 30),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                child: Text(l.next),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FilterField extends StatelessWidget {
  final String label;
  final Widget child;

  const _FilterField({required this.label, required this.child});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label.toUpperCase(),
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: Color(0xFF475569),
          ),
        ),
        const SizedBox(height: 5),
        child,
      ],
    );
  }
}

class _DatePickerBox extends StatelessWidget {
  final String valueText;
  final bool hasValue;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  const _DatePickerBox({
    required this.valueText,
    required this.hasValue,
    required this.onTap,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        height: 38,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: const Color(0xFFCBD5E1)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                valueText,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13.5,
                  color: hasValue
                      ? const Color(0xFF1E293B)
                      : const Color(0xFF64748B),
                ),
              ),
            ),
            if (onClear != null)
              GestureDetector(
                onTap: onClear,
                child: const Padding(
                  padding: EdgeInsetsDirectional.only(end: 4),
                  child: Icon(
                    Icons.close,
                    size: 14,
                    color: Color(0xFF94A3B8),
                  ),
                ),
              ),
            const Icon(
              Icons.calendar_today_outlined,
              size: 15,
              color: Color(0xFF1E293B),
            ),
          ],
        ),
      ),
    );
  }
}

class _SourceBadge extends StatelessWidget {
  final String label;

  const _SourceBadge({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w500,
          color: Color(0xFF475569),
        ),
      ),
    );
  }
}

class _AngularStatusBadge extends StatelessWidget {
  final String status;

  const _AngularStatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final upper = status.toUpperCase();
    Color bg;
    Color fg;
    String text;

    switch (upper) {
      case 'POSTED':
        bg = const Color(0xFFDCFCE7);
        fg = const Color(0xFF15803D);
        text = l.statusPosted;
        break;
      case 'DRAFT':
        bg = const Color(0xFFFEF9C3);
        fg = const Color(0xFF854D0E);
        text = l.statusDraft;
        break;
      case 'VOID':
        bg = const Color(0xFFFEE2E2);
        fg = const Color(0xFFB91C1C);
        text = l.statusVoid;
        break;
      default:
        bg = AppColors.draftBg;
        fg = AppColors.draft;
        text = status;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(9999),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }
}

class _JournalDetailSheet extends StatelessWidget {
  final JournalEntry entry;
  final NumberFormat amtFmt;
  final String sourceLabel;
  final Set<String>? grantedPermissionsOverride;
  final VoidCallback onEdit;
  final VoidCallback onPost;
  final VoidCallback onReverse;

  const _JournalDetailSheet({
    required this.entry,
    required this.amtFmt,
    required this.sourceLabel,
    this.grantedPermissionsOverride,
    required this.onEdit,
    required this.onPost,
    required this.onReverse,
  });

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final isMobile = MediaQuery.of(context).size.width < 768;
    final isDraft = entry.status.toUpperCase() == 'DRAFT';
    final isPosted = entry.status.toUpperCase() == 'POSTED';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(20, 16, 12, 14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${l.journalEntryTitle}: ${entry.entryNo}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 6),
                    _AngularStatusBadge(status: entry.status),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close, color: Color(0xFF94A3B8)),
              ),
            ],
          ),
        ),
        const Divider(height: 1, color: Color(0xFFE2E8F0)),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Wrap(
                  spacing: 24,
                  runSpacing: 10,
                  children: [
                    _InfoItem(label: l.date, value: entry.entryDate),
                    _InfoItem(
                      label: l.reference,
                      value: entry.reference.isEmpty ? '—' : entry.reference,
                    ),
                    _InfoItem(label: l.sourceLabel, value: sourceLabel),
                    _InfoItem(
                      label: l.currency,
                      value:
                          '${entry.currencyCode} (${l.rateLabel}: ${entry.exchangeRate})',
                    ),
                    _InfoItem(
                      label: l.narration,
                      value: entry.narration.isEmpty ? '—' : entry.narration,
                    ),
                    if (entry.reversalOfId != null)
                      _InfoItem(
                        label: l.reversalOfLabel,
                        value: l.entryNumberLabel(entry.reversalOfId!),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Text(
                l.journalLinesTitle,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 10),
              if (isMobile)
                _buildMobileLines(context)
              else
                _buildDesktopLinesTable(context),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          decoration: const BoxDecoration(
            color: Color(0xFFF8FAFC),
            border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
          ),
          child: Wrap(
            spacing: 10,
            runSpacing: 8,
            alignment: WrapAlignment.end,
            children: [
              if (isDraft) ...[
                ElevatedButton(
                  onPressed: onEdit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0F172A),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  child: Text(l.edit),
                ),
                HasPermission(
                  permission: 'JOURNAL_POST',
                  grantedPermissionsOverride: grantedPermissionsOverride,
                  child: ElevatedButton(
                    onPressed: onPost,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2563EB),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    child: Text(l.postThisEntryLabel),
                  ),
                ),
              ],
              if (isPosted)
                HasPermission(
                  permission: 'JOURNAL_VOID',
                  grantedPermissionsOverride: grantedPermissionsOverride,
                  child: ElevatedButton(
                    onPressed: onReverse,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFDC2626),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    child: Text(l.reversalLabel),
                  ),
                ),
              OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF334155),
                  side: const BorderSide(color: Color(0xFFCBD5E1)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                child: Text(l.close),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDesktopLinesTable(BuildContext context) {
    final l = context.l10n;
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFFE2E8F0)),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Table(
        columnWidths: const {
          0: FixedColumnWidth(44),
          1: FlexColumnWidth(2.2),
          2: FlexColumnWidth(2.0),
          3: FlexColumnWidth(1.3),
          4: FlexColumnWidth(1.3),
        },
        border: const TableBorder(
          horizontalInside: BorderSide(color: Color(0xFFF1F5F9)),
        ),
        children: [
          TableRow(
            decoration: const BoxDecoration(color: Color(0xFFF8FAFC)),
            children: [
              const _Cell('#', isHeader: true),
              _Cell(l.colAccount, isHeader: true),
              _Cell(l.description, isHeader: true),
              _Cell(
                '${l.debit} (${entry.currencyCode})',
                isHeader: true,
                alignRight: true,
              ),
              _Cell(
                '${l.credit} (${entry.currencyCode})',
                isHeader: true,
                alignRight: true,
              ),
            ],
          ),
          for (final line in entry.lines)
            TableRow(
              children: [
                _Cell('${line.lineNo}'),
                _Cell('${line.accountCode} - ${line.accountName}'),
                _Cell(line.description.isEmpty ? '—' : line.description),
                _Cell(
                  line.debit > 0 ? amtFmt.format(line.debit) : '—',
                  alignRight: true,
                  isMono: true,
                ),
                _Cell(
                  line.credit > 0 ? amtFmt.format(line.credit) : '—',
                  alignRight: true,
                  isMono: true,
                ),
              ],
            ),
          TableRow(
            decoration: const BoxDecoration(
              color: Color(0xFFF8FAFC),
              border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
            ),
            children: [
              const _Cell(''),
              const _Cell(''),
              _Cell('${l.total}:', isBold: true, alignRight: true),
              _Cell(
                amtFmt.format(entry.totalDebit),
                isBold: true,
                alignRight: true,
                isMono: true,
              ),
              _Cell(
                amtFmt.format(entry.totalCredit),
                isBold: true,
                alignRight: true,
                isMono: true,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMobileLines(BuildContext context) {
    final l = context.l10n;
    return Column(
      children: [
        for (final line in entry.lines)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '#${line.lineNo}  ${line.accountCode} - ${line.accountName}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13.5,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  line.description.isEmpty ? '—' : line.description,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: Color(0xFF475569),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${l.debit} (${entry.currencyCode})',
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: Color(0xFF64748B),
                            ),
                          ),
                          const SizedBox(height: 2),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: AlignmentDirectional.centerStart,
                            child: Text(
                              line.debit > 0 ? amtFmt.format(line.debit) : '—',
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 12.5,
                                color: Color(0xFF1E293B),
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
                            '${l.credit} (${entry.currencyCode})',
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: Color(0xFF64748B),
                            ),
                          ),
                          const SizedBox(height: 2),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: AlignmentDirectional.centerEnd,
                            child: Text(
                              line.credit > 0 ? amtFmt.format(line.credit) : '—',
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 12.5,
                                color: Color(0xFF1E293B),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: [
              Text(
                '${l.total}:',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerEnd,
                  child: Text(
                    '${amtFmt.format(entry.totalDebit)} / ${amtFmt.format(entry.totalCredit)}',
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _InfoItem extends StatelessWidget {
  final String label;
  final String value;

  const _InfoItem({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 160),
      child: Text.rich(
        TextSpan(
          style: const TextStyle(fontSize: 13.5, color: Color(0xFF1E293B)),
          children: [
            TextSpan(
              text: '$label: ',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            TextSpan(text: value),
          ],
        ),
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  final String text;
  final bool isHeader;
  final bool isBold;
  final bool alignRight;
  final bool isMono;

  const _Cell(
    this.text, {
    this.isHeader = false,
    this.isBold = false,
    this.alignRight = false,
    this.isMono = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Text(
        text,
        textAlign: alignRight ? TextAlign.end : TextAlign.start,
        style: TextStyle(
          fontSize: 13,
          fontWeight: (isHeader || isBold) ? FontWeight.w600 : FontWeight.w400,
          fontFamily: isMono ? 'monospace' : null,
          color: isHeader ? const Color(0xFF475569) : const Color(0xFF1E293B),
        ),
      ),
    );
  }
}
