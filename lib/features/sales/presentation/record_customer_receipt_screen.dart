import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/has_permission.dart';
import '../data/models/sales_models.dart';
import '../data/services/sales_api_error.dart';
import '../data/services/sales_service.dart';
import 'widgets/sales_service_resolver.dart';

class _OpenInvoiceAllocationDraft {
  final CustomerOpenInvoice invoice;
  final TextEditingController controller;

  _OpenInvoiceAllocationDraft({required this.invoice})
      : controller = TextEditingController(text: '0.00');

  double get payAmount =>
      double.tryParse(controller.text.trim())?.clamp(0.0, invoice.balanceDue) ??
      0.0;

  void setAmount(double val) {
    final clamped = val.clamp(0.0, invoice.balanceDue);
    controller.text = clamped.toStringAsFixed(2);
  }

  void dispose() {
    controller.dispose();
  }
}

class RecordCustomerReceiptScreen extends ConsumerStatefulWidget {
  final SalesService? salesService;
  final Set<String>? grantedPermissionsOverride;

  const RecordCustomerReceiptScreen({
    super.key,
    this.salesService,
    this.grantedPermissionsOverride,
  });

  @override
  ConsumerState<RecordCustomerReceiptScreen> createState() =>
      _RecordCustomerReceiptScreenState();
}

class _RecordCustomerReceiptScreenState
    extends ConsumerState<RecordCustomerReceiptScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _referenceController = TextEditingController();
  final TextEditingController _amountController =
      TextEditingController(text: '0.00');
  final NumberFormat _amtFmt = NumberFormat('#,##0.00', 'en_US');

  late final SalesService _salesService;
  bool _serviceInitialized = false;

  List<Customer> _customers = const [];
  List<SalesBankAccountOption> _bankAccounts = const [];
  final List<_OpenInvoiceAllocationDraft> _allocations = [];

  int? _customerId;
  int? _bankAccountId;
  String _receiptDate = DateTime.now().toIso8601String().substring(0, 10);
  String _paymentMethod = 'BANK_TRANSFER';
  String _currencyCode = 'AED';

  bool _isLoading = true;
  bool _loadingInvoices = false;
  bool _isSubmitting = false;
  String? _loadError;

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
    _referenceController.dispose();
    _amountController.dispose();
    for (final a in _allocations) {
      a.dispose();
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
        _salesService.getBankAccounts(activeOnly: true),
      ]);

      final customers =
          (results[0] as List<Customer>).where((c) => c.isActive).toList();
      final banks = (results[1] as List<SalesBankAccountOption>)
          .where((b) => b.isActive)
          .toList();

      if (!mounted) return;
      setState(() {
        _customers = customers;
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
        _loadError = extractSalesApiError(e);
      });
    }
  }

  Customer? get _selectedCustomer {
    if (_customerId == null) return null;
    for (final c in _customers) {
      if (c.id == _customerId) return c;
    }
    return null;
  }

  SalesBankAccountOption? get _selectedBankAccount {
    if (_bankAccountId == null) return null;
    for (final b in _bankAccounts) {
      if (b.id == _bankAccountId) return b;
    }
    return null;
  }

  double get _receivedAmount =>
      math.max(0.0, double.tryParse(_amountController.text.trim()) ?? 0.0);

  double get _totalAllocated {
    double sum = 0.0;
    for (final a in _allocations) {
      sum += a.payAmount;
    }
    return (sum * 100).roundToDouble() / 100;
  }

  double get _unappliedAmount {
    final diff = _receivedAmount - _totalAllocated;
    return diff > 0 ? (diff * 100).roundToDouble() / 100 : 0.0;
  }

  bool get _isOverAllocated => _totalAllocated > _receivedAmount + 0.001;

  String _formatDdMmYyyy(String isoDate) {
    final parsed = DateTime.tryParse(isoDate.trim());
    if (parsed == null) return isoDate;
    return DateFormat('dd-MM-yyyy', 'en_US').format(parsed);
  }

  String _formatDdMmmYyyy(String raw) {
    if (raw.trim().isEmpty) return '—';
    final parsed = DateTime.tryParse(raw.trim());
    if (parsed == null) return raw;
    final localeTag = ref.watch(localeNotifierProvider).toLanguageTag();
    return DateFormat.yMMMd(localeTag).format(parsed);
  }

  Future<void> _onCustomerChanged(int? customerId) async {
    final customer = _customers.where((c) => c.id == customerId).firstOrNull;
    for (final old in _allocations) {
      old.dispose();
    }
    setState(() {
      _customerId = customerId;
      _currencyCode = customer?.currencyCode ?? 'AED';
      _allocations.clear();
      _loadingInvoices = customerId != null;
    });

    if (customerId == null) return;

    try {
      final open = await _salesService.getOpenInvoices(customerId);
      final sorted = [...open]..sort((a, b) => a.dueDate.compareTo(b.dueDate));
      if (!mounted || _customerId != customerId) return;
      setState(() {
        for (final inv in sorted) {
          _allocations.add(_OpenInvoiceAllocationDraft(invoice: inv));
        }
        _loadingInvoices = false;
      });
      if (_receivedAmount > 0) {
        _autoAllocateOldestFirst();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadingInvoices = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(extractSalesApiError(e)),
          backgroundColor: AppColors.overdue,
        ),
      );
    }
  }

  void _autoAllocateOldestFirst() {
    var remaining = _receivedAmount;
    setState(() {
      for (final row in _allocations) {
        if (remaining <= 0.001) {
          row.setAmount(0);
          continue;
        }
        final allocate = math.min(remaining, row.invoice.balanceDue);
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

  void _applyFullToInvoice(_OpenInvoiceAllocationDraft row) {
    final isFull = (row.payAmount - row.invoice.balanceDue).abs() < 0.005;
    if (isFull) {
      setState(() => row.setAmount(0));
      return;
    }
    final otherSum = _totalAllocated - row.payAmount;
    final availableRoom = math.max(0.0, _receivedAmount - otherSum);
    final nextVal = _receivedAmount > 0
        ? math.min(row.invoice.balanceDue, availableRoom)
        : row.invoice.balanceDue;

    setState(() {
      row.setAmount(nextVal);
      if (_receivedAmount <= 0) {
        _amountController.text = nextVal.toStringAsFixed(2);
      }
    });
  }

  Future<void> _pickReceiptDate() async {
    final initial = DateTime.tryParse(_receiptDate) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _receiptDate = picked.toIso8601String().substring(0, 10);
    });
  }

  Future<void> _submit() async {
    final l = context.l10n;
    if (_customerId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l.pleaseSelectCustomer),
          backgroundColor: AppColors.overdue,
        ),
      );
      return;
    }
    if (!_formKey.currentState!.validate()) return;
    if (_bankAccountId == null || _receivedAmount <= 0 || _isOverAllocated) {
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final activeAllocs = _allocations
          .where((a) => a.payAmount > 0.001)
          .map(
            (a) => ReceiptAllocationRequest(
              invoiceId: a.invoice.id,
              amount: a.payAmount,
            ),
          )
          .toList();

      await _salesService.createReceipt(
        ReceiptRequest(
          customerId: _customerId!,
          receiptDate: _receiptDate,
          bankAccountId: _bankAccountId!,
          paymentMethod: _paymentMethod,
          reference: _referenceController.text.trim().isEmpty
              ? null
              : _referenceController.text.trim(),
          currencyCode: _currencyCode,
          amount: _receivedAmount,
          allocations: activeAllocs,
        ),
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l.customerReceiptRecorded),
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
                l.newCustomerReceiptTitle,
                style: TextStyle(
                  fontSize: isMobile ? 22 : 26,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF0F172A),
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                l.receiptsSubtitle,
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

  Widget _buildReceiptHeaderCard(BuildContext context) {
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l.receiptHeaderTitle,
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

              final customerField = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _upperLabel(l.customer, required: true),
                  DropdownButtonFormField<int>(
                    key: const Key('receipt_customer_dropdown'),
                    initialValue: _customerId,
                    isExpanded: true,
                    decoration: _angularDec(),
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
                    validator: (val) =>
                        val == null ? l.validationRequired : null,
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
                        ],
                      ),
                    ),
                  ],
                ],
              );

              final dateField = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _upperLabel(l.receiptDate, required: true),
                  InkWell(
                    onTap: _pickReceiptDate,
                    child: InputDecorator(
                      decoration: _angularDec(
                        suffixIcon: const Icon(
                          Icons.calendar_today_outlined,
                          size: 16,
                        ),
                      ),
                      child: Text(
                        _formatDdMmYyyy(_receiptDate),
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
                    key: ValueKey('rec_curr_$_currencyCode'),
                    initialValue: _currencyCode,
                    readOnly: true,
                    decoration: _angularDec(readOnlyBg: true),
                  ),
                ],
              );

              final bankField = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _upperLabel(l.depositToAccount, required: true),
                  DropdownButtonFormField<int>(
                    key: ValueKey('receipt_bank_$_bankAccountId'),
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
                    decoration: _angularDec(hintText: 'e.g. WIRE-88421'),
                  ),
                ],
              );

              final amountField = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _upperLabel(l.amountReceived, required: true),
                  TextFormField(
                    key: const Key('receipt_amount_field'),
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
                        Expanded(flex: 6, child: customerField),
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
                  customerField,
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
    final customerName = _selectedCustomer?.name ?? l.customer;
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
                    l.openInvoicesAllocationTitle,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    l.openInvoicesAllocationSubtitle,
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
                          _receivedAmount > 0 ? _autoAllocateOldestFirst : null,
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
          if (_customerId == null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: Text(
                  l.selectCustomerPrompt,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: Color(0xFF64748B),
                  ),
                ),
              ),
            )
          else if (_loadingInvoices)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_allocations.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: Text(
                  l.noOpenInvoicesForCustomer,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: Color(0xFF64748B),
                  ),
                ),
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
                    DataColumn(label: Text(l.invoiceNumberCol.toUpperCase())),
                    DataColumn(label: Text(l.issueDate.toUpperCase())),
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
                      label: Text(
                        '${l.allocatedLabel.toUpperCase()} ($_currencyCode)',
                      ),
                    ),
                    DataColumn(label: Text(l.action.toUpperCase())),
                  ],
                  rows: _allocations.map((row) {
                    final inv = row.invoice;
                    final isFull =
                        (row.payAmount - inv.balanceDue).abs() < 0.005;
                    return DataRow(
                      cells: [
                        DataCell(
                          Text(
                            inv.invoiceNo,
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        DataCell(Text(_formatDdMmmYyyy(inv.invoiceDate))),
                        DataCell(
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              _formatDdMmmYyyy(inv.dueDate),
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF475569),
                              ),
                            ),
                          ),
                        ),
                        DataCell(Text(_amtFmt.format(inv.total))),
                        DataCell(
                          Text(
                            _amtFmt.format(inv.balanceDue),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: Color(0xFFDC2626),
                            ),
                          ),
                        ),
                        DataCell(
                          SizedBox(
                            width: 140,
                            child: TextFormField(
                              key: Key('alloc_inv_${inv.id}'),
                              controller: row.controller,
                              textAlign: TextAlign.right,
                              style: const TextStyle(fontFamily: 'monospace'),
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
                            onPressed: () => _applyFullToInvoice(row),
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
                              isFull ? '✓ ${l.allocatedLabel}' : l.applyFull,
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
              _buildAllocationInvoiceCard(row),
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
                            l.glPostingBadge,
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
                      accountName: bankName,
                      amount: '${_amtFmt.format(_receivedAmount)} $_currencyCode',
                    ),
                    const SizedBox(height: 8),
                    _JournalLine(
                      tag: 'Cr',
                      isDebit: false,
                      accountName: '1200 Accounts Receivable - $customerName',
                      amount: '${_amtFmt.format(_receivedAmount)} $_currencyCode',
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Narration: Customer Receipt${_referenceController.text.trim().isNotEmpty ? ' (${_referenceController.text.trim()})' : ''} via $_paymentMethod',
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
                      label: '${l.totalReceivedLabel}:',
                      value: '${_amtFmt.format(_receivedAmount)} $_currencyCode',
                      bold: true,
                    ),
                    const SizedBox(height: 6),
                    _SummaryRow(
                      label: '${l.appliedToInvoicesLabel}:',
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
                        '* ${l.unappliedCreditNoteHint}',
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

  Widget _buildAllocationInvoiceCard(_OpenInvoiceAllocationDraft row) {
    final l = context.l10n;
    final inv = row.invoice;
    final isFull = (row.payAmount - inv.balanceDue).abs() < 0.005;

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
                  inv.invoiceNo,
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
                  '${l.dueDate}: ${_formatDdMmmYyyy(inv.dueDate)}',
                  textAlign: TextAlign.end,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF64748B),
                  ),
                ),
              ),
            ],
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
                        '${_amtFmt.format(inv.total)} $_currencyCode',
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
                        '${_amtFmt.format(inv.balanceDue)} $_currencyCode',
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
                  key: Key('alloc_inv_${inv.id}'),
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
                onPressed: () => _applyFullToInvoice(row),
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
                child: Text(isFull ? '✓ ${l.allocatedLabel}' : l.applyFull),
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
        _customerId != null &&
        _bankAccountId != null &&
        _receivedAmount > 0 &&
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
            permission: 'RECEIPT_CREATE',
            grantedPermissionsOverride: widget.grantedPermissionsOverride,
            child: FilledButton(
              key: const Key('receipt_submit_btn'),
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
                  : Text(l.newCustomerReceiptTitle),
            ),
          ),
        ],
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

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 900;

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
                        _buildHeader(context, isMobile),
                        const SizedBox(height: 16),
                        _buildReceiptHeaderCard(context),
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
