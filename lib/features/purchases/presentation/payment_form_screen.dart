import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/has_permission.dart';
import '../data/models/purchase_models.dart';
import '../data/services/payment_service.dart';
import '../data/services/purchase_api_error.dart';
import '../data/services/purchase_lookup_service.dart';
import '../data/services/vendor_service.dart';
import 'widgets/purchase_service_resolver.dart';

class _OpenBillAllocationDraft {
  final OpenBill bill;
  final TextEditingController controller;

  _OpenBillAllocationDraft({required this.bill})
      : controller = TextEditingController(text: '0.00');

  double get payAmount =>
      double.tryParse(controller.text.trim())?.clamp(0.0, bill.balanceDue) ??
      0.0;

  void setAmount(double val) {
    final clamped = val.clamp(0.0, bill.balanceDue);
    controller.text = clamped.toStringAsFixed(2);
  }

  void dispose() {
    controller.dispose();
  }
}

class PaymentFormScreen extends ConsumerStatefulWidget {
  final VendorService? vendorServiceOverride;
  final PaymentService? paymentServiceOverride;
  final PurchaseLookupService? lookupServiceOverride;
  final Set<String>? grantedPermissionsOverride;

  const PaymentFormScreen({
    super.key,
    this.vendorServiceOverride,
    this.paymentServiceOverride,
    this.lookupServiceOverride,
    this.grantedPermissionsOverride,
  });

  @override
  ConsumerState<PaymentFormScreen> createState() => _PaymentFormScreenState();
}

class _PaymentFormScreenState extends ConsumerState<PaymentFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _referenceController = TextEditingController();
  final TextEditingController _amountController =
      TextEditingController(text: '0.00');
  final NumberFormat _amtFmt = NumberFormat('#,##0.00', 'en_US');

  late final VendorService _vendorService;
  late final PaymentService _paymentService;
  late final PurchaseLookupService _lookupService;
  bool _servicesInitialized = false;

  List<Vendor> _vendors = const [];
  List<PurchaseBankAccountOption> _bankAccounts = const [];
  final List<_OpenBillAllocationDraft> _allocations = [];

  int? _vendorId;
  int? _bankAccountId;
  String _paymentDate = DateTime.now().toIso8601String().substring(0, 10);
  String _paymentMethod = 'BANK_TRANSFER';
  String _currencyCode = 'AED';

  bool _isLoading = true;
  bool _loadingBills = false;
  bool _isSubmitting = false;
  String? _loadError;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_servicesInitialized) {
      _servicesInitialized = true;
      final bundle = resolvePurchaseServices(
        context,
        ref,
        vendorOverride: widget.vendorServiceOverride,
        paymentOverride: widget.paymentServiceOverride,
        lookupOverride: widget.lookupServiceOverride,
      );
      _vendorService = bundle.vendors;
      _paymentService = bundle.payments;
      _lookupService = bundle.lookups;
      _loadDependencies();
    }
  }

  @override
  void dispose() {
    _referenceController.dispose();
    _amountController.dispose();
    for (final alloc in _allocations) {
      alloc.dispose();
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
        _lookupService.getBankAccounts(activeOnly: true),
      ]);

      final vendorPage = results[0] as PurchasePage<Vendor>;
      final banks = (results[1] as List<PurchaseBankAccountOption>)
          .where((b) => b.isActive)
          .toList();

      if (!mounted) return;
      setState(() {
        _vendors = vendorPage.content.where((v) => v.isActive).toList();
        _bankAccounts = banks;
        if (_bankAccountId == null && banks.isNotEmpty) {
          _bankAccountId = banks.first.id;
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

  Vendor? get _selectedVendor {
    if (_vendorId == null) return null;
    for (final v in _vendors) {
      if (v.id == _vendorId) return v;
    }
    return null;
  }

  PurchaseBankAccountOption? get _selectedBankAccount {
    if (_bankAccountId == null) return null;
    for (final b in _bankAccounts) {
      if (b.id == _bankAccountId) return b;
    }
    return null;
  }

  double get _paymentAmount =>
      math.max(0.0, double.tryParse(_amountController.text.trim()) ?? 0.0);

  double get _totalAllocated {
    double sum = 0.0;
    for (final a in _allocations) {
      sum += a.payAmount;
    }
    return (sum * 100).roundToDouble() / 100;
  }

  double get _unappliedAmount {
    final diff = _paymentAmount - _totalAllocated;
    return diff > 0 ? (diff * 100).roundToDouble() / 100 : 0.0;
  }

  bool get _isOverAllocated => _totalAllocated > _paymentAmount + 0.001;

  String _formatDdMmYyyy(String isoDate) {
    final parsed = DateTime.tryParse(isoDate.trim());
    if (parsed == null) return isoDate;
    return DateFormat('dd-MM-yyyy', 'en_US').format(parsed);
  }

  String _formatDdMmmYyyy(String raw) {
    if (raw.trim().isEmpty) return '—';
    final parsed = DateTime.tryParse(raw.trim());
    if (parsed == null) return raw;
    return DateFormat('dd-MMM-yyyy', 'en_US').format(parsed);
  }

  Future<void> _onVendorChanged(int? vendorId) async {
    final vendor = _vendors.where((v) => v.id == vendorId).firstOrNull;
    for (final old in _allocations) {
      old.dispose();
    }
    setState(() {
      _vendorId = vendorId;
      _currencyCode = vendor?.currencyCode ?? 'AED';
      _allocations.clear();
      _loadingBills = vendorId != null;
    });

    if (vendorId == null) return;

    try {
      final bills = await _vendorService.getOpenBills(vendorId);
      final sorted = [...bills]..sort((a, b) => a.dueDate.compareTo(b.dueDate));
      if (!mounted || _vendorId != vendorId) return;
      setState(() {
        for (final bill in sorted) {
          _allocations.add(_OpenBillAllocationDraft(bill: bill));
        }
        _loadingBills = false;
      });
      if (_paymentAmount > 0) {
        _autoAllocateOldestFirst();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadingBills = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(extractPurchaseApiError(e)),
          backgroundColor: AppColors.overdue,
        ),
      );
    }
  }

  void _autoAllocateOldestFirst() {
    var remaining = _paymentAmount;
    setState(() {
      for (final row in _allocations) {
        if (remaining <= 0.001) {
          row.setAmount(0);
          continue;
        }
        final allocate = math.min(remaining, row.bill.balanceDue);
        final rounded = (allocate * 100).roundToDouble() / 100;
        row.setAmount(rounded);
        remaining = ((remaining - rounded) * 100).roundToDouble() / 100;
      }
    });
  }

  void _clearAllocations() {
    setState(() {
      for (final row in _allocations) {
        row.setAmount(0);
      }
    });
  }

  void _applyFullToBill(_OpenBillAllocationDraft row) {
    final isFull = (row.payAmount - row.bill.balanceDue).abs() < 0.005;
    if (isFull) {
      setState(() => row.setAmount(0));
      return;
    }
    final otherSum = _totalAllocated - row.payAmount;
    final availableRoom = math.max(0.0, _paymentAmount - otherSum);
    final nextVal = _paymentAmount > 0
        ? math.min(row.bill.balanceDue, availableRoom)
        : row.bill.balanceDue;

    setState(() {
      row.setAmount(nextVal);
      if (_paymentAmount <= 0) {
        _amountController.text = nextVal.toStringAsFixed(2);
      }
    });
  }

  Future<void> _pickPaymentDate() async {
    final initial = DateTime.tryParse(_paymentDate) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _paymentDate = picked.toIso8601String().substring(0, 10);
    });
  }

  Future<void> _submit() async {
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
    if (_bankAccountId == null || _paymentAmount <= 0 || _isOverAllocated) {
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final activeAllocations = _allocations
          .where((a) => a.payAmount > 0.001)
          .map(
            (a) => PaymentAllocationRequest(
              billId: a.bill.id,
              amount: a.payAmount,
            ),
          )
          .toList();

      await _paymentService.createPayment(
        PaymentRequest(
          vendorId: _vendorId!,
          paymentDate: _paymentDate,
          bankAccountId: _bankAccountId!,
          paymentMethod: _paymentMethod,
          reference: _referenceController.text.trim().isEmpty
              ? null
              : _referenceController.text.trim(),
          currencyCode: _currencyCode,
          amount: _paymentAmount,
          allocations: activeAllocations,
        ),
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l.paymentPostedSuccess),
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

  InputDecoration _angularDec({
    String? hintText,
    Widget? suffixIcon,
    bool readOnlyBg = false,
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(fontSize: 13.5, color: Color(0xFF94A3B8)),
      suffixIcon: suffixIcon,
      isDense: true,
      fillColor: readOnlyBg ? const Color(0xFFF8FAFC) : Colors.white,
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
                l.newVendorPaymentTitle,
                style: TextStyle(
                  fontSize: isMobile ? 22 : 26,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF0F172A),
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                l.paymentsSubtitle,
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

  Widget _buildPaymentHeaderCard(BuildContext context) {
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
            l.paymentHeaderTitle,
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
                    key: const Key('payment_vendor_dropdown'),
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
                          if (vendor.bankIban != null &&
                              vendor.bankIban!.trim().isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Text(
                                '${l.bankIbanLabel}: ${vendor.bankIban!}',
                                style: const TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 12,
                                  color: Color(0xFF2563EB),
                                ),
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
                        ],
                      ),
                    ),
                  ],
                ],
              );

              final dateField = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _upperLabel(l.paymentDateLabel, required: true),
                  InkWell(
                    onTap: _pickPaymentDate,
                    child: InputDecorator(
                      decoration: _angularDec(
                        suffixIcon: const Icon(
                          Icons.calendar_today_outlined,
                          size: 16,
                        ),
                      ),
                      child: Text(
                        _formatDdMmYyyy(_paymentDate),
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
                  TextFormField(
                    key: ValueKey('pay_curr_$_currencyCode'),
                    initialValue: _currencyCode,
                    readOnly: true,
                    decoration: _angularDec(readOnlyBg: true),
                  ),
                ],
              );

              final bankField = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _upperLabel(l.paymentAccountLabel, required: true),
                  DropdownButtonFormField<int>(
                    key: ValueKey('payment_bank_$_bankAccountId'),
                    initialValue: _bankAccounts.any((b) => b.id == _bankAccountId)
                        ? _bankAccountId
                        : null,
                    isExpanded: true,
                    decoration: _angularDec(),
                    items: _bankAccounts
                        .map(
                          (b) => DropdownMenuItem<int>(
                            value: b.id,
                            child: Text(
                              '${b.name} (${b.accountNumber}) - ${b.currencyCode}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (val) => setState(() => _bankAccountId = val),
                    validator: (val) =>
                        val == null ? l.validationRequired : null,
                  ),
                ],
              );

              final methodField = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _upperLabel(l.paymentMethod, required: true),
                  DropdownButtonFormField<String>(
                    initialValue: _paymentMethod,
                    isExpanded: true,
                    decoration: _angularDec(),
                    items: const [
                      'BANK_TRANSFER',
                      'CHEQUE',
                      'CASH',
                      'CARD',
                    ]
                        .map(
                          (m) => DropdownMenuItem(value: m, child: Text(m)),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _paymentMethod = val);
                    },
                  ),
                ],
              );

              final referenceField = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _upperLabel(l.referenceChequeLabel),
                  TextFormField(
                    controller: _referenceController,
                    decoration: _angularDec(hintText: 'e.g. TR-2026-99'),
                  ),
                ],
              );

              final amountField = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _upperLabel(l.payAmountLabel, required: true),
                  TextFormField(
                    key: const Key('payment_amount_field'),
                    controller: _amountController,
                    textAlign: TextAlign.right,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: _angularDec(hintText: '0.00').copyWith(
                      suffixText: _currencyCode,
                      suffixStyle: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    onChanged: (_) {
                      if (_allocations.isNotEmpty) {
                        _autoAllocateOldestFirst();
                      } else {
                        setState(() {});
                      }
                    },
                    validator: (val) {
                      final n = double.tryParse(val?.trim() ?? '');
                      if (n == null || n <= 0) return l.amountGreaterThanZero;
                      return null;
                    },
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
                        Expanded(flex: 3, child: dateField),
                        const SizedBox(width: 14),
                        Expanded(flex: 3, child: currencyField),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 4, child: bankField),
                        const SizedBox(width: 14),
                        Expanded(flex: 3, child: methodField),
                        const SizedBox(width: 14),
                        Expanded(flex: 2, child: referenceField),
                        const SizedBox(width: 14),
                        Expanded(flex: 3, child: amountField),
                      ],
                    ),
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
                      Expanded(flex: 2, child: dateField),
                      const SizedBox(width: 10),
                      Expanded(flex: 1, child: currencyField),
                    ],
                  ),
                  const SizedBox(height: 12),
                  bankField,
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: methodField),
                      const SizedBox(width: 10),
                      Expanded(child: referenceField),
                    ],
                  ),
                  const SizedBox(height: 12),
                  amountField,
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAllocationCard(BuildContext context, bool isMobile) {
    final l = context.l10n;
    final vendorName = _selectedVendor?.name ?? l.vendor;
    final bankName = _selectedBankAccount?.name ?? 'Selected Bank Account';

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
          Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l.openBillsAllocationTitle,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    l.openBillsAllocationSubtitle,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
              if (_allocations.isNotEmpty)
                Wrap(
                  spacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed:
                          _paymentAmount > 0 ? _autoAllocateOldestFirst : null,
                      icon: const Icon(Icons.bolt, size: 16),
                      label: Text(l.autoAllocateOldest),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF334155),
                        side: const BorderSide(color: Color(0xFFCBD5E1)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ),
                    OutlinedButton(
                      onPressed: _clearAllocations,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF334155),
                        side: const BorderSide(color: Color(0xFFCBD5E1)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      child: Text(l.clearAllocations),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 16),
          if (_vendorId == null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: Text(
                  l.selectVendorPrompt,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: Color(0xFF64748B),
                  ),
                ),
              ),
            )
          else if (_loadingBills)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_allocations.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Column(
                children: [
                  Text(
                    '✓ ${l.noOpenBillsForVendor}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF059669),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l.unappliedAdvanceNoteHint,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            )
          else if (!isMobile)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minWidth: MediaQuery.of(context).size.width - 88,
                ),
                child: DataTable(
                  headingRowColor:
                      WidgetStateProperty.all(const Color(0xFFF8FAFC)),
                  columns: [
                    DataColumn(label: Text(l.billNumber.toUpperCase())),
                    DataColumn(label: Text(l.vendorInvNoLabel.toUpperCase())),
                    DataColumn(label: Text(l.billDate.toUpperCase())),
                    DataColumn(label: Text(l.dueDate.toUpperCase())),
                    DataColumn(
                      numeric: true,
                      label: Text('${l.total.toUpperCase()} ($_currencyCode)'),
                    ),
                    DataColumn(
                      numeric: true,
                      label: Text(
                        '${l.balanceDue.toUpperCase()} ($_currencyCode)',
                      ),
                    ),
                    DataColumn(
                      numeric: true,
                      label: Text(l.payAmountLabel.toUpperCase()),
                    ),
                    DataColumn(label: Text(l.action.toUpperCase())),
                  ],
                  rows: _allocations.map((row) {
                    final bill = row.bill;
                    final isFull =
                        (row.payAmount - bill.balanceDue).abs() < 0.005;
                    return DataRow(
                      cells: [
                        DataCell(
                          Text(
                            bill.billNo,
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        DataCell(
                          Text(
                            (bill.vendorInvoiceNo ?? '').isNotEmpty
                                ? bill.vendorInvoiceNo!
                                : '-',
                          ),
                        ),
                        DataCell(Text(_formatDdMmmYyyy(bill.billDate))),
                        DataCell(Text(_formatDdMmmYyyy(bill.dueDate))),
                        DataCell(
                          Text(
                            _amtFmt.format(bill.total),
                            style: const TextStyle(fontFamily: 'monospace'),
                          ),
                        ),
                        DataCell(
                          Text(
                            _amtFmt.format(bill.balanceDue),
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontWeight: FontWeight.w700,
                              color: Color(0xFFDC2626),
                            ),
                          ),
                        ),
                        DataCell(
                          SizedBox(
                            width: 140,
                            child: TextFormField(
                              key: Key('alloc_bill_${bill.id}'),
                              controller: row.controller,
                              textAlign: TextAlign.right,
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontWeight: FontWeight.w700,
                              ),
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              decoration: _angularDec().copyWith(
                                fillColor: row.payAmount > 0
                                    ? const Color(0xFFF0FDF4)
                                    : Colors.white,
                              ),
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                        ),
                        DataCell(
                          OutlinedButton(
                            onPressed: () => _applyFullToBill(row),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: isFull
                                  ? const Color(0xFF10B981)
                                  : Colors.white,
                              foregroundColor: isFull
                                  ? Colors.white
                                  : const Color(0xFF334155),
                              side: BorderSide(
                                color: isFull
                                    ? const Color(0xFF10B981)
                                    : const Color(0xFFCBD5E1),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            child: Text(
                              isFull ? l.allocatedLabel : l.applyFull,
                              style: const TextStyle(fontSize: 12),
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
            for (final row in _allocations) ...[
              _buildAllocationBillCard(row),
              const SizedBox(height: 10),
            ],
          if (_isOverAllocated) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: const Color(0xFFFECACA)),
              ),
              child: Text(
                l.overAppliedMsg,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFFDC2626),
                ),
              ),
            ),
          ],
          const SizedBox(height: 20),
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 740;

              final journalCard = Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            l.journalPreviewTitle,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFF6FF),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: const Color(0xFFBFDBFE)),
                          ),
                          child: Text(
                            l.glPostingBadge.toUpperCase(),
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF2563EB),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 18, color: Color(0xFFE2E8F0)),
                    _JournalLine(
                      tag: 'Dr',
                      isDebit: true,
                      accountName: '2000 Accounts Payable - $vendorName',
                      amount: '${_amtFmt.format(_paymentAmount)} $_currencyCode',
                    ),
                    const SizedBox(height: 8),
                    _JournalLine(
                      tag: 'Cr',
                      isDebit: false,
                      accountName: bankName,
                      amount: '${_amtFmt.format(_paymentAmount)} $_currencyCode',
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Narration: Supplier Payment${_referenceController.text.trim().isNotEmpty ? ' (${_referenceController.text.trim()})' : ''} via $_paymentMethod',
                      style: const TextStyle(
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              );

              final totalsPanel = Container(
                width: isWide ? 340 : double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _SummaryRow(
                      label: '${l.totalDisbursedLabel}:',
                      value: '${_amtFmt.format(_paymentAmount)} $_currencyCode',
                      bold: true,
                    ),
                    const SizedBox(height: 6),
                    _SummaryRow(
                      label: '${l.appliedToBillsLabel}:',
                      value: '${_amtFmt.format(_totalAllocated)} $_currencyCode',
                      valueColor: const Color(0xFF059669),
                    ),
                    const SizedBox(height: 6),
                    const Divider(height: 12, color: Color(0xFFCBD5E1)),
                    _SummaryRow(
                      label: '${l.unappliedAmountLabel}:',
                      value: '${_amtFmt.format(_unappliedAmount)} $_currencyCode',
                      bold: true,
                      valueColor: _unappliedAmount > 0
                          ? const Color(0xFFD97706)
                          : const Color(0xFF0F172A),
                    ),
                    if (_unappliedAmount > 0) ...[
                      const SizedBox(height: 6),
                      Text(
                        '* ${l.unappliedAdvanceNoteHint}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ],
                ),
              );

              if (isWide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: journalCard),
                    const SizedBox(width: 24),
                    totalsPanel,
                  ],
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  journalCard,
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

  Widget _buildAllocationBillCard(_OpenBillAllocationDraft row) {
    final l = context.l10n;
    final bill = row.bill;
    final isFull = (row.payAmount - bill.balanceDue).abs() < 0.005;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: row.payAmount > 0 ? const Color(0xFFF0FDF4) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: row.payAmount > 0
              ? const Color(0xFF10B981)
              : const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  bill.billNo,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                  '${l.dueDate}: ${_formatDdMmmYyyy(bill.dueDate)}',
                  textAlign: TextAlign.end,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF64748B),
                  ),
                ),
              ),
            ],
          ),
          if ((bill.vendorInvoiceNo ?? '').isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              '${l.vendorInvNoLabel}: ${bill.vendorInvoiceNo}',
              style: const TextStyle(fontSize: 12, color: Color(0xFF475569)),
            ),
          ],
          const SizedBox(height: 8),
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
                        color: Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        '${_amtFmt.format(bill.total)} $_currencyCode',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF475569),
                          fontFeatures: [FontFeature.tabularFigures()],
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
                        color: Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerEnd,
                      child: Text(
                        '${_amtFmt.format(bill.balanceDue)} $_currencyCode',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFDC2626),
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  key: Key('alloc_bill_${bill.id}'),
                  controller: row.controller,
                  textAlign: TextAlign.right,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: _angularDec().copyWith(
                    labelText: l.allocatedLabel,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton(
                onPressed: () => _applyFullToBill(row),
                style: OutlinedButton.styleFrom(
                  backgroundColor:
                      isFull ? const Color(0xFF10B981) : Colors.white,
                  foregroundColor:
                      isFull ? Colors.white : const Color(0xFF334155),
                  side: BorderSide(
                    color: isFull
                        ? const Color(0xFF10B981)
                        : const Color(0xFFCBD5E1),
                  ),
                ),
                child: Text(isFull ? l.allocatedLabel : l.applyFull),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionsBar(BuildContext context) {
    final l = context.l10n;
    final canSubmit = !_isSubmitting &&
        _vendorId != null &&
        _bankAccountId != null &&
        _paymentAmount > 0 &&
        !_isOverAllocated;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
          HasPermission(
            permission: 'PAYMENT_CREATE',
            grantedPermissionsOverride: widget.grantedPermissionsOverride,
            child: FilledButton(
              key: const Key('payment_submit_btn'),
              onPressed: canSubmit ? _submit : null,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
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
                  : Text(l.newVendorPaymentTitle),
            ),
          ),
        ],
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

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 900;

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
                        _buildPaymentHeaderCard(context),
                        const SizedBox(height: 16),
                        _buildAllocationCard(context, isMobile),
                        const SizedBox(height: 16),
                        _buildActionsBar(context),
                      ],
                    ),
                  ),
      ),
    );
  }
}

class _JournalLine extends StatelessWidget {
  final String tag;
  final bool isDebit;
  final String accountName;
  final String amount;

  const _JournalLine({
    required this.tag,
    required this.isDebit,
    required this.accountName,
    required this.amount,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: isDebit ? const Color(0xFFEFF6FF) : const Color(0xFFECFDF5),
            borderRadius: BorderRadius.circular(4),
            border: Border.all(
              color: isDebit ? const Color(0xFFBFDBFE) : const Color(0xFFA7F3D0),
            ),
          ),
          child: Text(
            tag,
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: isDebit ? const Color(0xFF2563EB) : const Color(0xFF059669),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            accountName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: Color(0xFF1E293B),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          amount,
          style: const TextStyle(
            fontFamily: 'monospace',
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0F172A),
          ),
        ),
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  final Color? valueColor;

  const _SummaryRow({
    required this.label,
    required this.value,
    this.bold = false,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
            color: const Color(0xFF334155),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
            color: valueColor ?? const Color(0xFF0F172A),
          ),
        ),
      ],
    );
  }
}
