import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/has_permission.dart';
import '../../../shared/widgets/status_chip.dart';
import '../data/models/purchase_models.dart';
import '../data/services/purchase_lookup_service.dart';
import '../data/services/vendor_service.dart';
import 'widgets/purchase_service_resolver.dart';

class VendorListScreen extends ConsumerStatefulWidget {
  final bool embedded;
  final VendorService? vendorServiceOverride;
  final PurchaseLookupService? lookupServiceOverride;

  const VendorListScreen({
    super.key,
    this.embedded = false,
    this.vendorServiceOverride,
    this.lookupServiceOverride,
  });

  @override
  ConsumerState<VendorListScreen> createState() => _VendorListScreenState();
}

class _VendorListScreenState extends ConsumerState<VendorListScreen> {
  final TextEditingController _searchController = TextEditingController();
  final NumberFormat _amtFmt = NumberFormat('#,##0.00', 'en_US');

  late final VendorService _vendorService;
  late final PurchaseLookupService _lookupService;
  bool _servicesInitialized = false;

  PurchasePage<Vendor> _pageData = const PurchasePage(
    content: [],
    page: 0,
    size: 10,
    totalElements: 0,
    totalPages: 0,
  );
  List<PurchaseAccountOption> _accounts = const [];
  bool _isLoading = true;
  String? _errorMessage;
  int _currentPage = 0;
  static const int _pageSize = 10;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_servicesInitialized) {
      _servicesInitialized = true;
      final bundle = resolvePurchaseServices(
        context,
        ref,
        vendorOverride: widget.vendorServiceOverride,
        lookupOverride: widget.lookupServiceOverride,
      );
      _vendorService = bundle.vendors;
      _lookupService = bundle.lookups;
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
      _loadVendors(),
    ]);
  }

  Future<void> _loadAccounts() async {
    try {
      final list = await _lookupService.getAccounts(activeOnly: true, size: 200);
      if (mounted) {
        setState(() => _accounts = list);
      }
    } catch (_) {
      // Accounts lookup failure does not block rendering vendor cards
    }
  }

  Future<void> _loadVendors() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final res = await _vendorService.getVendors(
        VendorQuery(
          page: _currentPage,
          size: _pageSize,
          search: _searchController.text,
        ),
      );
      if (!mounted) return;
      setState(() {
        _pageData = res;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  String _accountLabel(int accountId) {
    for (final a in _accounts) {
      if (a.id == accountId) return a.displayLabel;
    }
    return '#$accountId';
  }

  void _openVendorFormModal({Vendor? existing}) {
    final isMobile = MediaQuery.of(context).size.width < 768;
    final sheetChild = _VendorFormSheet(
      existing: existing,
      accounts: _accounts,
      onSave: (req) async {
        if (existing != null) {
          await _vendorService.updateVendor(existing.id, req);
        } else {
          await _vendorService.createVendor(req);
        }
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(context.l10n.vendorSavedSuccess),
              backgroundColor: AppColors.paid,
              behavior: SnackBarBehavior.floating,
            ),
          );
          _loadVendors();
        }
      },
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
        builder: (_) => sheetChild,
      );
    } else {
      showDialog<void>(
        context: context,
        builder: (_) => Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540, maxHeight: 720),
            child: sheetChild,
          ),
        ),
      );
    }
  }

  void _openVendorOpenBillsSheet(Vendor vendor) {
    final isMobile = MediaQuery.of(context).size.width < 768;
    final content = _OpenBillsSheet(
      vendor: vendor,
      vendorService: _vendorService,
      amountFormat: _amtFmt,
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
        builder: (_) => content,
      );
    } else {
      showDialog<void>(
        context: context,
        builder: (_) => Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560, maxHeight: 600),
            child: content,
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
      onRefresh: _loadVendors,
      child: ListView(
        padding: EdgeInsetsDirectional.symmetric(
          horizontal: widget.embedded ? 0 : (isMobile ? 16 : 24),
          vertical: widget.embedded ? 4 : (isMobile ? 16 : 24),
        ),
        children: [
          if (!widget.embedded) ...[
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l.vendorsTitle,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                          letterSpacing: -0.4,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l.vendorsSubtitle,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                HasPermission(
                  permission: 'VENDOR_CREATE',
                  child: ElevatedButton.icon(
                    onPressed: () => _openVendorFormModal(),
                    icon: const Icon(Icons.add, size: 17),
                    label: Text(l.newVendor),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],

          // Search & Add Row
          Card(
            child: Padding(
              padding: const EdgeInsetsDirectional.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) {
                      setState(() => _currentPage = 0);
                      _loadVendors();
                    },
                    decoration: InputDecoration(
                      hintText: l.searchVendorsHint,
                      prefixIcon: const Icon(Icons.search_rounded, size: 18),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _currentPage = 0);
                                _loadVendors();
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
                              _loadVendors();
                            },
                            child: Text(l.search),
                          ),
                          OutlinedButton(
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _currentPage = 0);
                              _loadVendors();
                            },
                            child: Text(l.reset),
                          ),
                        ],
                      ),
                      if (widget.embedded)
                        HasPermission(
                          permission: 'VENDOR_CREATE',
                          child: ElevatedButton.icon(
                            onPressed: () => _openVendorFormModal(),
                            icon: const Icon(Icons.add, size: 17),
                            label: Text(l.newVendor),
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
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      color: AppColors.error,
                      size: 36,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _errorMessage!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.textPrimary),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: _loadVendors,
                      icon: const Icon(Icons.refresh, size: 16),
                      label: Text(l.retryLabel),
                    ),
                  ],
                ),
              ),
            )
          else if (_pageData.content.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  children: [
                    const Icon(
                      Icons.storefront_outlined,
                      size: 42,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      l.noVendorsFound,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    HasPermission(
                      permission: 'VENDOR_CREATE',
                      child: ElevatedButton.icon(
                        onPressed: () => _openVendorFormModal(),
                        icon: const Icon(Icons.add, size: 17),
                        label: Text(l.newVendor),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else ...[
            for (final v in _pageData.content)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsetsDirectional.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 4,
                                    crossAxisAlignment: WrapCrossAlignment.center,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.primarySurface,
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          v.code,
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        v.name,
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${v.currencyCode}${v.email != null && v.email!.isNotEmpty ? ' • ${v.email}' : ''}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            StatusChip(
                              label: v.isActive ? 'Active' : 'Inactive',
                              type: v.isActive
                                  ? StatusType.approved
                                  : StatusType.rejected,
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        const Divider(height: 1),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 16,
                          runSpacing: 8,
                          children: [
                            _metaChip(
                              '${l.trnLabel}:',
                              v.trn != null && v.trn!.isNotEmpty
                                  ? v.trn!
                                  : l.nonRegistered,
                            ),
                            _metaChip(
                              '${l.paymentTerms}:',
                              '${v.paymentTermsDays} ${l.daysSuffix}',
                            ),
                            if (v.bankIban != null && v.bankIban!.isNotEmpty)
                              _metaChip('${l.bankIbanLabel}:', v.bankIban!),
                            _metaChip(
                              '${l.apAccountLabel}:',
                              _accountLabel(v.apAccountId),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            OutlinedButton.icon(
                              onPressed: () => _openVendorOpenBillsSheet(v),
                              icon: const Icon(
                                Icons.receipt_long_outlined,
                                size: 15,
                              ),
                              label: Text(l.viewOpenBills),
                            ),
                            const SizedBox(width: 8),
                            HasPermission(
                              permission: 'VENDOR_EDIT',
                              child: OutlinedButton.icon(
                                onPressed: () =>
                                    _openVendorFormModal(existing: v),
                                icon: const Icon(Icons.edit_outlined, size: 15),
                                label: Text(l.edit),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            // Pagination Bar
            if (_pageData.totalPages > 1)
              Padding(
                padding: const EdgeInsets.only(top: 6, bottom: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    OutlinedButton(
                      onPressed: _pageData.page > 0
                          ? () {
                              setState(() => _currentPage--);
                              _loadVendors();
                            }
                          : null,
                      child: Text(l.back),
                    ),
                    Text(
                      '${_pageData.page + 1} / ${_pageData.totalPages}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    OutlinedButton(
                      onPressed: _pageData.page < _pageData.totalPages - 1
                          ? () {
                              setState(() => _currentPage++);
                              _loadVendors();
                            }
                          : null,
                      child: Text(l.next),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _metaChip(String label, String value) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$label ',
          style: const TextStyle(
            fontSize: 11.5,
            color: AppColors.textMuted,
            fontWeight: FontWeight.w500,
          ),
        ),
        Flexible(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 11.5,
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _VendorFormSheet extends StatefulWidget {
  final Vendor? existing;
  final List<PurchaseAccountOption> accounts;
  final Future<void> Function(VendorRequest req) onSave;

  const _VendorFormSheet({
    this.existing,
    required this.accounts,
    required this.onSave,
  });

  @override
  State<_VendorFormSheet> createState() => _VendorFormSheetState();
}

class _VendorFormSheetState extends State<_VendorFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _codeCtrl;
  late final TextEditingController _nameCtrl;
  late final TextEditingController _trnCtrl;
  late final TextEditingController _ibanCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _termsCtrl;

  String _currency = 'AED';
  int? _apAccountId;
  bool _isActive = true;
  bool _saving = false;
  String? _errorMsg;

  static final RegExp _trnRegex = RegExp(r'^[0-9]{15}$');
  static final RegExp _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  List<PurchaseAccountOption> get _apCandidateAccounts {
    final payable = widget.accounts.where((a) => a.isPayableAccount).toList();
    return payable.isNotEmpty ? payable : widget.accounts;
  }

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _codeCtrl = TextEditingController(text: e?.code ?? '');
    _nameCtrl = TextEditingController(text: e?.name ?? '');
    _trnCtrl = TextEditingController(text: e?.trn ?? '');
    _ibanCtrl = TextEditingController(text: e?.bankIban ?? '');
    _emailCtrl = TextEditingController(text: e?.email ?? '');
    _phoneCtrl = TextEditingController(text: e?.phone ?? '');
    _addressCtrl = TextEditingController(text: e?.address ?? '');
    _termsCtrl = TextEditingController(text: '${e?.paymentTermsDays ?? 30}');
    _currency = e?.currencyCode ?? 'AED';
    _isActive = e?.isActive ?? true;

    if (e != null && e.apAccountId > 0) {
      _apAccountId = e.apAccountId;
    } else if (_apCandidateAccounts.isNotEmpty) {
      final defaultAp = _apCandidateAccounts.firstWhere(
        (a) => a.code == '2100' || a.name.toLowerCase().contains('payable'),
        orElse: () => _apCandidateAccounts.first,
      );
      _apAccountId = defaultAp.id;
    }
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    _nameCtrl.dispose();
    _trnCtrl.dispose();
    _ibanCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _termsCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate() || _saving) return;

    setState(() {
      _saving = true;
      _errorMsg = null;
    });

    try {
      final req = VendorRequest(
        code: _codeCtrl.text,
        name: _nameCtrl.text,
        trn: _trnCtrl.text,
        email: _emailCtrl.text,
        phone: _phoneCtrl.text,
        address: _addressCtrl.text,
        currencyCode: _currency,
        paymentTermsDays: int.tryParse(_termsCtrl.text.trim()) ?? 30,
        bankIban: _ibanCtrl.text,
        apAccountId: _apAccountId ?? 0,
        isActive: _isActive,
      );
      await widget.onSave(req);
      if (mounted) Navigator.of(context).pop();
    } catch (err) {
      if (mounted) {
        setState(() {
          _saving = false;
          _errorMsg = err.toString().replaceFirst('Exception: ', '');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final viewInsets = MediaQuery.of(context).viewInsets.bottom;
    final candidates = _apCandidateAccounts;
    final safeApId = candidates.any((a) => a.id == _apAccountId)
        ? _apAccountId
        : null;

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
                    widget.existing != null ? l.editVendor : l.newVendor,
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
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsetsDirectional.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_errorMsg != null) ...[
                      Container(
                        padding: const EdgeInsets.all(10),
                        margin: const EdgeInsets.only(bottom: 14),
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
                        labelText: '${l.vendorCode} *',
                        hintText: 'VEND-001',
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return l.vendorCode;
                        }
                        if (v.trim().length > 20) return 'Max 20 characters';
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _nameCtrl,
                      decoration: InputDecoration(
                        labelText: '${l.vendorNameLabel} *',
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return l.vendorNameLabel;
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
                        hintText: '100987654300003',
                      ),
                      validator: (v) {
                        final t = v?.trim() ?? '';
                        if (t.isNotEmpty && !_trnRegex.hasMatch(t)) {
                          return '15 digits';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _ibanCtrl,
                      decoration: InputDecoration(labelText: l.bankIbanLabel),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: InputDecoration(labelText: l.email),
                      validator: (v) {
                        final t = v?.trim() ?? '';
                        if (t.isNotEmpty && !_emailRegex.hasMatch(t)) {
                          return l.invalidEmail;
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(labelText: 'Phone'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _addressCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(labelText: 'Address'),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _currency,
                      decoration: InputDecoration(
                        labelText: '${l.currencyAed} *',
                      ),
                      items: const ['AED', 'USD', 'EUR', 'GBP', 'SAR']
                          .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _currency = v);
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _termsCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: '${l.paymentTermsDays} *',
                      ),
                      validator: (v) {
                        final n = int.tryParse(v?.trim() ?? '');
                        if (n == null || n < 0) return '>= 0';
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int>(
                      initialValue: safeApId,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: '${l.apAccountLabel} *',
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
                      onChanged: (v) => setState(() => _apAccountId = v),
                      validator: (v) => v == null ? l.apAccountLabel : null,
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        l.activeVendorSwitch,
                        style: const TextStyle(fontSize: 13),
                      ),
                      value: _isActive,
                      onChanged: (v) => setState(() => _isActive = v),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsetsDirectional.all(16),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed:
                        _saving ? null : () => Navigator.of(context).pop(),
                    child: Text(l.cancel),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: _saving ? null : _submit,
                    child: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : Text(l.save),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OpenBillsSheet extends StatefulWidget {
  final Vendor vendor;
  final VendorService vendorService;
  final NumberFormat amountFormat;

  const _OpenBillsSheet({
    required this.vendor,
    required this.vendorService,
    required this.amountFormat,
  });

  @override
  State<_OpenBillsSheet> createState() => _OpenBillsSheetState();
}

class _OpenBillsSheetState extends State<_OpenBillsSheet> {
  late Future<List<OpenBill>> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.vendorService.getOpenBills(widget.vendor.id);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Column(
      mainAxisSize: MainAxisSize.min,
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
                      '${l.viewOpenBills}: ${widget.vendor.name}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      widget.vendor.code,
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
        Flexible(
          child: FutureBuilder<List<OpenBill>>(
            future: _future,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.all(36),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (snapshot.hasError) {
                return Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(snapshot.error.toString()),
                      const SizedBox(height: 10),
                      ElevatedButton(
                        onPressed: () => setState(() {
                          _future = widget.vendorService
                              .getOpenBills(widget.vendor.id);
                        }),
                        child: Text(l.retryLabel),
                      ),
                    ],
                  ),
                );
              }
              final bills = snapshot.data ?? const [];
              if (bills.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.all(28),
                  child: Center(
                    child: Text(
                      l.noOpenBillsForVendor,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                );
              }
              return ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.all(16),
                itemCount: bills.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (_, i) {
                  final b = bills[i];
                  return Card(
                    elevation: 0,
                    color: AppColors.contentBackground,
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
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  b.billNo,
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
                                  '${l.dueDate}: ${b.dueDate}',
                                  textAlign: TextAlign.end,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${l.billDate}: ${b.billDate}',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 10),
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
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: AlignmentDirectional.centerStart,
                                      child: Text(
                                        '${widget.vendor.currencyCode} ${widget.amountFormat.format(b.total)}',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.textPrimary,
                                          fontFeatures: [
                                            FontFeature.tabularFigures(),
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
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      l.balanceDue,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: AlignmentDirectional.centerEnd,
                                      child: Text(
                                        '${widget.vendor.currencyCode} ${widget.amountFormat.format(b.balanceDue)}',
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.overdue,
                                          fontFeatures: [
                                            FontFeature.tabularFigures(),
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
              );
            },
          ),
        ),
      ],
    );
  }
}
