import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/has_permission.dart';
import '../../../shared/widgets/status_chip.dart';
import '../data/models/sales_models.dart';
import '../data/services/sales_api_error.dart';
import '../data/services/sales_service.dart';
import 'customer_list_screen.dart';
import 'sales_invoices_list_screen.dart';
import 'widgets/sales_service_resolver.dart';

class SalesScreen extends ConsumerStatefulWidget {
  final String initialTab;
  final SalesService? salesServiceOverride;
  final Set<String>? grantedPermissionsOverride;

  const SalesScreen({
    super.key,
    this.initialTab = 'invoices',
    this.salesServiceOverride,
    this.grantedPermissionsOverride,
  });

  @override
  ConsumerState<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends ConsumerState<SalesScreen> {
  late String _activeTab;

  @override
  void initState() {
    super.initState();
    _activeTab = _normalizeTab(widget.initialTab);
  }

  @override
  void didUpdateWidget(SalesScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialTab != oldWidget.initialTab) {
      setState(() {
        _activeTab = _normalizeTab(widget.initialTab);
      });
    }
  }

  String _normalizeTab(String tab) {
    switch (tab) {
      case 'customers':
      case 'receipts':
      case 'invoices':
        return tab;
      default:
        return 'invoices';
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
                      l.salesInvoicesTitle,
                      style: TextStyle(
                        fontSize: isMobile ? 20 : 22,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l.salesInvoicesSubtitle,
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
                    permission: 'RECEIPT_CREATE',
                    grantedPermissionsOverride:
                        widget.grantedPermissionsOverride,
                    child: OutlinedButton.icon(
                      onPressed: () => context.go(AppRoutes.salesReceiptsNew),
                      icon: const Icon(Icons.payments_outlined, size: 17),
                      label: Text(l.recordReceipt),
                    ),
                  ),
                  HasPermission(
                    permission: 'INVOICE_CREATE',
                    grantedPermissionsOverride:
                        widget.grantedPermissionsOverride,
                    child: ElevatedButton.icon(
                      onPressed: () => context.go(AppRoutes.salesInvoicesNew),
                      icon: const Icon(Icons.add, size: 17),
                      label: Text(l.createTaxInvoice),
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
                _SalesHubTabChip(
                  label: l.invoices,
                  icon: Icons.receipt_long_outlined,
                  selected: _activeTab == 'invoices',
                  onTap: () => _selectTab('invoices'),
                ),
                const SizedBox(width: 8),
                _SalesHubTabChip(
                  label: l.customers,
                  icon: Icons.people_outline,
                  selected: _activeTab == 'customers',
                  onTap: () => _selectTab('customers'),
                ),
                const SizedBox(width: 8),
                _SalesHubTabChip(
                  label: l.customerReceipts,
                  icon: Icons.account_balance_wallet_outlined,
                  selected: _activeTab == 'receipts',
                  onTap: () => _selectTab('receipts'),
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
      case 'customers':
        return CustomerListScreen(
          embedded: true,
          salesServiceOverride: widget.salesServiceOverride,
          grantedPermissionsOverride: widget.grantedPermissionsOverride,
        );
      case 'receipts':
        return _CustomerReceiptsTab(
          salesServiceOverride: widget.salesServiceOverride,
          grantedPermissionsOverride: widget.grantedPermissionsOverride,
        );
      case 'invoices':
      default:
        return SalesInvoicesListScreen(
          embedded: true,
          salesService: widget.salesServiceOverride,
          grantedPermissionsOverride: widget.grantedPermissionsOverride,
        );
    }
  }
}

class _SalesHubTabChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _SalesHubTabChip({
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

class _CustomerReceiptsTab extends ConsumerStatefulWidget {
  final SalesService? salesServiceOverride;
  final Set<String>? grantedPermissionsOverride;

  const _CustomerReceiptsTab({
    this.salesServiceOverride,
    this.grantedPermissionsOverride,
  });

  @override
  ConsumerState<_CustomerReceiptsTab> createState() =>
      _CustomerReceiptsTabState();
}

class _CustomerReceiptsTabState extends ConsumerState<_CustomerReceiptsTab> {
  final NumberFormat _amtFmt = NumberFormat('#,##0.00', 'en_US');
  late final SalesService _salesService;
  bool _serviceInitialized = false;

  SalesPage<CustomerReceipt> _pageData = const SalesPage(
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
      _salesService = resolveSalesService(
        context,
        ref,
        override: widget.salesServiceOverride,
      );
      _loadReceipts();
    }
  }

  Future<void> _loadReceipts() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final res = await _salesService.getReceiptsPage(
        page: _currentPage,
        size: _pageSize,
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

  Future<void> _voidReceipt(CustomerReceipt receipt) async {
    final l = context.l10n;
    final reasonCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${l.statusVoid} — ${receipt.receiptNo}'),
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
      await _salesService.voidReceipt(
        receipt.id,
        reason: reason.isEmpty ? null : reason,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l.receiptVoidedMsg),
          backgroundColor: AppColors.paid,
        ),
      );
      await _loadReceipts();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(extractSalesApiError(e)),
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
                onPressed: _loadReceipts,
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
        onRefresh: _loadReceipts,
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
                    l.noReceiptsFound,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  HasPermission(
                    permission: 'RECEIPT_CREATE',
                    grantedPermissionsOverride:
                        widget.grantedPermissionsOverride,
                    child: ElevatedButton.icon(
                      onPressed: () => context.go(AppRoutes.salesReceiptsNew),
                      icon: const Icon(Icons.add, size: 17),
                      label: Text(l.recordReceipt),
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
      onRefresh: _loadReceipts,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          for (final receipt in _pageData.content) ...[
            _buildReceiptCard(receipt),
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
                          _loadReceipts();
                        }
                      : null,
                  icon: const Icon(Icons.chevron_left),
                ),
                Text('${_currentPage + 1} / ${_pageData.totalPages}'),
                IconButton(
                  onPressed: _currentPage + 1 < _pageData.totalPages
                      ? () {
                          setState(() => _currentPage++);
                          _loadReceipts();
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

  Widget _buildReceiptCard(CustomerReceipt receipt) {
    final l = context.l10n;
    final canVoid = receipt.status.toUpperCase() != 'VOID';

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
                        receipt.receiptNo,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${receipt.customerName}${receipt.customerCode.isNotEmpty ? ' (${receipt.customerCode})' : ''}',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                StatusChip.fromStatusString(receipt.status),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 12,
              runSpacing: 6,
              children: [
                Text(
                  receipt.receiptDate,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                Text(
                  receipt.bankAccountName,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                Text(
                  _methodLabel(context, receipt.paymentMethod),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                if (receipt.reference != null &&
                    receipt.reference!.trim().isNotEmpty)
                  Text(
                    receipt.reference!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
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
                        '${receipt.currencyCode} ${_amtFmt.format(receipt.amount)}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (receipt.unappliedAmount > 0.001)
                        Text(
                          '${l.unappliedAmountLabel}: ${receipt.currencyCode} ${_amtFmt.format(receipt.unappliedAmount)}',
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
                    permission: 'RECEIPT_VOID',
                    grantedPermissionsOverride:
                        widget.grantedPermissionsOverride,
                    child: TextButton.icon(
                      onPressed: () => _voidReceipt(receipt),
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
