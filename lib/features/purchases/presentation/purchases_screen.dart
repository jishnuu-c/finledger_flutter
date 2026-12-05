import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/has_permission.dart';
import '../../../shared/widgets/status_chip.dart';
import '../data/models/purchase_models.dart';
import '../data/services/bill_service.dart';
import '../data/services/payment_service.dart';
import '../data/services/purchase_api_error.dart';
import '../data/services/purchase_lookup_service.dart';
import '../data/services/vendor_service.dart';
import 'bill_list_screen.dart';
import 'vendor_list_screen.dart';
import 'widgets/purchase_service_resolver.dart';

class PurchasesScreen extends ConsumerStatefulWidget {
  final String initialTab;
  final VendorService? vendorServiceOverride;
  final BillService? billServiceOverride;
  final PaymentService? paymentServiceOverride;
  final PurchaseLookupService? lookupServiceOverride;
  final Set<String>? grantedPermissionsOverride;

  const PurchasesScreen({
    super.key,
    this.initialTab = 'bills',
    this.vendorServiceOverride,
    this.billServiceOverride,
    this.paymentServiceOverride,
    this.lookupServiceOverride,
    this.grantedPermissionsOverride,
  });

  @override
  ConsumerState<PurchasesScreen> createState() => _PurchasesScreenState();
}

class _PurchasesScreenState extends ConsumerState<PurchasesScreen> {
  late String _activeTab;

  @override
  void initState() {
    super.initState();
    _activeTab = _normalizeTab(widget.initialTab);
  }

  @override
  void didUpdateWidget(PurchasesScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialTab != oldWidget.initialTab) {
      setState(() {
        _activeTab = _normalizeTab(widget.initialTab);
      });
    }
  }

  String _normalizeTab(String tab) {
    switch (tab) {
      case 'vendors':
      case 'payments':
      case 'bills':
        return tab;
      default:
        return 'bills';
    }
  }

  void _selectTab(String tab) {
    if (_activeTab == tab) return;
    setState(() => _activeTab = tab);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final isMobile = MediaQuery.of(context).size.width < 768;

    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        isMobile ? 16 : 24,
        isMobile ? 14 : 20,
        isMobile ? 16 : 24,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 10,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.purchasesTitle,
                      style: TextStyle(
                        fontSize: isMobile ? 20 : 22,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l.purchasesSubtitle,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  HasPermission(
                    permission: 'PAYMENT_CREATE',
                    grantedPermissionsOverride:
                        widget.grantedPermissionsOverride,
                    child: OutlinedButton.icon(
                      onPressed: () =>
                          context.go(AppRoutes.purchasesPaymentsNew),
                      icon: const Icon(Icons.payments_outlined, size: 17),
                      label: Text(l.recordPayment),
                    ),
                  ),
                  HasPermission(
                    permission: 'BILL_CREATE',
                    grantedPermissionsOverride:
                        widget.grantedPermissionsOverride,
                    child: ElevatedButton.icon(
                      onPressed: () => context.go(AppRoutes.purchasesBillsNew),
                      icon: const Icon(Icons.add, size: 17),
                      label: Text(l.enterVendorBill),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _HubTabChip(
                  label: l.vendorBills,
                  icon: Icons.receipt_long_outlined,
                  selected: _activeTab == 'bills',
                  onTap: () => _selectTab('bills'),
                ),
                const SizedBox(width: 8),
                _HubTabChip(
                  label: l.vendors,
                  icon: Icons.storefront_outlined,
                  selected: _activeTab == 'vendors',
                  onTap: () => _selectTab('vendors'),
                ),
                const SizedBox(width: 8),
                _HubTabChip(
                  label: l.vendorPayments,
                  icon: Icons.account_balance_wallet_outlined,
                  selected: _activeTab == 'payments',
                  onTap: () => _selectTab('payments'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: _buildTabBody(),
          ),
        ],
      ),
    );
  }

  Widget _buildTabBody() {
    switch (_activeTab) {
      case 'vendors':
        return VendorListScreen(
          embedded: true,
          vendorServiceOverride: widget.vendorServiceOverride,
          lookupServiceOverride: widget.lookupServiceOverride,
        );
      case 'payments':
        return _VendorPaymentsTab(
          paymentServiceOverride: widget.paymentServiceOverride,
          grantedPermissionsOverride: widget.grantedPermissionsOverride,
        );
      case 'bills':
      default:
        return BillListScreen(
          embedded: true,
          billServiceOverride: widget.billServiceOverride,
        );
    }
  }
}

class _HubTabChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _HubTabChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      avatar: Icon(
        icon,
        size: 16,
        color: selected ? Colors.white : AppColors.textSecondary,
      ),
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: AppColors.primary,
      backgroundColor: AppColors.cardBackground,
      side: BorderSide(
        color: selected ? AppColors.primary : AppColors.border,
      ),
      labelStyle: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: selected ? Colors.white : AppColors.textPrimary,
      ),
    );
  }
}

class _VendorPaymentsTab extends ConsumerStatefulWidget {
  final PaymentService? paymentServiceOverride;
  final Set<String>? grantedPermissionsOverride;

  const _VendorPaymentsTab({
    this.paymentServiceOverride,
    this.grantedPermissionsOverride,
  });

  @override
  ConsumerState<_VendorPaymentsTab> createState() => _VendorPaymentsTabState();
}

class _VendorPaymentsTabState extends ConsumerState<_VendorPaymentsTab> {
  final NumberFormat _amtFmt = NumberFormat('#,##0.00', 'en_US');
  late final PaymentService _paymentService;
  bool _serviceInitialized = false;

  PurchasePage<VendorPayment> _pageData = const PurchasePage(
    content: [],
    page: 0,
    size: 15,
    totalElements: 0,
    totalPages: 0,
  );
  bool _isLoading = true;
  String? _errorMessage;
  int _currentPage = 0;
  static const int _pageSize = 15;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_serviceInitialized) {
      _serviceInitialized = true;
      _paymentService = resolvePurchaseServices(
        context,
        ref,
        paymentOverride: widget.paymentServiceOverride,
      ).payments;
      _loadPayments();
    }
  }

  Future<void> _loadPayments() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final res = await _paymentService.getPayments(
        PaymentQuery(page: _currentPage, size: _pageSize),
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
        _errorMessage = extractPurchaseApiError(e);
      });
    }
  }

  Future<void> _voidPayment(VendorPayment payment) async {
    final l = context.l10n;
    final reasonCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${l.statusVoid} — ${payment.paymentNo}'),
        content: TextField(
          controller: reasonCtrl,
          maxLines: 2,
          decoration: InputDecoration(
            hintText: l.voidReasonHint,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l.cancel),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.overdue,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l.statusVoid),
          ),
        ],
      ),
    );
    final reason = reasonCtrl.text.trim();
    reasonCtrl.dispose();

    if (confirmed != true || !mounted) return;
    try {
      await _paymentService.voidPayment(
        payment.id,
        reason: reason.isEmpty ? null : reason,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l.paymentVoidedMsg),
          backgroundColor: AppColors.paid,
        ),
      );
      await _loadPayments();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(extractPurchaseApiError(e)),
          backgroundColor: AppColors.overdue,
        ),
      );
    }
  }

  String _methodLabel(BuildContext context, String method) {
    final l = context.l10n;
    switch (method.toUpperCase()) {
      case 'CHEQUE':
        return l.cheque;
      case 'CASH':
        return l.cash;
      case 'CARD':
        return l.creditCard;
      case 'BANK_TRANSFER':
      default:
        return l.bankTransfer;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                size: 38,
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
                onPressed: _loadPayments,
                icon: const Icon(Icons.refresh, size: 17),
                label: Text(l.retryLabel),
              ),
            ],
          ),
        ),
      );
    }

    if (_pageData.content.isEmpty) {
      return RefreshIndicator(
        onRefresh: _loadPayments,
        child: ListView(
          children: [
            const SizedBox(height: 56),
            Center(
              child: Column(
                children: [
                  const Icon(
                    Icons.payments_outlined,
                    size: 46,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    l.noPaymentsFound,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  HasPermission(
                    permission: 'PAYMENT_CREATE',
                    grantedPermissionsOverride:
                        widget.grantedPermissionsOverride,
                    child: ElevatedButton.icon(
                      onPressed: () =>
                          context.go(AppRoutes.purchasesPaymentsNew),
                      icon: const Icon(Icons.add, size: 17),
                      label: Text(l.recordPayment),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadPayments,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          for (final payment in _pageData.content) ...[
            _buildPaymentCard(payment),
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
                          _loadPayments();
                        }
                      : null,
                  icon: const Icon(Icons.chevron_left),
                ),
                Text('${_currentPage + 1} / ${_pageData.totalPages}'),
                IconButton(
                  onPressed: _currentPage + 1 < _pageData.totalPages
                      ? () {
                          setState(() => _currentPage++);
                          _loadPayments();
                        }
                      : null,
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildPaymentCard(VendorPayment payment) {
    final l = context.l10n;
    final canVoid = payment.status.toUpperCase() != 'VOID';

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
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        payment.paymentNo,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${payment.vendorName}${payment.vendorCode.isNotEmpty ? ' (${payment.vendorCode})' : ''}',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                StatusChip.fromStatusString(payment.status),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 12,
              runSpacing: 6,
              children: [
                _PaymentTag(
                  icon: Icons.calendar_today_outlined,
                  text: payment.paymentDate,
                ),
                _PaymentTag(
                  icon: Icons.account_balance_outlined,
                  text: payment.bankAccountName,
                ),
                _PaymentTag(
                  icon: Icons.payment_outlined,
                  text: _methodLabel(context, payment.paymentMethod),
                ),
                if (payment.reference != null &&
                    payment.reference!.trim().isNotEmpty)
                  _PaymentTag(
                    icon: Icons.tag,
                    text: payment.reference!,
                  ),
              ],
            ),
            const Divider(height: 20),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${payment.currencyCode} ${_amtFmt.format(payment.amount)}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (payment.unappliedAmount > 0.001)
                        Text(
                          '${l.unappliedAmountLabel}: ${payment.currencyCode} ${_amtFmt.format(payment.unappliedAmount)}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.partial,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                ),
                if (canVoid)
                  HasPermission(
                    permission: 'PAYMENT_VOID',
                    grantedPermissionsOverride:
                        widget.grantedPermissionsOverride,
                    child: TextButton.icon(
                      onPressed: () => _voidPayment(payment),
                      icon: const Icon(
                        Icons.block,
                        size: 16,
                        color: AppColors.overdue,
                      ),
                      label: Text(
                        l.statusVoid,
                        style: const TextStyle(color: AppColors.overdue),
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

class _PaymentTag extends StatelessWidget {
  final IconData icon;
  final String text;

  const _PaymentTag({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: AppColors.textMuted),
        const SizedBox(width: 4),
        Text(
          text,
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}
