import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/services/file_download_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/has_permission.dart';
import '../../auth/presentation/providers/auth_provider.dart';
import '../../sales/data/models/sales_models.dart';
import '../../sales/data/services/delivery_note_service.dart';
import '../../sales/data/services/sales_service.dart';
import '../data/models/crm_models.dart';
import '../data/services/crm_api_error.dart';
import '../data/services/crm_service.dart';
import '../data/services/crm_service_resolver.dart';

class _EditableQuotationLine {
  int? itemId;
  final TextEditingController descriptionCtrl;
  final TextEditingController qtyCtrl;
  final TextEditingController priceCtrl;
  final TextEditingController discountCtrl;
  int? taxRateId;

  _EditableQuotationLine({
    this.itemId,
    String description = '',
    double qty = 1.0,
    double price = 0.0,
    double discountPct = 0.0,
    this.taxRateId,
  })  : descriptionCtrl = TextEditingController(text: description),
        qtyCtrl = TextEditingController(
          text: qty == qty.roundToDouble() ? qty.toInt().toString() : '$qty',
        ),
        priceCtrl = TextEditingController(
          text: price == 0.0 ? '0' : price.toStringAsFixed(2),
        ),
        discountCtrl = TextEditingController(
          text: discountPct == discountPct.roundToDouble()
              ? discountPct.toInt().toString()
              : '$discountPct',
        );

  void dispose() {
    descriptionCtrl.dispose();
    qtyCtrl.dispose();
    priceCtrl.dispose();
    discountCtrl.dispose();
  }
}

class QuotationFormScreen extends StatefulWidget {
  final int? quotationId;
  final int? initialOpportunityId;
  final int? initialCustomerId;
  final int? initialLeadId;
  final CrmService? crmService;
  final SalesService? salesService;

  const QuotationFormScreen({
    super.key,
    this.quotationId,
    this.initialOpportunityId,
    this.initialCustomerId,
    this.initialLeadId,
    this.crmService,
    this.salesService,
  });

  @override
  State<QuotationFormScreen> createState() => _QuotationFormScreenState();
}

class _QuotationFormScreenState extends State<QuotationFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late CrmService _crmService;
  late SalesService _salesService;
  bool _servicesInitialized = false;

  int? _editingId;
  CrmQuotation? _currentQuotation;
  String _quoteDate = DateTime.now().toIso8601String().split('T').first;
  String _validUntil = DateTime.now()
      .add(const Duration(days: 30))
      .toIso8601String()
      .split('T')
      .first;
  String _currencyCode = 'AED';
  late final TextEditingController _currencyCtrl =
      TextEditingController(text: _currencyCode);
  int? _selectedCustomerId;
  int? _selectedOpportunityId;
  int? _selectedLeadId;

  final List<_EditableQuotationLine> _lines = [];
  List<Customer> _customers = [];
  List<SalesItem> _items = [];
  List<SalesTaxRateOption> _taxRates = [];
  List<Opportunity> _opportunities = [];
  List<CrmQuotation> _recentQuotations = [];

  bool _isLoading = true;
  bool _isSaving = false;
  bool _isActioning = false;
  bool _showRecentQuotes = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _editingId = widget.quotationId;
    _selectedCustomerId = widget.initialCustomerId;
    _selectedOpportunityId = widget.initialOpportunityId;
    _selectedLeadId = widget.initialLeadId;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_servicesInitialized) {
      _crmService = resolveCrmService(context, override: widget.crmService);
      _salesService = resolveCrmSalesService(
        context,
        override: widget.salesService,
      );
      _currencyCode = _resolveBaseCurrency();
      _currencyCtrl.text = _currencyCode;
      _servicesInitialized = true;
      _loadInitialData();
    }
  }

  String _resolveBaseCurrency() {
    try {
      final c = ProviderScope.containerOf(context, listen: false)
          .read(authNotifierProvider)
          .user
          ?.company
          .currency;
      if (c != null && c.isNotEmpty) return c;
    } catch (_) {}
    return 'AED';
  }

  @override
  void dispose() {
    _currencyCtrl.dispose();
    for (final line in _lines) {
      line.dispose();
    }
    super.dispose();
  }

  double _round2(double v) => (v * 100).roundToDouble() / 100;

  double _taxRatePctFor(int? taxRateId) {
    if (taxRateId == null) return 0.0;
    for (final r in _taxRates) {
      if (r.id == taxRateId) return r.rate;
    }
    return 0.0;
  }

  int? get _defaultTaxRateId {
    if (_taxRates.isEmpty) return null;
    for (final r in _taxRates) {
      if (r.code.toUpperCase() == 'STANDARD' ||
          r.code.toUpperCase().contains('STD') ||
          r.rate == 5.0) {
        return r.id;
      }
    }
    return _taxRates.first.id;
  }

  double _rawLineNet(_EditableQuotationLine line) {
    final qty = double.tryParse(line.qtyCtrl.text) ?? 0.0;
    final price = double.tryParse(line.priceCtrl.text) ?? 0.0;
    final disc = (double.tryParse(line.discountCtrl.text) ?? 0.0).clamp(
      0.0,
      100.0,
    );
    return qty * price * (1.0 - disc / 100.0);
  }

  double _lineNet(_EditableQuotationLine line) => _round2(_rawLineNet(line));

  double get _subtotal =>
      _round2(_lines.fold(0.0, (sum, l) => sum + _rawLineNet(l)));

  double get _taxTotal => _round2(
        _lines.fold(
          0.0,
          (sum, l) =>
              sum + _rawLineNet(l) * _taxRatePctFor(l.taxRateId) / 100.0,
        ),
      );

  double get _grandTotal => _round2(_subtotal + _taxTotal);

  String _formatDisplayDate(String isoDate) {
    final parsed = DateTime.tryParse(isoDate.trim());
    if (parsed == null) return isoDate;
    return DateFormat('dd-MM-yyyy', 'en_US').format(parsed);
  }

  String _formatShortDate(String? raw) {
    if (raw == null || raw.trim().isEmpty) return '—';
    final parsed = DateTime.tryParse(raw.trim());
    if (parsed == null) return raw;
    return DateFormat('dd-MMM-yyyy', 'en_US').format(parsed);
  }

  Color _statusBg(String status) {
    switch (status.toUpperCase()) {
      case 'SENT':
        return const Color(0xFFE0F2FE);
      case 'ACCEPTED':
        return const Color(0xFFDCFCE7);
      case 'INVOICED':
        return const Color(0xFFF3E8FF);
      case 'REJECTED':
        return const Color(0xFFFEE2E2);
      default:
        return const Color(0xFFF1F5F9);
    }
  }

  Color _statusFg(String status) {
    switch (status.toUpperCase()) {
      case 'SENT':
        return const Color(0xFF0369A1);
      case 'ACCEPTED':
        return const Color(0xFF15803D);
      case 'INVOICED':
        return const Color(0xFF7E22CE);
      case 'REJECTED':
        return const Color(0xFFB91C1C);
      default:
        return const Color(0xFF475569);
    }
  }

  Future<void> _loadInitialData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final results = await Future.wait<dynamic>([
        _salesService.getCustomers(isActive: true, size: 200),
        _salesService.getCatalogItems(activeOnly: true, size: 500),
        _salesService.getTaxRates(),
        _crmService.getOpportunities(page: 0, size: 100),
        _crmService.getQuotations(page: 0, size: 10),
      ]);

      _customers = results[0] as List<Customer>;
      _items = results[1] as List<SalesItem>;
      _taxRates = results[2] as List<SalesTaxRateOption>;
      _opportunities = (results[3] as CrmPage<Opportunity>).content;
      _recentQuotations = (results[4] as CrmPage<CrmQuotation>).content;

      if (_editingId != null) {
        await _loadQuotationIntoForm(_editingId!);
      } else {
        _resetLinesWithBlank();
      }

      if (mounted) {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      if (mounted) {
        if (_lines.isEmpty) _resetLinesWithBlank();
        setState(() {
          _isLoading = false;
          _errorMessage = extractCrmErrorMessage(e, context.l10n.failedToLoadCrm);
        });
      }
    }
  }

  void _resetLinesWithBlank() {
    for (final line in _lines) {
      line.dispose();
    }
    _lines.clear();
    _lines.add(_EditableQuotationLine(taxRateId: _defaultTaxRateId));
  }

  void _startNewQuotation() {
    setState(() {
      _editingId = null;
      _currentQuotation = null;
      _quoteDate = DateTime.now().toIso8601String().split('T').first;
      _validUntil = DateTime.now()
          .add(const Duration(days: 30))
          .toIso8601String()
          .split('T')
          .first;
      _currencyCode = _resolveBaseCurrency();
      _currencyCtrl.text = _currencyCode;
      _selectedCustomerId = null;
      _selectedOpportunityId = null;
      _selectedLeadId = null;
      _resetLinesWithBlank();
    });
  }

  Future<void> _loadQuotationIntoForm(int id) async {
    final quote = await _crmService.getQuotationById(id);
    for (final line in _lines) {
      line.dispose();
    }
    _lines.clear();
    for (final qLine in quote.lines) {
      _lines.add(
        _EditableQuotationLine(
          itemId: qLine.itemId,
          description: qLine.description,
          qty: qLine.quantity,
          price: qLine.unitPrice,
          discountPct: qLine.discountPct,
          taxRateId: qLine.taxRateId ?? _defaultTaxRateId,
        ),
      );
    }
    if (_lines.isEmpty) {
      _lines.add(_EditableQuotationLine(taxRateId: _defaultTaxRateId));
    }
    _editingId = quote.id;
    _currentQuotation = quote;
    _quoteDate = quote.quoteDate.split('T').first;
    _validUntil = (quote.validUntil ?? _validUntil).split('T').first;
    _currencyCode = quote.currencyCode;
    _currencyCtrl.text = _currencyCode;
    _selectedCustomerId = quote.customerId;
    _selectedOpportunityId = quote.opportunityId;
    _selectedLeadId = quote.leadId;
  }

  void _addLine() {
    setState(() {
      _lines.add(_EditableQuotationLine(taxRateId: _defaultTaxRateId));
    });
  }

  void _removeLine(int index) {
    if (_lines.length <= 1) {
      _showSnackBar(context.l10n.minOneLineWarning, isError: true);
      return;
    }
    setState(() {
      _lines[index].dispose();
      _lines.removeAt(index);
    });
  }

  void _onSelectItem(_EditableQuotationLine line, int? itemId) {
    setState(() {
      line.itemId = itemId;
      if (itemId != null) {
        final found = _items.where((i) => i.id == itemId).firstOrNull;
        if (found != null) {
          line.descriptionCtrl.text = found.name;
          line.priceCtrl.text = found.unitPrice.toStringAsFixed(2);
          line.taxRateId = found.taxRateId ?? line.taxRateId ?? _defaultTaxRateId;
        }
      }
    });
  }

  void _showSnackBar(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? AppColors.error : AppColors.success,
      ),
    );
  }

  Future<void> _saveQuotation() async {
    final l10n = context.l10n;
    if (!_formKey.currentState!.validate()) {
      _showSnackBar(
        'Please fix validation errors on the quotation lines',
        isError: true,
      );
      return;
    }

    final request = QuotationRequest(
      opportunityId: _selectedOpportunityId,
      customerId: _selectedCustomerId,
      leadId: _selectedLeadId,
      quoteDate: _quoteDate,
      validUntil: _validUntil,
      currencyCode: _currencyCode,
      lines: _lines
          .asMap()
          .entries
          .map(
            (entry) => QuotationLineRequest(
              lineNo: entry.key + 1,
              itemId: entry.value.itemId,
              description: entry.value.descriptionCtrl.text.trim(),
              quantity: double.tryParse(entry.value.qtyCtrl.text) ?? 1.0,
              unitPrice: double.tryParse(entry.value.priceCtrl.text) ?? 0.0,
              discountPct:
                  double.tryParse(entry.value.discountCtrl.text) ?? 0.0,
              taxRateId: entry.value.taxRateId,
            ),
          )
          .toList(),
    );

    setState(() => _isSaving = true);
    try {
      final saved = _editingId != null
          ? await _crmService.updateQuotation(_editingId!, request)
          : await _crmService.createQuotation(request);

      final recentPage = await _crmService
          .getQuotations(page: 0, size: 10)
          .catchError(
            (_) => CrmPage<CrmQuotation>(
              content: _recentQuotations,
              totalElements: _recentQuotations.length,
              totalPages: 1,
              size: 10,
              number: 0,
              first: true,
              last: true,
            ),
          );

      if (mounted) {
        setState(() {
          _isSaving = false;
          _editingId = saved.id;
          _currentQuotation = saved;
          _recentQuotations = recentPage.content;
        });
        _showSnackBar('${l10n.quotationSavedSuccess} (${saved.quotationNo})');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        _showSnackBar(
          extractCrmErrorMessage(e, l10n.failedToLoadCrm),
          isError: true,
        );
      }
    }
  }

  Future<void> _sendQuotation() async {
    final l10n = context.l10n;
    if (_editingId == null) return;
    setState(() => _isActioning = true);
    try {
      final updated = await _crmService.sendQuotation(_editingId!);
      if (mounted) {
        setState(() {
          _isActioning = false;
          _currentQuotation = updated;
        });
        _showSnackBar(l10n.quotationSentSuccess);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isActioning = false);
        _showSnackBar(
          extractCrmErrorMessage(e, l10n.failedToLoadCrm),
          isError: true,
        );
      }
    }
  }

  Future<void> _acceptQuotation() async {
    final l10n = context.l10n;
    if (_editingId == null) return;
    setState(() => _isActioning = true);
    try {
      final updated = await _crmService.acceptQuotation(_editingId!);
      if (mounted) {
        setState(() {
          _isActioning = false;
          _currentQuotation = updated;
        });
        _showSnackBar(l10n.quotationAcceptedSuccess);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isActioning = false);
        _showSnackBar(
          extractCrmErrorMessage(e, l10n.failedToLoadCrm),
          isError: true,
        );
      }
    }
  }

  Future<void> _rejectQuotation() async {
    final l10n = context.l10n;
    if (_editingId == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.rejectQuotationConfirmTitle),
        content: Text(l10n.rejectQuotationConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
            ),
            child: Text(l10n.reject),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isActioning = true);
    try {
      final updated = await _crmService.rejectQuotation(_editingId!);
      if (mounted) {
        setState(() {
          _isActioning = false;
          _currentQuotation = updated;
        });
        _showSnackBar(l10n.quotationRejectedSuccess);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isActioning = false);
        _showSnackBar(
          extractCrmErrorMessage(e, l10n.failedToLoadCrm),
          isError: true,
        );
      }
    }
  }

  Future<void> _createDeliveryNote() async {
    final l10n = context.l10n;
    if (_editingId == null || _isActioning) return;

    setState(() => _isActioning = true);
    try {
      final dnService = ProviderScope.containerOf(
        context,
        listen: false,
      ).read(deliveryNoteServiceProvider);
      final dn = await dnService.createFromQuotation(_editingId!);
      if (!mounted) return;
      setState(() => _isActioning = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.dnReadyMsg(dn.deliveryNo)),
          backgroundColor: const Color(0xFF16A34A),
        ),
      );
      context.go('/sales/delivery-notes/${dn.id}');
    } catch (e) {
      if (!mounted) return;
      setState(() => _isActioning = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(extractCrmErrorMessage(e, l10n.failedToLoadCrm)),
          backgroundColor: const Color(0xFFDC2626),
        ),
      );
    }
  }

  Future<void> _convertToInvoice() async {
    final l10n = context.l10n;
    if (_editingId == null || _isActioning) return;

    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    var invoiceDate = today;
    var dueDate = '';
    final qNo = _currentQuotation?.quotationNo ?? '';
    final notesCtrl = TextEditingController(
      text: qNo.isNotEmpty ? '${l10n.convertedFromQuotationPrefix} $qNo' : '',
    );

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(l10n.convertToInvoiceLabel),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.invoiceDate,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF334155),
                  ),
                ),
                const SizedBox(height: 6),
                InkWell(
                  onTap: () async {
                    final initial = DateTime.tryParse(invoiceDate) ?? DateTime.now();
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: initial,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2035),
                    );
                    if (picked != null) {
                      setDialogState(() {
                        invoiceDate = DateFormat('yyyy-MM-dd').format(picked);
                      });
                    }
                  },
                  child: InputDecorator(
                    decoration: _inputDecoration(),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(invoiceDate),
                        const Icon(Icons.calendar_today_outlined, size: 16),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 12,
                  children: [
                    TextButton(
                      onPressed: () =>
                          setDialogState(() => invoiceDate = _quoteDate),
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(l10n.useQuotationDateLabel),
                    ),
                    TextButton(
                      onPressed: () => setDialogState(() => invoiceDate = today),
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(l10n.useTodayLabel),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  l10n.dueDateOptionalLabel,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF334155),
                  ),
                ),
                const SizedBox(height: 6),
                InkWell(
                  onTap: () async {
                    final initial = DateTime.tryParse(dueDate) ?? DateTime.now();
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: initial,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2035),
                    );
                    if (picked != null) {
                      setDialogState(() {
                        dueDate = DateFormat('yyyy-MM-dd').format(picked);
                      });
                    }
                  },
                  child: InputDecorator(
                    decoration: _inputDecoration(),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          dueDate.isEmpty ? '—' : dueDate,
                          style: TextStyle(
                            color: dueDate.isEmpty
                                ? const Color(0xFF94A3B8)
                                : const Color(0xFF0F172A),
                          ),
                        ),
                        if (dueDate.isNotEmpty)
                          GestureDetector(
                            onTap: () => setDialogState(() => dueDate = ''),
                            child: const Icon(Icons.close, size: 16),
                          )
                        else
                          const Icon(Icons.calendar_today_outlined, size: 16),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.leaveBlankTermsHint,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  l10n.notesPaymentTermsLabel,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF334155),
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: notesCtrl,
                  maxLines: 3,
                  decoration: _inputDecoration(hintText: l10n.addInvoiceNotesHint),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
              ),
              child: Text(l10n.createDraftInvoiceLabel),
            ),
          ],
        ),
      ),
    );

    final notesText = notesCtrl.text.trim();
    notesCtrl.dispose();
    if (confirmed != true || !mounted) return;

    setState(() => _isActioning = true);
    try {
      final res = await _crmService.convertQuotationToInvoice(
        _editingId!,
        invoiceDate: invoiceDate,
        dueDate: dueDate.isNotEmpty ? dueDate : null,
        notes: notesText.isNotEmpty ? notesText : null,
      );
      await _loadQuotationIntoForm(_editingId!);
      final recentPage = await _crmService
          .getQuotations(page: 0, size: 10)
          .catchError(
            (_) => CrmPage<CrmQuotation>(
              content: _recentQuotations,
              totalElements: _recentQuotations.length,
              totalPages: 1,
              size: 10,
              number: 0,
              first: true,
              last: true,
            ),
          );
      if (mounted) {
        setState(() {
          _isActioning = false;
          _recentQuotations = recentPage.content;
        });
        _showSnackBar('${l10n.quotationConvertedSuccess}: ${res.invoiceNo}');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isActioning = false);
        _showSnackBar(
          extractCrmErrorMessage(e, l10n.failedToLoadCrm),
          isError: true,
        );
      }
    }
  }

  Future<void> _downloadPdf() async {
    final l10n = context.l10n;
    if (_editingId == null) return;
    setState(() => _isActioning = true);
    try {
      final bytes = await _crmService.downloadQuotationPdf(_editingId!);
      if (mounted) {
        setState(() => _isActioning = false);
        await FileDownloadService.saveAndShowSnackBar(
          context,
          bytes: bytes,
          fileName: '${_currentQuotation?.quotationNo ?? 'Quotation'}.pdf',
          mimeType: 'application/pdf',
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isActioning = false);
        _showSnackBar(
          extractCrmErrorMessage(e, l10n.failedToLoadCrm),
          isError: true,
        );
      }
    }
  }

  Future<void> _pickDate({required bool isQuoteDate}) async {
    final initial = DateTime.tryParse(isQuoteDate ? _quoteDate : _validUntil) ??
        DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      final formatted = picked.toIso8601String().split('T').first;
      setState(() {
        if (isQuoteDate) {
          _quoteDate = formatted;
        } else {
          _validUntil = formatted;
        }
      });
    }
  }

  Widget _fieldLabel(String text, {bool required = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: RichText(
        text: TextSpan(
          text: text,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Color(0xFF334155),
          ),
          children: required
              ? const [
                  TextSpan(
                    text: ' *',
                    style: TextStyle(color: Color(0xFFDC2626)),
                  ),
                ]
              : null,
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({String? hintText, Widget? suffixIcon}) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
      suffixIcon: suffixIcon,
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
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: const BorderSide(color: Color(0xFF2563EB)),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, bool isMobile, String status) {
    final l10n = context.l10n;
    final canPop =
        GoRouter.maybeOf(context)?.canPop() ?? Navigator.of(context).canPop();

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 820;

        final titleBlock = Row(
          children: [
            if (canPop)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 6),
                child: IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () {
                    final router = GoRouter.maybeOf(context);
                    if (router != null && router.canPop()) {
                      router.pop();
                    } else {
                      Navigator.of(context).maybePop();
                    }
                  },
                ),
              ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 10,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        _currentQuotation != null
                            ? 'Quotation ${_currentQuotation!.quotationNo}'
                            : l10n.quotationFormTitle,
                        style: TextStyle(
                          fontSize: isMobile ? 22 : 26,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF0F172A),
                          height: 1.2,
                        ),
                      ),
                      if (_currentQuotation != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: _statusBg(status),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            status,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: _statusFg(status),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.quotesSubtitle,
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );

        final actions = Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            OutlinedButton.icon(
              onPressed: () =>
                  setState(() => _showRecentQuotes = !_showRecentQuotes),
              icon: const Icon(
                Icons.description_outlined,
                size: 16,
                color: Color(0xFF64748B),
              ),
              label: Text(l10n.salesQuotationsTitle),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF334155),
                backgroundColor: Colors.white,
                side: const BorderSide(color: Color(0xFFCBD5E1)),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ),
            if (_editingId != null)
              OutlinedButton.icon(
                onPressed: _isActioning ? null : _downloadPdf,
                icon: const Icon(Icons.picture_as_pdf_outlined, size: 16),
                label: Text(l10n.downloadPdfLabel),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF334155),
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: Color(0xFFCBD5E1)),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
            if (_editingId != null && status == 'DRAFT')
              HasPermission.any(
                permissions: const ['QUOTATION_SEND', 'QUOTATION_CREATE'],
                child: OutlinedButton.icon(
                  onPressed: _isActioning ? null : _sendQuotation,
                  icon: const Icon(Icons.email_outlined, size: 16),
                  label: Text(l10n.sendQuotationLabel),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF334155),
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: Color(0xFFCBD5E1)),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
              ),
            if (_editingId != null && (status == 'DRAFT' || status == 'SENT'))
              HasPermission.any(
                permissions: const ['QUOTATION_SEND', 'QUOTATION_CREATE'],
                child: FilledButton.icon(
                  onPressed: _isActioning ? null : _acceptQuotation,
                  icon: const Icon(Icons.check, size: 16),
                  label: Text(l10n.acceptQuotationLabel),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF16A34A),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
              ),
            if (_editingId != null &&
                (status == 'DRAFT' ||
                    status == 'SENT' ||
                    status == 'ACCEPTED'))
              HasPermission.any(
                permissions: const ['QUOTATION_SEND', 'QUOTATION_CREATE'],
                child: OutlinedButton.icon(
                  onPressed: _isActioning ? null : _rejectQuotation,
                  icon: const Icon(Icons.close, size: 16, color: Color(0xFFDC2626)),
                  label: Text(l10n.reject),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFDC2626),
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: Color(0xFFFCA5A5)),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
              ),
            if (_editingId != null &&
                status == 'ACCEPTED' &&
                _currentQuotation?.invoiceId == null)
              HasPermission(
                permission: 'QUOTATION_CONVERT',
                child: OutlinedButton.icon(
                  onPressed: _isActioning ? null : _createDeliveryNote,
                  icon: const Icon(Icons.local_shipping_outlined, size: 16),
                  label: Text(l10n.deliveryNoteTitle),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF0F172A),
                    side: const BorderSide(color: Color(0xFFCBD5E1)),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
              ),
            if (_editingId != null &&
                status == 'ACCEPTED' &&
                _currentQuotation?.invoiceId == null)
              HasPermission(
                permission: 'QUOTATION_CONVERT',
                child: FilledButton.icon(
                  onPressed: _isActioning ? null : _convertToInvoice,
                  icon: const Icon(Icons.bolt, size: 16),
                  label: Text(l10n.convertToInvoiceLabel),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
              ),
            if (_currentQuotation == null || status == 'DRAFT')
              HasPermission(
                permission: 'QUOTATION_CREATE',
                child: FilledButton.icon(
                  onPressed: _isSaving ? null : _saveQuotation,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.save_outlined, size: 16),
                  label: Text(l10n.save),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 11,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
              ),
          ],
        );

        if (isWide) {
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(child: titleBlock),
              const SizedBox(width: 16),
              actions,
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            titleBlock,
            const SizedBox(height: 12),
            actions,
          ],
        );
      },
    );
  }

  Widget _buildDetailsCard(BuildContext context) {
    final l10n = context.l10n;
    return Container(
      padding: const EdgeInsets.all(20),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.quoteDetailsTitle,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final w = constraints.maxWidth;
              final cols = w >= 1000
                  ? 5
                  : w >= 600
                      ? 2
                      : 1;
              const spacing = 16.0;
              final itemWidth = (w - spacing * (cols - 1)) / cols;

              final customerField = SizedBox(
                width: itemWidth,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _fieldLabel(l10n.customer, required: true),
                    DropdownButtonFormField<int?>(
                      initialValue: _customers.any(
                        (c) => c.id == _selectedCustomerId,
                      )
                          ? _selectedCustomerId
                          : null,
                      isExpanded: true,
                      decoration: _inputDecoration(),
                      items: [
                        DropdownMenuItem<int?>(
                          value: null,
                          child: Text(l10n.selectCustomerPlaceholder),
                        ),
                        ..._customers.map(
                          (c) => DropdownMenuItem<int?>(
                            value: c.id,
                            child: Text('${c.name} (${c.code})'),
                          ),
                        ),
                      ],
                      onChanged: (v) => setState(() => _selectedCustomerId = v),
                    ),
                  ],
                ),
              );

              final opportunityField = SizedBox(
                width: itemWidth,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _fieldLabel(l10n.linkedOpportunityLabel),
                    DropdownButtonFormField<int?>(
                      initialValue: _opportunities.any(
                        (o) => o.id == _selectedOpportunityId,
                      )
                          ? _selectedOpportunityId
                          : null,
                      isExpanded: true,
                      decoration: _inputDecoration(),
                      items: [
                        DropdownMenuItem<int?>(
                          value: null,
                          child: Text(l10n.noOpportunityLinked),
                        ),
                        ..._opportunities.map(
                          (o) => DropdownMenuItem<int?>(
                            value: o.id,
                            child: Text('${o.opportunityNo} - ${o.title}'),
                          ),
                        ),
                      ],
                      onChanged: (v) =>
                          setState(() => _selectedOpportunityId = v),
                    ),
                  ],
                ),
              );

              final quoteDateField = SizedBox(
                width: itemWidth,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _fieldLabel(l10n.quoteDateLabel, required: true),
                    InkWell(
                      onTap: () => _pickDate(isQuoteDate: true),
                      child: InputDecorator(
                        decoration: _inputDecoration(
                          suffixIcon: const Icon(
                            Icons.calendar_today_outlined,
                            size: 16,
                          ),
                        ),
                        child: Text(
                          _formatDisplayDate(_quoteDate),
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );

              final expiryDateField = SizedBox(
                width: itemWidth,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _fieldLabel(l10n.expiryDateLabel, required: true),
                    InkWell(
                      onTap: () => _pickDate(isQuoteDate: false),
                      child: InputDecorator(
                        decoration: _inputDecoration(
                          suffixIcon: const Icon(
                            Icons.calendar_today_outlined,
                            size: 16,
                          ),
                        ),
                        child: Text(
                          _formatDisplayDate(_validUntil),
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );

              final currencyField = SizedBox(
                width: itemWidth,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _fieldLabel(l10n.currency, required: true),
                    TextFormField(
                      controller: _currencyCtrl,
                      readOnly: true,
                      decoration: _inputDecoration(),
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                  ],
                ),
              );

              return Wrap(
                spacing: spacing,
                runSpacing: 14,
                children: [
                  customerField,
                  opportunityField,
                  quoteDateField,
                  expiryDateField,
                  currencyField,
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildLineItemsCard(BuildContext context, bool isMobile) {
    final l10n = context.l10n;
    final moneyFmt = NumberFormat('#,##0.00', 'en_US');

    return Container(
      padding: const EdgeInsets.all(20),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                l10n.lineItemsTitle,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F172A),
                ),
              ),
              OutlinedButton.icon(
                onPressed: _addLine,
                icon: const Icon(Icons.add, size: 16),
                label: Text(l10n.addQuotationLineLabel),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF334155),
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: Color(0xFFCBD5E1)),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (!isMobile)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minWidth: MediaQuery.of(context).size.width - 88,
                ),
                child: DataTable(
                  headingRowColor:
                      WidgetStateProperty.all(const Color(0xFFF8FAFC)),
                  columnSpacing: 14,
                  dataRowMinHeight: 56,
                  dataRowMaxHeight: 68,
                  columns: [
                    const DataColumn(label: Text('#')),
                    DataColumn(label: Text(l10n.colItem)),
                    DataColumn(label: Text(l10n.description)),
                    DataColumn(label: Text(l10n.quantity)),
                    DataColumn(label: Text('${l10n.unitPrice}\n($_currencyCode)')),
                    DataColumn(label: Text('${l10n.discountPct}\n%')),
                    DataColumn(label: Text(l10n.vat)),
                    DataColumn(
                      numeric: true,
                      label: Text('${l10n.lineTotal}\n($_currencyCode)'),
                    ),
                    const DataColumn(label: Text('')),
                  ],
                  rows: _lines.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final line = entry.value;
                    return DataRow(
                      cells: [
                        DataCell(
                          Text(
                            '${idx + 1}',
                            style: const TextStyle(color: Color(0xFF64748B)),
                          ),
                        ),
                        DataCell(
                          SizedBox(
                            width: 200,
                            child: DropdownButtonFormField<int?>(
                              initialValue: _items.any((i) => i.id == line.itemId)
                                  ? line.itemId
                                  : null,
                              isExpanded: true,
                              decoration: _inputDecoration(),
                              items: [
                                DropdownMenuItem<int?>(
                                  value: null,
                                  child: Text(l10n.customNonInventoryLabel),
                                ),
                                ..._items.map(
                                  (i) => DropdownMenuItem<int?>(
                                    value: i.id,
                                    child: Text('${i.code} - ${i.name}'),
                                  ),
                                ),
                              ],
                              onChanged: (v) => _onSelectItem(line, v),
                            ),
                          ),
                        ),
                        DataCell(
                          SizedBox(
                            width: 210,
                            child: TextFormField(
                              controller: line.descriptionCtrl,
                              decoration: _inputDecoration(
                                hintText: l10n.lineItemDescriptionHint,
                              ),
                              validator: (v) =>
                                  (v == null || v.trim().isEmpty)
                                      ? l10n.description
                                      : null,
                            ),
                          ),
                        ),
                        DataCell(
                          SizedBox(
                            width: 72,
                            child: TextFormField(
                              controller: line.qtyCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              onChanged: (_) => setState(() {}),
                              decoration: _inputDecoration(),
                            ),
                          ),
                        ),
                        DataCell(
                          SizedBox(
                            width: 96,
                            child: TextFormField(
                              controller: line.priceCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              onChanged: (_) => setState(() {}),
                              decoration: _inputDecoration(),
                            ),
                          ),
                        ),
                        DataCell(
                          SizedBox(
                            width: 68,
                            child: TextFormField(
                              controller: line.discountCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              onChanged: (_) => setState(() {}),
                              decoration: _inputDecoration(),
                            ),
                          ),
                        ),
                        DataCell(
                          SizedBox(
                            width: 115,
                            child: DropdownButtonFormField<int?>(
                              initialValue: _taxRates.any(
                                (r) => r.id == line.taxRateId,
                              )
                                  ? line.taxRateId
                                  : null,
                              isExpanded: true,
                              decoration: _inputDecoration(),
                              items: [
                                DropdownMenuItem<int?>(
                                  value: null,
                                  child: Text(l10n.standard5VatLabel),
                                ),
                                ..._taxRates.map(
                                  (r) => DropdownMenuItem<int?>(
                                    value: r.id,
                                    child: Text(
                                      '${r.name} (${r.rate.toStringAsFixed(0)}%)',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                              ],
                              onChanged: (v) =>
                                  setState(() => line.taxRateId = v),
                            ),
                          ),
                        ),
                        DataCell(
                          Text(
                            '$_currencyCode${moneyFmt.format(_lineNet(line))}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                        ),
                        DataCell(
                          IconButton(
                            onPressed: () => _removeLine(idx),
                            icon: const Icon(
                              Icons.delete_outline,
                              size: 18,
                              color: Color(0xFF94A3B8),
                            ),
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
            )
          else
            ..._lines.asMap().entries.map((entry) {
              final idx = entry.key;
              final line = entry.value;
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '#${idx + 1}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF475569),
                          ),
                        ),
                        IconButton(
                          onPressed: () => _removeLine(idx),
                          icon: const Icon(
                            Icons.delete_outline,
                            size: 19,
                            color: Color(0xFFDC2626),
                          ),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<int?>(
                      initialValue: _items.any((i) => i.id == line.itemId)
                          ? line.itemId
                          : null,
                      isExpanded: true,
                      decoration: _inputDecoration().copyWith(
                        fillColor: Colors.white,
                        filled: true,
                      ),
                      items: [
                        DropdownMenuItem<int?>(
                          value: null,
                          child: Text(l10n.customNonInventoryLabel),
                        ),
                        ..._items.map(
                          (i) => DropdownMenuItem<int?>(
                            value: i.id,
                            child: Text('${i.code} - ${i.name}'),
                          ),
                        ),
                      ],
                      onChanged: (v) => _onSelectItem(line, v),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: line.descriptionCtrl,
                      decoration: _inputDecoration(
                        hintText: l10n.lineItemDescriptionHint,
                      ).copyWith(fillColor: Colors.white, filled: true),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? l10n.description
                          : null,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _fieldLabel(l10n.quantity),
                              TextFormField(
                                controller: line.qtyCtrl,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                onChanged: (_) => setState(() {}),
                                decoration: _inputDecoration().copyWith(
                                  fillColor: Colors.white,
                                  filled: true,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _fieldLabel(l10n.unitPrice),
                              TextFormField(
                                controller: line.priceCtrl,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                onChanged: (_) => setState(() {}),
                                decoration: _inputDecoration().copyWith(
                                  fillColor: Colors.white,
                                  filled: true,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _fieldLabel('${l10n.discountPct} %'),
                              TextFormField(
                                controller: line.discountCtrl,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                onChanged: (_) => setState(() {}),
                                decoration: _inputDecoration().copyWith(
                                  fillColor: Colors.white,
                                  filled: true,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<int?>(
                      initialValue:
                          _taxRates.any((r) => r.id == line.taxRateId)
                              ? line.taxRateId
                              : null,
                      isExpanded: true,
                      decoration: _inputDecoration().copyWith(
                        fillColor: Colors.white,
                        filled: true,
                      ),
                      items: [
                        DropdownMenuItem<int?>(
                          value: null,
                          child: Text(l10n.standard5VatLabel),
                        ),
                        ..._taxRates.map(
                          (r) => DropdownMenuItem<int?>(
                            value: r.id,
                            child: Text(
                              '${r.name} (${r.rate.toStringAsFixed(0)}%)',
                            ),
                          ),
                        ),
                      ],
                      onChanged: (v) => setState(() => line.taxRateId = v),
                    ),
                    const SizedBox(height: 10),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: Text(
                        '${l10n.lineTotal} ($_currencyCode): $_currencyCode${moneyFmt.format(_lineNet(line))}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          const SizedBox(height: 18),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Container(
              width: isMobile ? double.infinity : 320,
              padding: const EdgeInsets.all(18),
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
                        child: Text(
                          l10n.subtotalNetLabel,
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: Color(0xFF475569),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerEnd,
                          child: Text(
                            '$_currencyCode${moneyFmt.format(_subtotal)}',
                            style: const TextStyle(
                              fontSize: 13.5,
                              color: Color(0xFF1E293B),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.vatTax5Label,
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: Color(0xFF475569),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerEnd,
                          child: Text(
                            '$_currencyCode${moneyFmt.format(_taxTotal)}',
                            style: const TextStyle(
                              fontSize: 13.5,
                              color: Color(0xFF1E293B),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Divider(height: 1, thickness: 2, color: Color(0xFFCBD5E1)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.grandTotalColonLabel,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerEnd,
                          child: Text(
                            '$_currencyCode${moneyFmt.format(_grandTotal)}',
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentQuotesCard(BuildContext context, bool isMobile) {
    final l10n = context.l10n;
    final moneyFmt = NumberFormat('#,##0.00', 'en_US');

    return Container(
      margin: const EdgeInsets.only(top: 18),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  l10n.commercialQuotationsDirectory,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ),
              FilledButton.icon(
                onPressed: _startNewQuotation,
                icon: const Icon(Icons.add, size: 16),
                label: Text(l10n.newQuoteShortLabel),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF2563EB),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_recentQuotations.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Text(
                  l10n.noQuotationsFound,
                  style: const TextStyle(color: Color(0xFF64748B)),
                ),
              ),
            )
          else if (!isMobile)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowColor:
                    WidgetStateProperty.all(const Color(0xFFF8FAFC)),
                columns: [
                  const DataColumn(label: Text('#')),
                  DataColumn(label: Text(l10n.customer)),
                  DataColumn(label: Text(l10n.date)),
                  DataColumn(label: Text(l10n.expiryDateLabel)),
                  DataColumn(label: Text(l10n.status)),
                  DataColumn(label: Text(l10n.total)),
                  DataColumn(label: Text(l10n.action)),
                ],
                rows: _recentQuotations.map((q) {
                  return DataRow(
                    cells: [
                      DataCell(
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            q.quotationNo,
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                      DataCell(Text(q.customerName ?? 'Prospect')),
                      DataCell(Text(_formatShortDate(q.quoteDate))),
                      DataCell(Text(_formatShortDate(q.validUntil))),
                      DataCell(
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: _statusBg(q.status),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            q.status,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: _statusFg(q.status),
                            ),
                          ),
                        ),
                      ),
                      DataCell(
                        Text(
                          '${q.currencyCode}${moneyFmt.format(q.total)}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      DataCell(
                        OutlinedButton(
                          onPressed: () async {
                            setState(() => _isLoading = true);
                            try {
                              await _loadQuotationIntoForm(q.id);
                            } finally {
                              if (mounted) setState(() => _isLoading = false);
                            }
                          },
                          child: Text(l10n.statusOpen),
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            )
          else
            ..._recentQuotations.map((q) {
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            q.quotationNo,
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${q.customerName ?? 'Prospect'} • ${_formatShortDate(q.quoteDate)}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${q.currencyCode}${moneyFmt.format(q.total)}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          q.status,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: _statusFg(q.status),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isMobile = MediaQuery.of(context).size.width < 900;
    final status = _currentQuotation?.status.toUpperCase() ?? 'DRAFT';

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _errorMessage != null && _lines.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_errorMessage!, textAlign: TextAlign.center),
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: _loadInitialData,
                            icon: const Icon(Icons.refresh),
                            label: Text(l10n.retryLabel),
                          ),
                        ],
                      ),
                    ),
                  )
                : Form(
                    key: _formKey,
                    child: ListView(
                      padding: EdgeInsets.fromLTRB(
                        isMobile ? 12 : 24,
                        isMobile ? 12 : 20,
                        isMobile ? 12 : 24,
                        28,
                      ),
                      children: [
                        _buildHeader(context, isMobile, status),
                        const SizedBox(height: 16),
                        if (_currentQuotation?.invoiceId != null) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF0FDF4),
                              borderRadius: BorderRadius.circular(8),
                              border:
                                  Border.all(color: const Color(0xFFBBF7D0)),
                            ),
                            child: Wrap(
                              spacing: 12,
                              runSpacing: 8,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  'This quotation has been converted to Sales Invoice ${_currentQuotation?.invoiceNo ?? '#${_currentQuotation?.invoiceId}'}.',
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    color: Color(0xFF166534),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                FilledButton(
                                  onPressed: () =>
                                      context.push('/sales/invoices'),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: const Color(0xFF2563EB),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                  ),
                                  child: Text('${l10n.viewInSalesLabel} →'),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                        ],
                        if (_errorMessage != null) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.error.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                Expanded(child: Text(_errorMessage!)),
                                TextButton(
                                  onPressed: _loadInitialData,
                                  child: Text(l10n.retryLabel),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                        ],
                        _buildDetailsCard(context),
                        const SizedBox(height: 18),
                        _buildLineItemsCard(context, isMobile),
                        if (_showRecentQuotes)
                          _buildRecentQuotesCard(context, isMobile),
                      ],
                    ),
                  ),
      ),
    );
  }
}
