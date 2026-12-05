import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/has_permission.dart';
import '../data/models/purchase_models.dart';
import '../data/services/bill_service.dart';
import '../data/services/purchase_api_error.dart';
import '../data/services/purchase_lookup_service.dart';
import '../data/services/vendor_service.dart';
import 'widgets/purchase_service_resolver.dart';

class _BillLineDraft {
  int? itemId;
  final TextEditingController descriptionController = TextEditingController();
  final TextEditingController quantityController =
      TextEditingController(text: '1');
  final TextEditingController unitPriceController =
      TextEditingController(text: '0.00');
  int? taxRateId;
  int? accountId;
  double? availableStock;
  String? itemUnit;
  bool loadingStock = false;

  void dispose() {
    descriptionController.dispose();
    quantityController.dispose();
    unitPriceController.dispose();
  }
}

class BillFormScreen extends ConsumerStatefulWidget {
  final VendorService? vendorServiceOverride;
  final BillService? billServiceOverride;
  final PurchaseLookupService? lookupServiceOverride;
  final Set<String>? grantedPermissionsOverride;

  const BillFormScreen({
    super.key,
    this.vendorServiceOverride,
    this.billServiceOverride,
    this.lookupServiceOverride,
    this.grantedPermissionsOverride,
  });

  @override
  ConsumerState<BillFormScreen> createState() => _BillFormScreenState();
}

class _BillFormScreenState extends ConsumerState<BillFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _vendorInvoiceNoController =
      TextEditingController();
  final TextEditingController _termsController =
      TextEditingController(text: '30');
  final TextEditingController _notesController = TextEditingController(
    text: 'Supplier bill received and verified for payment.',
  );
  final NumberFormat _amtFmt = NumberFormat('#,##0.00', 'en_US');

  late final VendorService _vendorService;
  late final BillService _billService;
  late final PurchaseLookupService _lookupService;
  bool _servicesInitialized = false;

  List<Vendor> _vendors = const [];
  List<PurchaseAccountOption> _accounts = const [];
  List<PurchaseTaxRateOption> _taxRates = const [];
  List<PurchaseWarehouseOption> _warehouses = const [];
  List<PurchaseCatalogItem> _catalogItems = const [];
  final List<_BillLineDraft> _lines = [];

  int? _vendorId;
  String _docType = 'BILL';
  String _billDate = DateTime.now().toIso8601String().substring(0, 10);
  String _dueDate = '';
  String _currencyCode = 'AED';
  int? _warehouseId;
  int _paymentTermsDays = 30;
  int? _defaultTaxRateId;
  int? _defaultExpenseAccountId;

  bool _isLoading = true;
  bool _isSubmitting = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _dueDate = _addDays(_billDate, _paymentTermsDays);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_servicesInitialized) {
      _servicesInitialized = true;
      final bundle = resolvePurchaseServices(
        context,
        ref,
        vendorOverride: widget.vendorServiceOverride,
        billOverride: widget.billServiceOverride,
        lookupOverride: widget.lookupServiceOverride,
      );
      _vendorService = bundle.vendors;
      _billService = bundle.bills;
      _lookupService = bundle.lookups;
      _loadDependencies();
    }
  }

  @override
  void dispose() {
    _vendorInvoiceNoController.dispose();
    _termsController.dispose();
    _notesController.dispose();
    for (final line in _lines) {
      line.dispose();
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
        _vendorService.getVendors(const VendorQuery(isActive: true, size: 200)),
        _lookupService.getAccounts(activeOnly: true, size: 200),
        _lookupService.getTaxRates(),
        _lookupService.getWarehouses(),
        _lookupService.getCatalogItems(size: 500),
      ]);

      final vendorPage = results[0] as PurchasePage<Vendor>;
      final accounts = results[1] as List<PurchaseAccountOption>;
      final taxRates = results[2] as List<PurchaseTaxRateOption>;
      final warehouses = results[3] as List<PurchaseWarehouseOption>;
      final catalogItems = results[4] as List<PurchaseCatalogItem>;

      final postingAccounts =
          accounts.where((a) => !a.isGroup && a.isActive).toList();
      final expenseAccounts =
          postingAccounts.where((a) => a.isExpenseAccount).toList();

      int? defaultExpId;
      for (final a in expenseAccounts) {
        if (a.code == '5100' || a.code == '5000') {
          defaultExpId = a.id;
          break;
        }
      }
      defaultExpId ??= expenseAccounts.isNotEmpty
          ? expenseAccounts.first.id
          : (postingAccounts.isNotEmpty ? postingAccounts.first.id : null);

      int? defaultTaxId;
      for (final t in taxRates) {
        if ((t.rate - 5.0).abs() < 0.001 || t.code == 'VAT5') {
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
        _vendors = vendorPage.content.where((v) => v.isActive).toList();
        _accounts = postingAccounts;
        _taxRates = taxRates.where((t) => t.isActive).toList();
        _warehouses = warehouses.where((w) => w.isActive).toList();
        _catalogItems = catalogItems;
        _defaultExpenseAccountId = defaultExpId;
        _defaultTaxRateId = defaultTaxId;
        _warehouseId = defaultWhId;

        if (_lines.isEmpty) {
          _lines.add(_createDraftLine());
        } else {
          for (final l in _lines) {
            l.accountId ??= _defaultExpenseAccountId;
            l.taxRateId ??= _defaultTaxRateId;
          }
        }
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = extractPurchaseApiError(e);
      });
    }
  }

  _BillLineDraft _createDraftLine() {
    final line = _BillLineDraft();
    line.taxRateId = _defaultTaxRateId;
    line.accountId = _defaultExpenseAccountId;
    return line;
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
          content: Text(context.l10n.minOneBillLineWarning),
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

  Vendor? get _selectedVendor {
    if (_vendorId == null) return null;
    for (final v in _vendors) {
      if (v.id == _vendorId) return v;
    }
    return null;
  }

  void _onVendorChanged(int? vendorId) {
    setState(() {
      _vendorId = vendorId;
      final vendor = _selectedVendor;
      if (vendor != null) {
        _paymentTermsDays = vendor.paymentTermsDays;
        _termsController.text = vendor.paymentTermsDays.toString();
        _currencyCode = vendor.currencyCode;
        _dueDate = _addDays(_billDate, _paymentTermsDays);
      }
    });
  }

  String _addDays(String isoDate, int days) {
    final parsed = DateTime.tryParse(isoDate) ?? DateTime.now();
    return parsed.add(Duration(days: days)).toIso8601String().substring(0, 10);
  }

  Future<void> _pickBillDate() async {
    final initial = DateTime.tryParse(_billDate) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _billDate = picked.toIso8601String().substring(0, 10);
      _dueDate = _addDays(_billDate, _paymentTermsDays);
    });
  }

  Future<void> _pickDueDate() async {
    final initial = DateTime.tryParse(_dueDate) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _dueDate = picked.toIso8601String().substring(0, 10);
    });
  }

  void _onWarehouseChanged(int? whId) {
    setState(() {
      _warehouseId = whId;
    });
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
    final qty = await _lookupService.getStockBalance(itemId, warehouseId);
    if (!mounted || lineIndex >= _lines.length) return;
    setState(() {
      if (_lines[lineIndex].itemId == itemId) {
        _lines[lineIndex].availableStock = qty;
      }
      _lines[lineIndex].loadingStock = false;
    });
  }

  PurchaseAccountOption? _findAccountById(int? id) {
    if (id == null) return null;
    for (final acc in _accounts) {
      if (acc.id == id) return acc;
    }
    return null;
  }

  PurchaseCatalogItem? _findItemById(int? id) {
    if (id == null) return null;
    for (final item in _catalogItems) {
      if (item.id == id) return item;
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

  LineCalculationResult _calcLine(_BillLineDraft line) {
    return PurchaseLineCalculator.calculateLine(
      quantity: _parseDouble(line.quantityController),
      unitPrice: _parseDouble(line.unitPriceController),
      taxRatePct: _taxRatePctForId(line.taxRateId),
    );
  }

  BillTotalsSummary _calcSummary() {
    return PurchaseLineCalculator.calculateBillTotals(
      _lines.map(
        (line) => (
          quantity: _parseDouble(line.quantityController),
          unitPrice: _parseDouble(line.unitPriceController),
          taxRatePct: _taxRatePctForId(line.taxRateId),
        ),
      ),
    );
  }

  Future<void> _openAccountPicker(int lineIndex) async {
    final line = _lines[lineIndex];
    final isMobile = MediaQuery.of(context).size.width < 768;

    final picker = _ExpenseAccountPickerDialog(
      accounts: _accounts,
      selectedAccountId: line.accountId,
    );

    final picked = isMobile
        ? await showModalBottomSheet<PurchaseAccountOption>(
            context: context,
            isScrollControlled: true,
            useSafeArea: true,
            backgroundColor: AppColors.cardBackground,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            builder: (_) => FractionallySizedBox(
              heightFactor: 0.78,
              child: picker,
            ),
          )
        : await showDialog<PurchaseAccountOption>(
            context: context,
            builder: (_) => Dialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: ConstrainedBox(
                constraints:
                    const BoxConstraints(maxWidth: 520, maxHeight: 620),
                child: picker,
              ),
            ),
          );

    if (picked != null && mounted) {
      setState(() {
        _lines[lineIndex].accountId = picked.id;
      });
    }
  }

  Future<void> _openCatalogItemPicker(int lineIndex) async {
    final line = _lines[lineIndex];
    final isMobile = MediaQuery.of(context).size.width < 768;

    final picker = _CatalogItemPickerDialog(
      items: _catalogItems,
      selectedItemId: line.itemId,
      currencyCode: _currencyCode,
    );

    final picked = isMobile
        ? await showModalBottomSheet<_CatalogPickResult>(
            context: context,
            isScrollControlled: true,
            useSafeArea: true,
            backgroundColor: AppColors.cardBackground,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            builder: (_) => FractionallySizedBox(
              heightFactor: 0.78,
              child: picker,
            ),
          )
        : await showDialog<_CatalogPickResult>(
            context: context,
            builder: (_) => Dialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: ConstrainedBox(
                constraints:
                    const BoxConstraints(maxWidth: 520, maxHeight: 620),
                child: picker,
              ),
            ),
          );

    if (picked == null || !mounted) return;
    final item = picked.item;
    setState(() {
      if (item == null) {
        line.itemId = null;
        line.itemUnit = null;
        line.availableStock = null;
      } else {
        line.itemId = item.id;
        line.itemUnit = item.unit;
        line.descriptionController.text = item.name;
        line.unitPriceController.text = item.purchasePrice.toStringAsFixed(2);
        if (item.taxRateId != null) {
          line.taxRateId = item.taxRateId;
        }
        line.accountId = item.inventoryAccountId ??
            item.cogsAccountId ??
            _defaultExpenseAccountId;
      }
    });

    if (item != null && _warehouseId != null) {
      _refreshStockBalance(lineIndex, item.id, _warehouseId!);
    }
  }

  Future<void> _submit({required bool approveImmediately}) async {
    final l = context.l10n;
    if (_vendorId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${l.selectVendorLabel} (${l.validationRequired})'),
          backgroundColor: AppColors.overdue,
        ),
      );
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    for (var i = 0; i < _lines.length; i++) {
      if (_lines[i].accountId == null || _lines[i].accountId! <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${l.lineItems} #${i + 1}: ${l.selectExpenseAccount}',
            ),
            backgroundColor: AppColors.overdue,
          ),
        );
        return;
      }
    }

    setState(() => _isSubmitting = true);
    try {
      final lineRequests = <BillLineRequest>[];
      for (var i = 0; i < _lines.length; i++) {
        final lDraft = _lines[i];
        lineRequests.add(
          BillLineRequest(
            lineNo: i + 1,
            itemId: lDraft.itemId,
            warehouseId: lDraft.itemId != null ? _warehouseId : null,
            description: lDraft.descriptionController.text.trim(),
            quantity: _parseDouble(lDraft.quantityController, fallback: 1),
            unitPrice: _parseDouble(lDraft.unitPriceController),
            taxRateId: lDraft.taxRateId,
            accountId: lDraft.accountId!,
          ),
        );
      }

      final created = await _billService.createBill(
        BillRequest(
          docType: _docType,
          vendorInvoiceNo: _vendorInvoiceNoController.text.trim().isEmpty
              ? null
              : _vendorInvoiceNoController.text.trim(),
          vendorId: _vendorId!,
          billDate: _billDate,
          dueDate: _dueDate.isEmpty ? null : _dueDate,
          currencyCode: _currencyCode,
          notes: _notesController.text.trim().isEmpty
              ? null
              : _notesController.text.trim(),
          lines: lineRequests,
        ),
      );

      if (approveImmediately) {
        await _billService.approveBill(created.id);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            approveImmediately ? l.billApprovedMsg : l.vendorBillRecorded,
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
          content: Text(extractPurchaseApiError(e)),
          backgroundColor: AppColors.overdue,
        ),
      );
    }
  }

  void _navigateBack() {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop(true);
    } else {
      context.go(AppRoutes.purchasesBills);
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

  InputDecoration _angularDec({String? hintText, Widget? suffixIcon}) {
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

  Widget _buildHeader(BuildContext context, bool isMobile) {
    final l = context.l10n;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l.newBillTitle,
                style: TextStyle(
                  fontSize: isMobile ? 22 : 26,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF0F172A),
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                l.purchasesSubtitle,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: Color(0xFF64748B),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        OutlinedButton(
          onPressed: _isSubmitting ? null : _navigateBack,
          style: OutlinedButton.styleFrom(
            foregroundColor: const Color(0xFF334155),
            backgroundColor: Colors.white,
            side: const BorderSide(color: Color(0xFFCBD5E1)),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          child: Text(l.back),
        ),
      ],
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
                ? _buildLoadErrorState()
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
                        _buildHeader(context, isMobile),
                        const SizedBox(height: 16),
                        _buildBillHeaderCard(context),
                        const SizedBox(height: 16),
                        _buildLineItemsCard(context, isMobile),
                        const SizedBox(height: 16),
                        _buildNotesAndSummaryGrid(context, summary),
                        const SizedBox(height: 16),
                        _buildFooterActions(context),
                      ],
                    ),
                  ),
      ),
    );
  }

  Widget _buildLoadErrorState() {
    final l = context.l10n;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline,
              size: 40,
              color: AppColors.overdue,
            ),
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

  Widget _buildBillHeaderCard(BuildContext context) {
    final l = context.l10n;
    final vendor = _selectedVendor;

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
            l.billSupplierDetailsTitle,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 820;

              final vendorField = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _upperLabel(l.vendor, required: true),
                  DropdownButtonFormField<int>(
                    key: const Key('bill_vendor_dropdown'),
                    initialValue: _vendorId,
                    isExpanded: true,
                    decoration: _angularDec(),
                    items: [
                      DropdownMenuItem<int>(
                        value: null,
                        child: Text(l.selectVendorPlaceholder),
                      ),
                      ..._vendors.map(
                        (v) => DropdownMenuItem<int>(
                          value: v.id,
                          child: Text(
                            '${v.code} - ${v.name}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                    onChanged: _onVendorChanged,
                    validator: (val) =>
                        val == null ? l.validationRequired : null,
                  ),
                  if (vendor != null) ...[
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
                            '${l.trnLabel}: ${(vendor.trn == null || vendor.trn!.isEmpty) ? l.nonRegistered : vendor.trn!}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          if (vendor.address != null &&
                              vendor.address!.trim().isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Text(
                                '${l.billingAddressLabel}: ${vendor.address!}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF475569),
                                ),
                              ),
                            ),
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              '${l.paymentTerms} & ${l.bankIbanLabel}: ${vendor.paymentTermsDays} ${l.daysSuffix}${vendor.bankIban != null && vendor.bankIban!.trim().isNotEmpty ? ' | IBAN: ${vendor.bankIban}' : ''}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF1E40AF),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              );

              final vendorInvNoField = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _upperLabel(l.vendorInvNoLabel, required: true),
                  TextFormField(
                    controller: _vendorInvoiceNoController,
                    decoration: _angularDec(hintText: 'e.g. INV-2026-889'),
                    validator: (val) => (val == null || val.trim().isEmpty)
                        ? l.validationRequired
                        : null,
                  ),
                ],
              );

              final typeField = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _upperLabel(l.typeCol, required: true),
                  DropdownButtonFormField<String>(
                    initialValue: _docType,
                    isExpanded: true,
                    decoration: _angularDec(),
                    items: [
                      DropdownMenuItem(
                        value: 'BILL',
                        child: Text(l.newBillTitle),
                      ),
                      DropdownMenuItem(
                        value: 'DEBIT_NOTE',
                        child: Text(l.debitNoteLabel),
                      ),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _docType = v);
                    },
                  ),
                ],
              );

              final billDateField = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _upperLabel(l.billDate, required: true),
                  InkWell(
                    onTap: _pickBillDate,
                    child: InputDecorator(
                      decoration: _angularDec(
                        suffixIcon: const Icon(
                          Icons.calendar_today_outlined,
                          size: 16,
                        ),
                      ),
                      child: Text(
                        _formatDdMmYyyy(_billDate),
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
                    decoration: _angularDec(),
                    onChanged: (val) {
                      final days = int.tryParse(val.trim()) ?? 0;
                      setState(() {
                        _paymentTermsDays = days.clamp(0, 365);
                        _dueDate = _addDays(_billDate, _paymentTermsDays);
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
                    onTap: _pickDueDate,
                    child: InputDecorator(
                      decoration: _angularDec(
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

              final currencyField = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _upperLabel(l.currency, required: true),
                  DropdownButtonFormField<String>(
                    key: ValueKey('bill_currency_$_currencyCode'),
                    initialValue: _currencyCode,
                    isExpanded: true,
                    decoration: _angularDec(),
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

              final warehouseField = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _upperLabel(l.destinationWarehouseLabel),
                  DropdownButtonFormField<int?>(
                    initialValue: _warehouses.any((w) => w.id == _warehouseId)
                        ? _warehouseId
                        : null,
                    isExpanded: true,
                    decoration: _angularDec(),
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
                        Expanded(flex: 6, child: vendorField),
                        const SizedBox(width: 14),
                        Expanded(flex: 3, child: vendorInvNoField),
                        const SizedBox(width: 14),
                        Expanded(flex: 3, child: typeField),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: billDateField),
                        const SizedBox(width: 14),
                        Expanded(child: termsField),
                        const SizedBox(width: 14),
                        Expanded(child: dueDateField),
                        const SizedBox(width: 14),
                        Expanded(child: currencyField),
                      ],
                    ),
                    if (_warehouses.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      warehouseField,
                    ],
                  ],
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  vendorField,
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: vendorInvNoField),
                      const SizedBox(width: 10),
                      Expanded(child: typeField),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: billDateField),
                      const SizedBox(width: 10),
                      Expanded(child: termsField),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: dueDateField),
                      const SizedBox(width: 10),
                      Expanded(child: currencyField),
                    ],
                  ),
                  if (_warehouses.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    warehouseField,
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildLineItemsCard(BuildContext context, bool isMobile) {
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  l.expenseAllocationLineItemsTitle,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ),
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
                    DataColumn(label: Text('${l.description.toUpperCase()} *')),
                    DataColumn(
                      label: Text('${l.expenseAccount.toUpperCase()} *'),
                    ),
                    DataColumn(label: Text('${l.quantity.toUpperCase()} *')),
                    DataColumn(label: Text('${l.unitPrice.toUpperCase()} *')),
                    DataColumn(label: Text(l.tax.toUpperCase())),
                    DataColumn(
                      numeric: true,
                      label: Text(l.vat.toUpperCase()),
                    ),
                    DataColumn(
                      numeric: true,
                      label: Text('${l.total.toUpperCase()}\n($_currencyCode)'),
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
                            style: const TextStyle(color: Color(0xFF64748B)),
                          ),
                        ),
                        DataCell(
                          SizedBox(
                            width: 230,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                InkWell(
                                  onTap: () => _openCatalogItemPicker(index),
                                  child: InputDecorator(
                                    decoration: _angularDec(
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
                                  key: Key('bill_line_desc_$index'),
                                  controller: line.descriptionController,
                                  decoration: _angularDec(
                                    hintText: l.description,
                                  ),
                                  validator: (val) =>
                                      (val == null || val.trim().isEmpty)
                                          ? l.validationRequired
                                          : null,
                                ),
                              ],
                            ),
                          ),
                        ),
                        DataCell(
                          SizedBox(
                            width: 190,
                            child: InkWell(
                              key: Key('bill_line_account_$index'),
                              onTap: () => _openAccountPicker(index),
                              child: InputDecorator(
                                decoration: _angularDec(
                                  suffixIcon: const Icon(
                                    Icons.keyboard_arrow_down,
                                    size: 16,
                                  ),
                                ),
                                child: Text(
                                  selectedAccount != null
                                      ? selectedAccount.displayLabel
                                      : '-- ${l.selectExpenseAccount} --',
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
                            width: 78,
                            child: TextFormField(
                              key: Key('bill_line_qty_$index'),
                              controller: line.quantityController,
                              textAlign: TextAlign.right,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              decoration: _angularDec(),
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
                              key: Key('bill_line_price_$index'),
                              controller: line.unitPriceController,
                              textAlign: TextAlign.right,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              decoration: _angularDec(),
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
                            width: 125,
                            child: DropdownButtonFormField<int?>(
                              key: ValueKey(
                                'bill_tax_${index}_${line.taxRateId}',
                              ),
                              initialValue:
                                  _taxRates.any((t) => t.id == line.taxRateId)
                                      ? line.taxRateId
                                      : null,
                              isExpanded: true,
                              decoration: _angularDec(),
                              items: [
                                DropdownMenuItem<int?>(
                                  value: null,
                                  child: Text('0% - ${l.outOfScopeTax}'),
                                ),
                                ..._taxRates.map(
                                  (tr) => DropdownMenuItem<int?>(
                                    value: tr.id,
                                    child: Text(
                                      '${tr.rate.toStringAsFixed(0)}% - ${tr.name}',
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

    return Card(
      color: AppColors.cardBackground,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.border),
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
                    color: AppColors.primary.withValues(alpha: 0.1),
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
                      color: AppColors.paidBg,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '${l.balanceQty}: ${line.availableStock!.toStringAsFixed(0)} ${line.itemUnit ?? 'PCS'}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.paid,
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
                if (val == null || val.trim().isEmpty) {
                  return l.validationRequired;
                }
                return null;
              },
            ),
            const SizedBox(height: 10),
            InkWell(
              key: Key('bill_line_account_$index'),
              onTap: () => _openAccountPicker(index),
              borderRadius: BorderRadius.circular(10),
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: '${l.selectExpenseAccount} *',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  suffixIcon: const Icon(Icons.account_balance_wallet_outlined,
                      size: 18),
                ),
                child: Text(
                  selectedAccount != null
                      ? '${selectedAccount.displayLabel} (${selectedAccount.accountType})'
                      : l.selectExpenseAccount,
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
                    key: Key('bill_line_qty_$index'),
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
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    key: Key('bill_line_price_$index'),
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
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: DropdownButtonFormField<int?>(
                    key: ValueKey('bill_tax_${index}_${line.taxRateId}'),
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
                    onChanged: (val) {
                      setState(() => line.taxRateId = val);
                    },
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

  Widget _buildNotesAndSummaryGrid(
    BuildContext context,
    BillTotalsSummary summary,
  ) {
    final l = context.l10n;
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 740;

        final notesCard = Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l.billNotesRemarksTitle,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _notesController,
                maxLines: 4,
                decoration: _angularDec(hintText: l.notes),
              ),
            ],
          ),
        );

        final totalsCard = Container(
          width: isWide ? 340 : double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l.payableSummary,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 12),
              _SummaryRow(
                label: '${l.subtotal}:',
                value: '${_amtFmt.format(summary.subtotal)} $_currencyCode',
              ),
              const SizedBox(height: 6),
              _SummaryRow(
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
              _SummaryRow(
                label: l.grandTotalColonLabel,
                value: '${_amtFmt.format(summary.total)} $_currencyCode',
                isEmphasis: true,
              ),
            ],
          ),
        );

        if (isWide) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: notesCard),
              const SizedBox(width: 20),
              totalsCard,
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            notesCard,
            const SizedBox(height: 14),
            totalsCard,
          ],
        );
      },
    );
  }

  Widget _buildFooterActions(BuildContext context) {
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
                permission: 'BILL_CREATE',
                grantedPermissionsOverride: widget.grantedPermissionsOverride,
                child: FilledButton(
                  onPressed: _isSubmitting
                      ? null
                      : () => _submit(approveImmediately: false),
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
                  child: Text(l.saveVendorBillBtn),
                ),
              ),
              HasPermission(
                permission: 'BILL_APPROVE',
                grantedPermissionsOverride: widget.grantedPermissionsOverride,
                child: FilledButton(
                  onPressed: _isSubmitting
                      ? null
                      : () => _submit(approveImmediately: true),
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
                      : Text(l.postAndApproveBill),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isEmphasis;

  const _SummaryRow({
    required this.label,
    required this.value,
    this.isEmphasis = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: isEmphasis ? 15 : 13,
              fontWeight: isEmphasis ? FontWeight.w700 : FontWeight.w500,
              color: isEmphasis ? AppColors.textPrimary : AppColors.textSecondary,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: isEmphasis ? 16 : 13,
            fontWeight: isEmphasis ? FontWeight.w800 : FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _ExpenseAccountPickerDialog extends StatefulWidget {
  final List<PurchaseAccountOption> accounts;
  final int? selectedAccountId;

  const _ExpenseAccountPickerDialog({
    required this.accounts,
    required this.selectedAccountId,
  });

  @override
  State<_ExpenseAccountPickerDialog> createState() =>
      _ExpenseAccountPickerDialogState();
}

class _ExpenseAccountPickerDialogState
    extends State<_ExpenseAccountPickerDialog> {
  final TextEditingController _searchCtrl = TextEditingController();
  bool _expenseOnly = true;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final query = _searchCtrl.text.trim().toLowerCase();

    final baseList = _expenseOnly
        ? widget.accounts.where((a) => a.isExpenseAccount).toList()
        : widget.accounts;
    final filtered = query.isEmpty
        ? baseList
        : baseList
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
                  l.selectExpenseAccount,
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
                label: Text(l.expenseAccountsFilter),
                selected: _expenseOnly,
                onSelected: (_) => setState(() => _expenseOnly = true),
              ),
              ChoiceChip(
                label: Text(l.allLeafAccountsFilter),
                selected: !_expenseOnly,
                onSelected: (_) => setState(() => _expenseOnly = false),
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
                leading: CircleAvatar(
                  radius: 16,
                  backgroundColor: acc.isExpenseAccount
                      ? AppColors.primary.withValues(alpha: 0.12)
                      : AppColors.border,
                  child: Text(
                    acc.code.length >= 2 ? acc.code.substring(0, 2) : acc.code,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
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

class _CatalogPickResult {
  final PurchaseCatalogItem? item;
  const _CatalogPickResult(this.item);
}

class _CatalogItemPickerDialog extends StatefulWidget {
  final List<PurchaseCatalogItem> items;
  final int? selectedItemId;
  final String currencyCode;

  const _CatalogItemPickerDialog({
    required this.items,
    required this.selectedItemId,
    required this.currencyCode,
  });

  @override
  State<_CatalogItemPickerDialog> createState() =>
      _CatalogItemPickerDialogState();
}

class _CatalogItemPickerDialogState extends State<_CatalogItemPickerDialog> {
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
          onTap: () => Navigator.of(context).pop(const _CatalogPickResult(null)),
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
                  '${widget.currencyCode} ${item.purchasePrice.toStringAsFixed(2)} / ${item.unit}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
                trailing: selected
                    ? const Icon(Icons.check, color: AppColors.primary)
                    : null,
                onTap: () => Navigator.of(context).pop(_CatalogPickResult(item)),
              );
            },
          ),
        ),
      ],
    );
  }
}
