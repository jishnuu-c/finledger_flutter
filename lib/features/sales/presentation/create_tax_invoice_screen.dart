import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/services/file_download_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/has_permission.dart';
import '../data/models/sales_models.dart';
import '../data/services/sales_api_error.dart';
import '../data/services/sales_service.dart';
import 'widgets/invoice_pdf_preview_dialog.dart';
import 'widgets/sales_service_resolver.dart';

class _InvoiceLineDraft {
  int? itemId;
  String? itemCode;
  final TextEditingController descriptionController = TextEditingController();
  final TextEditingController quantityController =
      TextEditingController(text: '1');
  final TextEditingController unitPriceController =
      TextEditingController(text: '0.00');
  final TextEditingController discountPctController =
      TextEditingController(text: '0');
  int? taxRateId;
  int? accountId;
  double? availableStock;
  String? itemUnit;
  bool isInventoryItem = false;
  bool loadingStock = false;

  void dispose() {
    descriptionController.dispose();
    quantityController.dispose();
    unitPriceController.dispose();
    discountPctController.dispose();
  }
}

class CreateTaxInvoiceScreen extends ConsumerStatefulWidget {
  final SalesService? salesService;
  final Set<String>? grantedPermissionsOverride;

  const CreateTaxInvoiceScreen({
    super.key,
    this.salesService,
    this.grantedPermissionsOverride,
  });

  @override
  ConsumerState<CreateTaxInvoiceScreen> createState() =>
      _CreateTaxInvoiceScreenState();
}

class _CreateTaxInvoiceScreenState
    extends ConsumerState<CreateTaxInvoiceScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _termsController =
      TextEditingController(text: '30');
  final TextEditingController _exchangeRateController =
      TextEditingController(text: '1');
  final TextEditingController _notesController = TextEditingController(
    text: 'Thank you for your business. Payment is due within agreed terms.',
  );
  final NumberFormat _amtFmt = NumberFormat('#,##0.00', 'en_US');

  late final SalesService _salesService;
  bool _serviceInitialized = false;

  List<Customer> _customers = const [];
  List<SalesAccountOption> _accounts = const [];
  List<SalesTaxRateOption> _taxRates = const [];
  List<SalesWarehouseOption> _warehouses = const [];
  List<SalesItem> _catalogItems = const [];
  List<BillableExpenseOption> _billableExpenses = const [];
  final List<_InvoiceLineDraft> _lines = [];

  int? _customerId;
  String _docType = 'INVOICE';
  String _invoiceDate = DateTime.now().toIso8601String().substring(0, 10);
  String _dueDate = '';
  String _currencyCode = 'AED';
  int? _warehouseId;
  int _paymentTermsDays = 30;
  int? _defaultTaxRateId;
  int? _defaultIncomeAccountId;

  bool _isLoading = true;
  bool _isSubmitting = false;
  bool _previewingPdf = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _dueDate = _addDays(_invoiceDate, _paymentTermsDays);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_serviceInitialized) {
      _serviceInitialized = true;
      _salesService = resolveSalesService(
        context,
        ref,
        override: widget.salesService,
      );
      _loadDependencies();
    }
  }

  @override
  void dispose() {
    _termsController.dispose();
    _exchangeRateController.dispose();
    _notesController.dispose();
    for (final l in _lines) {
      l.dispose();
    }
    super.dispose();
  }

  Future<void> _loadDependencies() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });

    try {
      final results = await Future.wait<dynamic>([
        _salesService.getCustomers(isActive: true, size: 200),
        _salesService.getAccounts(activeOnly: true, size: 200),
        _salesService.getTaxRates(),
        _salesService.getWarehouses(),
        _salesService.getCatalogItems(activeOnly: true, size: 500),
      ]);

      final customers = results[0] as List<Customer>;
      final accounts = results[1] as List<SalesAccountOption>;
      final taxRates = results[2] as List<SalesTaxRateOption>;
      final warehouses = results[3] as List<SalesWarehouseOption>;
      final catalogItems = results[4] as List<SalesItem>;

      final postingAccounts =
          accounts.where((a) => !a.isGroup && a.isActive).toList();
      final incomeAccounts =
          postingAccounts.where((a) => a.isIncomeAccount).toList();

      int? defaultIncId;
      for (final a in incomeAccounts) {
        if (a.code == '4000' || a.code == '4100') {
          defaultIncId = a.id;
          break;
        }
      }
      defaultIncId ??= incomeAccounts.isNotEmpty
          ? incomeAccounts.first.id
          : (postingAccounts.isNotEmpty ? postingAccounts.first.id : null);

      int? defaultTaxId;
      for (final t in taxRates) {
        if ((t.rate - 5.0).abs() < 0.001 || t.code.contains('STANDARD')) {
          defaultTaxId = t.id;
          break;
        }
      }

      int? defaultWhId;
      for (final w in warehouses) {
        if (w.isDefault) {
          defaultWhId = w.id;
          break;
        }
      }
      defaultWhId ??= warehouses.isNotEmpty ? warehouses.first.id : null;

      if (!mounted) return;
      setState(() {
        _customers = customers.where((c) => c.isActive).toList();
        _accounts = postingAccounts;
        _taxRates = taxRates.where((t) => t.isActive).toList();
        _warehouses = warehouses.where((w) => w.isActive).toList();
        _catalogItems = catalogItems;
        _defaultIncomeAccountId = defaultIncId;
        _defaultTaxRateId = defaultTaxId;
        _warehouseId = defaultWhId;

        if (_lines.isEmpty) {
          _lines.add(_createDraftLine());
        } else {
          for (final l in _lines) {
            l.accountId ??= _defaultIncomeAccountId;
            l.taxRateId ??= _defaultTaxRateId;
          }
        }
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = extractSalesApiError(e);
      });
    }
  }

  _InvoiceLineDraft _createDraftLine() {
    final l = _InvoiceLineDraft();
    l.accountId = _defaultIncomeAccountId;
    l.taxRateId = _defaultTaxRateId;
    return l;
  }

  void _addLine() {
    setState(() {
      _lines.add(_createDraftLine());
    });
  }

  void _removeLine(int index) {
    if (_lines.length <= 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.l10n.minOneInvoiceLineWarning),
          backgroundColor: const Color(0xFFD97706),
        ),
      );
      return;
    }
    setState(() {
      final removed = _lines.removeAt(index);
      removed.dispose();
    });
  }

  Customer? get _selectedCustomer {
    if (_customerId == null) return null;
    for (final c in _customers) {
      if (c.id == _customerId) return c;
    }
    return null;
  }

  Future<void> _onCustomerChanged(int? customerId) async {
    setState(() {
      _customerId = customerId;
      _billableExpenses = const [];
      final customer = _selectedCustomer;
      if (customer != null) {
        _paymentTermsDays = customer.paymentTermsDays;
        _termsController.text = customer.paymentTermsDays.toString();
        _currencyCode = customer.currencyCode;
        _dueDate = _addDays(_invoiceDate, _paymentTermsDays);
      }
    });

    if (customerId != null) {
      try {
        final exp = await _salesService.getBillableExpenses(
          customerId: customerId,
        );
        if (mounted && _customerId == customerId) {
          setState(() => _billableExpenses = exp);
        }
      } catch (_) {}
    }
  }

  String _addDays(String isoDate, int days) {
    final parsed = DateTime.tryParse(isoDate) ?? DateTime.now();
    return parsed.add(Duration(days: days)).toIso8601String().substring(0, 10);
  }

  Future<void> _pickDate({required bool isInvoiceDate}) async {
    final initial = DateTime.tryParse(
          isInvoiceDate ? _invoiceDate : _dueDate,
        ) ??
        DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) return;
    final iso = picked.toIso8601String().substring(0, 10);
    setState(() {
      if (isInvoiceDate) {
        _invoiceDate = iso;
        _dueDate = _addDays(_invoiceDate, _paymentTermsDays);
      } else {
        _dueDate = iso;
      }
    });
  }

  void _onWarehouseChanged(int? whId) {
    setState(() => _warehouseId = whId);
    for (var i = 0; i < _lines.length; i++) {
      final line = _lines[i];
      if (line.itemId != null && whId != null) {
        _refreshStockBalance(i, line.itemId!, whId);
      } else {
        setState(() => line.availableStock = null);
      }
    }
  }

  Future<void> _refreshStockBalance(
    int lineIndex,
    int itemId,
    int warehouseId,
  ) async {
    if (lineIndex < 0 || lineIndex >= _lines.length) return;
    setState(() => _lines[lineIndex].loadingStock = true);
    final qty = await _salesService.getStockBalance(itemId, warehouseId);
    if (!mounted || lineIndex >= _lines.length) return;
    setState(() {
      if (_lines[lineIndex].itemId == itemId) {
        _lines[lineIndex].availableStock = qty;
      }
      _lines[lineIndex].loadingStock = false;
    });
  }

  void _addBillableExpense(BillableExpenseOption exp) {
    final label = exp.categoryName != null && exp.categoryName!.isNotEmpty
        ? '${exp.categoryName}: ${exp.description}'
        : exp.description;
    final first = _lines.first;
    final isFirstEmpty = _lines.length == 1 &&
        first.itemId == null &&
        first.descriptionController.text.trim().isEmpty &&
        _parseDouble(first.unitPriceController) == 0;

    setState(() {
      final target = isFirstEmpty ? first : _createDraftLine();
      target.descriptionController.text = label;
      target.quantityController.text = '1';
      target.unitPriceController.text = exp.amount.toStringAsFixed(2);
      target.discountPctController.text = '0';
      target.taxRateId = exp.taxRateId ?? _defaultTaxRateId;
      target.accountId = _defaultIncomeAccountId;
      if (!isFirstEmpty) {
        _lines.add(target);
      }
      _billableExpenses =
          _billableExpenses.where((e) => e.id != exp.id).toList();
    });
  }

  void _addAllBillableExpenses() {
    for (final exp in [..._billableExpenses]) {
      _addBillableExpense(exp);
    }
  }

  SalesAccountOption? _findAccountById(int? id) {
    if (id == null) return null;
    for (final a in _accounts) {
      if (a.id == id) return a;
    }
    return null;
  }

  SalesItem? _findItemById(int? id) {
    if (id == null) return null;
    for (final i in _catalogItems) {
      if (i.id == id) return i;
    }
    return null;
  }

  double _taxRatePctForId(int? taxRateId) {
    if (taxRateId == null) return 0.0;
    for (final tr in _taxRates) {
      if (tr.id == taxRateId) return tr.rate;
    }
    return 0.0;
  }

  double _parseDouble(TextEditingController ctrl, {double fallback = 0.0}) {
    return double.tryParse(ctrl.text.trim()) ?? fallback;
  }

  SalesLineCalculationResult _calcLine(_InvoiceLineDraft line) {
    return SalesLineCalculator.calculateLine(
      quantity: _parseDouble(line.quantityController),
      unitPrice: _parseDouble(line.unitPriceController),
      discountPct: _parseDouble(line.discountPctController),
      taxRatePct: _taxRatePctForId(line.taxRateId),
    );
  }

  InvoiceCalculationSummary _calcSummary() {
    return SalesLineCalculator.calculateInvoiceTotals(
      _lines.map(
        (l) => (
          quantity: _parseDouble(l.quantityController),
          unitPrice: _parseDouble(l.unitPriceController),
          discountPct: _parseDouble(l.discountPctController),
          taxRatePct: _taxRatePctForId(l.taxRateId),
        ),
      ),
    );
  }

  Future<void> _openAccountPicker(int lineIndex) async {
    final isMobile = MediaQuery.of(context).size.width < 768;
    final picker = _RevenueAccountPickerDialog(
      accounts: _accounts,
      selectedAccountId: _lines[lineIndex].accountId,
    );

    final picked = isMobile
        ? await showModalBottomSheet<SalesAccountOption>(
            context: context,
            isScrollControlled: true,
            useSafeArea: true,
            backgroundColor: AppColors.cardBackground,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            builder: (_) => FractionallySizedBox(heightFactor: 0.78, child: picker),
          )
        : await showDialog<SalesAccountOption>(
            context: context,
            builder: (_) => Dialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520, maxHeight: 620),
                child: picker,
              ),
            ),
          );

    if (picked != null && mounted) {
      setState(() => _lines[lineIndex].accountId = picked.id);
    }
  }

  Future<void> _openCatalogItemPicker(int lineIndex) async {
    final isMobile = MediaQuery.of(context).size.width < 768;
    final picker = _SalesItemPickerDialog(
      items: _catalogItems,
      selectedItemId: _lines[lineIndex].itemId,
      currencyCode: _currencyCode,
    );

    final picked = isMobile
        ? await showModalBottomSheet<_SalesItemPickResult>(
            context: context,
            isScrollControlled: true,
            useSafeArea: true,
            backgroundColor: AppColors.cardBackground,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            builder: (_) => FractionallySizedBox(heightFactor: 0.78, child: picker),
          )
        : await showDialog<_SalesItemPickResult>(
            context: context,
            builder: (_) => Dialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520, maxHeight: 620),
                child: picker,
              ),
            ),
          );

    if (picked == null || !mounted) return;
    final line = _lines[lineIndex];
    final item = picked.item;
    setState(() {
      if (item == null) {
        line.itemId = null;
        line.itemCode = null;
        line.itemUnit = null;
        line.isInventoryItem = false;
        line.availableStock = null;
      } else {
        line.itemId = item.id;
        line.itemCode = item.code;
        line.itemUnit = item.unit;
        line.isInventoryItem = item.isInventory;
        line.descriptionController.text = item.name;
        line.unitPriceController.text = item.unitPrice.toStringAsFixed(2);
        if (item.defaultDiscountPct > 0) {
          line.discountPctController.text =
              item.defaultDiscountPct.toStringAsFixed(0);
        }
        if (item.taxRateId != null) {
          line.taxRateId = item.taxRateId;
        }
        line.accountId = item.incomeAccountId ?? _defaultIncomeAccountId;
      }
    });

    if (item != null && item.isInventory && _warehouseId != null) {
      _refreshStockBalance(lineIndex, item.id, _warehouseId!);
    }
  }

  InvoiceRequest? _validateAndBuildRequest({required bool sendImmediately}) {
    final l = context.l10n;
    if (_customerId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l.pleaseSelectCustomer),
          backgroundColor: AppColors.overdue,
        ),
      );
      return null;
    }

    if (!_formKey.currentState!.validate()) return null;

    for (var i = 0; i < _lines.length; i++) {
      if (_lines[i].accountId == null || _lines[i].accountId! <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${l.lineItems} #${i + 1}: ${l.selectRevenueAccount}',
            ),
            backgroundColor: AppColors.overdue,
          ),
        );
        return null;
      }
    }

    final lineRequests = <InvoiceLineRequest>[];
    for (var i = 0; i < _lines.length; i++) {
      final d = _lines[i];
      lineRequests.add(
        InvoiceLineRequest(
          lineNo: i + 1,
          itemId: d.itemId,
          warehouseId: _warehouseId,
          description: d.descriptionController.text.trim(),
          quantity: _parseDouble(d.quantityController, fallback: 1),
          unitPrice: _parseDouble(d.unitPriceController),
          discountPct: _parseDouble(d.discountPctController),
          taxRateId: d.taxRateId,
          accountId: d.accountId!,
        ),
      );
    }

    return InvoiceRequest(
      docType: _docType,
      customerId: _customerId!,
      invoiceDate: _invoiceDate,
      dueDate: _dueDate.isEmpty ? null : _dueDate,
      currencyCode: _currencyCode,
      exchangeRate:
          double.tryParse(_exchangeRateController.text.trim()) ?? 1.0,
      notes: _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
      send: sendImmediately ? true : null,
      lines: lineRequests,
    );
  }

  Future<void> _openPreviewPdf() async {
    final request = _validateAndBuildRequest(sendImmediately: false);
    if (request == null) return;

    setState(() => _previewingPdf = true);
    try {
      // Matches Angular InvoiceFormComponent.previewPdf(): save draft first, then fetch GET /invoices/{id}/pdf
      final created = await _salesService.createInvoice(request);
      final bytes = await _salesService.getInvoicePdfBytes(created.id);
      if (!mounted) return;
      setState(() => _previewingPdf = false);
      await FileDownloadService.saveAndShowSnackBar(
        context,
        bytes: bytes,
        fileName: '${created.invoiceNo}.pdf',
        mimeType: 'application/pdf',
      );
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (_) => InvoicePdfPreviewDialog(invoice: created),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _previewingPdf = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(extractSalesApiError(e)),
          backgroundColor: AppColors.overdue,
        ),
      );
    }
  }

  Future<void> _submit({required bool sendImmediately}) async {
    final l = context.l10n;
    final request = _validateAndBuildRequest(sendImmediately: sendImmediately);
    if (request == null) return;

    setState(() => _isSubmitting = true);
    try {
      final result = await _salesService.createInvoice(request);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            sendImmediately
                ? '${result.invoiceNo.isNotEmpty ? '${result.invoiceNo} — ' : ''}${l.invoiceSentMsg}'
                : '${result.invoiceNo.isNotEmpty ? '${result.invoiceNo} — ' : ''}${l.saveDraft}',
          ),
          backgroundColor: AppColors.paid,
        ),
      );
      _navigateBack();
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(extractSalesApiError(e)),
          backgroundColor: AppColors.overdue,
        ),
      );
    }
  }

  void _navigateBack() {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop(true);
    } else {
      context.go(AppRoutes.salesInvoices);
    }
  }

  String _formatDdMmYyyy(String isoDate) {
    final parsed = DateTime.tryParse(isoDate.trim());
    if (parsed == null) return isoDate;
    return DateFormat('dd-MM-yyyy', 'en_US').format(parsed);
  }

  Widget _upperLabel(String text, {bool required = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: RichText(
        text: TextSpan(
          text: text.toUpperCase(),
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: Color(0xFF64748B),
            letterSpacing: 0.3,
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

  InputDecoration _angularInputDec({String? hintText, Widget? suffixIcon}) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(fontSize: 13.5, color: Color(0xFF94A3B8)),
      suffixIcon: suffixIcon,
      isDense: true,
      fillColor: Colors.white,
      filled: true,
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

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 900;
    final summary = _calcSummary();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _loadError != null
                ? _buildErrorState()
                : Form(
                    key: _formKey,
                    child: ListView(
                      padding: EdgeInsetsDirectional.fromSTEB(
                        isMobile ? 12 : 24,
                        isMobile ? 12 : 20,
                        isMobile ? 12 : 24,
                        28,
                      ),
                      children: [
                        _buildInvoiceDetailsCard(context),
                        if (_billableExpenses.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          _buildBillableExpensesBanner(),
                        ],
                        const SizedBox(height: 16),
                        _buildLineItemsAndSummaryCard(
                          context,
                          isMobile,
                          summary,
                        ),
                        const SizedBox(height: 16),
                        _buildActionsBar(context),
                      ],
                    ),
                  ),
      ),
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
            const Icon(Icons.error_outline, size: 40, color: AppColors.overdue),
            const SizedBox(height: 12),
            Text(
              _loadError!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _loadDependencies,
              icon: const Icon(Icons.refresh, size: 18),
              label: Text(l.retryLabel),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInvoiceDetailsCard(BuildContext context) {
    final l = context.l10n;
    final customer = _selectedCustomer;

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
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final isWide = w >= 820;

          final customerField = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _upperLabel(l.customer, required: true),
              DropdownButtonFormField<int>(
                key: const Key('invoice_customer_dropdown'),
                initialValue: _customerId,
                isExpanded: true,
                decoration: _angularInputDec(),
                items: [
                  DropdownMenuItem<int>(
                    value: null,
                    child: Text(l.selectCustomerPlaceholder),
                  ),
                  ..._customers.map(
                    (c) => DropdownMenuItem<int>(
                      value: c.id,
                      child: Text(
                        '${c.code} - ${c.name}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
                onChanged: _onCustomerChanged,
                validator: (val) => val == null ? l.validationRequired : null,
              ),
              if (customer != null) ...[
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: const Color(0xFFCBD5E1)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${l.trnLabel}: ${(customer.trn == null || customer.trn!.isEmpty) ? l.nonRegistered : customer.trn!}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      if (customer.billingAddress != null &&
                          customer.billingAddress!.trim().isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            '${l.billingAddressLabel}: ${customer.billingAddress!}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF475569),
                            ),
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          '${l.paymentTerms}: ${customer.paymentTermsDays} ${l.daysSuffix} (Limit: ${_amtFmt.format(customer.creditLimit)} AED)',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF475569),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          );

          final typeField = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _upperLabel(l.typeCol, required: true),
              DropdownButtonFormField<String>(
                initialValue: _docType,
                isExpanded: true,
                decoration: _angularInputDec(),
                items: [
                  DropdownMenuItem(
                    value: 'INVOICE',
                    child: Text(l.newTaxInvoice),
                  ),
                  DropdownMenuItem(
                    value: 'CREDIT_NOTE',
                    child: Text(l.creditNoteLabel),
                  ),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _docType = v);
                },
              ),
            ],
          );

          final currencyField = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _upperLabel(l.currency, required: true),
              DropdownButtonFormField<String>(
                key: ValueKey('inv_currency_$_currencyCode'),
                initialValue: _currencyCode,
                isExpanded: true,
                decoration: _angularInputDec(),
                items: const [
                  DropdownMenuItem(value: 'AED', child: Text('AED - UAE Dirham')),
                  DropdownMenuItem(value: 'USD', child: Text('USD - US Dollar')),
                  DropdownMenuItem(value: 'EUR', child: Text('EUR - Euro')),
                  DropdownMenuItem(
                    value: 'GBP',
                    child: Text('GBP - British Pound'),
                  ),
                  DropdownMenuItem(
                    value: 'SAR',
                    child: Text('SAR - Saudi Riyal'),
                  ),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => _currencyCode = val);
                },
              ),
            ],
          );

          final issueDateField = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _upperLabel(l.issueDate, required: true),
              InkWell(
                onTap: () => _pickDate(isInvoiceDate: true),
                child: InputDecorator(
                  decoration: _angularInputDec(
                    suffixIcon: const Icon(
                      Icons.calendar_today_outlined,
                      size: 16,
                    ),
                  ),
                  child: Text(
                    _formatDdMmYyyy(_invoiceDate),
                    style: const TextStyle(fontSize: 13.5),
                  ),
                ),
              ),
            ],
          );

          final termsField = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _upperLabel(l.paymentTerms, required: true),
              TextFormField(
                controller: _termsController,
                keyboardType: TextInputType.number,
                decoration: _angularInputDec(),
                onChanged: (val) {
                  final days = int.tryParse(val.trim()) ?? 0;
                  setState(() {
                    _paymentTermsDays = days.clamp(0, 365);
                    _dueDate = _addDays(_invoiceDate, _paymentTermsDays);
                  });
                },
              ),
            ],
          );

          final dueDateField = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _upperLabel(l.dueDate, required: true),
              InkWell(
                onTap: () => _pickDate(isInvoiceDate: false),
                child: InputDecorator(
                  decoration: _angularInputDec(
                    suffixIcon: const Icon(
                      Icons.calendar_today_outlined,
                      size: 16,
                    ),
                  ),
                  child: Text(
                    _formatDdMmYyyy(_dueDate),
                    style: const TextStyle(fontSize: 13.5),
                  ),
                ),
              ),
            ],
          );

          final exchangeRateField = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _upperLabel(l.exchangeRateLabel, required: true),
              TextFormField(
                controller: _exchangeRateController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: _angularInputDec(),
                validator: (val) {
                  final n = double.tryParse(val?.trim() ?? '');
                  if (n == null || n <= 0) return l.validationRequired;
                  return null;
                },
              ),
            ],
          );

          final warehouseField = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _upperLabel(l.issueWarehouseLabel),
              DropdownButtonFormField<int?>(
                key: ValueKey('inv_wh_$_warehouseId'),
                initialValue: _warehouses.any((w) => w.id == _warehouseId)
                    ? _warehouseId
                    : null,
                isExpanded: true,
                decoration: _angularInputDec(),
                items: [
                  const DropdownMenuItem<int?>(value: null, child: Text('—')),
                  ..._warehouses.map(
                    (w) => DropdownMenuItem<int?>(
                      value: w.id,
                      child: Text(
                        '${w.code} - ${w.name}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
                onChanged: _onWarehouseChanged,
              ),
            ],
          );

          if (isWide) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 6, child: customerField),
                    const SizedBox(width: 14),
                    Expanded(flex: 3, child: typeField),
                    const SizedBox(width: 14),
                    Expanded(flex: 3, child: currencyField),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: issueDateField),
                    const SizedBox(width: 14),
                    Expanded(child: termsField),
                    const SizedBox(width: 14),
                    Expanded(child: dueDateField),
                    const SizedBox(width: 14),
                    Expanded(child: exchangeRateField),
                    const SizedBox(width: 14),
                    Expanded(child: warehouseField),
                  ],
                ),
              ],
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              customerField,
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: typeField),
                  const SizedBox(width: 10),
                  Expanded(child: currencyField),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: issueDateField),
                  const SizedBox(width: 10),
                  Expanded(child: termsField),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: dueDateField),
                  const SizedBox(width: 10),
                  Expanded(child: exchangeRateField),
                ],
              ),
              const SizedBox(height: 12),
              warehouseField,
            ],
          );
        },
      ),
    );
  }

  Widget _buildBillableExpensesBanner() {
    final l = context.l10n;
    return Card(
      color: AppColors.primarySurface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: AppColors.primary.withValues(alpha: 0.3)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${l.billableExpensesTitle} (${_billableExpenses.length})',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: _addAllBillableExpenses,
                  child: Text(l.addAllLabel),
                ),
              ],
            ),
            for (final exp in _billableExpenses)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${exp.description} (${_amtFmt.format(exp.amount)} $_currencyCode)',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                    TextButton(
                      onPressed: () => _addBillableExpense(exp),
                      child: Text('+ ${l.addItem}'),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildLineItemsAndSummaryCard(
    BuildContext context,
    bool isMobile,
    InvoiceCalculationSummary summary,
  ) {
    final l = context.l10n;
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
            children: [
              Expanded(
                child: Text(
                  l.lineItems,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed: _addLine,
                icon: const Icon(Icons.add, size: 16),
                label: Text(l.addQuotationLineLabel),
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
                  columnSpacing: 12,
                  dataRowMinHeight: 74,
                  dataRowMaxHeight: 96,
                  columns: [
                    const DataColumn(label: Text('#')),
                    DataColumn(label: Text('${l.itemDescription.toUpperCase()} *')),
                    DataColumn(label: Text('${l.selectRevenueAccount.toUpperCase()} *')),
                    DataColumn(label: Text('${l.quantity.toUpperCase()} *')),
                    DataColumn(label: Text('${l.unitPrice.toUpperCase()} *')),
                    DataColumn(label: Text('${l.discountPct.toUpperCase()} %')),
                    DataColumn(label: Text(l.tax.toUpperCase())),
                    DataColumn(
                      numeric: true,
                      label: Text('${l.vat.toUpperCase()} ${l.amount.toUpperCase()}'),
                    ),
                    DataColumn(
                      numeric: true,
                      label: Text(l.total.toUpperCase()),
                    ),
                    const DataColumn(label: Text('')),
                  ],
                  rows: _lines.asMap().entries.map((entry) {
                    final index = entry.key;
                    final line = entry.value;
                    final calc = _calcLine(line);
                    final selectedAccount = _findAccountById(line.accountId);
                    final selectedItem = _findItemById(line.itemId);

                    return DataRow(
                      cells: [
                        DataCell(
                          Text(
                            '${index + 1}',
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        DataCell(
                          SizedBox(
                            width: 220,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                InkWell(
                                  onTap: () => _openCatalogItemPicker(index),
                                  child: InputDecorator(
                                    decoration: _angularInputDec(
                                      suffixIcon: const Icon(
                                        Icons.keyboard_arrow_down,
                                        size: 16,
                                      ),
                                    ),
                                    child: Text(
                                      selectedItem != null
                                          ? '${selectedItem.sku} - ${selectedItem.name}'
                                          : '-- ${l.selectCatalogItem} --',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 12.5),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                TextFormField(
                                  key: Key('invoice_line_desc_$index'),
                                  controller: line.descriptionController,
                                  decoration: _angularInputDec(
                                    hintText: l.description,
                                  ),
                                  validator: (val) {
                                    final t = val?.trim() ?? '';
                                    if (t.length < 3 || t.length > 1000) {
                                      return l.validationRequired;
                                    }
                                    return null;
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                        DataCell(
                          SizedBox(
                            width: 170,
                            child: InkWell(
                              key: Key('invoice_line_account_$index'),
                              onTap: () => _openAccountPicker(index),
                              child: InputDecorator(
                                decoration: _angularInputDec(
                                  suffixIcon: const Icon(
                                    Icons.keyboard_arrow_down,
                                    size: 16,
                                  ),
                                ),
                                child: Text(
                                  selectedAccount != null
                                      ? selectedAccount.displayLabel
                                      : '-- ${l.selectRevenueAccount} --',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12.5),
                                ),
                              ),
                            ),
                          ),
                        ),
                        DataCell(
                          SizedBox(
                            width: 74,
                            child: TextFormField(
                              key: Key('invoice_line_qty_$index'),
                              controller: line.quantityController,
                              textAlign: TextAlign.right,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              decoration: _angularInputDec(),
                              onChanged: (_) => setState(() {}),
                              validator: (val) {
                                final n = double.tryParse(val?.trim() ?? '');
                                if (n == null || n <= 0) {
                                  return l.validationRequired;
                                }
                                return null;
                              },
                            ),
                          ),
                        ),
                        DataCell(
                          SizedBox(
                            width: 96,
                            child: TextFormField(
                              key: Key('invoice_line_price_$index'),
                              controller: line.unitPriceController,
                              textAlign: TextAlign.right,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              decoration: _angularInputDec(),
                              onChanged: (_) => setState(() {}),
                              validator: (val) {
                                final n = double.tryParse(val?.trim() ?? '');
                                if (n == null || n < 0) {
                                  return l.validationRequired;
                                }
                                return null;
                              },
                            ),
                          ),
                        ),
                        DataCell(
                          SizedBox(
                            width: 70,
                            child: TextFormField(
                              key: Key('invoice_line_disc_$index'),
                              controller: line.discountPctController,
                              textAlign: TextAlign.right,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              decoration: _angularInputDec(),
                              onChanged: (_) => setState(() {}),
                    validator: (val) {
                      final raw = val?.trim() ?? '';
                      if (raw.isEmpty) return null;
                      final n = double.tryParse(raw);
                      if (n == null || n < 0 || n > 100) {
                        return l.validationRequired;
                      }
                      return null;
                    },
                            ),
                          ),
                        ),
                        DataCell(
                          SizedBox(
                            width: 120,
                            child: DropdownButtonFormField<int?>(
                              key: ValueKey('inv_tax_${index}_${line.taxRateId}'),
                              initialValue:
                                  _taxRates.any((t) => t.id == line.taxRateId)
                                      ? line.taxRateId
                                      : null,
                              isExpanded: true,
                              decoration: _angularInputDec(),
                              items: [
                                const DropdownMenuItem<int?>(
                                  value: null,
                                  child: Text('None / 0%'),
                                ),
                                ..._taxRates.map(
                                  (tr) => DropdownMenuItem<int?>(
                                    value: tr.id,
                                    child: Text(
                                      '${tr.name} (${tr.rate.toStringAsFixed(0)}%)',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                              ],
                              onChanged: (val) =>
                                  setState(() => line.taxRateId = val),
                            ),
                          ),
                        ),
                        DataCell(
                          Text(
                            _amtFmt.format(calc.taxAmount),
                            style: const TextStyle(fontFamily: 'monospace'),
                          ),
                        ),
                        DataCell(
                          Text(
                            _amtFmt.format(calc.lineTotal),
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        DataCell(
                          IconButton(
                            onPressed: () => _removeLine(index),
                            icon: const Icon(
                              Icons.close,
                              size: 16,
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
            for (var i = 0; i < _lines.length; i++) ...[
              _buildSingleLineCard(i),
              const SizedBox(height: 12),
            ],
          const SizedBox(height: 18),
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 720;
              final notesPanel = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _upperLabel(l.narrationNotesLabel),
                  TextFormField(
                    controller: _notesController,
                    maxLines: 4,
                    decoration: _angularInputDec(
                      hintText:
                          'Specify bank details, wire instructions, or client PO reference...',
                    ),
                  ),
                ],
              );

              final totalsPanel = Container(
                width: isWide ? 340 : double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  children: [
                    _TotalLine(
                      label: '${l.subtotal}:',
                      value: '${_amtFmt.format(summary.subtotal)} $_currencyCode',
                    ),
                    if (summary.discountTotal > 0) ...[
                      const SizedBox(height: 6),
                      _TotalLine(
                        label: '${l.discount}:',
                        value:
                            '-${_amtFmt.format(summary.discountTotal)} $_currencyCode',
                      ),
                    ],
                    const SizedBox(height: 6),
                    _TotalLine(
                      label: '${l.vat}:',
                      value: '${_amtFmt.format(summary.taxTotal)} $_currencyCode',
                    ),
                    const SizedBox(height: 10),
                    const Divider(
                      height: 1,
                      thickness: 2,
                      color: Color(0xFFCBD5E1),
                    ),
                    const SizedBox(height: 12),
                    _TotalLine(
                      label: '${l.total}:',
                      value: '${_amtFmt.format(summary.total)} $_currencyCode',
                      strong: true,
                    ),
                  ],
                ),
              );

              if (isWide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: notesPanel),
                    const SizedBox(width: 24),
                    totalsPanel,
                  ],
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  notesPanel,
                  const SizedBox(height: 14),
                  totalsPanel,
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildActionsBar(BuildContext context) {
    final l = context.l10n;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          OutlinedButton(
            onPressed: _isSubmitting ? null : _navigateBack,
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF334155),
              backgroundColor: Colors.white,
              side: const BorderSide(color: Color(0xFFCBD5E1)),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            child: Text(l.cancel),
          ),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              HasPermission(
                permission: 'INVOICE_CREATE',
                grantedPermissionsOverride: widget.grantedPermissionsOverride,
                child: FilledButton(
                  onPressed: (_isSubmitting || _previewingPdf)
                      ? null
                      : () => _submit(sendImmediately: false),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF0F172A),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  child: Text(l.saveInvoiceBtn),
                ),
              ),
              OutlinedButton(
                onPressed: (_isSubmitting || _previewingPdf)
                    ? null
                    : _openPreviewPdf,
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF334155),
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: Color(0xFFCBD5E1)),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                child: _previewingPdf
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(l.downloadTaxInvoicePdfBtn),
              ),
              HasPermission(
                permission: 'INVOICE_CREATE',
                grantedPermissionsOverride: widget.grantedPermissionsOverride,
                child: FilledButton(
                  onPressed: (_isSubmitting || _previewingPdf)
                      ? null
                      : () => _submit(sendImmediately: true),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(l.postToGeneralLedgerBtn),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSingleLineCard(int index) {
    final l = context.l10n;
    final line = _lines[index];
    final calc = _calcLine(line);
    final selectedAccount = _findAccountById(line.accountId);
    final selectedItem = _findItemById(line.itemId);
    final qty = _parseDouble(line.quantityController);
    final stockWarning = line.isInventoryItem &&
        line.availableStock != null &&
        qty > line.availableStock!;

    return Card(
      color: AppColors.cardBackground,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: stockWarning ? AppColors.overdue : AppColors.border,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primarySurface,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '#${index + 1}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                if (line.loadingStock)
                  const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else if (line.availableStock != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: stockWarning
                          ? AppColors.overdueBg
                          : AppColors.paidBg,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      stockWarning
                          ? '${l.insufficientStockWarn} (${line.availableStock!.toStringAsFixed(0)})'
                          : '${l.balanceQty}: ${line.availableStock!.toStringAsFixed(0)} ${line.itemUnit ?? 'PCS'}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: stockWarning
                            ? AppColors.overdue
                            : AppColors.paid,
                      ),
                    ),
                  ),
                const Spacer(),
                if (_lines.length > 1)
                  IconButton(
                    tooltip: l.deleteLine,
                    onPressed: () => _removeLine(index),
                    icon: const Icon(
                      Icons.delete_outline,
                      size: 20,
                      color: AppColors.overdue,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            if (_catalogItems.isNotEmpty) ...[
              InkWell(
                onTap: () => _openCatalogItemPicker(index),
                borderRadius: BorderRadius.circular(10),
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: l.selectCatalogItem,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    suffixIcon: const Icon(Icons.inventory_2_outlined, size: 18),
                  ),
                  child: Text(
                    selectedItem != null
                        ? '${selectedItem.sku} — ${selectedItem.name}'
                        : '—',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      color: selectedItem != null
                          ? AppColors.textPrimary
                          : AppColors.textMuted,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
            TextFormField(
              key: Key('invoice_line_desc_$index'),
              controller: line.descriptionController,
              decoration: InputDecoration(
                labelText: '${l.description} *',
                hintText: l.itemDescription,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
              ),
              validator: (val) {
                final t = val?.trim() ?? '';
                if (t.length < 3 || t.length > 1000) {
                  return l.validationRequired;
                }
                return null;
              },
            ),
            const SizedBox(height: 10),
            InkWell(
              key: Key('invoice_line_account_$index'),
              onTap: () => _openAccountPicker(index),
              borderRadius: BorderRadius.circular(10),
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: '${l.selectRevenueAccount} *',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  suffixIcon: const Icon(
                    Icons.account_balance_wallet_outlined,
                    size: 18,
                  ),
                ),
                child: Text(
                  selectedAccount != null
                      ? '${selectedAccount.displayLabel} (${selectedAccount.accountType})'
                      : l.selectRevenueAccount,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    color: selectedAccount != null
                        ? AppColors.textPrimary
                        : AppColors.textMuted,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    key: Key('invoice_line_qty_$index'),
                    controller: line.quantityController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: '${l.quantity} *',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                    ),
                    onChanged: (_) => setState(() {}),
                    validator: (val) {
                      final n = double.tryParse(val?.trim() ?? '');
                      if (n == null || n <= 0) return l.validationRequired;
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextFormField(
                    key: Key('invoice_line_price_$index'),
                    controller: line.unitPriceController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: '${l.unitPrice} *',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                    ),
                    onChanged: (_) => setState(() {}),
                    validator: (val) {
                      final n = double.tryParse(val?.trim() ?? '');
                      if (n == null || n < 0) return l.validationRequired;
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextFormField(
                    key: Key('invoice_line_disc_$index'),
                    controller: line.discountPctController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: l.discountPct,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                    ),
                    onChanged: (_) => setState(() {}),
                    validator: (val) {
                      final raw = val?.trim() ?? '';
                      if (raw.isEmpty) return null;
                      final n = double.tryParse(raw);
                      if (n == null || n < 0 || n > 100) {
                        return l.validationRequired;
                      }
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: DropdownButtonFormField<int?>(
                    key: ValueKey('inv_tax_${index}_${line.taxRateId}'),
                    initialValue: _taxRates.any((t) => t.id == line.taxRateId)
                        ? line.taxRateId
                        : null,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: l.taxRate,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                    ),
                    items: [
                      DropdownMenuItem<int?>(
                        value: null,
                        child: Text(
                          l.outOfScopeTax,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      ..._taxRates.map(
                        (tr) => DropdownMenuItem<int?>(
                          value: tr.id,
                          child: Text(
                            '${tr.name} (${tr.rate.toStringAsFixed(0)}%)',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                    onChanged: (val) => setState(() => line.taxRateId = val),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.contentBackground,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${l.vat}: ${_amtFmt.format(calc.taxAmount)}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$_currencyCode ${_amtFmt.format(calc.lineTotal)}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }


}

class _TotalLine extends StatelessWidget {
  final String label;
  final String value;
  final bool strong;

  const _TotalLine({
    required this.label,
    required this.value,
    this.strong = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: strong ? 15 : 13,
              fontWeight: strong ? FontWeight.w700 : FontWeight.w500,
              color: strong ? AppColors.textPrimary : AppColors.textSecondary,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: strong ? 16 : 13,
            fontWeight: strong ? FontWeight.w800 : FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _RevenueAccountPickerDialog extends StatefulWidget {
  final List<SalesAccountOption> accounts;
  final int? selectedAccountId;

  const _RevenueAccountPickerDialog({
    required this.accounts,
    required this.selectedAccountId,
  });

  @override
  State<_RevenueAccountPickerDialog> createState() =>
      _RevenueAccountPickerDialogState();
}

class _RevenueAccountPickerDialogState
    extends State<_RevenueAccountPickerDialog> {
  final TextEditingController _searchCtrl = TextEditingController();
  bool _incomeOnly = true;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final query = _searchCtrl.text.trim().toLowerCase();

    final base = _incomeOnly
        ? widget.accounts.where((a) => a.isIncomeAccount).toList()
        : widget.accounts;
    final filtered = query.isEmpty
        ? base
        : base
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
                  l.selectRevenueAccount,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close),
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
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: Text(l.incomeAccountsFilter),
                selected: _incomeOnly,
                onSelected: (_) => setState(() => _incomeOnly = true),
              ),
              ChoiceChip(
                label: Text(l.allLeafAccountsFilter),
                selected: !_incomeOnly,
                onSelected: (_) => setState(() => _incomeOnly = false),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        const Divider(height: 1),
        Expanded(
          child: ListView.separated(
            itemCount: filtered.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (_, idx) {
              final acc = filtered[idx];
              final selected = acc.id == widget.selectedAccountId;
              return ListTile(
                selected: selected,
                title: Text(
                  acc.displayLabel,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  acc.accountType,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
                trailing: selected
                    ? const Icon(Icons.check, color: AppColors.primary)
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

class _SalesItemPickResult {
  final SalesItem? item;
  const _SalesItemPickResult(this.item);
}

class _SalesItemPickerDialog extends StatefulWidget {
  final List<SalesItem> items;
  final int? selectedItemId;
  final String currencyCode;

  const _SalesItemPickerDialog({
    required this.items,
    required this.selectedItemId,
    required this.currencyCode,
  });

  @override
  State<_SalesItemPickerDialog> createState() => _SalesItemPickerDialogState();
}

class _SalesItemPickerDialogState extends State<_SalesItemPickerDialog> {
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
        ? widget.items
        : widget.items
            .where(
              (item) =>
                  item.sku.toLowerCase().contains(query) ||
                  item.name.toLowerCase().contains(query),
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
                  l.selectCatalogItem,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close),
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
              hintText: l.searchSkuBarcode,
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        ListTile(
          title: Text('— ${l.clearAllocations} —'),
          onTap: () => Navigator.of(context).pop(const _SalesItemPickResult(null)),
        ),
        const Divider(height: 1),
        Expanded(
          child: ListView.separated(
            itemCount: filtered.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (_, idx) {
              final item = filtered[idx];
              final selected = item.id == widget.selectedItemId;
              return ListTile(
                selected: selected,
                title: Text(
                  '${item.sku} — ${item.name}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  '${widget.currencyCode} ${item.unitPrice.toStringAsFixed(2)} / ${item.unit}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
                trailing: selected
                    ? const Icon(Icons.check, color: AppColors.primary)
                    : null,
                onTap: () => Navigator.of(context).pop(_SalesItemPickResult(item)),
              );
            },
          ),
        ),
      ],
    );
  }
}
