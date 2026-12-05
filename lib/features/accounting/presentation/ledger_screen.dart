import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/router/app_routes.dart';
import '../data/models/account_model.dart';
import '../data/models/journal_entry_model.dart';
import '../data/services/accounting_api_error.dart';
import '../data/services/accounting_service.dart';
import 'widgets/accounting_service_resolver.dart';

class LedgerScreen extends ConsumerStatefulWidget {
  final bool embedded;
  final int? initialAccountId;
  final String? initialFromDate;
  final String? initialToDate;
  final AccountingService? accountingServiceOverride;

  const LedgerScreen({
    super.key,
    this.embedded = false,
    this.initialAccountId,
    this.initialFromDate,
    this.initialToDate,
    this.accountingServiceOverride,
  });

  @override
  ConsumerState<LedgerScreen> createState() => _LedgerScreenState();
}

class _LedgerScreenState extends ConsumerState<LedgerScreen> {
  final NumberFormat _amtFmt = NumberFormat('#,##0.00', 'en_US');

  // Exact Angular palette tokens
  static const Color _titleColor = Color(0xFF0F172A);
  static const Color _subtitleColor = Color(0xFF64748B);
  static const Color _primaryBlue = Color(0xFF2563EB);
  static const Color _highlightBlue = Color(0xFF1D4ED8);
  static const Color _borderColor = Color(0xFFE2E8F0);
  static const Color _inputBorder = Color(0xFFCBD5E1);
  static const Color _labelColor = Color(0xFF475569);
  static const Color _tableHeaderBg = Color(0xFFF8FAFC);
  static const Color _rowDivider = Color(0xFFF1F5F9);
  static const Color _successGreen = Color(0xFF16A34A);
  static const Color _dangerRed = Color(0xFFDC2626);
  static const Color _mutedText = Color(0xFF94A3B8);

  late final AccountingService _accountingService;
  bool _serviceInitialized = false;

  List<Account> _accounts = const [];
  int? _selectedAccountId;
  late String _fromDate;
  late String _toDate;

  GeneralLedgerReport? _report;
  bool _loadingAccounts = true;
  bool _loadingReport = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _fromDate = widget.initialFromDate ??
        DateTime(now.year, 1, 1).toIso8601String().substring(0, 10);
    _toDate = widget.initialToDate ?? now.toIso8601String().substring(0, 10);
    _selectedAccountId = widget.initialAccountId;
  }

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
      _loadAccounts();
    }
  }

  Future<void> _loadAccounts() async {
    setState(() {
      _loadingAccounts = true;
      _errorMessage = null;
    });

    try {
      final list = await _accountingService.getPostingAccounts();
      if (!mounted) return;
      final selected = (_selectedAccountId != null &&
              list.any((a) => a.id == _selectedAccountId))
          ? _selectedAccountId
          : (list.isNotEmpty ? list.first.id : null);
      setState(() {
        _accounts = list;
        _selectedAccountId = selected;
        _loadingAccounts = false;
      });
      if (selected != null) {
        await _fetchReport();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingAccounts = false;
        _errorMessage = extractAccountingApiError(e);
      });
    }
  }

  Future<void> _fetchReport() async {
    final accountId = _selectedAccountId;
    if (accountId == null) return;

    setState(() {
      _loadingReport = true;
      _errorMessage = null;
    });

    try {
      final report = await _accountingService.getGeneralLedgerReport(
        accountId: accountId,
        from: _fromDate,
        to: _toDate,
      );
      if (!mounted) return;
      setState(() {
        _report = report;
        _loadingReport = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingReport = false;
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

  String _formatDateDisplay(String iso) {
    final parts = iso.split('-');
    if (parts.length == 3) {
      return '${parts[2]} - ${parts[1]} - ${parts[0]}';
    }
    return iso;
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 768;

    return SafeArea(
      top: !widget.embedded,
      bottom: !widget.embedded,
      child: RefreshIndicator(
        onRefresh: _fetchReport,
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
            _buildFiltersCard(context, isMobile),
            const SizedBox(height: 20),
            if (_loadingAccounts || _loadingReport)
              _buildLoadingCard(context)
            else if (_errorMessage != null)
              _buildErrorCard(context)
            else if (_report != null)
              _buildReportSection(context, isMobile, _report!)
            else
              _buildEmptyAccountsCard(context),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, bool isMobile) {
    final l = context.l10n;
    final titleBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l.ledgerEnquiryTitle,
          style: TextStyle(
            fontSize: isMobile ? 22 : 28,
            fontWeight: FontWeight.w700,
            color: _titleColor,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          l.ledgerEnquirySubtitle,
          style: const TextStyle(fontSize: 14, color: _subtitleColor),
        ),
      ],
    );

    final newBtn = OutlinedButton.icon(
      onPressed: () => context.go(AppRoutes.accountingJournalsNew),
      style: OutlinedButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF334155),
        side: const BorderSide(color: _inputBorder),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        textStyle: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500),
      ),
      icon: const Icon(Icons.add, size: 16),
      label: Text(l.newJournalEntry),
    );

    final journalsBtn = OutlinedButton(
      onPressed: () => context.go(AppRoutes.accountingJournals),
      style: OutlinedButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF334155),
        side: const BorderSide(color: _inputBorder),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        textStyle: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500),
      ),
      child: Text(l.journalEntries),
    );

    if (isMobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          titleBlock,
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [newBtn, journalsBtn],
          ),
        ],
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(child: titleBlock),
        const SizedBox(width: 16),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            newBtn,
            const SizedBox(width: 10),
            journalsBtn,
          ],
        ),
      ],
    );
  }

  Widget _buildFiltersCard(BuildContext context, bool isMobile) {
    final l = context.l10n;

    final accountField = _AngularFilterField(
      label: '${l.selectGlAccountLabel} *',
      child: DropdownButtonFormField<int>(
        key: Key('ledger_account_${_selectedAccountId ?? "none"}'),
        initialValue: _accounts.any((a) => a.id == _selectedAccountId)
            ? _selectedAccountId
            : null,
        isExpanded: true,
        style: const TextStyle(fontSize: 14, color: Color(0xFF1E293B)),
        decoration: InputDecoration(
          isDense: true,
          filled: true,
          fillColor: Colors.white,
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
        ),
        hint: Text(
          l.selectGlAccountLabel,
          overflow: TextOverflow.ellipsis,
        ),
        items: _accounts
            .map(
              (a) => DropdownMenuItem<int>(
                value: a.id,
                child: Text(
                  '${a.code} - ${a.name} (${a.accountType.code}, ${a.normalBalance})',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            )
            .toList(),
        onChanged: (val) {
          if (val != null) {
            setState(() => _selectedAccountId = val);
            _fetchReport();
          }
        },
      ),
    );

    final fromField = _AngularFilterField(
      label: l.fromDateLabel,
      child: _DateBox(
        text: _formatDateDisplay(_fromDate),
        onTap: () => _pickDate(isFrom: true),
      ),
    );

    final toField = _AngularFilterField(
      label: l.toDateLabel,
      child: _DateBox(
        text: _formatDateDisplay(_toDate),
        onTap: () => _pickDate(isFrom: false),
      ),
    );

    final generateBtn = ElevatedButton(
      onPressed: _selectedAccountId == null ? null : _fetchReport,
      style: ElevatedButton.styleFrom(
        backgroundColor: _primaryBlue,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
      ),
      child: Text(l.generateReportBtn),
    );

    return Container(
      padding: EdgeInsets.all(isMobile ? 16 : 20),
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
      child: isMobile
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                accountField,
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: fromField),
                    const SizedBox(width: 10),
                    Expanded(child: toField),
                  ],
                ),
                const SizedBox(height: 12),
                generateBtn,
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(flex: 3, child: accountField),
                const SizedBox(width: 14),
                SizedBox(width: 155, child: fromField),
                const SizedBox(width: 14),
                SizedBox(width: 155, child: toField),
                const SizedBox(width: 14),
                generateBtn,
              ],
            ),
    );
  }

  Widget _buildLoadingCard(BuildContext context) {
    final l = context.l10n;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 56, horizontal: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        children: [
          const SizedBox(
            width: 34,
            height: 34,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              color: _primaryBlue,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            l.calculatingLedgerMsg,
            style: const TextStyle(fontSize: 14, color: _subtitleColor),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorCard(BuildContext context) {
    final l = context.l10n;
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        children: [
          const Icon(Icons.error_outline, size: 36, color: _dangerRed),
          const SizedBox(height: 10),
          Text(
            _errorMessage!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: _subtitleColor),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: _accounts.isEmpty ? _loadAccounts : _fetchReport,
            icon: const Icon(Icons.refresh, size: 17),
            label: Text(l.retryLabel),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyAccountsCard(BuildContext context) {
    final l = context.l10n;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        children: [
          const Icon(Icons.account_balance_outlined, size: 36, color: _mutedText),
          const SizedBox(height: 10),
          Text(
            l.noTransactionsPeriod,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, color: _subtitleColor),
          ),
        ],
      ),
    );
  }

  Widget _buildReportSection(
    BuildContext context,
    bool isMobile,
    GeneralLedgerReport rep,
  ) {
    final l = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final cols = constraints.maxWidth >= 900
                ? 4
                : (constraints.maxWidth >= 340 ? 2 : 1);
            final spacing = 14.0;
            final width =
                (constraints.maxWidth - ((cols - 1) * spacing)) / cols;
            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: [
                _AngularStatCard(
                  width: width,
                  label: l.openingBalanceLabel,
                  value: _amtFmt.format(rep.openingBalance),
                  subtitle: l.beforeDateLabel(rep.fromDate),
                  valueColor: _titleColor,
                ),
                _AngularStatCard(
                  width: width,
                  label: l.periodDebitsLabel,
                  value: '+${_amtFmt.format(rep.totalDebit)}',
                  subtitle: l.sumOfDebitsLabel,
                  valueColor: _successGreen,
                ),
                _AngularStatCard(
                  width: width,
                  label: l.periodCreditsLabel,
                  value: '-${_amtFmt.format(rep.totalCredit)}',
                  subtitle: l.sumOfCreditsLabel,
                  valueColor: _dangerRed,
                ),
                _AngularStatCard(
                  width: width,
                  label: l.closingBalanceLabel,
                  value: _amtFmt.format(rep.closingBalance),
                  subtitle: l.closingBalanceAsOfLabel(rep.toDate, rep.normalBalance),
                  valueColor: _titleColor,
                  isHighlight: true,
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 20),
        Container(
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: _borderColor)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${rep.accountCode} - ${rep.accountName}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: _titleColor,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${rep.accountType} • ${l.normalBalance}: ${rep.normalBalance} • ${rep.fromDate} - ${rep.toDate}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: _subtitleColor,
                      ),
                    ),
                  ],
                ),
              ),
              if (isMobile)
                _buildMobileLedgerList(context, rep)
              else
                _buildDesktopLedgerTable(context, rep),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDesktopLedgerTable(
    BuildContext context,
    GeneralLedgerReport rep,
  ) {
    final l = context.l10n;
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: constraints.maxWidth < 780 ? 780 : constraints.maxWidth,
            ),
            child: Table(
              columnWidths: const {
                0: FlexColumnWidth(1.2),
                1: FlexColumnWidth(1.5),
                2: FlexColumnWidth(1.3),
                3: FlexColumnWidth(2.8),
                4: FlexColumnWidth(1.1),
                5: FlexColumnWidth(1.1),
                6: FlexColumnWidth(1.2),
              },
              defaultVerticalAlignment: TableCellVerticalAlignment.middle,
              border: const TableBorder(
                horizontalInside: BorderSide(color: _rowDivider),
              ),
              children: [
                TableRow(
                  decoration: const BoxDecoration(
                    color: _tableHeaderBg,
                    border: Border(bottom: BorderSide(color: _borderColor)),
                  ),
                  children: [
                    _LedgerHeaderCell(l.date),
                    _LedgerHeaderCell(l.voucherEntryNoCol),
                    _LedgerHeaderCell(l.reference),
                    _LedgerHeaderCell(l.description),
                    _LedgerHeaderCell(l.debit, align: TextAlign.right),
                    _LedgerHeaderCell(l.credit, align: TextAlign.right),
                    _LedgerHeaderCell(
                      l.runningBalanceLabel,
                      align: TextAlign.right,
                    ),
                  ],
                ),
                // Opening Balance Row
                TableRow(
                  decoration: const BoxDecoration(color: _tableHeaderBg),
                  children: [
                    _LedgerBodyCell(rep.fromDate, italic: true),
                    _LedgerBodyCell(
                      l.openingBalanceBfLabel,
                      bold: true,
                      italic: true,
                    ),
                    const _LedgerBodyCell(''),
                    const _LedgerBodyCell(''),
                    const _LedgerBodyCell('—', align: TextAlign.right),
                    const _LedgerBodyCell('—', align: TextAlign.right),
                    _LedgerBodyCell(
                      _amtFmt.format(rep.openingBalance),
                      align: TextAlign.right,
                      mono: true,
                      bold: true,
                      italic: true,
                    ),
                  ],
                ),
                if (rep.lines.isEmpty)
                  TableRow(
                    children: [
                      const SizedBox.shrink(),
                      const SizedBox.shrink(),
                      const SizedBox.shrink(),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        child: Text(
                          l.noTransactionsPeriod,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: _mutedText),
                        ),
                      ),
                      const SizedBox.shrink(),
                      const SizedBox.shrink(),
                      const SizedBox.shrink(),
                    ],
                  )
                else
                  for (final line in rep.lines)
                    TableRow(
                      children: [
                        _LedgerBodyCell(line.date),
                        _LedgerBodyCell(
                          line.entryNo,
                          mono: true,
                          bold: true,
                          color: _primaryBlue,
                        ),
                        _LedgerBodyCell(
                          (line.reference == null || line.reference!.isEmpty)
                              ? '—'
                              : line.reference!,
                        ),
                        _LedgerBodyCell(
                          (line.description == null ||
                                  line.description!.isEmpty)
                              ? '—'
                              : line.description!,
                        ),
                        _LedgerBodyCell(
                          line.debit > 0 ? _amtFmt.format(line.debit) : '—',
                          align: TextAlign.right,
                          mono: true,
                        ),
                        _LedgerBodyCell(
                          line.credit > 0 ? _amtFmt.format(line.credit) : '—',
                          align: TextAlign.right,
                          mono: true,
                        ),
                        _LedgerBodyCell(
                          _amtFmt.format(line.runningBalance),
                          align: TextAlign.right,
                          mono: true,
                          bold: true,
                        ),
                      ],
                    ),
                // Footer Row
                TableRow(
                  decoration: const BoxDecoration(
                    color: _tableHeaderBg,
                    border: Border(
                      top: BorderSide(color: _inputBorder, width: 2),
                    ),
                  ),
                  children: [
                    const _LedgerBodyCell(''),
                    const _LedgerBodyCell(''),
                    const _LedgerBodyCell(''),
                    _LedgerBodyCell(
                      '${l.periodTotalsClosingLabel}:',
                      align: TextAlign.right,
                      bold: true,
                    ),
                    _LedgerBodyCell(
                      _amtFmt.format(rep.totalDebit),
                      align: TextAlign.right,
                      mono: true,
                      bold: true,
                    ),
                    _LedgerBodyCell(
                      _amtFmt.format(rep.totalCredit),
                      align: TextAlign.right,
                      mono: true,
                      bold: true,
                    ),
                    _LedgerBodyCell(
                      _amtFmt.format(rep.closingBalance),
                      align: TextAlign.right,
                      mono: true,
                      bold: true,
                      color: _highlightBlue,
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

  Widget _buildMobileLedgerList(
    BuildContext context,
    GeneralLedgerReport rep,
  ) {
    final l = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Opening Balance Row
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: const BoxDecoration(
            color: _tableHeaderBg,
            border: Border(bottom: BorderSide(color: _rowDivider)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.openingBalanceBfLabel,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        fontStyle: FontStyle.italic,
                        color: _titleColor,
                      ),
                    ),
                    Text(
                      rep.fromDate,
                      style: const TextStyle(
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                        color: _subtitleColor,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                _amtFmt.format(rep.openingBalance),
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  fontStyle: FontStyle.italic,
                  color: _titleColor,
                ),
              ),
            ],
          ),
        ),
        if (rep.lines.isEmpty)
          Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              l.noTransactionsPeriod,
              textAlign: TextAlign.center,
              style: const TextStyle(color: _mutedText),
            ),
          )
        else
          for (final line in rep.lines)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: _rowDivider)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          line.entryNo,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: _primaryBlue,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        line.date,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: _subtitleColor,
                        ),
                      ),
                    ],
                  ),
                  if (line.reference != null &&
                      line.reference!.trim().isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      '${l.reference}: ${line.reference}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: _labelColor,
                      ),
                    ),
                  ],
                  if (line.description != null &&
                      line.description!.trim().isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      line.description!,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${l.debit}: ${line.debit > 0 ? _amtFmt.format(line.debit) : '—'}',
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 12,
                            color: _labelColor,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          '${l.credit}: ${line.credit > 0 ? _amtFmt.format(line.credit) : '—'}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 12,
                            color: _labelColor,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          _amtFmt.format(line.runningBalance),
                          textAlign: TextAlign.end,
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: _titleColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        // Footer Summary
        Container(
          padding: const EdgeInsets.all(14),
          decoration: const BoxDecoration(
            color: _tableHeaderBg,
            border: Border(top: BorderSide(color: _inputBorder, width: 2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${l.periodTotalsClosingLabel}:',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: _titleColor,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  spacing: 12,
                  runSpacing: 6,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '${l.debit}: ${_amtFmt.format(rep.totalDebit)}',
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: _titleColor,
                      ),
                    ),
                    Text(
                      '${l.credit}: ${_amtFmt.format(rep.totalCredit)}',
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: _titleColor,
                      ),
                    ),
                    Text(
                      _amtFmt.format(rep.closingBalance),
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: _highlightBlue,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AngularFilterField extends StatelessWidget {
  final String label;
  final Widget child;

  const _AngularFilterField({required this.label, required this.child});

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

class _DateBox extends StatelessWidget {
  final String text;
  final VoidCallback onTap;

  const _DateBox({required this.text, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        height: 40,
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
                text,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13.5, color: Color(0xFF1E293B)),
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

class _AngularStatCard extends StatelessWidget {
  final double width;
  final String label;
  final String value;
  final String subtitle;
  final Color valueColor;
  final bool isHighlight;

  const _AngularStatCard({
    required this.width,
    required this.label,
    required this.value,
    required this.subtitle,
    required this.valueColor,
    this.isHighlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: isHighlight ? const Color(0xFFF8FAFC) : Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: isHighlight
            ? const BoxDecoration(
                border: BorderDirectional(
                  start: BorderSide(color: Color(0xFF2563EB), width: 4),
                ),
              )
            : null,
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              value,
              style: TextStyle(
                fontFamily: 'monospace',
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: valueColor,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
          ),
        ],
      ),
      ),
    );
  }
}

class _LedgerHeaderCell extends StatelessWidget {
  final String text;
  final TextAlign align;

  const _LedgerHeaderCell(this.text, {this.align = TextAlign.left});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Text(
        text,
        textAlign: align,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Color(0xFF475569),
        ),
      ),
    );
  }
}

class _LedgerBodyCell extends StatelessWidget {
  final String text;
  final TextAlign align;
  final bool mono;
  final bool bold;
  final bool italic;
  final Color color;

  const _LedgerBodyCell(
    this.text, {
    this.align = TextAlign.left,
    this.mono = false,
    this.bold = false,
    this.italic = false,
    this.color = const Color(0xFF1E293B),
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Text(
        text,
        textAlign: align,
        style: TextStyle(
          fontSize: 13.5,
          fontFamily: mono ? 'monospace' : null,
          fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
          fontStyle: italic ? FontStyle.italic : FontStyle.normal,
          color: color,
        ),
      ),
    );
  }
}
