import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/has_permission.dart';
import '../data/models/sales_models.dart';
import '../data/services/sales_api_error.dart';
import '../data/services/sales_service.dart';
import 'widgets/sales_service_resolver.dart';

class CustomerListScreen extends ConsumerStatefulWidget {
  final bool embedded;
  final SalesService? salesServiceOverride;
  final Set<String>? grantedPermissionsOverride;

  const CustomerListScreen({
    super.key,
    this.embedded = false,
    this.salesServiceOverride,
    this.grantedPermissionsOverride,
  });

  @override
  ConsumerState<CustomerListScreen> createState() => _CustomerListScreenState();
}

class _CustomerListScreenState extends ConsumerState<CustomerListScreen> {
  final TextEditingController _searchController = TextEditingController();
  final NumberFormat _amtFmt = NumberFormat('#,##0.00', 'en_US');

  late final SalesService _salesService;
  bool _servicesInitialized = false;

  SalesPage<Customer> _pageData = const SalesPage(
    content: [],
    page: 0,
    size: 10,
    totalElements: 0,
    totalPages: 0,
  );
  List<SalesAccountOption> _accounts = const [];
  bool _isLoading = true;
  String? _errorMessage;
  int _currentPage = 0;
  static const int _pageSize = 10;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_servicesInitialized) {
      _servicesInitialized = true;
      _salesService = resolveSalesService(
        context,
        ref,
        override: widget.salesServiceOverride,
      );
      _loadInitialData();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    await Future.wait([
      _loadAccounts(),
      _loadCustomers(),
    ]);
  }

  Future<void> _loadAccounts() async {
    try {
      final list = await _salesService.getAccounts(activeOnly: true, size: 200);
      if (mounted) {
        setState(() => _accounts = list);
      }
    } catch (_) {
      // Accounts lookup failure does not block rendering customer cards
    }
  }

  Future<void> _loadCustomers() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final res = await _salesService.getCustomersPage(
        page: _currentPage,
        size: _pageSize,
        search: _searchController.text.trim(),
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
        _errorMessage = extractSalesApiError(e);
      });
    }
  }

  String _getAccountLabel(int arAccountId) {
    for (final a in _accounts) {
      if (a.id == arAccountId) return a.displayLabel;
    }
    return 'AR #$arAccountId';
  }

  Future<void> _openCustomerFormModal([Customer? existing]) async {
    final l = context.l10n;
    final isMobile = MediaQuery.of(context).size.width < 768;

    final sheet = _CustomerFormSheet(
      existing: existing,
      accounts: _accounts,
      onSave: (req) async {
        if (existing != null) {
          await _salesService.updateCustomer(existing.id, req);
        } else {
          await _salesService.createCustomer(req);
        }
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(l.customerSavedSuccess),
              backgroundColor: AppColors.paid,
            ),
          );
          await _loadCustomers();
        }
      },
    );

    if (isMobile) {
      await showModalBottomSheet<void>(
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
      await showDialog<void>(
        context: context,
        builder: (_) => Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620, maxHeight: 740),
            child: sheet,
          ),
        ),
      );
    }
  }

  void _openInvoicesModal(Customer customer) {
    final isMobile = MediaQuery.of(context).size.width < 768;
    final sheet = _OpenInvoicesSheet(
      customer: customer,
      salesService: _salesService,
      amtFmt: _amtFmt,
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
        builder: (_) => FractionallySizedBox(heightFactor: 0.72, child: sheet),
      );
    } else {
      showDialog<void>(
        context: context,
        builder: (_) => Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620, maxHeight: 620),
            child: sheet,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final isMobile = MediaQuery.of(context).size.width < 768;

    return RefreshIndicator(
      onRefresh: _loadCustomers,
      child: ListView(
        padding: EdgeInsetsDirectional.symmetric(
          horizontal: widget.embedded ? 0 : (isMobile ? 16 : 24),
          vertical: widget.embedded ? 4 : (isMobile ? 16 : 24),
        ),
        children: [
          if (!widget.embedded) ...[
            Wrap(
              spacing: 12,
              runSpacing: 10,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l.customersTitle,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l.customersSubtitle,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                HasPermission(
                  permission: 'CUSTOMER_CREATE',
                  grantedPermissionsOverride: widget.grantedPermissionsOverride,
                  child: ElevatedButton.icon(
                    onPressed: () => _openCustomerFormModal(),
                    icon: const Icon(Icons.add, size: 17),
                    label: Text(l.newCustomer),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],
          Card(
            color: AppColors.cardBackground,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: AppColors.border),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  TextField(
                    controller: _searchController,
                    onSubmitted: (_) {
                      setState(() => _currentPage = 0);
                      _loadCustomers();
                    },
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search, size: 18),
                      hintText: l.searchCustomersHint,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      isDense: true,
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _currentPage = 0);
                                _loadCustomers();
                              },
                              icon: const Icon(Icons.close_rounded, size: 17),
                            )
                          : null,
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
                        children: [
                          ElevatedButton(
                            onPressed: () {
                              setState(() => _currentPage = 0);
                              _loadCustomers();
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0F172A),
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: Text(l.search),
                          ),
                          OutlinedButton(
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _currentPage = 0);
                              _loadCustomers();
                            },
                            child: Text(l.reset),
                          ),
                        ],
                      ),
                      if (widget.embedded)
                        HasPermission(
                          permission: 'CUSTOMER_CREATE',
                          grantedPermissionsOverride:
                              widget.grantedPermissionsOverride,
                          child: ElevatedButton.icon(
                            onPressed: () => _openCustomerFormModal(),
                            icon: const Icon(Icons.add, size: 17),
                            label: Text(l.newCustomer),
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
              color: AppColors.cardBackground,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: AppColors.border),
              ),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 36,
                      color: AppColors.overdue,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _errorMessage!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 14),
                    OutlinedButton.icon(
                      onPressed: _loadCustomers,
                      icon: const Icon(Icons.refresh, size: 17),
                      label: Text(l.retryLabel),
                    ),
                  ],
                ),
              ),
            )
          else if (_pageData.content.isEmpty)
            Card(
              color: AppColors.cardBackground,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: AppColors.border),
              ),
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  children: [
                    const Icon(
                      Icons.people_outline,
                      size: 42,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      l.noCustomersFound,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else ...[
            for (final c in _pageData.content) ...[
              _buildCustomerCard(c),
              const SizedBox(height: 10),
            ],
            if (_pageData.totalPages > 1)
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  IconButton(
                    onPressed: _currentPage > 0
                        ? () {
                            setState(() => _currentPage--);
                            _loadCustomers();
                          }
                        : null,
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Text('${_currentPage + 1} / ${_pageData.totalPages}'),
                  IconButton(
                    onPressed: _currentPage + 1 < _pageData.totalPages
                        ? () {
                            setState(() => _currentPage++);
                            _loadCustomers();
                          }
                        : null,
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildCustomerCard(Customer customer) {
    final l = context.l10n;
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
                    color: AppColors.primarySurface,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    customer.code,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    customer.name,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: customer.isActive
                        ? const Color(0xFFDCFCE7)
                        : const Color(0xFFFEE2E2),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    customer.isActive ? l.statusActive : l.statusInactive,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: customer.isActive
                          ? const Color(0xFF166534)
                          : const Color(0xFF991B1B),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 6,
              children: [
                Text(
                  '${l.trnLabel}: ${(customer.trn == null || customer.trn!.isEmpty) ? l.nonRegistered : customer.trn!}',
                  style: TextStyle(
                    fontSize: 12,
                    fontStyle: (customer.trn == null || customer.trn!.isEmpty)
                        ? FontStyle.italic
                        : FontStyle.normal,
                    color: AppColors.textSecondary,
                  ),
                ),
                Text(
                  '${customer.countryCode} | ${customer.currencyCode}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                Text(
                  '${customer.paymentTermsDays} ${l.daysSuffix}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (customer.creditLimit != null)
                  Text(
                    '${l.creditLimitLabel}: ${customer.currencyCode} ${_amtFmt.format(customer.creditLimit!)}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
              ],
            ),
            if (customer.email != null || customer.phone != null) ...[
              const SizedBox(height: 6),
              Wrap(
                spacing: 12,
                runSpacing: 4,
                children: [
                  if (customer.email != null && customer.email!.isNotEmpty)
                    Text(
                      customer.email!,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF2563EB),
                      ),
                    ),
                  if (customer.phone != null && customer.phone!.isNotEmpty)
                    Text(
                      customer.phone!,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                ],
              ),
            ],
            const Divider(height: 18),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  _getAccountLabel(customer.arAccountId),
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    HasPermission(
                      permission: 'INVOICE_VIEW',
                      grantedPermissionsOverride:
                          widget.grantedPermissionsOverride,
                      child: OutlinedButton.icon(
                        onPressed: () => _openInvoicesModal(customer),
                        icon: const Icon(Icons.receipt_long_outlined, size: 15),
                        label: Text(l.viewOpenInvoices),
                      ),
                    ),
                    HasPermission(
                      permission: 'CUSTOMER_EDIT',
                      grantedPermissionsOverride:
                          widget.grantedPermissionsOverride,
                      child: OutlinedButton.icon(
                        onPressed: () => _openCustomerFormModal(customer),
                        icon: const Icon(Icons.edit_outlined, size: 15),
                        label: Text(l.edit),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CustomerFormSheet extends StatefulWidget {
  final Customer? existing;
  final List<SalesAccountOption> accounts;
  final Future<void> Function(CustomerRequest request) onSave;

  const _CustomerFormSheet({
    required this.existing,
    required this.accounts,
    required this.onSave,
  });

  @override
  State<_CustomerFormSheet> createState() => _CustomerFormSheetState();
}

class _CustomerFormSheetState extends State<_CustomerFormSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _codeCtrl = TextEditingController();
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _trnCtrl = TextEditingController();
  final TextEditingController _emailCtrl = TextEditingController();
  final TextEditingController _phoneCtrl = TextEditingController();
  final TextEditingController _addressCtrl = TextEditingController();
  final TextEditingController _streetNameCtrl = TextEditingController();
  final TextEditingController _buildingNoCtrl = TextEditingController();
  final TextEditingController _districtCtrl = TextEditingController();
  final TextEditingController _cityCtrl = TextEditingController();
  final TextEditingController _postalCodeCtrl = TextEditingController();
  final TextEditingController _termsCtrl = TextEditingController(text: '30');
  final TextEditingController _creditLimitCtrl =
      TextEditingController(text: '50000');

  String _currency = 'AED';
  String _country = 'AE';
  int? _arAccountId;
  bool _isActive = true;
  bool _saving = false;
  String? _errorMsg;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    if (existing != null) {
      _codeCtrl.text = existing.code;
      _nameCtrl.text = existing.name;
      _trnCtrl.text = existing.trn ?? '';
      _emailCtrl.text = existing.email ?? '';
      _phoneCtrl.text = existing.phone ?? '';
      _addressCtrl.text = existing.billingAddress ?? '';
      _streetNameCtrl.text = existing.streetName ?? '';
      _buildingNoCtrl.text = existing.buildingNumber ?? '';
      _districtCtrl.text = existing.district ?? '';
      _cityCtrl.text = existing.city ?? '';
      _postalCodeCtrl.text = existing.postalCode ?? '';
      _termsCtrl.text = existing.paymentTermsDays.toString();
      _creditLimitCtrl.text =
          existing.creditLimit?.toStringAsFixed(0) ?? '50000';
      _currency = existing.currencyCode;
      _country = existing.countryCode;
      _arAccountId = existing.arAccountId > 0 ? existing.arAccountId : null;
      _isActive = existing.isActive;
    } else {
      final arCandidates = _arCandidateAccounts;
      if (arCandidates.isNotEmpty) {
        _arAccountId = arCandidates.first.id;
      }
    }
  }

  List<SalesAccountOption> get _arCandidateAccounts {
    final arOnly = widget.accounts.where((a) => a.isReceivableAccount).toList();
    if (arOnly.isNotEmpty) {
      arOnly.sort((a, b) {
        final aPref = a.code == '1200' ? 0 : 1;
        final bPref = b.code == '1200' ? 0 : 1;
        return aPref.compareTo(bPref);
      });
      return arOnly;
    }
    return widget.accounts.where((a) => !a.isGroup && a.isActive).toList();
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    _nameCtrl.dispose();
    _trnCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _streetNameCtrl.dispose();
    _buildingNoCtrl.dispose();
    _districtCtrl.dispose();
    _cityCtrl.dispose();
    _postalCodeCtrl.dispose();
    _termsCtrl.dispose();
    _creditLimitCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _errorMsg = null;
    });

    try {
      final req = CustomerRequest(
        code: _codeCtrl.text,
        name: _nameCtrl.text,
        trn: _trnCtrl.text,
        email: _emailCtrl.text,
        phone: _phoneCtrl.text,
        billingAddress: _addressCtrl.text,
        streetName: _streetNameCtrl.text,
        buildingNumber: _buildingNoCtrl.text,
        district: _districtCtrl.text,
        city: _cityCtrl.text,
        postalCode: _postalCodeCtrl.text,
        countryCode: _country,
        currencyCode: _currency,
        paymentTermsDays: int.tryParse(_termsCtrl.text.trim()) ?? 30,
        creditLimit: double.tryParse(_creditLimitCtrl.text.trim()),
        arAccountId: _arAccountId ?? 0,
        isActive: _isActive,
      );
      await widget.onSave(req);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _errorMsg = extractSalesApiError(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final viewInsets = MediaQuery.of(context).viewInsets.bottom;
    final candidates = _arCandidateAccounts;
    final safeArId =
        candidates.any((a) => a.id == _arAccountId) ? _arAccountId : null;

    return Padding(
      padding: EdgeInsets.only(bottom: viewInsets),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(20, 14, 12, 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    widget.existing != null ? l.editCustomer : l.newCustomer,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: _saving ? null : () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_errorMsg != null) ...[
                      Container(
                        padding: const EdgeInsets.all(10),
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: AppColors.overdueBg,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          _errorMsg!,
                          style: const TextStyle(
                            color: AppColors.overdue,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                    ],
                    TextFormField(
                      controller: _codeCtrl,
                      textCapitalization: TextCapitalization.characters,
                      decoration: InputDecoration(
                        labelText: '${l.customerCode} *',
                        hintText: 'CUST-001',
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return l.validationRequired;
                        }
                        if (v.trim().length > 20) return 'Max 20 characters';
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _nameCtrl,
                      decoration: InputDecoration(
                        labelText: '${l.customerNameLabel} *',
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return l.validationRequired;
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _trnCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: l.trnLabel,
                        hintText: '100234567800003',
                      ),
                      validator: (v) {
                        final clean = v?.trim() ?? '';
                        if (clean.isNotEmpty &&
                            !RegExp(r'^[0-9]{15}$').hasMatch(clean)) {
                          return l.validationTrn15Digits;
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            key: ValueKey('cust_curr_$_currency'),
                            initialValue: _currency,
                            decoration: InputDecoration(
                              labelText: '${l.currency} *',
                            ),
                            items: const [
                              DropdownMenuItem(value: 'AED', child: Text('AED')),
                              DropdownMenuItem(value: 'USD', child: Text('USD')),
                              DropdownMenuItem(value: 'SAR', child: Text('SAR')),
                              DropdownMenuItem(value: 'EUR', child: Text('EUR')),
                              DropdownMenuItem(value: 'GBP', child: Text('GBP')),
                            ],
                            onChanged: (val) {
                              if (val != null) setState(() => _currency = val);
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            key: ValueKey('cust_country_$_country'),
                            initialValue: _country,
                            isExpanded: true,
                            decoration: InputDecoration(
                              labelText: '${l.countryLabel} *',
                            ),
                            items: const [
                              DropdownMenuItem(value: 'AE', child: Text('AE')),
                              DropdownMenuItem(value: 'SA', child: Text('SA')),
                              DropdownMenuItem(value: 'QA', child: Text('QA')),
                              DropdownMenuItem(value: 'OM', child: Text('OM')),
                              DropdownMenuItem(value: 'US', child: Text('US')),
                              DropdownMenuItem(value: 'GB', child: Text('GB')),
                            ],
                            onChanged: (val) {
                              if (val != null) setState(() => _country = val);
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: InputDecoration(labelText: l.emailAddress),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(labelText: l.phone),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _addressCtrl,
                      maxLines: 2,
                      decoration: InputDecoration(
                        labelText: l.billingAddressLabel,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _streetNameCtrl,
                            decoration: InputDecoration(
                              labelText: l.streetNameLabel,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _buildingNoCtrl,
                            decoration: InputDecoration(
                              labelText: l.buildingNumberLabel,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _districtCtrl,
                            decoration: InputDecoration(
                              labelText: l.districtLabel,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _cityCtrl,
                            decoration: InputDecoration(
                              labelText: l.cityLabel,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _postalCodeCtrl,
                      decoration: InputDecoration(
                        labelText: l.postalCodeLabel,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _termsCtrl,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: l.paymentTermsDays,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _creditLimitCtrl,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: l.creditLimitLabel,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (candidates.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int>(
                        key: ValueKey('cust_ar_$safeArId'),
                        initialValue: safeArId,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: '${l.arAccountLabel} *',
                        ),
                        items: candidates
                            .map(
                              (a) => DropdownMenuItem<int>(
                                value: a.id,
                                child: Text(
                                  a.displayLabel,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (val) => setState(() => _arAccountId = val),
                        validator: (val) =>
                            val == null ? l.validationRequired : null,
                      ),
                    ],
                    const SizedBox(height: 12),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        l.activeCustomerSwitch,
                        style: const TextStyle(fontSize: 13),
                      ),
                      value: _isActive,
                      onChanged: (v) => setState(() => _isActive = v),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        OutlinedButton(
                          onPressed:
                              _saving ? null : () => Navigator.of(context).pop(),
                          child: Text(l.cancel),
                        ),
                        const SizedBox(width: 10),
                        ElevatedButton(
                          onPressed: _saving ? null : _submit,
                          child: _saving
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Text(l.save),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OpenInvoicesSheet extends StatefulWidget {
  final Customer customer;
  final SalesService salesService;
  final NumberFormat amtFmt;

  const _OpenInvoicesSheet({
    required this.customer,
    required this.salesService,
    required this.amtFmt,
  });

  @override
  State<_OpenInvoicesSheet> createState() => _OpenInvoicesSheetState();
}

class _OpenInvoicesSheetState extends State<_OpenInvoicesSheet> {
  List<CustomerOpenInvoice> _invoices = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await widget.salesService.getOpenInvoices(widget.customer.id);
      if (mounted) {
        setState(() {
          _invoices = list;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = extractSalesApiError(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(20, 14, 12, 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${l.viewOpenInvoices} — ${widget.customer.name}',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      '${widget.customer.code} | ${l.trnLabel}: ${(widget.customer.trn == null || widget.customer.trn!.isEmpty) ? l.nonRegistered : widget.customer.trn!}',
                      style: const TextStyle(
                        fontSize: 12,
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
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _error!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 12),
                            OutlinedButton(
                              onPressed: _fetch,
                              child: Text(l.retryLabel),
                            ),
                          ],
                        ),
                      ),
                    )
                  : _invoices.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              l.noOpenInvoicesForCustomer,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: _invoices.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 10),
                          itemBuilder: (_, idx) {
                            final inv = _invoices[idx];
                            return Card(
                              color: AppColors.contentBackground,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: const BorderSide(color: AppColors.border),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            inv.invoiceNo,
                                            style: const TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.primary,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Flexible(
                                          child: Text(
                                            '${l.dueDate}: ${inv.dueDate}',
                                            textAlign: TextAlign.end,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                l.totalAmount,
                                                style: const TextStyle(
                                                  fontSize: 11,
                                                  color:
                                                      AppColors.textSecondary,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              FittedBox(
                                                fit: BoxFit.scaleDown,
                                                alignment: AlignmentDirectional
                                                    .centerStart,
                                                child: Text(
                                                  '${inv.currencyCode} ${widget.amtFmt.format(inv.total)}',
                                                  style: const TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w600,
                                                    color:
                                                        AppColors.textPrimary,
                                                    fontFeatures: [
                                                      FontFeature
                                                          .tabularFigures(),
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
                                            crossAxisAlignment:
                                                CrossAxisAlignment.end,
                                            children: [
                                              Text(
                                                l.balanceDue,
                                                style: const TextStyle(
                                                  fontSize: 11,
                                                  color:
                                                      AppColors.textSecondary,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              FittedBox(
                                                fit: BoxFit.scaleDown,
                                                alignment: AlignmentDirectional
                                                    .centerEnd,
                                                child: Text(
                                                  '${inv.currencyCode} ${widget.amtFmt.format(inv.balanceDue)}',
                                                  style: const TextStyle(
                                                    fontSize: 13.5,
                                                    fontWeight: FontWeight.w700,
                                                    color: AppColors.overdue,
                                                    fontFeatures: [
                                                      FontFeature
                                                          .tabularFigures(),
                                                    ],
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
                            );
                          },
                        ),
        ),
      ],
    );
  }
}
