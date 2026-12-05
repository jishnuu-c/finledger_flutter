import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart' as legacy_provider;
import '../../core/auth/permission_helper.dart';
import '../../core/localization/locale_provider.dart';
import '../../core/router/app_routes.dart';
import '../../core/services/token_service.dart';
import '../../core/theme/app_colors.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import 'sidebar.dart';
import 'top_bar.dart';

class _BottomTabDef {
  final String id;
  final String route;
  final IconData icon;
  final IconData activeIcon;
  final List<String> requiredPermissions;
  final bool Function(String route) matches;
  final String Function(BuildContext context) labelBuilder;

  const _BottomTabDef({
    required this.id,
    required this.route,
    required this.icon,
    required this.activeIcon,
    required this.requiredPermissions,
    required this.matches,
    required this.labelBuilder,
  });
}

class AppShell extends ConsumerStatefulWidget {
  final Widget child;

  const AppShell({super.key, required this.child});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  bool _isSidebarCollapsed = false;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  static final List<_BottomTabDef> _primaryTabs = [
    _BottomTabDef(
      id: 'dashboard',
      route: AppRoutes.dashboard,
      icon: Icons.dashboard_outlined,
      activeIcon: Icons.dashboard_rounded,
      requiredPermissions: const [],
      matches: (r) => r == '/' || r == AppRoutes.dashboard,
      labelBuilder: (ctx) => ctx.l10n.dashboard,
    ),
    _BottomTabDef(
      id: 'sales',
      route: AppRoutes.salesInvoices,
      icon: Icons.receipt_long_outlined,
      activeIcon: Icons.receipt_long_rounded,
      requiredPermissions: const [
        'INVOICE_VIEW',
        'INVOICE_CREATE',
        'RECEIPT_VIEW',
        'CUSTOMER_VIEW',
      ],
      matches: (r) => r.startsWith('/sales'),
      labelBuilder: (ctx) => ctx.l10n.sales,
    ),
    _BottomTabDef(
      id: 'purchases',
      route: AppRoutes.purchasesBills,
      icon: Icons.shopping_bag_outlined,
      activeIcon: Icons.shopping_bag_rounded,
      requiredPermissions: const [
        'BILL_VIEW',
        'BILL_CREATE',
        'PAYMENT_VIEW',
        'VENDOR_VIEW',
      ],
      matches: (r) => r.startsWith('/purchases'),
      labelBuilder: (ctx) => ctx.l10n.purchases,
    ),
    _BottomTabDef(
      id: 'expenses',
      route: AppRoutes.expenses,
      icon: Icons.account_balance_wallet_outlined,
      activeIcon: Icons.account_balance_wallet_rounded,
      requiredPermissions: const [
        'EXPENSE_VIEW',
        'EXPENSE_CREATE',
        'EXPENSE_APPROVE',
        'EXPENSE_REIMBURSE',
      ],
      matches: (r) => r.startsWith('/expenses'),
      labelBuilder: (ctx) => ctx.l10n.expenses,
    ),
    _BottomTabDef(
      id: 'reports',
      route: AppRoutes.reports,
      icon: Icons.bar_chart_outlined,
      activeIcon: Icons.bar_chart_rounded,
      requiredPermissions: const ['REPORT_VIEW', 'LEDGER_VIEW'],
      matches: (r) => r.startsWith('/reports'),
      labelBuilder: (ctx) => ctx.l10n.reports,
    ),
  ];

  void _toggleSidebar() {
    setState(() {
      _isSidebarCollapsed = !_isSidebarCollapsed;
    });
  }

  Set<String> _resolvePermissions(BuildContext context) {
    TokenService? tokenService;
    try {
      tokenService = legacy_provider.Provider.of<TokenService>(context, listen: true);
    } on legacy_provider.ProviderNotFoundException {
      try {
        tokenService = ref.read(tokenServiceProvider);
      } catch (_) {
        tokenService = null;
      }
    } catch (_) {
      tokenService = null;
    }

    if (tokenService?.currentUser != null) {
      return tokenService!.permissionSet;
    }
    return ref.watch(permissionsProvider);
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth >= 1024;

    if (isDesktop) {
      return Scaffold(
        key: _scaffoldKey,
        backgroundColor: AppColors.contentBackground,
        body: Row(
          children: [
            Sidebar(
              isCollapsed: _isSidebarCollapsed,
              onToggleCollapse: _toggleSidebar,
            ),
            Expanded(
              child: Column(
                children: [
                  const TopBar(showMobileMenu: false),
                  Expanded(
                    child: Container(
                      color: AppColors.contentBackground,
                      child: widget.child,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    // Mobile & Tablet Native Layout:
    // AppBar (TopBar + Global Search) + NavigationDrawer + BottomNavigationBar
    String currentRoute = '/';
    try {
      currentRoute = GoRouterState.of(context).matchedLocation;
    } catch (_) {
      currentRoute = '/';
    }

    final granted = _resolvePermissions(context);
    final visibleTabs = _primaryTabs
        .where(
          (tab) =>
              tab.requiredPermissions.isEmpty ||
              tab.requiredPermissions.any(granted.contains),
        )
        .toList(growable: false);

    final matchedIndex = visibleTabs.indexWhere((t) => t.matches(currentRoute));
    final hasMatchedTab = matchedIndex >= 0;
    final effectiveIndex = hasMatchedTab ? matchedIndex : 0;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppColors.contentBackground,
      drawerScrimColor: Colors.black.withValues(alpha: 0.45),
      appBar: TopBar(
        showMobileMenu: true,
        onMobileMenuToggle: () => _scaffoldKey.currentState?.openDrawer(),
      ),
      drawer: const AppNavigationDrawer(),
      body: Container(
        color: AppColors.contentBackground,
        child: SafeArea(
          top: false,
          child: widget.child,
        ),
      ),
      // Material requires BottomNavigationBar to have at least 2 items
      bottomNavigationBar: visibleTabs.length >= 2
          ? Container(
              decoration: const BoxDecoration(
                border: Border(
                  top: BorderSide(color: AppColors.border, width: 1),
                ),
              ),
              child: BottomNavigationBar(
                type: BottomNavigationBarType.fixed,
                backgroundColor: AppColors.cardBackground,
                elevation: 0,
                currentIndex: effectiveIndex,
                selectedItemColor:
                    hasMatchedTab ? AppColors.primary : AppColors.textMuted,
                unselectedItemColor: AppColors.textMuted,
                selectedFontSize: 11,
                unselectedFontSize: 10.5,
                selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600),
                onTap: (index) {
                  if (index < 0 || index >= visibleTabs.length) return;
                  final targetRoute = visibleTabs[index].route;
                  if (currentRoute != targetRoute) {
                    context.go(targetRoute);
                  }
                },
                items: visibleTabs
                    .map(
                      (tab) => BottomNavigationBarItem(
                        icon: Icon(tab.icon, size: 22),
                        activeIcon: Icon(
                          hasMatchedTab ? tab.activeIcon : tab.icon,
                          size: 22,
                        ),
                        label: tab.labelBuilder(context),
                      ),
                    )
                    .toList(growable: false),
              ),
            )
          : null,
    );
  }
}
