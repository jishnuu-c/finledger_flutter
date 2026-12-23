import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart' as legacy_provider;
import '../../core/auth/permission_helper.dart';
import '../../core/localization/locale_provider.dart';
import '../../core/services/token_service.dart';
import '../../core/theme/app_colors.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../../features/auth/presentation/widgets/change_password_modal.dart';
import 'has_permission.dart';
import 'language_switcher.dart';

class NavSection {
  final String? title; // If null, renders as standalone top item (e.g. Dashboard)
  final List<NavSubItem> items;
  final List<String> requiredPermissions;

  const NavSection({
    this.title,
    required this.items,
    this.requiredPermissions = const [],
  });

  String? getLocalizedTitle(BuildContext context) {
    if (title == null) return null;
    final l = context.l10n;
    switch (title) {
      case 'OVERVIEW':
        return l.navOverviewLabel;
      case 'BANKING & TREASURY':
        return l.navBankingTreasuryLabel;
      case 'FINANCIAL REPORTS':
        return l.navFinancialReportsLabel;
      case 'CRM & PIPELINE':
        return l.navCrmPipelineLabel;
      case 'SALES & ACCOUNTS RECEIVABLE':
        return l.navSalesArLabel;
      case 'PURCHASES & ACCOUNTS PAYABLE':
        return l.navPurchasesApLabel;
      case 'INVENTORY & STOCK':
        return l.navInventoryStockLabel;
      case 'EXPENSES & APPROVALS':
        return l.navExpensesApprovalsLabel;
      case 'GENERAL LEDGER':
        return l.navGeneralLedgerLabel;
      case 'ADMINISTRATION':
        return l.navAdministrationLabel;
      default:
        return title;
    }
  }
}

class NavSubItem {
  final String id;
  final String label;
  final String route;
  final IconData? icon;
  final List<String> requiredPermissions;

  const NavSubItem({
    required this.id,
    required this.label,
    required this.route,
    this.icon,
    this.requiredPermissions = const [],
  });

  String getLocalizedLabel(BuildContext context) {
    final l = context.l10n;
    switch (id) {
      case 'dashboard':
        return l.navExecutiveDashboardLabel;
      case 'banking_reconciliation':
        return l.bankReconciliation;
      case 'reports_pnl':
        return l.navProfitLossLabel;
      case 'reports_bs':
        return l.balanceSheet;
      case 'reports_vat':
        return l.navVatReturnLabel;
      case 'reports_stock':
        return l.navStockValuationLabel;
      case 'crm_pipeline':
        return l.navSalesPipelineLabel;
      case 'crm_leads':
        return l.navLeadsManagementLabel;
      case 'crm_new_quote':
        return l.newQuotationLabel;
      case 'sales_invoices':
        return l.salesInvoicesTitle;
      case 'sales_new_invoice':
        return l.newTaxInvoice;
      case 'sales_receipts':
        return l.customerReceipts;
      case 'sales_delivery_notes':
        return l.deliveryNotesTitle;
      case 'sales_customers':
        return l.navCustomerAccountsLabel;
      case 'purchases_bills':
        return l.vendorBills;
      case 'purchases_new_bill':
        return l.navNewVendorBillLabel;
      case 'purchases_payments':
        return l.vendorPayments;
      case 'purchases_vendors':
        return l.navVendorAccountsLabel;
      case 'inventory_items':
        return l.navStockOverviewLabel;
      case 'inventory_adjustments':
        return l.stockAdjustment;
      case 'inventory_transfers':
        return l.stockTransfer;
      case 'expenses_list':
        return l.navExpensesApprovalsLabel;
      case 'expenses_approvals':
        return l.navApprovalQueueLabel;
      case 'expenses_new':
        return l.newExpenseClaim;
      case 'gl_coa':
        return l.chartOfAccounts;
      case 'gl_journals':
        return l.journalEntries;
      case 'gl_new_journal':
        return l.newJournalEntry;
      case 'gl_ledger':
        return l.navLedgerEnquiryLabel;
      case 'admin_company':
        return l.companyProfile;
      case 'admin_users':
        return l.navUsersAccessLabel;
      case 'admin_roles':
        return l.navRolesPermissionsLabel;
      case 'admin_fiscal':
        return l.navFiscalYearsPeriodsLabel;
      case 'admin_coa':
        return l.chartOfAccounts;
      case 'admin_setup':
        return l.navMasterSetupLabel;
      default:
        return label;
    }
  }
}

/// Checks if a given [NavSubItem] matches the current GoRouter location.
bool isNavItemActive(NavSubItem item, String currentRoute) {
  switch (item.id) {
    case 'dashboard':
      return currentRoute == '/dashboard' || currentRoute == '/';
    case 'banking_reconciliation':
      return currentRoute.startsWith('/banking');
    case 'reports_pnl':
      return currentRoute == '/reports/profit-loss' ||
          currentRoute == '/reports/pnl' ||
          currentRoute == '/reports';
    case 'reports_bs':
      return currentRoute == '/reports/balance-sheet';
    case 'reports_vat':
      return currentRoute == '/reports/vat-return';
    case 'reports_stock':
      return currentRoute == '/reports/stock-valuation';
    case 'crm_pipeline':
      return currentRoute == '/crm/pipeline' ||
          currentRoute.startsWith('/crm/opportunities');
    case 'crm_leads':
      return currentRoute == '/crm/leads';
    case 'crm_new_quote':
      return currentRoute == '/crm/quotations/new' ||
          currentRoute == '/crm/quotations';
    case 'sales_invoices':
      return currentRoute == '/sales/invoices' || currentRoute == '/sales';
    case 'sales_new_invoice':
      return currentRoute == '/sales/invoices/new';
    case 'sales_receipts':
      return currentRoute.startsWith('/sales/receipts');
    case 'sales_customers':
      return currentRoute == '/sales/customers';
    case 'purchases_bills':
      return currentRoute == '/purchases' || currentRoute == '/purchases/bills';
    case 'purchases_new_bill':
      return currentRoute == '/purchases/bills/new';
    case 'purchases_payments':
      return currentRoute.startsWith('/purchases/payments');
    case 'purchases_vendors':
      return currentRoute == '/purchases/vendors';
    case 'inventory_items':
      return currentRoute == '/inventory' || currentRoute == '/inventory/items';
    case 'inventory_adjustments':
      return currentRoute.startsWith('/inventory/adjustments');
    case 'inventory_transfers':
      return currentRoute.startsWith('/inventory/transfers');
    case 'expenses_list':
      return currentRoute == '/expenses';
    case 'expenses_approvals':
      return currentRoute == '/expenses/approvals';
    case 'expenses_new':
      return currentRoute == '/expenses/new';
    case 'gl_coa':
      return currentRoute == '/accounting' ||
          currentRoute == '/accounting/accounts';
    case 'gl_journals':
      return currentRoute == '/accounting/journals' ||
          (currentRoute.startsWith('/accounting/journals/') &&
              currentRoute != '/accounting/journals/new');
    case 'gl_new_journal':
      return currentRoute == '/accounting/journals/new';
    case 'gl_ledger':
      return currentRoute == '/accounting/ledger';
    case 'admin_company':
      return currentRoute == '/settings/company' ||
          currentRoute == '/settings';
    case 'admin_users':
      return currentRoute == '/settings/users';
    case 'admin_roles':
      return currentRoute == '/settings/roles';
    case 'admin_fiscal':
      return currentRoute == '/settings/fiscal-years';
    case 'admin_coa':
      return currentRoute == '/settings/accounts';
    case 'admin_setup':
      return currentRoute == '/settings/setup';
    default:
      return currentRoute == item.route;
  }
}

class Sidebar extends StatelessWidget {
  final bool isCollapsed;
  final VoidCallback onToggleCollapse;

  const Sidebar({
    super.key,
    required this.isCollapsed,
    required this.onToggleCollapse,
  });

  static const List<NavSection> sections = [
    NavSection(
      title: 'OVERVIEW',
      requiredPermissions: [],
      items: [
        NavSubItem(
          id: 'dashboard',
          label: 'Executive Dashboard',
          route: '/dashboard',
          icon: Icons.dashboard_outlined,
          requiredPermissions: [],
        ),
      ],
    ),
    NavSection(
      title: 'BANKING & TREASURY',
      requiredPermissions: ['BANK_RECONCILE'],
      items: [
        NavSubItem(
          id: 'banking_reconciliation',
          label: 'Bank Reconciliation',
          route: '/banking/reconciliation',
          icon: Icons.account_balance_outlined,
          requiredPermissions: ['BANK_RECONCILE'],
        ),
      ],
    ),
    NavSection(
      title: 'FINANCIAL REPORTS',
      requiredPermissions: ['REPORT_VIEW', 'LEDGER_VIEW'],
      items: [
        NavSubItem(
          id: 'reports_pnl',
          label: 'Profit & Loss',
          route: '/reports/profit-loss',
          icon: Icons.trending_up_rounded,
          requiredPermissions: ['REPORT_VIEW', 'LEDGER_VIEW'],
        ),
        NavSubItem(
          id: 'reports_bs',
          label: 'Balance Sheet',
          route: '/reports/balance-sheet',
          icon: Icons.balance_outlined,
          requiredPermissions: ['REPORT_VIEW', 'LEDGER_VIEW'],
        ),
        NavSubItem(
          id: 'reports_vat',
          label: 'VAT 201 Return',
          route: '/reports/vat-return',
          icon: Icons.receipt_long_outlined,
          requiredPermissions: ['REPORT_VIEW', 'LEDGER_VIEW'],
        ),
        NavSubItem(
          id: 'reports_stock',
          label: 'Stock Valuation',
          route: '/reports/stock-valuation',
          icon: Icons.inventory_2_outlined,
          requiredPermissions: ['REPORT_VIEW', 'LEDGER_VIEW'],
        ),
      ],
    ),
    NavSection(
      title: 'CRM & PIPELINE',
      requiredPermissions: [
        'OPPORTUNITY_VIEW',
        'LEAD_VIEW',
        'QUOTATION_VIEW',
        'CRM_VIEW_ALL',
      ],
      items: [
        NavSubItem(
          id: 'crm_pipeline',
          label: 'Sales Pipeline',
          route: '/crm/pipeline',
          icon: Icons.view_kanban_outlined,
          requiredPermissions: ['OPPORTUNITY_VIEW', 'CRM_VIEW_ALL'],
        ),
        NavSubItem(
          id: 'crm_leads',
          label: 'Leads Management',
          route: '/crm/leads',
          icon: Icons.track_changes_outlined,
          requiredPermissions: ['LEAD_VIEW', 'CRM_VIEW_ALL'],
        ),
        NavSubItem(
          id: 'crm_new_quote',
          label: 'New Quotation',
          route: '/crm/quotations/new',
          icon: Icons.note_add_outlined,
          requiredPermissions: [
            'QUOTATION_CREATE',
            'QUOTATION_VIEW',
            'CRM_VIEW_ALL',
          ],
        ),
      ],
    ),
    NavSection(
      title: 'SALES & ACCOUNTS RECEIVABLE',
      requiredPermissions: [
        'INVOICE_VIEW',
        'INVOICE_CREATE',
        'RECEIPT_VIEW',
        'CUSTOMER_VIEW',
      ],
      items: [
        NavSubItem(
          id: 'sales_invoices',
          label: 'Sales Invoices',
          route: '/sales/invoices',
          icon: Icons.receipt_outlined,
          requiredPermissions: ['INVOICE_VIEW'],
        ),
        NavSubItem(
          id: 'sales_new_invoice',
          label: 'New Tax Invoice',
          route: '/sales/invoices/new',
          icon: Icons.add_circle_outline_rounded,
          requiredPermissions: ['INVOICE_CREATE'],
        ),
        NavSubItem(
          id: 'sales_receipts',
          label: 'Customer Receipts',
          route: '/sales/receipts/new',
          icon: Icons.credit_card_outlined,
          requiredPermissions: ['RECEIPT_CREATE', 'RECEIPT_VIEW'],
        ),
        NavSubItem(
          id: 'sales_delivery_notes',
          label: 'Delivery Notes',
          route: '/sales/delivery-notes',
          icon: Icons.local_shipping_outlined,
          requiredPermissions: ['INVOICE_VIEW'],
        ),
        NavSubItem(
          id: 'sales_customers',
          label: 'Customer Accounts',
          route: '/sales/customers',
          icon: Icons.people_outline_rounded,
          requiredPermissions: ['CUSTOMER_VIEW'],
        ),
      ],
    ),
    NavSection(
      title: 'PURCHASES & ACCOUNTS PAYABLE',
      requiredPermissions: [
        'BILL_VIEW',
        'BILL_CREATE',
        'PAYMENT_VIEW',
        'VENDOR_VIEW',
      ],
      items: [
        NavSubItem(
          id: 'purchases_bills',
          label: 'Vendor Bills',
          route: '/purchases/bills',
          icon: Icons.move_to_inbox_outlined,
          requiredPermissions: ['BILL_VIEW'],
        ),
        NavSubItem(
          id: 'purchases_new_bill',
          label: 'New Vendor Bill',
          route: '/purchases/bills/new',
          icon: Icons.add_circle_outline_rounded,
          requiredPermissions: ['BILL_CREATE'],
        ),
        NavSubItem(
          id: 'purchases_payments',
          label: 'Vendor Payments',
          route: '/purchases/payments/new',
          icon: Icons.payments_outlined,
          requiredPermissions: ['PAYMENT_CREATE', 'PAYMENT_VIEW'],
        ),
        NavSubItem(
          id: 'purchases_vendors',
          label: 'Vendor Accounts',
          route: '/purchases/vendors',
          icon: Icons.business_outlined,
          requiredPermissions: ['VENDOR_VIEW'],
        ),
      ],
    ),
    NavSection(
      title: 'INVENTORY & STOCK',
      requiredPermissions: ['ITEM_VIEW', 'STOCK_ADJUST', 'STOCK_TRANSFER'],
      items: [
        NavSubItem(
          id: 'inventory_items',
          label: 'Stock Overview',
          route: '/inventory/items',
          icon: Icons.inventory_2_outlined,
          requiredPermissions: ['ITEM_VIEW'],
        ),
        NavSubItem(
          id: 'inventory_adjustments',
          label: 'Stock Adjustment',
          route: '/inventory/adjustments/new',
          icon: Icons.balance_outlined,
          requiredPermissions: ['STOCK_ADJUST'],
        ),
        NavSubItem(
          id: 'inventory_transfers',
          label: 'Stock Transfer',
          route: '/inventory/transfers/new',
          icon: Icons.swap_horiz_rounded,
          requiredPermissions: ['STOCK_TRANSFER'],
        ),
      ],
    ),
    NavSection(
      title: 'EXPENSES & APPROVALS',
      requiredPermissions: [
        'EXPENSE_VIEW',
        'EXPENSE_CREATE',
        'EXPENSE_APPROVE',
        'EXPENSE_REIMBURSE',
      ],
      items: [
        NavSubItem(
          id: 'expenses_list',
          label: 'Expenses & Approvals',
          route: '/expenses',
          icon: Icons.receipt_long_outlined,
          requiredPermissions: [],
        ),
        NavSubItem(
          id: 'expenses_approvals',
          label: 'Approval Queue',
          route: '/expenses/approvals',
          icon: Icons.check_circle_outline_rounded,
          requiredPermissions: ['EXPENSE_APPROVE'],
        ),
        NavSubItem(
          id: 'expenses_new',
          label: 'New Expense Claim',
          route: '/expenses/new',
          icon: Icons.add_circle_outline_rounded,
          requiredPermissions: ['EXPENSE_CREATE'],
        ),
      ],
    ),
    NavSection(
      title: 'GENERAL LEDGER',
      requiredPermissions: [
        'JOURNAL_VIEW',
        'JOURNAL_CREATE',
        'LEDGER_VIEW',
        'ACCOUNT_VIEW',
      ],
      items: [
        NavSubItem(
          id: 'gl_coa',
          label: 'Chart of Accounts',
          route: '/accounting/accounts',
          icon: Icons.account_tree_outlined,
          requiredPermissions: ['ACCOUNT_VIEW'],
        ),
        NavSubItem(
          id: 'gl_journals',
          label: 'Journal Entries',
          route: '/accounting/journals',
          icon: Icons.menu_book_outlined,
          requiredPermissions: ['JOURNAL_VIEW'],
        ),
        NavSubItem(
          id: 'gl_new_journal',
          label: 'New Journal Entry',
          route: '/accounting/journals/new',
          icon: Icons.edit_note_rounded,
          requiredPermissions: ['JOURNAL_CREATE'],
        ),
        NavSubItem(
          id: 'gl_ledger',
          label: 'General Ledger Enquiry',
          route: '/accounting/ledger',
          icon: Icons.query_stats_rounded,
          requiredPermissions: ['LEDGER_VIEW'],
        ),
      ],
    ),
    NavSection(
      title: 'ADMINISTRATION',
      requiredPermissions: [
        'COMPANY_VIEW',
        'SETTINGS_VIEW',
        'SETTINGS_EDIT',
        'USER_VIEW',
        'ROLE_VIEW',
        'ACCOUNT_VIEW',
      ],
      items: [
        NavSubItem(
          id: 'admin_company',
          label: 'Company Profile',
          route: '/settings/company',
          icon: Icons.account_balance_outlined,
          requiredPermissions: ['COMPANY_VIEW', 'SETTINGS_EDIT'],
        ),
        NavSubItem(
          id: 'admin_users',
          label: 'Users & Access',
          route: '/settings/users',
          icon: Icons.person_outline_rounded,
          requiredPermissions: ['USER_VIEW', 'SETTINGS_EDIT'],
        ),
        NavSubItem(
          id: 'admin_roles',
          label: 'Roles & Permissions',
          route: '/settings/roles',
          icon: Icons.vpn_key_outlined,
          requiredPermissions: ['ROLE_VIEW', 'SETTINGS_EDIT'],
        ),
        NavSubItem(
          id: 'admin_fiscal',
          label: 'Fiscal Years & Periods',
          route: '/settings/fiscal-years',
          icon: Icons.calendar_today_outlined,
          requiredPermissions: ['SETTINGS_VIEW', 'SETTINGS_EDIT', 'ACCOUNT_VIEW'],
        ),
        NavSubItem(
          id: 'admin_coa',
          label: 'Chart of Accounts',
          route: '/settings/accounts',
          icon: Icons.account_tree_outlined,
          requiredPermissions: ['ACCOUNT_VIEW', 'SETTINGS_EDIT'],
        ),
        NavSubItem(
          id: 'admin_setup',
          label: 'Banks, Tax & Master Setup',
          route: '/settings/setup',
          icon: Icons.settings_outlined,
          requiredPermissions: ['SETTINGS_EDIT', 'COMPANY_VIEW'],
        ),
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    String currentRoute = '/';
    try {
      currentRoute = GoRouterState.of(context).uri.path;
    } catch (_) {
      currentRoute = '/';
    }
    final width = isCollapsed ? 72.0 : 224.0;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.fastOutSlowIn,
      width: width,
      decoration: const BoxDecoration(
        color: AppColors.sidebarBackground,
        border: BorderDirectional(
          end: BorderSide(color: AppColors.sidebarDivider, width: 1),
        ),
      ),
      child: Column(
        children: [
          _buildHeader(context),
          Expanded(
            child: ListView(
              padding: const EdgeInsetsDirectional.symmetric(vertical: 8),
              children: [
                for (final section in sections)
                  HasPermission.any(
                    permissions: section.requiredPermissions,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (section.title != null && !isCollapsed)
                          Padding(
                            padding: const EdgeInsetsDirectional.fromSTEB(
                              16,
                              14,
                              16,
                              5,
                            ),
                            child: Text(
                              (section.getLocalizedTitle(context) ??
                                      section.title!)
                                  .toUpperCase(),
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.sidebarGroupLabel,
                                letterSpacing: 0.9,
                              ),
                            ),
                          ),
                        for (final item in section.items)
                          HasPermission.any(
                            permissions: item.requiredPermissions,
                            child: _buildNavItem(
                              context,
                              item,
                              currentRoute,
                              section.title != null,
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          _buildFooter(context),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      height: 56,
      padding: EdgeInsetsDirectional.symmetric(
        horizontal: isCollapsed ? 12 : 14,
      ),
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: AppColors.sidebarDivider, width: 1),
        ),
      ),
      child: Row(
        mainAxisAlignment: isCollapsed
            ? MainAxisAlignment.center
            : MainAxisAlignment.spaceBetween,
        children: [
          if (!isCollapsed) ...[
            Flexible(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    margin: const EdgeInsetsDirectional.only(end: 10),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF2563EB), Color(0xFF38BDF8)],
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Center(
                      child: Text(
                        'FL',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                  ),
                  Flexible(
                    child: Text(
                      context.l10n.appTitle,
                      style: const TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        letterSpacing: -0.3,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E293B),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      context.l10n.erpVersionTag,
                      style: const TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF94A3B8),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: onToggleCollapse,
              tooltip: context.l10n.collapseSidebar,
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              icon: const Icon(
                Icons.menu_open_rounded,
                color: AppColors.sidebarText,
                size: 19,
              ),
            ),
          ] else ...[
            InkWell(
              onTap: onToggleCollapse,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryLight.withValues(alpha: 0.3),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Center(
                  child: Text(
                    'F',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 17,
                      letterSpacing: -0.5,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildNavItem(
    BuildContext context,
    NavSubItem item,
    String currentRoute,
    bool isSubItem,
  ) {
    final isSelected = isNavItemActive(item, currentRoute);
    final displayLabel = item.getLocalizedLabel(context);
    final isDashboard = item.id == 'dashboard';

    return Container(
      margin: EdgeInsetsDirectional.symmetric(
        horizontal: isCollapsed ? 8 : (isDashboard ? 10 : 12),
        vertical: 1.5,
      ),
      child: Tooltip(
        message: isCollapsed ? displayLabel : '',
        waitDuration: const Duration(milliseconds: 300),
        child: InkWell(
          onTap: () {
            if (Scaffold.maybeOf(context)?.isDrawerOpen ?? false) {
              Navigator.of(context).pop();
            }
            if (currentRoute != item.route) {
              context.go(item.route);
            }
          },
          hoverColor: AppColors.sidebarHover,
          splashColor: AppColors.sidebarActive,
          borderRadius: BorderRadius.circular(6),
          child: Container(
            padding: EdgeInsetsDirectional.symmetric(
              horizontal: isCollapsed ? 0 : 12,
              vertical: isSubItem ? 6.5 : 8,
            ),
            decoration: BoxDecoration(
              color: isSelected ? const Color(0xFF2563EB) : Colors.transparent,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              mainAxisAlignment: isCollapsed
                  ? MainAxisAlignment.center
                  : MainAxisAlignment.start,
              children: [
                if (item.icon != null) ...[
                  Icon(
                    item.icon,
                    size: 16,
                    color: isSelected ? Colors.white : AppColors.sidebarText,
                  ),
                  if (!isCollapsed) const SizedBox(width: 10),
                ],
                if (!isCollapsed)
                  Expanded(
                    child: Text(
                      displayLabel,
                      style: TextStyle(
                        fontSize: isSubItem ? 12 : 13,
                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                        color: isSelected ? Colors.white : AppColors.sidebarText,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFooter(BuildContext context) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    if (isCollapsed) {
      return Padding(
        padding: const EdgeInsetsDirectional.symmetric(vertical: 8),
        child: IconButton(
          onPressed: onToggleCollapse,
          tooltip: context.l10n.expandSidebar,
          visualDensity: VisualDensity.compact,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          icon: Icon(
            isRtl ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
            color: AppColors.sidebarText,
            size: 20,
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 14, vertical: 10),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.sidebarDivider, width: 1)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          LanguageSwitcher.drawerToggle(),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  context.l10n.finLedgerVersion,
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.sidebarGroupLabel,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(
                onPressed: onToggleCollapse,
                tooltip: context.l10n.collapseSidebar,
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                icon: Icon(
                  isRtl ? Icons.chevron_right_rounded : Icons.chevron_left_rounded,
                  color: AppColors.sidebarText,
                  size: 18,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Mobile-First Material 3 [NavigationDrawer] housing all ERP modules,
/// secondary workflows, Settings, Language Switcher, and Sign Out.
class AppNavigationDrawer extends ConsumerWidget {
  const AppNavigationDrawer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    String currentRoute = '/';
    try {
      currentRoute = GoRouterState.of(context).uri.path;
    } catch (_) {
      currentRoute = '/';
    }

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

    final granted = ref.watch(permissionsProvider);
    final effectivePerms = (tokenService?.currentUser != null)
        ? tokenService!.permissionSet
        : granted;

    bool hasAny(List<String> req) =>
        req.isEmpty || req.any(effectivePerms.contains);

    final user = tokenService?.currentUser;
    final company = user?.company;
    final l = context.l10n;

    // Build flat ordered destination list aligned with NavigationDrawer indices
    final visibleDestinations = <NavSubItem>[];
    final drawerChildren = <Widget>[
      // Dark navy Brand & User Summary Header
      Container(
        margin: const EdgeInsetsDirectional.fromSTEB(12, 8, 12, 10),
        padding: const EdgeInsetsDirectional.all(14),
        decoration: BoxDecoration(
          color: AppColors.sidebarBackground,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Center(
                child: Text(
                  'F',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    company?.name ?? l.appTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    user != null
                        ? '${user.fullName} • ${user.role}'
                        : l.tagline,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.sidebarText,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ];

    int? selectedIndex;
    int runningIndex = 0;

    for (final section in Sidebar.sections) {
      if (!hasAny(section.requiredPermissions)) continue;

      final visibleItems = section.items
          .where((item) => hasAny(item.requiredPermissions))
          .toList();

      if (visibleItems.isEmpty) continue;

      final sectionTitle = section.getLocalizedTitle(context);
      if (sectionTitle != null) {
        drawerChildren.add(
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(24, 12, 20, 6),
            child: Text(
              sectionTitle.toUpperCase(),
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.textMuted,
                letterSpacing: 0.7,
              ),
            ),
          ),
        );
      } else {
        drawerChildren.add(const Divider(indent: 20, endIndent: 20));
      }

      for (final item in visibleItems) {
        if (isNavItemActive(item, currentRoute)) {
          selectedIndex = runningIndex;
        }
        visibleDestinations.add(item);
        drawerChildren.add(
          NavigationDrawerDestination(
            icon: Icon(item.icon ?? Icons.circle_outlined, size: 20),
            selectedIcon: Icon(
              item.icon ?? Icons.circle,
              size: 20,
              color: AppColors.primary,
            ),
            label: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 196),
              child: Text(
                item.getLocalizedLabel(context),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        );
        runningIndex++;
      }
    }

    // Language Switcher Section + Sign Out Footer inside Drawer
    drawerChildren.addAll([
      const SizedBox(height: 8),
      const Divider(indent: 20, endIndent: 20),
      Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(20, 10, 20, 6),
        child: Text(
          l.languageLabel,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: AppColors.textMuted,
            letterSpacing: 0.7,
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsetsDirectional.symmetric(horizontal: 16, vertical: 4),
        child: LanguageSwitcher.drawerToggle(),
      ),
      const SizedBox(height: 8),
      if (tokenService != null && tokenService.isAuthenticated) ...[
        Padding(
          padding: const EdgeInsetsDirectional.symmetric(horizontal: 16),
          child: OutlinedButton.icon(
            onPressed: () {
              final nav = Navigator.of(context);
              final parentContext = nav.context;
              nav.pop();
              ChangePasswordModal.show(parentContext);
            },
            icon: const Icon(
              Icons.key_rounded,
              size: 17,
              color: AppColors.textPrimary,
            ),
            label: Text(l.changePassword),
          ),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsetsDirectional.symmetric(horizontal: 16),
          child: OutlinedButton.icon(
            onPressed: () async {
              Navigator.of(context).pop();
              await tokenService!.clearTokens();
              if (context.mounted) {
                context.go('/login');
              }
            },
            icon: const Icon(Icons.logout_rounded, size: 17, color: AppColors.error),
            label: Text(
              l.signOut,
              style: const TextStyle(color: AppColors.error),
            ),
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: AppColors.error.withValues(alpha: 0.35)),
            ),
          ),
        ),
      ],
      Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 20, 16),
        child: Text(
          l.finLedgerVersion,
          style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
        ),
      ),
    ]);

    return NavigationDrawer(
      backgroundColor: AppColors.cardBackground,
      surfaceTintColor: Colors.transparent,
      indicatorColor: AppColors.primarySurface,
      selectedIndex: selectedIndex,
      onDestinationSelected: (index) {
        if (index < 0 || index >= visibleDestinations.length) return;
        final target = visibleDestinations[index];
        Navigator.of(context).pop();
        if (currentRoute != target.route) {
          context.go(target.route);
        }
      },
      children: drawerChildren,
    );
  }
}
