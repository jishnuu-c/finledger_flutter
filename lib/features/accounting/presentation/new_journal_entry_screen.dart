import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/has_permission.dart';
import '../data/models/account_model.dart';
import '../data/models/journal_entry_model.dart';
import '../data/services/accounting_api_error.dart';
import '../data/services/accounting_service.dart';
import 'widgets/accounting_service_resolver.dart';

class _JournalLineDraft {
  int lineNo;
  int? accountId;
  int? costCenterId;
  final TextEditingController descriptionController = TextEditingController();
  final TextEditingController debitController =
      TextEditingController(text: '0');
  final TextEditingController creditController =
      TextEditingController(text: '0');

  _JournalLineDraft({required this.lineNo});

  double get debit =>
      double.tryParse(debitController.text.replaceAll(',', '').trim()) ?? 0.0;
  double get credit =>
      double.tryParse(creditController.text.replaceAll(',', '').trim()) ?? 0.0;

  void dispose() {
    descriptionController.dispose();
    debitController.dispose();
    creditController.dispose();
  }
}

class NewJournalEntryScreen extends ConsumerStatefulWidget {
  final int? journalId;
  final AccountingService? accountingServiceOverride;
  final Set<String>? grantedPermissionsOverride;

  const NewJournalEntryScreen({
    super.key,
    this.journalId,
    this.accountingServiceOverride,
    this.grantedPermissionsOverride,
  });

  @override
  ConsumerState<NewJournalEntryScreen> createState() =>
      _NewJournalEntryScreenState();
}

class _NewJournalEntryScreenState extends ConsumerState<NewJournalEntryScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _referenceController = TextEditingController();
  final TextEditingController _narrationController = TextEditingController();
  final TextEditingController _exchangeRateController =
      TextEditingController(text: '1');
  final NumberFormat _amtFmt = NumberFormat('#,##0.00', 'en_US');

  // Exact Angular palette tokens
  static const Color _titleColor = Color(0xFF0F172A);
  static const Color _subtitleColor = Color(0xFF64748B);
  static const Color _cardTitleColor = Color(0xFF1E293B);
  static const Color _primaryBlue = Color(0xFF2563EB);
  static const Color _darkSlate = Color(0xFF0F172A);
  static const Color _borderColor = Color(0xFFE2E8F0);
  static const Color _inputBorder = Color(0xFFCBD5E1);
  static const Color _tableHeaderBg = Color(0xFFF8FAFC);
  static const Color _rowDivider = Color(0xFFF1F5F9);
  static const Color _dangerRed = Color(0xFFDC2626);
  static const Color _disabledBtnBg = Color(0xFF94A3B8);

  late final AccountingService _accountingService;
  bool _serviceInitialized = false;

  List<Account> _postingAccounts = const [];
  List<CostCenter> _costCenters = const [];
  final List<_JournalLineDraft> _lines = [];

  String _entryDate = DateTime.now().toIso8601String().substring(0, 10);
  String _currencyCode = 'AED';
  String? _entryNo;

  bool _isLoading = true;
  bool _isSubmitting = false;
  bool _showValidationErrors = false;
  String? _loadError;

  bool get _isEditMode => widget.journalId != null;

  static const List<String> _currencies = ['AED', 'SAR', 'USD', 'EUR', 'GBP'];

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
      _loadInitialData();
    }
  }

  @override
  void dispose() {
    _referenceController.dispose();
    _narrationController.dispose();
    _exchangeRateController.dispose();
    for (final l in _lines) {
      l.dispose();
    }
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });

    try {
      final results = await Future.wait<dynamic>([
        _accountingService.getPostingAccounts(),
        _accountingService.getCostCenters(activeOnly: true),
      ]);

      final accounts = results[0] as List<Account>;
      final costCenters = results[1] as List<CostCenter>;

      JournalEntry? existing;
      if (widget.journalId != null) {
        existing = await _accountingService.getJournalEntryById(
          widget.journalId!,
        );
        if (!mounted) return;
        if (existing.status.toUpperCase() != 'DRAFT') {
          final l = context.l10n;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(l.onlyDraftEditableMsg(existing.status)),
              backgroundColor: const Color(0xFFD97706),
            ),
          );
          _navigateBack();
          return;
        }
      }

      if (!mounted) return;

      for (final old in _lines) {
        old.dispose();
      }
      _lines.clear();

      if (existing != null) {
        _entryNo = existing.entryNo;
        _entryDate = existing.entryDate;
        _referenceController.text = existing.reference;
        _narrationController.text = existing.narration;
        _currencyCode = _currencies.contains(existing.currencyCode)
            ? existing.currencyCode
            : 'AED';
        _exchangeRateController.text = existing.exchangeRate == 1.0
            ? '1'
            : existing.exchangeRate.toString();

        for (var i = 0; i < existing.lines.length; i++) {
          final src = existing.lines[i];
          final draft = _JournalLineDraft(lineNo: i + 1)
            ..accountId = src.accountId
            ..costCenterId = src.costCenterId;
          draft.descriptionController.text = src.description;
          draft.debitController.text =
              src.debit > 0 ? src.debit.toStringAsFixed(2) : '0';
          draft.creditController.text =
              src.credit > 0 ? src.credit.toStringAsFixed(2) : '0';
          _lines.add(draft);
        }
      }

      while (_lines.length < 2) {
        _lines.add(_JournalLineDraft(lineNo: _lines.length + 1));
      }

      setState(() {
        _postingAccounts = accounts;
        _costCenters = costCenters;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = extractAccountingApiError(e);
      });
    }
  }

  BalancedLinesValidationResult get _validationResult =>
      BalancedLinesValidator.validate(
        _lines.map((l) => (debit: l.debit, credit: l.credit)).toList(),
      );

  bool get _allLinesHaveAccounts =>
      _lines.every((l) => l.accountId != null && l.accountId! > 0);

  bool get _isExchangeRateValid {
    final rate = double.tryParse(_exchangeRateController.text.trim());
    return rate != null && rate >= 0.000001;
  }

  bool get _canSubmit =>
      !_isSubmitting &&
      _entryDate.isNotEmpty &&
      _isExchangeRateValid &&
      _allLinesHaveAccounts &&
      _validationResult.isValid;

  Account? _findAccount(int? id) {
    if (id == null) return null;
    for (final a in _postingAccounts) {
      if (a.id == id) return a;
    }
    return null;
  }

  void _addLine() {
    setState(() {
      _lines.add(_JournalLineDraft(lineNo: _lines.length + 1));
    });
  }

  void _removeLine(int index) {
    final l = context.l10n;
    if (_lines.length <= 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l.minTwoLinesRequired)),
      );
      return;
    }
    setState(() {
      final removed = _lines.removeAt(index);
      removed.dispose();
      for (var i = 0; i < _lines.length; i++) {
        _lines[i].lineNo = i + 1;
      }
    });
  }

  void _onDebitChanged(int index, String value) {
    final numeric =
        double.tryParse(value.replaceAll(',', '').trim()) ?? 0.0;
    if (numeric > 0 && _lines[index].credit > 0) {
      _lines[index].creditController.text = '0';
    }
    setState(() {});
  }

  void _onCreditChanged(int index, String value) {
    final numeric =
        double.tryParse(value.replaceAll(',', '').trim()) ?? 0.0;
    if (numeric > 0 && _lines[index].debit > 0) {
      _lines[index].debitController.text = '0';
    }
    setState(() {});
  }

  Future<void> _pickEntryDate() async {
    final initial = DateTime.tryParse(_entryDate) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _entryDate = picked.toIso8601String().substring(0, 10);
    });
  }

  String _formatDateDisplay(String iso) {
    final parts = iso.split('-');
    if (parts.length == 3) {
      return '${parts[2]} - ${parts[1]} - ${parts[0]}';
    }
    return iso;
  }

  Future<void> _openAccountPicker(int lineIndex) async {
    final isMobile = MediaQuery.of(context).size.width < 768;
    final picker = _PostingAccountPickerDialog(
      accounts: _postingAccounts,
      selectedAccountId: _lines[lineIndex].accountId,
    );

    final picked = isMobile
        ? await showModalBottomSheet<Account>(
            context: context,
            isScrollControlled: true,
            useSafeArea: true,
            backgroundColor: Colors.white,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
            ),
            builder: (_) =>
                FractionallySizedBox(heightFactor: 0.78, child: picker),
          )
        : await showDialog<Account>(
            context: context,
            builder: (_) => Dialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              child: ConstrainedBox(
                constraints:
                    const BoxConstraints(maxWidth: 540, maxHeight: 620),
                child: picker,
              ),
            ),
          );

    if (picked != null && mounted) {
      setState(() => _lines[lineIndex].accountId = picked.id);
    }
  }

  Future<void> _submit({required bool postImmediately}) async {
    final l = context.l10n;
    setState(() => _showValidationErrors = true);
    if (!_formKey.currentState!.validate() || !_canSubmit) {
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final lineRequests = _lines
          .map(
            (line) => JournalLineRequest(
              accountId: line.accountId!,
              costCenterId: line.costCenterId,
              description: line.descriptionController.text.trim().isEmpty
                  ? null
                  : line.descriptionController.text.trim(),
              debit: line.debit,
              credit: line.credit,
            ),
          )
          .toList();

      final request = CreateJournalEntryRequest(
        entryDate: _entryDate,
        reference: _referenceController.text.trim().isEmpty
            ? null
            : _referenceController.text.trim(),
        narration: _narrationController.text.trim().isEmpty
            ? null
            : _narrationController.text.trim(),
        sourceType: 'MANUAL',
        currencyCode: _currencyCode,
        exchangeRate:
            double.tryParse(_exchangeRateController.text.trim()) ?? 1.0,
        lines: lineRequests,
        postImmediately: postImmediately,
      );

      late final JournalEntry result;
      if (_isEditMode) {
        final updated = await _accountingService.updateJournalEntry(
          widget.journalId!,
          request,
        );
        result = postImmediately
            ? await _accountingService.postJournalEntryById(updated.id)
            : updated;
      } else {
        result = await _accountingService.createJournalEntry(request);
      }

      if (!mounted) return;
      final actionVerb = postImmediately
          ? l.actionPosted
          : (_isEditMode ? l.actionUpdated : l.actionSavedAsDraft);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l.journalEntrySavedMsg(result.entryNo, actionVerb)),
          backgroundColor: const Color(0xFF16A34A),
        ),
      );
      _navigateBack();
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(extractAccountingApiError(e)),
          backgroundColor: _dangerRed,
        ),
      );
    }
  }

  void _navigateBack() {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop(true);
    } else {
      context.go(AppRoutes.accountingJournals);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 768;
    final validation = _validationResult;

    return Scaffold(
      backgroundColor: AppColors.contentBackground,
      body: SafeArea(
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: _primaryBlue),
              )
            : _loadError != null
                ? _buildErrorState()
                : Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        Expanded(
                          child: ListView(
                            padding: EdgeInsetsDirectional.fromSTEB(
                              isMobile ? 16 : 24,
                              isMobile ? 16 : 24,
                              isMobile ? 16 : 24,
                              isMobile ? 24 : 32,
                            ),
                            children: [
                              _buildPageHeader(context, isMobile),
                              const SizedBox(height: 20),
                              _buildHeaderCard(context, isMobile),
                              const SizedBox(height: 20),
                              _buildLinesCard(context, isMobile, validation),
                              if (!isMobile) ...[
                                const SizedBox(height: 20),
                                _buildDesktopActionsBar(),
                              ],
                            ],
                          ),
                        ),
                        if (isMobile) _buildMobileStickyActionsBar(),
                      ],
                    ),
                  ),
      ),
    );
  }

  Widget _buildPageHeader(BuildContext context, bool isMobile) {
    final l = context.l10n;
    final titleText = _isEditMode
        ? '${l.edit}${_entryNo != null ? ' ($_entryNo)' : ''}'
        : l.newJournalEntry;

    final titleBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          titleText,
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
          style: const TextStyle(fontSize: 14, color: _subtitleColor),
        ),
      ],
    );

    final cancelBtn = OutlinedButton(
      onPressed: _isSubmitting ? null : _navigateBack,
      style: OutlinedButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF334155),
        side: const BorderSide(color: _inputBorder),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
      ),
      child: Text(l.cancel),
    );

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(child: titleBlock),
        const SizedBox(width: 12),
        cancelBtn,
      ],
    );
  }

  Widget _buildErrorState() {
    final l = context.l10n;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 40, color: _dangerRed),
            const SizedBox(height: 12),
            Text(
              _loadError!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: _subtitleColor),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _loadInitialData,
              icon: const Icon(Icons.refresh, size: 18),
              label: Text(l.retryLabel),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderCard(BuildContext context, bool isMobile) {
    final l = context.l10n;

    final entryDateField = _AngularField(
      label: '${l.entryDateLabel} *',
      child: InkWell(
        onTap: _pickEntryDate,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: _inputBorder),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  _formatDateDisplay(_entryDate),
                  style: const TextStyle(
                    fontSize: 14,
                    color: _cardTitleColor,
                  ),
                ),
              ),
              const Icon(
                Icons.calendar_today_outlined,
                size: 16,
                color: _cardTitleColor,
              ),
            ],
          ),
        ),
      ),
    );

    final referenceField = _AngularField(
      label: l.reference,
      child: TextFormField(
        controller: _referenceController,
        style: const TextStyle(fontSize: 14, color: _cardTitleColor),
        decoration: _angularInputDecoration(hintText: l.referencePlaceholder),
      ),
    );

    final currencyField = _AngularField(
      label: '${l.currency} *',
      child: DropdownButtonFormField<String>(
        key: ValueKey('je_curr_$_currencyCode'),
        initialValue: _currencyCode,
        isExpanded: true,
        style: const TextStyle(fontSize: 14, color: _cardTitleColor),
        decoration: _angularInputDecoration(),
        items: _currencies
            .map((c) => DropdownMenuItem<String>(value: c, child: Text(c)))
            .toList(),
        onChanged: (val) {
          if (val != null) setState(() => _currencyCode = val);
        },
      ),
    );

    final exchangeRateField = _AngularField(
      label: l.exchangeRateLabel,
      child: TextFormField(
        controller: _exchangeRateController,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        style: const TextStyle(fontSize: 14, color: _cardTitleColor),
        decoration: _angularInputDecoration(),
        onChanged: (_) => setState(() {}),
        validator: (val) {
          final rate = double.tryParse(val?.trim() ?? '');
          if (rate == null || rate <= 0) return l.validationRequired;
          return null;
        },
      ),
    );

    final narrationField = _AngularField(
      label: l.narration,
      child: TextFormField(
        controller: _narrationController,
        style: const TextStyle(fontSize: 14, color: _cardTitleColor),
        decoration: _angularInputDecoration(hintText: l.narration),
      ),
    );

    return _AngularCard(
      padding: EdgeInsets.all(isMobile ? 16 : 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l.voucherHeaderTitle,
            style: const TextStyle(
              fontSize: 17.5,
              fontWeight: FontWeight.w600,
              color: _cardTitleColor,
            ),
          ),
          const SizedBox(height: 16),
          if (isMobile) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: entryDateField),
                const SizedBox(width: 12),
                Expanded(child: referenceField),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: currencyField),
                const SizedBox(width: 12),
                Expanded(child: exchangeRateField),
              ],
            ),
            const SizedBox(height: 14),
            narrationField,
          ] else ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: entryDateField),
                const SizedBox(width: 16),
                Expanded(child: referenceField),
                const SizedBox(width: 16),
                Expanded(child: currencyField),
                const SizedBox(width: 16),
                Expanded(child: exchangeRateField),
              ],
            ),
            const SizedBox(height: 16),
            narrationField,
          ],
        ],
      ),
    );
  }

  Widget _buildLinesCard(
    BuildContext context,
    bool isMobile,
    BalancedLinesValidationResult validation,
  ) {
    final l = context.l10n;

    return _AngularCard(
      padding: EdgeInsets.all(isMobile ? 16 : 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                l.journalLinesTitle,
                style: const TextStyle(
                  fontSize: 17.5,
                  fontWeight: FontWeight.w600,
                  color: _cardTitleColor,
                ),
              ),
              OutlinedButton.icon(
                onPressed: _addLine,
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF334155),
                  side: const BorderSide(color: _inputBorder),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  minimumSize: const Size(0, 32),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                icon: const Icon(Icons.add, size: 15),
                label: Text(l.addEntryLineBtn),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (isMobile)
            _buildMobileLineCards(context)
          else
            _buildDesktopLinesTable(context),
          const SizedBox(height: 16),
          _buildBalanceSummaryBar(context, isMobile, validation),
        ],
      ),
    );
  }

  Widget _buildDesktopLinesTable(BuildContext context) {
    final l = context.l10n;
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: constraints.maxWidth < 720 ? 720 : constraints.maxWidth,
            ),
            child: Table(
              columnWidths: const {
                0: FlexColumnWidth(0.5),
                1: FlexColumnWidth(3.5),
                2: FlexColumnWidth(2.0),
                3: FlexColumnWidth(1.5),
                4: FlexColumnWidth(1.5),
                5: FlexColumnWidth(0.9),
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
                    const _TableHeaderCell('#', align: TextAlign.center),
                    _TableHeaderCell('${l.colAccount.toUpperCase()} *'),
                    _TableHeaderCell(l.costCenter.toUpperCase()),
                    _TableHeaderCell(
                      l.debit.toUpperCase(),
                      align: TextAlign.right,
                    ),
                    _TableHeaderCell(
                      l.credit.toUpperCase(),
                      align: TextAlign.right,
                    ),
                    _TableHeaderCell(
                      l.action.toUpperCase(),
                      align: TextAlign.center,
                    ),
                  ],
                ),
                for (var i = 0; i < _lines.length; i++)
                  _buildDesktopLineRow(context, i),
              ],
            ),
          ),
        );
      },
    );
  }

  TableRow _buildDesktopLineRow(BuildContext context, int index) {
    final l = context.l10n;
    final line = _lines[index];
    final selectedAcc = _findAccount(line.accountId);
    final showAccError = _showValidationErrors && line.accountId == null;

    return TableRow(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          child: Text(
            '${line.lineNo}',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'monospace',
              fontSize: 13.5,
              color: _cardTitleColor,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InkWell(
                key: Key('journal_line_account_$index'),
                onTap: () => _openAccountPicker(index),
                borderRadius: BorderRadius.circular(6),
                child: Container(
                  height: 38,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: showAccError ? _dangerRed : _inputBorder,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          selectedAcc != null
                              ? '${selectedAcc.code} - ${selectedAcc.name} (${selectedAcc.accountType.code})'
                              : l.selectGlAccountPlaceholder,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.5,
                            color: selectedAcc != null
                                ? _cardTitleColor
                                : const Color(0xFF475569),
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.keyboard_arrow_down,
                        size: 18,
                        color: _cardTitleColor,
                      ),
                    ],
                  ),
                ),
              ),
              if (showAccError)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    '${l.colAccount} ${l.validationRequired}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: _dangerRed,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: DropdownButtonFormField<int?>(
            key: Key('journal_line_cc_$index'),
            initialValue: _costCenters.any((c) => c.id == line.costCenterId)
                ? line.costCenterId
                : null,
            isExpanded: true,
            style: const TextStyle(fontSize: 13.5, color: _cardTitleColor),
            decoration: _angularInputDecoration(verticalPadding: 8),
            items: [
              DropdownMenuItem<int?>(
                value: null,
                child: Text(
                  l.allOptionPlaceholder,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              ..._costCenters.map(
                (c) => DropdownMenuItem<int?>(
                  value: c.id,
                  child: Text(
                    c.displayLabel,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
            onChanged: (val) => setState(() => line.costCenterId = val),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: TextFormField(
            key: Key('journal_line_debit_$index'),
            controller: line.debitController,
            textAlign: TextAlign.right,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: const TextStyle(
              fontFamily: 'monospace',
              fontSize: 13.5,
              color: _cardTitleColor,
            ),
            decoration: _angularInputDecoration(
              hintText: '0.00',
              verticalPadding: 8,
            ),
            onChanged: (v) => _onDebitChanged(index, v),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: TextFormField(
            key: Key('journal_line_credit_$index'),
            controller: line.creditController,
            textAlign: TextAlign.right,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: const TextStyle(
              fontFamily: 'monospace',
              fontSize: 13.5,
              color: _cardTitleColor,
            ),
            decoration: _angularInputDecoration(
              hintText: '0.00',
              verticalPadding: 8,
            ),
            onChanged: (v) => _onCreditChanged(index, v),
          ),
        ),
        Center(
          child: IconButton(
            tooltip: l.removeLineTooltip,
            onPressed: _lines.length > 2 ? () => _removeLine(index) : null,
            icon: Icon(
              Icons.close,
              size: 18,
              color: _lines.length > 2 ? _dangerRed : _inputBorder,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMobileLineCards(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < _lines.length; i++) ...[
          _buildSingleMobileLineCard(context, i),
          if (i < _lines.length - 1) const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _buildSingleMobileLineCard(BuildContext context, int index) {
    final l = context.l10n;
    final line = _lines[index];
    final selectedAcc = _findAccount(line.accountId);
    final showAccError = _showValidationErrors && line.accountId == null;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _tableHeaderBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: _borderColor),
                ),
                child: Text(
                  '#${line.lineNo}',
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _cardTitleColor,
                  ),
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: l.removeLineTooltip,
                onPressed: _lines.length > 2 ? () => _removeLine(index) : null,
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  Icons.close,
                  size: 18,
                  color: _lines.length > 2 ? _dangerRed : _inputBorder,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _AngularField(
            label: '${l.colAccount} *',
            child: InkWell(
              key: Key('journal_line_account_$index'),
              onTap: () => _openAccountPicker(index),
              borderRadius: BorderRadius.circular(6),
              child: Container(
                height: 40,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: showAccError ? _dangerRed : _inputBorder,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        selectedAcc != null
                            ? '${selectedAcc.code} - ${selectedAcc.name} (${selectedAcc.accountType.code})'
                            : l.selectGlAccountPlaceholder,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          color: selectedAcc != null
                              ? _cardTitleColor
                              : const Color(0xFF475569),
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.keyboard_arrow_down,
                      size: 18,
                      color: _cardTitleColor,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (showAccError)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                '${l.colAccount} ${l.validationRequired}',
                style: const TextStyle(
                  fontSize: 11.5,
                  color: _dangerRed,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          const SizedBox(height: 10),
          _AngularField(
            label: l.costCenter,
            child: DropdownButtonFormField<int?>(
              key: Key('journal_line_cc_$index'),
              initialValue: _costCenters.any((c) => c.id == line.costCenterId)
                  ? line.costCenterId
                  : null,
              isExpanded: true,
              style: const TextStyle(fontSize: 13.5, color: _cardTitleColor),
              decoration: _angularInputDecoration(verticalPadding: 8),
              items: [
                DropdownMenuItem<int?>(
                  value: null,
                  child: Text(
                    l.allOptionPlaceholder,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                ..._costCenters.map(
                  (c) => DropdownMenuItem<int?>(
                    value: c.id,
                    child: Text(
                      c.displayLabel,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
              onChanged: (val) => setState(() => line.costCenterId = val),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _AngularField(
                  label: l.debit,
                  child: TextFormField(
                    key: Key('journal_line_debit_$index'),
                    controller: line.debitController,
                    textAlign: TextAlign.right,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 13.5,
                      color: _cardTitleColor,
                    ),
                    decoration: _angularInputDecoration(
                      hintText: '0.00',
                      verticalPadding: 8,
                    ),
                    onChanged: (v) => _onDebitChanged(index, v),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _AngularField(
                  label: l.credit,
                  child: TextFormField(
                    key: Key('journal_line_credit_$index'),
                    controller: line.creditController,
                    textAlign: TextAlign.right,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 13.5,
                      color: _cardTitleColor,
                    ),
                    decoration: _angularInputDecoration(
                      hintText: '0.00',
                      verticalPadding: 8,
                    ),
                    onChanged: (v) => _onCreditChanged(index, v),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBalanceSummaryBar(
    BuildContext context,
    bool isMobile,
    BalancedLinesValidationResult res,
  ) {
    final l = context.l10n;
    final isBalanced = res.isValid;

    String badgeText;
    if (isBalanced) {
      badgeText = l.balancedWithTotalMsg(_amtFmt.format(res.totalDebit));
    } else if (_lines.length < 2) {
      badgeText = l.minTwoLinesRequired;
    } else if (res.difference > 0) {
      badgeText = l.outOfBalanceByMsg(_amtFmt.format(res.difference));
    } else {
      badgeText = l.enterDebitCreditMsg;
    }

    final statusBadge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: isBalanced ? const Color(0xFFDCFCE7) : const Color(0xFFFEF3C7),
        borderRadius: BorderRadius.circular(9999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isBalanced ? Icons.check : Icons.warning_amber_rounded,
            size: 16,
            color:
                isBalanced ? const Color(0xFF15803D) : const Color(0xFF92400E),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              badgeText,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: isBalanced
                    ? const Color(0xFF15803D)
                    : const Color(0xFF92400E),
              ),
            ),
          ),
        ],
      ),
    );

    final totals = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _TotalMetric(
          label: '${l.totalDebitLabel}:',
          value: _amtFmt.format(res.totalDebit),
        ),
        const SizedBox(width: 24),
        _TotalMetric(
          label: '${l.totalCreditLabel}:',
          value: _amtFmt.format(res.totalCredit),
        ),
        const SizedBox(width: 24),
        _TotalMetric(
          label: '${l.difference}:',
          value: _amtFmt.format(res.difference),
          valueColor: res.difference > 0 ? _dangerRed : _titleColor,
        ),
      ],
    );

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 14 : 20,
        vertical: 14,
      ),
      decoration: BoxDecoration(
        color: _tableHeaderBg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: _borderColor),
      ),
      child: isMobile
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(alignment: AlignmentDirectional.centerStart, child: statusBadge),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _TotalMetric(
                        label: '${l.totalDebitLabel}:',
                        value: _amtFmt.format(res.totalDebit),
                        alignStart: true,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _TotalMetric(
                        label: '${l.totalCreditLabel}:',
                        value: _amtFmt.format(res.totalCredit),
                        alignStart: true,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _TotalMetric(
                        label: '${l.difference}:',
                        value: _amtFmt.format(res.difference),
                        valueColor: res.difference > 0 ? _dangerRed : _titleColor,
                      ),
                    ),
                  ],
                ),
              ],
            )
          : Wrap(
              spacing: 16,
              runSpacing: 12,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                statusBadge,
                totals,
              ],
            ),
    );
  }

  Widget _buildDesktopActionsBar() {
    final l = context.l10n;
    final enabled = _canSubmit;

    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        HasPermission(
          permission: 'JOURNAL_CREATE',
          grantedPermissionsOverride: widget.grantedPermissionsOverride,
          child: ElevatedButton(
            key: const Key('journal_save_draft_btn'),
            onPressed: enabled ? () => _submit(postImmediately: false) : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: _darkSlate,
              disabledBackgroundColor: _disabledBtnBg,
              foregroundColor: Colors.white,
              disabledForegroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
              ),
              textStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
            child: Text(l.save),
          ),
        ),
        const SizedBox(width: 14),
        HasPermission(
          permission: 'JOURNAL_POST',
          grantedPermissionsOverride: widget.grantedPermissionsOverride,
          child: ElevatedButton(
            key: const Key('journal_post_btn'),
            onPressed: enabled ? () => _submit(postImmediately: true) : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: _primaryBlue,
              disabledBackgroundColor: _disabledBtnBg,
              foregroundColor: Colors.white,
              disabledForegroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
              ),
              textStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_isSubmitting) ...[
                  const SizedBox(
                    width: 15,
                    height: 15,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Text(l.postThisEntryLabel),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMobileStickyActionsBar() {
    final l = context.l10n;
    final enabled = _canSubmit;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(top: BorderSide(color: _borderColor)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: HasPermission(
              permission: 'JOURNAL_CREATE',
              grantedPermissionsOverride: widget.grantedPermissionsOverride,
              child: ElevatedButton(
                key: const Key('journal_save_draft_btn'),
                onPressed:
                    enabled ? () => _submit(postImmediately: false) : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _darkSlate,
                  disabledBackgroundColor: _disabledBtnBg,
                  foregroundColor: Colors.white,
                  disabledForegroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                child: Text(l.save),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: HasPermission(
              permission: 'JOURNAL_POST',
              grantedPermissionsOverride: widget.grantedPermissionsOverride,
              child: ElevatedButton(
                key: const Key('journal_post_btn'),
                onPressed:
                    enabled ? () => _submit(postImmediately: true) : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _primaryBlue,
                  disabledBackgroundColor: _disabledBtnBg,
                  foregroundColor: Colors.white,
                  disabledForegroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (_isSubmitting) ...[
                      const SizedBox(
                        width: 15,
                        height: 15,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Text(l.postThisEntryLabel),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _angularInputDecoration({
    String? hintText,
    double verticalPadding = 9,
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(fontSize: 14, color: Color(0xFF94A3B8)),
      isDense: true,
      filled: true,
      fillColor: Colors.white,
      contentPadding: EdgeInsets.symmetric(
        horizontal: 12,
        vertical: verticalPadding,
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
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: const BorderSide(color: _dangerRed),
      ),
    );
  }
}

class _AngularCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const _AngularCard({
    required this.child,
    this.padding = const EdgeInsets.all(24),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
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
      child: child,
    );
  }
}

class _AngularField extends StatelessWidget {
  final String label;
  final Widget child;

  const _AngularField({required this.label, required this.child});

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

class _TableHeaderCell extends StatelessWidget {
  final String text;
  final TextAlign align;

  const _TableHeaderCell(this.text, {this.align = TextAlign.left});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      child: Text(
        text,
        textAlign: align,
        style: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: Color(0xFF475569),
        ),
      ),
    );
  }
}

class _TotalMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;
  final bool alignStart;

  const _TotalMetric({
    required this.label,
    required this.value,
    this.valueColor = const Color(0xFF0F172A),
    this.alignStart = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment:
          alignStart ? CrossAxisAlignment.start : CrossAxisAlignment.end,
      children: [
        Text(
          label.toUpperCase(),
          style: const TextStyle(
            fontSize: 11.5,
            color: Color(0xFF64748B),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontFamily: 'monospace',
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}

class _PostingAccountPickerDialog extends StatefulWidget {
  final List<Account> accounts;
  final int? selectedAccountId;

  const _PostingAccountPickerDialog({
    required this.accounts,
    required this.selectedAccountId,
  });

  @override
  State<_PostingAccountPickerDialog> createState() =>
      _PostingAccountPickerDialogState();
}

class _PostingAccountPickerDialogState
    extends State<_PostingAccountPickerDialog> {
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final query = _searchCtrl.text.trim().toLowerCase();
    final filtered = query.isEmpty
        ? widget.accounts
        : widget.accounts
            .where(
              (a) =>
                  a.code.toLowerCase().contains(query) ||
                  a.name.toLowerCase().contains(query),
            )
            .toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 10, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  l.selectGlAccountLabel,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close, color: Color(0xFF94A3B8)),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(
            controller: _searchCtrl,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search, size: 18),
              hintText: l.searchAccount,
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(6),
                borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        const Divider(height: 1, color: Color(0xFFE2E8F0)),
        Expanded(
          child: ListView.separated(
            itemCount: filtered.length,
            separatorBuilder: (_, _) =>
                const Divider(height: 1, color: Color(0xFFF1F5F9)),
            itemBuilder: (_, idx) {
              final acc = filtered[idx];
              final selected = acc.id == widget.selectedAccountId;
              return ListTile(
                selected: selected,
                selectedTileColor: const Color(0xFFEFF6FF),
                title: Text(
                  '${acc.code} - ${acc.name} (${acc.accountType.code})',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF0F172A),
                  ),
                ),
                trailing: selected
                    ? const Icon(Icons.check, color: Color(0xFF2563EB))
                    : null,
                onTap: () => Navigator.of(context).pop(acc),
              );
            },
          ),
        ),
      ],
    );
  }
}
