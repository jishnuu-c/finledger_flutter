import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart' as legacy_provider;
import '../../core/localization/locale_provider.dart';
import '../../core/services/global_search_service.dart';
import '../../core/services/loading_service.dart';
import '../../core/services/token_service.dart';
import '../../core/theme/app_colors.dart';
import '../../features/auth/presentation/widgets/change_password_modal.dart';
import 'global_search_sheet.dart';
import 'language_switcher.dart';

class TopBar extends ConsumerStatefulWidget implements PreferredSizeWidget {
  final VoidCallback? onMobileMenuToggle;
  final bool showMobileMenu;
  final GlobalSearchService? searchServiceOverride;

  const TopBar({
    super.key,
    this.onMobileMenuToggle,
    this.showMobileMenu = false,
    this.searchServiceOverride,
  });

  @override
  Size get preferredSize => const Size.fromHeight(56);

  @override
  ConsumerState<TopBar> createState() => _TopBarState();
}

class _TopBarState extends ConsumerState<TopBar> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final LayerLink _searchLayerLink = LayerLink();

  Timer? _debounce;
  OverlayEntry? _searchOverlay;
  bool _searchLoading = false;
  List<SearchGroup> _searchGroups = const [];
  String _activeQuery = '';

  @override
  void initState() {
    super.initState();
    _searchFocusNode.addListener(_handleFocusChange);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _removeSearchOverlay();
    _searchFocusNode.removeListener(_handleFocusChange);
    _searchFocusNode.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _handleFocusChange() {
    if (!_searchFocusNode.hasFocus) {
      // Short delay allows tapping a search item inside overlay before removal
      Future.delayed(const Duration(milliseconds: 180), () {
        if (mounted && !_searchFocusNode.hasFocus) {
          _removeSearchOverlay();
        }
      });
    } else if (_activeQuery.trim().length >= 2) {
      _showOrUpdateOverlay();
    }
  }

  void _onDesktopSearchChanged(String value) {
    _debounce?.cancel();
    setState(() => _activeQuery = value);

    final trimmed = value.trim();
    if (trimmed.length < 2) {
      setState(() {
        _searchLoading = false;
        _searchGroups = const [];
      });
      _removeSearchOverlay();
      return;
    }

    _debounce = Timer(const Duration(milliseconds: 300), () {
      _executeDesktopSearch(trimmed);
    });
  }

  Future<void> _executeDesktopSearch(String query) async {
    final service = widget.searchServiceOverride ??
        GlobalSearchPresentation.resolveSearchService(context, ref);
    if (service == null) return;

    setState(() => _searchLoading = true);
    _showOrUpdateOverlay();

    final l = context.l10n;
    final results = await service.search(
      query,
      invoiceFallback: l.customerInvoice,
      leadFallback: l.leadLabel,
      skuPrefix: l.skuPrefix,
      onHandLabel: l.onHandLabel,
    );

    if (!mounted || _searchController.text.trim() != query) return;
    setState(() {
      _searchGroups = results;
      _searchLoading = false;
    });
    _showOrUpdateOverlay();
  }

  void _clearDesktopSearch() {
    _debounce?.cancel();
    _searchController.clear();
    setState(() {
      _activeQuery = '';
      _searchGroups = const [];
      _searchLoading = false;
    });
    _removeSearchOverlay();
  }

  void _removeSearchOverlay() {
    _searchOverlay?.remove();
    _searchOverlay = null;
  }

  void _showOrUpdateOverlay() {
    if (!mounted) return;
    if (_searchOverlay != null) {
      _searchOverlay!.markNeedsBuild();
      return;
    }

    final overlay = Overlay.maybeOf(context);
    if (overlay == null) return;

    _searchOverlay = OverlayEntry(
      builder: (overlayCtx) {
        final l = context.l10n;
        final trimmed = _activeQuery.trim();
        return Positioned(
          width: 340,
          child: CompositedTransformFollower(
            link: _searchLayerLink,
            showWhenUnlinked: false,
            offset: const Offset(0, 40),
            child: Material(
              elevation: 8,
              borderRadius: BorderRadius.circular(12),
              color: Colors.white,
              surfaceTintColor: Colors.transparent,
              child: Container(
                constraints: const BoxConstraints(maxHeight: 380),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: _searchLoading && _searchGroups.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.all(20),
                        child: Center(
                          child: SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                      )
                    : _searchGroups.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text(
                              l.searchNoResultsFor(trimmed),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            shrinkWrap: true,
                            itemCount: _searchGroups.length,
                            itemBuilder: (ctx, gi) {
                              final group = _searchGroups[gi];
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Padding(
                                    padding: const EdgeInsetsDirectional.fromSTEB(
                                      12,
                                      8,
                                      12,
                                      4,
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          GlobalSearchPresentation.categoryIcon(
                                            group.category,
                                          ),
                                          size: 14,
                                          color: AppColors.primary,
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          GlobalSearchPresentation.categoryLabel(
                                            context,
                                            group.category,
                                          ),
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  ...group.items.map(
                                    (item) => ListTile(
                                      dense: true,
                                      onTap: () {
                                        _removeSearchOverlay();
                                        _searchFocusNode.unfocus();
                                        context.go(item.route);
                                      },
                                      title: Text(
                                        item.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      subtitle: Text(
                                        item.subtitle,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                      trailing: item.badge != null
                                          ? Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 6,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: GlobalSearchPresentation
                                                    .badgeBg(item.badgeStyle),
                                                borderRadius:
                                                    BorderRadius.circular(4),
                                              ),
                                              child: Text(
                                                item.badge!,
                                                style: TextStyle(
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.w600,
                                                  color:
                                                      GlobalSearchPresentation
                                                          .badgeFg(
                                                            item.badgeStyle,
                                                          ),
                                                ),
                                              ),
                                            )
                                          : null,
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
              ),
            ),
          ),
        );
      },
    );

    overlay.insert(_searchOverlay!);
  }

  String _getPageTitle(BuildContext context, String route) {
    final l = context.l10n;
    if (route.startsWith('/crm/leads')) return '${l.crm} / ${l.leads}';
    if (route.startsWith('/crm/quotations')) return '${l.crm} / ${l.quotations}';
    if (route.startsWith('/crm/opportunities')) {
      return '${l.crm} / ${l.opportunities}';
    }
    if (route.startsWith('/crm')) return l.crmPipeline;
    if (route.startsWith('/sales/customers')) return '${l.sales} / ${l.customers}';
    if (route.startsWith('/sales/invoices/new')) {
      return '${l.sales} / ${l.newInvoice}';
    }
    if (route.startsWith('/sales/invoices')) return l.invoices;
    if (route.startsWith('/sales/receipts')) return l.customerReceipts;
    if (route.startsWith('/sales')) return l.sales;
    if (route.startsWith('/purchases/vendors')) {
      return '${l.purchases} / ${l.vendors}';
    }
    if (route.startsWith('/purchases/bills')) return l.vendorBills;
    if (route.startsWith('/purchases/payments')) {
      return '${l.purchases} / ${l.payments}';
    }
    if (route.startsWith('/purchases')) return l.purchases;
    if (route.startsWith('/inventory/items')) return l.itemsAndStock;
    if (route.startsWith('/inventory/adjustments')) return l.adjustments;
    if (route.startsWith('/inventory/transfers')) return l.transfers;
    if (route.startsWith('/inventory')) return l.inventory;
    if (route.startsWith('/expenses/approvals')) return l.approvals;
    if (route.startsWith('/expenses/new')) return l.newExpenseClaim;
    if (route.startsWith('/expenses')) return l.expenses;
    if (route.startsWith('/accounting/accounts')) return l.chartOfAccounts;
    if (route.startsWith('/accounting/journals/new')) {
      return '${l.journalEntries} / ${l.create}';
    }
    if (route.startsWith('/accounting/journals')) return l.journalEntries;
    if (route.startsWith('/accounting')) return l.accounting;
    if (route.startsWith('/banking/reconciliation')) return l.bankReconciliation;
    if (route.startsWith('/banking')) return l.bankAccounts;
    if (route.startsWith('/reports')) return l.financialReports;
    if (route.startsWith('/settings')) return l.companySettings;
    return l.dashboard;
  }

  String _computeUserInitials(String? fullName) {
    final name = (fullName ?? '').trim();
    if (name.isEmpty) return 'U';
    final parts = name.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'U';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    TokenService? tokenService;
    LoadingService? loadingService;
    try {
      tokenService = legacy_provider.Provider.of<TokenService>(context);
    } catch (_) {}
    try {
      loadingService = legacy_provider.Provider.of<LoadingService>(context);
    } catch (_) {}

    final user = tokenService?.currentUser;
    final company = user?.company;
    final currentRoute = GoRouterState.of(context).matchedLocation;
    final pageTitle = _getPageTitle(context, currentRoute);
    final initials = _computeUserInitials(user?.fullName);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      child: Container(
        color: AppColors.topBarBackground,
        child: SafeArea(
          bottom: false,
          left: false,
          right: false,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isNarrow = constraints.maxWidth < 768;
              final isMobile = constraints.maxWidth < 768;
              final isVeryNarrow = constraints.maxWidth < 380;

              return Container(
                height: 56,
                decoration: const BoxDecoration(
                  color: AppColors.topBarBackground,
                  border: Border(
                    bottom: BorderSide(color: AppColors.border, width: 1),
                  ),
                ),
                child: Stack(
                  children: [
                    Padding(
                      padding: EdgeInsetsDirectional.symmetric(
                        horizontal: isVeryNarrow ? 6 : (isMobile ? 8 : 16),
                      ),
                      child: Row(
                        children: [
                          if (widget.showMobileMenu) ...[
                            IconButton(
                              onPressed: widget.onMobileMenuToggle,
                              icon: const Icon(
                                Icons.menu_rounded,
                                color: Color(0xFF334155),
                                size: 20,
                              ),
                              tooltip: context.l10n.menuTooltip,
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                minWidth: 30,
                                minHeight: 30,
                              ),
                            ),
                            const SizedBox(width: 4),
                          ],

                          // Title / Breadcrumb: Never overflows on any screen
                          Expanded(
                            child: Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: isMobile
                                  ? Text(
                                      pageTitle,
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 1,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: AppColors.textPrimary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    )
                                  : Text.rich(
                                      TextSpan(
                                        children: [
                                          TextSpan(
                                            text: context.l10n.home,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: AppColors.textMuted,
                                              fontWeight: FontWeight.w400,
                                            ),
                                          ),
                                          const TextSpan(
                                            text: '  >  ',
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: AppColors.textMuted,
                                            ),
                                          ),
                                          TextSpan(
                                            text: pageTitle,
                                            style: const TextStyle(
                                              fontSize: 12.5,
                                              color: AppColors.textSecondary,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 1,
                                    ),
                            ),
                          ),

                          const SizedBox(width: 4),

                          // Global Search: Interactive AppBar button on mobile, inline box on tablet/desktop
                          if (isNarrow) ...[
                            IconButton(
                              key: const ValueKey('mobile_global_search_btn'),
                              onPressed: () => GlobalSearchSheet.show(
                                context,
                                searchServiceOverride:
                                    widget.searchServiceOverride,
                              ),
                              icon: const Icon(
                                Icons.search_rounded,
                                size: 20,
                                color: Color(0xFF334155),
                              ),
                              tooltip: context.l10n.globalSearchTitle,
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                minWidth: 30,
                                minHeight: 30,
                              ),
                            ),
                            const SizedBox(width: 2),
                          ] else ...[
                            CompositedTransformTarget(
                              link: _searchLayerLink,
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxWidth: constraints.maxWidth >= 960
                                      ? 250
                                      : 180,
                                  maxHeight: 34,
                                ),
                                child: TextField(
                                  controller: _searchController,
                                  focusNode: _searchFocusNode,
                                  onChanged: _onDesktopSearchChanged,
                                  style: const TextStyle(fontSize: 12.5),
                                  decoration: InputDecoration(
                                    prefixIcon: const Icon(
                                      Icons.search_rounded,
                                      size: 16,
                                      color: AppColors.textMuted,
                                    ),
                                    prefixIconConstraints: const BoxConstraints(
                                      minWidth: 30,
                                      minHeight: 30,
                                    ),
                                    suffixIcon: _searchLoading
                                        ? const Padding(
                                            padding: EdgeInsets.all(9),
                                            child: SizedBox(
                                              width: 14,
                                              height: 14,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                              ),
                                            ),
                                          )
                                        : (_activeQuery.isNotEmpty
                                            ? IconButton(
                                                onPressed: _clearDesktopSearch,
                                                tooltip: context
                                                    .l10n.clearSearchTooltip,
                                                padding: EdgeInsets.zero,
                                                constraints:
                                                    const BoxConstraints(
                                                  minWidth: 26,
                                                  minHeight: 26,
                                                ),
                                                icon: const Icon(
                                                  Icons.close_rounded,
                                                  size: 14,
                                                  color: AppColors.textMuted,
                                                ),
                                              )
                                            : null),
                                    hintText: context.l10n.globalSearchPlaceholder,
                                    hintStyle: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textMuted,
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 0,
                                    ),
                                    fillColor: const Color(0xFFF8FAFC),
                                    filled: true,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(6),
                                      borderSide: const BorderSide(
                                        color: AppColors.border,
                                      ),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(6),
                                      borderSide: const BorderSide(
                                        color: AppColors.border,
                                      ),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(6),
                                      borderSide: const BorderSide(
                                        color: AppColors.primaryLight,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                          ],

                          // Company Info / Entity Menu
                          PopupMenuButton<String>(
                            tooltip: context.l10n.switchCompany,
                            offset: const Offset(0, 40),
                            itemBuilder: (context) => [
                              PopupMenuItem<String>(
                                value: company?.name ?? context.l10n.companyLabel,
                                child: Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        company?.name ?? context.l10n.companyLabel,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    const Icon(
                                      Icons.check,
                                      size: 16,
                                      color: Color(0xFF2563EB),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  ConstrainedBox(
                                    constraints: BoxConstraints(
                                      maxWidth: isVeryNarrow
                                          ? 44
                                          : (isMobile
                                              ? 72
                                              : (constraints.maxWidth >= 900
                                                  ? 150
                                                  : 105)),
                                    ),
                                    child: Text(
                                      company?.name ?? context.l10n.companyLabel,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: isMobile ? 11.5 : 13,
                                        fontWeight: FontWeight.w500,
                                        color: const Color(0xFF334155),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 1),
                                  const Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    size: 14,
                                    color: Color(0xFF64748B),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          SizedBox(width: isVeryNarrow ? 3 : (isMobile ? 4 : 8)),

                          // Language Switcher
                          const LanguageSwitcher(),

                          SizedBox(width: isVeryNarrow ? 3 : (isMobile ? 4 : 8)),

                          // User Avatar with real initials
                          PopupMenuButton<String>(
                            offset: const Offset(0, 42),
                            onSelected: (val) async {
                              if (val == 'change_password') {
                                ChangePasswordModal.show(context);
                              } else if (val == 'logout' && tokenService != null) {
                                await tokenService.clearTokens();
                                if (context.mounted) {
                                  context.go('/login');
                                }
                              }
                            },
                            itemBuilder: (context) => [
                              PopupMenuItem<String>(
                                enabled: false,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      user?.fullName ?? context.l10n.colUser,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.primarySurface,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        user?.role ?? context.l10n.colUser,
                                        style: const TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const PopupMenuDivider(),
                              PopupMenuItem<String>(
                                value: 'change_password',
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.key_rounded,
                                      size: 16,
                                      color: AppColors.textSecondary,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      context.l10n.changePassword,
                                      style: const TextStyle(
                                        color: AppColors.textPrimary,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              PopupMenuItem<String>(
                                value: 'logout',
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.logout,
                                      size: 16,
                                      color: AppColors.error,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      context.l10n.signOut,
                                      style: const TextStyle(
                                        color: AppColors.error,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            child: Container(
                              width: isMobile ? 28 : 32,
                              height: isMobile ? 28 : 32,
                              decoration: BoxDecoration(
                                color: const Color(0xFF2563EB),
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFF2563EB)
                                        .withValues(alpha: 0.25),
                                    blurRadius: 4,
                                    offset: const Offset(0, 1),
                                  ),
                                ],
                              ),
                              child: Center(
                                child: Text(
                                  initials,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                    fontSize: isMobile ? 11.5 : 13,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    if (loadingService?.isLoading ?? false)
                      const Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: SizedBox(
                          height: 2,
                          child: LinearProgressIndicator(
                            backgroundColor: Colors.transparent,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Color(0xFF2563EB),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
