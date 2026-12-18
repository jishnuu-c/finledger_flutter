import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/api/dio_client.dart';
import '../../../core/localization/locale_provider.dart';
import '../../auth/presentation/providers/auth_provider.dart';
import '../data/models/banking_models.dart';
import '../data/services/banking_service.dart';
import 'widgets/create_bank_entry_modal.dart';
import 'widgets/import_statement_modal.dart';

class BankReconciliationScreen extends StatefulWidget {
  final BankingService? bankingService;
  final int initialBankAccountId;

  const BankReconciliationScreen({
    super.key,
    this.bankingService,
    this.initialBankAccountId = 1,
  });

  @override
  State<BankReconciliationScreen> createState() =>
      _BankReconciliationScreenState();
}

class _BankReconciliationScreenState extends State<BankReconciliationScreen> {
  late BankingService _service;
  bool _serviceInitialized = false;

  List<BankAccount> _bankAccounts = [];
  late int _selectedBankAccountId;
  BankReconciliationSession? _session;
  bool _isLoading = true;
  String? _errorMessage;

  String? _selectedStmtLineId;
  String? _selectedBookLineId;

  late TextEditingController _dateController;
  late TextEditingController _statementBalanceController;
  final NumberFormat _amountFormat = NumberFormat('#,##0.00', 'en_US');

  @override
  void initState() {
    super.initState();
    _selectedBankAccountId = widget.initialBankAccountId;
    _dateController = TextEditingController(
      text: DateFormat('yyyy-MM-dd').format(DateTime.now()),
    );
    _statementBalanceController = TextEditingController(text: '0.00');
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_serviceInitialized) {
      DioClient? dioClient;
      try {
        dioClient =
            ProviderScope.containerOf(context, listen: false).read(dioClientProvider);
      } catch (_) {}
      _service = widget.bankingService ?? BankingService(dioClient: dioClient);
      _serviceInitialized = true;
      _loadInitialData();
    }
  }

  @override
  void dispose() {
    _dateController.dispose();
    _statementBalanceController.dispose();
    super.dispose();
  }

  String _extractError(Object e) {
    if (e is DioException) {
      final data = e.response?.data;
      if (data is Map && data['message'] != null) {
        return data['message'].toString();
      }
      if (e.message != null && e.message!.isNotEmpty) {
        return e.message!;
      }
    }
    return e.toString();
  }

  void _showError(Object e) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(_extractError(e)),
        backgroundColor: const Color(0xFFEF4444),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _loadInitialData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final accounts = await _service.fetchBankAccounts(activeOnly: true);
      if (accounts.isNotEmpty &&
          !accounts.any((a) => a.id == _selectedBankAccountId)) {
        _selectedBankAccountId = accounts.first.id;
      }
      final session = accounts.isNotEmpty
          ? await _service.loadLatestForAccount(_selectedBankAccountId)
          : null;
      if (!mounted) return;
      setState(() {
        _bankAccounts = accounts;
        _session = session;
        if (session != null && session.statementDate.isNotEmpty) {
          _dateController.text = session.statementDate;
        }
        if (session != null) {
          _statementBalanceController.text =
              session.statementEndingBalance.toStringAsFixed(2);
        }
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = _extractError(e);
      });
    }
  }

  Future<void> _onAccountChanged(int? accountId) async {
    if (accountId == null) return;
    setState(() {
      _selectedBankAccountId = accountId;
      _selectedStmtLineId = null;
      _selectedBookLineId = null;
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final session = await _service.loadLatestForAccount(accountId);
      if (!mounted) return;
      setState(() {
        _session = session;
        if (session != null && session.statementDate.isNotEmpty) {
          _dateController.text = session.statementDate;
        }
        if (session != null) {
          _statementBalanceController.text =
              session.statementEndingBalance.toStringAsFixed(2);
        } else {
          _statementBalanceController.text = '0.00';
        }
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showError(e);
    }
  }

  Future<void> _startOrRefreshReconciliation() async {
    final bal =
        double.tryParse(_statementBalanceController.text.replaceAll(',', '').trim()) ??
            0.0;
    setState(() => _isLoading = true);
    try {
      final session = await _service.startOrLoadReconciliation(
        bankAccountId: _selectedBankAccountId,
        statementDate: _dateController.text.trim(),
        statementBalance: bal,
      );
      if (!mounted) return;
      setState(() {
        _session = session;
        _selectedStmtLineId = null;
        _selectedBookLineId = null;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showError(e);
    }
  }

  Future<void> _pickCutOffDate() async {
    final initial = DateTime.tryParse(_dateController.text) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2015),
      lastDate: DateTime(2035),
    );
    if (picked != null && mounted) {
      setState(() {
        _dateController.text = DateFormat('yyyy-MM-dd').format(picked);
      });
    }
  }

  void _openImportCsvModal() {
    showDialog<void>(
      context: context,
      builder: (ctx) => ImportStatementModal(
        onUploadCsv: (bytes, filename) async {
          try {
            final bal = double.tryParse(
              _statementBalanceController.text.replaceAll(',', '').trim(),
            );
            final count = await _service.importStatementCsv(
              bankAccountId: _selectedBankAccountId,
              statementDate: _dateController.text.trim(),
              fileBytes: bytes,
              filename: filename,
              closingBalance: bal,
            );
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(context.l10n.importedStatementLinesMsg(count)),
                backgroundColor: const Color(0xFF10B981),
                behavior: SnackBarBehavior.floating,
              ),
            );
            await _startOrRefreshReconciliation();
          } catch (e) {
            _showError(e);
            rethrow;
          }
        },
        onImport: (csv) {
          if (_session == null) return;
          final count = _service.importCsvStatement(_session!, csv);
          setState(() {});
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(context.l10n.importedStatementLinesMsg(count)),
              backgroundColor: const Color(0xFF10B981),
              behavior: SnackBarBehavior.floating,
            ),
          );
        },
      ),
    );
  }

  Future<void> _handleAutoMatch() async {
    if (_session == null) return;
    setState(() => _isLoading = true);
    try {
      final updated = await _service.autoMatchReconciliation(_session!);
      if (!mounted) return;
      setState(() {
        _session = updated;
        _selectedStmtLineId = null;
        _selectedBookLineId = null;
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.l10n.autoMatchTransactionsLabel),
          backgroundColor: const Color(0xFF10B981),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showError(e);
    }
  }

  Future<void> _handleManualMatch() async {
    if (_session == null ||
        _selectedStmtLineId == null ||
        _selectedBookLineId == null) {
      return;
    }
    setState(() => _isLoading = true);
    try {
      final updated = await _service.manualMatchLines(
        _session!,
        statementLineId: _selectedStmtLineId!,
        bookLineId: _selectedBookLineId!,
      );
      if (!mounted) return;
      setState(() {
        _session = updated;
        _selectedStmtLineId = null;
        _selectedBookLineId = null;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showError(e);
    }
  }

  Future<void> _handleUnmatch(String stmtLineId) async {
    if (_session == null) return;
    setState(() => _isLoading = true);
    try {
      final updated = await _service.unmatchLine(_session!, stmtLineId);
      if (!mounted) return;
      setState(() {
        _session = updated;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showError(e);
    }
  }

  void _openBankFeeModal(BankStatementLine line) {
    showDialog<void>(
      context: context,
      builder: (ctx) => CreateBankEntryModal(
        line: line,
        onPost: ({
          required String accountCode,
          required String accountName,
          required double amount,
          required String reference,
          required String narration,
        }) async {
          if (_session == null) return;
          try {
            final updated = await _service.createBankChargeEntry(
              _session!,
              statementLineId: line.id,
              description: narration,
            );
            if (!mounted) return;
            setState(() => _session = updated);
          } catch (e) {
            _showError(e);
          }
        },
      ),
    );
  }

  Future<void> _handleComplete() async {
    if (_session == null) return;
    if (!_session!.canFinishReconciliation) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${context.l10n.unreconciledDifferenceLabel}: ${_session!.difference.toStringAsFixed(2)}',
          ),
          backgroundColor: const Color(0xFFEF4444),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    setState(() => _isLoading = true);
    try {
      final completed = await _service.completeReconciliationApi(_session!);
      if (!mounted) return;
      setState(() {
        _session = completed;
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.l10n.reconciliationComplete),
          backgroundColor: const Color(0xFF10B981),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showError(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading && _session == null && _errorMessage == null) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF2563EB)),
      );
    }

    if (_errorMessage != null && _session == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 40, color: Color(0xFFEF4444)),
              const SizedBox(height: 12),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFF475569)),
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: _loadInitialData,
                icon: const Icon(Icons.refresh),
                label: Text(context.l10n.retryLabel),
              ),
            ],
          ),
        ),
      );
    }

    final session = _session;
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 768;
    final isNarrowHeader = screenWidth < 1080;

    return SingleChildScrollView(
      padding: EdgeInsetsDirectional.all(isMobile ? 12 : 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(session, isNarrowHeader),
          const SizedBox(height: 16),
          _buildSetupBar(session, isMobile),
          if (session == null) ...[
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.account_balance_outlined,
                    size: 38,
                    color: Color(0xFF94A3B8),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    context.l10n.startReconciliationLabel,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF334155),
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            const SizedBox(height: 16),
            _buildKpiStrip(session),
            if (_selectedStmtLineId != null || _selectedBookLineId != null) ...[
              const SizedBox(height: 16),
              _buildManualMatchBar(session),
            ],
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth > 1024) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _buildStatementPanel(session, isMobile)),
                      const SizedBox(width: 20),
                      Expanded(child: _buildBookPanel(session, isMobile)),
                    ],
                  );
                }
                return Column(
                  children: [
                    _buildStatementPanel(session, isMobile),
                    const SizedBox(height: 16),
                    _buildBookPanel(session, isMobile),
                  ],
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildHeader(BankReconciliationSession? session, bool isMobile) {
    final l10n = context.l10n;
    final canAutoMatch =
        session != null && session.status != 'COMPLETED' && !_isLoading;
    final canComplete =
        session != null && session.canFinishReconciliation && !_isLoading;

    final titleBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.bankReconciliation,
          style: TextStyle(
            fontSize: isMobile ? 20 : 24,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF0F172A),
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          l10n.reconSubtitle,
          style: const TextStyle(fontSize: 13.5, color: Color(0xFF64748B)),
        ),
      ],
    );

    final buttons = Wrap(
      spacing: 10,
      runSpacing: 8,
      children: [
        ElevatedButton.icon(
          onPressed: _openImportCsvModal,
          icon: const Icon(Icons.upload_file_outlined, size: 16),
          label: const Text('CSV'),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF0284C7),
            foregroundColor: Colors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          ),
        ),
        ElevatedButton.icon(
          onPressed: canAutoMatch ? _handleAutoMatch : null,
          icon: const Icon(Icons.bolt_rounded, size: 16),
          label: Text(l10n.autoMatchTransactionsLabel),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF2563EB),
            disabledBackgroundColor: const Color(0xFF93C5FD),
            foregroundColor: Colors.white,
            disabledForegroundColor: Colors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          ),
        ),
        ElevatedButton.icon(
          onPressed: canComplete ? _handleComplete : null,
          icon: const Icon(Icons.check_rounded, size: 16),
          label: Text(l10n.finalizeLockReconLabel),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF10B981),
            disabledBackgroundColor: const Color(0xFF6EE7B7),
            foregroundColor: Colors.white,
            disabledForegroundColor: Colors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          ),
        ),
      ],
    );

    if (isMobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          titleBlock,
          const SizedBox(height: 12),
          buttons,
        ],
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(child: titleBlock),
        const SizedBox(width: 16),
        buttons,
      ],
    );
  }

  Widget _buildSetupBar(BankReconciliationSession? session, bool isMobile) {
    final l10n = context.l10n;
    final accountDropdown = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.bankAccountLabel,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: Color(0xFF475569),
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<int>(
          initialValue: _bankAccounts.any((a) => a.id == _selectedBankAccountId)
              ? _selectedBankAccountId
              : _bankAccounts.firstOrNull?.id,
          isExpanded: true,
          decoration: _inputDecoration(),
          items: _bankAccounts
              .map(
                (acc) => DropdownMenuItem<int>(
                  value: acc.id,
                  child: Text(acc.displayName, overflow: TextOverflow.ellipsis),
                ),
              )
              .toList(),
          onChanged: _onAccountChanged,
        ),
      ],
    );

    final dateField = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.statementCutOffDateLabel,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: Color(0xFF475569),
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _dateController,
          readOnly: true,
          onTap: _pickCutOffDate,
          decoration: _inputDecoration().copyWith(
            suffixIcon: const Icon(Icons.calendar_today_outlined, size: 16),
          ),
        ),
      ],
    );

    final balanceField = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.endingStatementBalanceLabel,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: Color(0xFF475569),
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _statementBalanceController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: (val) {
            final parsed = double.tryParse(val.replaceAll(',', '').trim());
            if (parsed != null && _session != null) {
              setState(() => _session!.statementEndingBalance = parsed);
            }
          },
          decoration: _inputDecoration().copyWith(hintText: '0.00'),
        ),
      ],
    );

    final actionBtn = SizedBox(
      height: 42,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _startOrRefreshReconciliation,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF2563EB),
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        ),
        child: Text(
          session?.reconciliationId != null
              ? l10n.refreshReconciliationLabel
              : l10n.startReconciliationLabel,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );

    return Container(
      padding: const EdgeInsetsDirectional.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 760) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                accountDropdown,
                const SizedBox(height: 12),
                dateField,
                const SizedBox(height: 12),
                balanceField,
                const SizedBox(height: 14),
                actionBtn,
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(flex: 3, child: accountDropdown),
              const SizedBox(width: 16),
              Expanded(flex: 2, child: dateField),
              const SizedBox(width: 16),
              Expanded(flex: 2, child: balanceField),
              const SizedBox(width: 16),
              Expanded(flex: 2, child: actionBtn),
            ],
          );
        },
      ),
    );
  }

  Widget _buildKpiStrip(BankReconciliationSession session) {
    final l10n = context.l10n;
    final isBalanced = session.difference.abs() < 0.001;
    final isCompleted = session.status == 'COMPLETED';

    final cards = [
      _ReconKpiCard(
        label: l10n.statementBalanceLabel,
        value: _amountFormat.format(session.statementEndingBalance),
        sub: l10n.perImportedStatementLabel,
      ),
      _ReconKpiCard(
        label: l10n.clearedBookBalanceLabel,
        value: _amountFormat.format(session.clearedBookBalance),
        sub: l10n.clearedLedgerBalanceLabel,
      ),
      _ReconKpiCard(
        label: l10n.reconciliationDifferenceLabel,
        value: _amountFormat.format(session.difference),
        sub: isBalanced
            ? '✓ ${l10n.strictlyBalancedLabel}'
            : l10n.unreconciledDifferenceLabel,
        borderColor: isBalanced
            ? const Color(0xFF10B981)
            : const Color(0xFFF59E0B),
        bgColor: isBalanced
            ? const Color(0xFFF0FDF4)
            : const Color(0xFFFFFBEB),
        badgeBg: isBalanced
            ? const Color(0xFF10B981)
            : const Color(0xFFEF4444),
      ),
      _ReconKpiCard(
        label: l10n.reconciliationStatusLabel,
        value: session.status,
        valueColor: isCompleted
            ? const Color(0xFF10B981)
            : const Color(0xFF2563EB),
        sub:
            '${session.matchedCount} Matched | ${session.unmatchedStatementCount} Stmt Unmatched | ${session.unmatchedBookCount} Book Open',
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final cols = w >= 980 ? 4 : (w >= 540 ? 2 : 1);
        const spacing = 14.0;
        final cardWidth = (w - (cols - 1) * spacing) / cols;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: cards
              .map((card) => SizedBox(width: cardWidth, child: card))
              .toList(),
        );
      },
    );
  }

  Widget _buildManualMatchBar(BankReconciliationSession session) {
    final l10n = context.l10n;
    final stmt = _selectedStmtLineId == null
        ? null
        : session.statementLines
            .where((l) => l.id == _selectedStmtLineId)
            .firstOrNull;
    final book = _selectedBookLineId == null
        ? null
        : session.bookTransactions
            .where((b) => b.id == _selectedBookLineId)
            .firstOrNull;

    return Container(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFBFDBFE)),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 8,
        children: [
          Text(
            [
              if (stmt != null)
                'Statement #${stmt.id} (${_amountFormat.format(stmt.amount)})',
              if (stmt != null && book != null) '↔',
              if (book != null)
                'Book ${book.reference} (${_amountFormat.format(book.amount)})',
            ].join(' '),
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1E40AF),
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (stmt != null && book != null)
                ElevatedButton(
                  onPressed: _handleManualMatch,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  child: Text(l10n.confirmMatchLabel),
                ),
              if (stmt != null && book != null) const SizedBox(width: 8),
              OutlinedButton(
                onPressed: () {
                  setState(() {
                    _selectedStmtLineId = null;
                    _selectedBookLineId = null;
                  });
                },
                child: Text(l10n.cancel),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatementPanel(BankReconciliationSession session, bool isMobile) {
    final l10n = context.l10n;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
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
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildPanelHeader(
            l10n.statementTransactionsLabel,
            '${session.statementLines.length} ${l10n.recordsCountLabel}',
          ),
          if (session.statementLines.isEmpty)
            Padding(
              padding: const EdgeInsets.all(28),
              child: Center(
                child: Text(
                  l10n.noData,
                  style: const TextStyle(color: Color(0xFF94A3B8)),
                ),
              ),
            )
          else if (isMobile)
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.all(12),
              itemCount: session.statementLines.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (_, idx) {
                final line = session.statementLines[idx];
                final isMatched =
                    line.isChecked || line.matchStatus == 'MATCHED';
                return Card(
                  elevation: 0,
                  margin: EdgeInsets.zero,
                  color: _selectedStmtLineId == line.id
                      ? const Color(0xFFDBEAFE)
                      : (isMatched
                          ? const Color(0xFFF8FAFC)
                          : Colors.white),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                    side: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            _buildRadioCircle(
                              selected: _selectedStmtLineId == line.id,
                              enabled: !isMatched,
                              onTap: () => setState(
                                () => _selectedStmtLineId = line.id,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    line.description,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    '${line.date}${line.reference.isNotEmpty ? ' · ${line.reference}' : ''}',
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: Color(0xFF94A3B8),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              _amountFormat.format(line.amount),
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: line.amount >= 0
                                    ? const Color(0xFF10B981)
                                    : const Color(0xFFEF4444),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _buildStatusPill(
                              line.matchStatus,
                              isMatched
                                  ? const Color(0xFFDCFCE7)
                                  : (line.matchStatus == 'SUGGESTED'
                                      ? const Color(0xFFFEF3C7)
                                      : const Color(0xFFFEE2E2)),
                              isMatched
                                  ? const Color(0xFF15803D)
                                  : (line.matchStatus == 'SUGGESTED'
                                      ? const Color(0xFFB45309)
                                      : const Color(0xFFB91C1C)),
                            ),
                            if (isMatched && session.status == 'IN_PROGRESS')
                              OutlinedButton(
                                onPressed: () => _handleUnmatch(line.id),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFFEF4444),
                                  side: const BorderSide(
                                    color: Color(0xFFEF4444),
                                  ),
                                  minimumSize: Size.zero,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                ),
                                child: Text(
                                  l10n.clearMatchLabel,
                                  style: const TextStyle(fontSize: 11),
                                ),
                              )
                            else if (!isMatched &&
                                line.amount < 0 &&
                                session.status == 'IN_PROGRESS')
                              OutlinedButton(
                                onPressed: () => _openBankFeeModal(line),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFFB45309),
                                  side: const BorderSide(
                                    color: Color(0xFFF59E0B),
                                  ),
                                  minimumSize: Size.zero,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                ),
                                child: Text(
                                  '+ ${l10n.bankFeeLabel}',
                                  style: const TextStyle(fontSize: 11),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 520),
                child: DataTable(
                  headingRowHeight: 38,
                  dataRowMinHeight: 46,
                  dataRowMaxHeight: 54,
                  horizontalMargin: 12,
                  columnSpacing: 16,
                  headingRowColor:
                      WidgetStateProperty.all(const Color(0xFFF8FAFC)),
                  columns: [
                    const DataColumn(label: SizedBox(width: 24)),
                    DataColumn(label: Text(l10n.date)),
                    DataColumn(
                      label: Text('${l10n.description} & ${l10n.reference}'),
                    ),
                    DataColumn(numeric: true, label: Text(l10n.amount)),
                    DataColumn(label: Text(l10n.status)),
                    DataColumn(label: Text(l10n.actions)),
                  ],
                  rows: session.statementLines.map((line) {
                    final isMatched =
                        line.isChecked || line.matchStatus == 'MATCHED';
                    return DataRow(
                      color: _selectedStmtLineId == line.id
                          ? WidgetStateProperty.all(const Color(0xFFDBEAFE))
                          : null,
                      cells: [
                        DataCell(
                          _buildRadioCircle(
                            selected: _selectedStmtLineId == line.id,
                            enabled: !isMatched,
                            onTap: () => setState(
                              () => _selectedStmtLineId = line.id,
                            ),
                          ),
                        ),
                        DataCell(Text(line.date, style: const TextStyle(fontSize: 12))),
                        DataCell(
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                line.description,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              if (line.reference.isNotEmpty)
                                Text(
                                  line.reference,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFF94A3B8),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        DataCell(
                          Text(
                            _amountFormat.format(line.amount),
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 12.5,
                              color: line.amount >= 0
                                  ? const Color(0xFF10B981)
                                  : const Color(0xFFEF4444),
                            ),
                          ),
                        ),
                        DataCell(
                          _buildStatusPill(
                            line.matchStatus,
                            isMatched
                                ? const Color(0xFFDCFCE7)
                                : (line.matchStatus == 'SUGGESTED'
                                    ? const Color(0xFFFEF3C7)
                                    : const Color(0xFFFEE2E2)),
                            isMatched
                                ? const Color(0xFF15803D)
                                : (line.matchStatus == 'SUGGESTED'
                                    ? const Color(0xFFB45309)
                                    : const Color(0xFFB91C1C)),
                          ),
                        ),
                        DataCell(
                          isMatched && session.status == 'IN_PROGRESS'
                              ? OutlinedButton(
                                  onPressed: () => _handleUnmatch(line.id),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: const Color(0xFFEF4444),
                                    side: const BorderSide(
                                      color: Color(0xFFEF4444),
                                    ),
                                    minimumSize: Size.zero,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                  ),
                                  child: Text(
                                    l10n.clearMatchLabel,
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                )
                              : (!isMatched &&
                                      line.amount < 0 &&
                                      session.status == 'IN_PROGRESS'
                                  ? OutlinedButton(
                                      onPressed: () => _openBankFeeModal(line),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: const Color(0xFFB45309),
                                        side: const BorderSide(
                                          color: Color(0xFFF59E0B),
                                        ),
                                        minimumSize: Size.zero,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                      ),
                                      child: Text(
                                        '+ ${l10n.bankFeeLabel}',
                                        style: const TextStyle(fontSize: 11),
                                      ),
                                    )
                                  : const SizedBox.shrink()),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBookPanel(BankReconciliationSession session, bool isMobile) {
    final l10n = context.l10n;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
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
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildPanelHeader(
            l10n.bookTransactionsLabel,
            '${session.bookTransactions.length} ${l10n.recordsCountLabel}',
          ),
          if (session.bookTransactions.isEmpty)
            Padding(
              padding: const EdgeInsets.all(28),
              child: Center(
                child: Text(
                  l10n.noData,
                  style: const TextStyle(color: Color(0xFF94A3B8)),
                ),
              ),
            )
          else if (isMobile)
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.all(12),
              itemCount: session.bookTransactions.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (_, idx) {
                final book = session.bookTransactions[idx];
                final reconciled = book.isChecked || book.isCleared;
                return Card(
                  elevation: 0,
                  margin: EdgeInsets.zero,
                  color: _selectedBookLineId == book.id
                      ? const Color(0xFFDBEAFE)
                      : (reconciled ? const Color(0xFFF8FAFC) : Colors.white),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                    side: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            _buildRadioCircle(
                              selected: _selectedBookLineId == book.id,
                              enabled: !reconciled,
                              onTap: () => setState(
                                () => _selectedBookLineId = book.id,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    book.reference,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  if (book.description.isNotEmpty)
                                    Text(
                                      book.description,
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: Color(0xFF94A3B8),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            _buildStatusPill(
                              reconciled ? 'RECONCILED' : 'OPEN',
                              reconciled
                                  ? const Color(0xFFDCFCE7)
                                  : const Color(0xFFFEE2E2),
                              reconciled
                                  ? const Color(0xFF15803D)
                                  : const Color(0xFFB91C1C),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                book.date,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: AlignmentDirectional.centerEnd,
                                child: Text(
                                  book.debit > 0
                                      ? '${l10n.debit}: ${_amountFormat.format(book.debit)}'
                                      : '${l10n.credit}: ${_amountFormat.format(book.credit)}',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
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
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 520),
                child: DataTable(
                  headingRowHeight: 38,
                  dataRowMinHeight: 46,
                  dataRowMaxHeight: 54,
                  horizontalMargin: 12,
                  columnSpacing: 16,
                  headingRowColor:
                      WidgetStateProperty.all(const Color(0xFFF8FAFC)),
                  columns: [
                    const DataColumn(label: SizedBox(width: 24)),
                    DataColumn(label: Text(l10n.date)),
                    DataColumn(label: Text(l10n.voucherEntryNoRefLabel)),
                    DataColumn(numeric: true, label: Text(l10n.debit)),
                    DataColumn(numeric: true, label: Text(l10n.credit)),
                    DataColumn(label: Text(l10n.status)),
                  ],
                  rows: session.bookTransactions.map((book) {
                    final reconciled = book.isChecked || book.isCleared;
                    return DataRow(
                      color: _selectedBookLineId == book.id
                          ? WidgetStateProperty.all(const Color(0xFFDBEAFE))
                          : null,
                      cells: [
                        DataCell(
                          _buildRadioCircle(
                            selected: _selectedBookLineId == book.id,
                            enabled: !reconciled,
                            onTap: () => setState(
                              () => _selectedBookLineId = book.id,
                            ),
                          ),
                        ),
                        DataCell(Text(book.date, style: const TextStyle(fontSize: 12))),
                        DataCell(
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                book.reference,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (book.description.isNotEmpty)
                                Text(
                                  book.description,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFF94A3B8),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        DataCell(
                          Text(
                            book.debit > 0
                                ? _amountFormat.format(book.debit)
                                : '-',
                            style: const TextStyle(fontSize: 12.5),
                          ),
                        ),
                        DataCell(
                          Text(
                            book.credit > 0
                                ? _amountFormat.format(book.credit)
                                : '-',
                            style: const TextStyle(fontSize: 12.5),
                          ),
                        ),
                        DataCell(
                          _buildStatusPill(
                            reconciled ? 'RECONCILED' : 'OPEN',
                            reconciled
                                ? const Color(0xFFDCFCE7)
                                : const Color(0xFFFEE2E2),
                            reconciled
                                ? const Color(0xFF15803D)
                                : const Color(0xFFB91C1C),
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildRadioCircle({
    required bool selected,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: !enabled
                  ? const Color(0xFFCBD5E1)
                  : (selected
                      ? const Color(0xFF2563EB)
                      : const Color(0xFF64748B)),
              width: selected ? 5 : 1.5,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPanelHeader(String title, String badgeText) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        color: Color(0xFFF8FAFC),
        border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              title,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1E293B),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: const Color(0xFFE2E8F0),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              badgeText,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF475569),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusPill(String text, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }

  InputDecoration _inputDecoration() {
    return InputDecoration(
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
      ),
    );
  }
}

class _ReconKpiCard extends StatelessWidget {
  final String label;
  final String value;
  final String sub;
  final Color borderColor;
  final Color bgColor;
  final Color valueColor;
  final Color? badgeBg;

  const _ReconKpiCard({
    required this.label,
    required this.value,
    required this.sub,
    this.borderColor = const Color(0xFFE2E8F0),
    this.bgColor = Colors.white,
    this.valueColor = const Color(0xFF0F172A),
    this.badgeBg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.all(16),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11.5,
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
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: valueColor,
              ),
            ),
          ),
          const SizedBox(height: 6),
          if (badgeBg != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: badgeBg,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                sub,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            )
          else
            Text(
              sub,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11.5,
                color: Color(0xFF64748B),
              ),
            ),
        ],
      ),
    );
  }
}
