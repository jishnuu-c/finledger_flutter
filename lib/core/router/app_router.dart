import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../services/token_service.dart';
import 'app_routes.dart';
import '../../shared/widgets/app_shell.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/unauthorized_screen.dart';
import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/crm/presentation/lead_list_screen.dart';
import '../../features/crm/presentation/pipeline_board_screen.dart';
import '../../features/crm/presentation/opportunity_detail_screen.dart';
import '../../features/crm/presentation/quotation_form_screen.dart';
import '../../features/sales/presentation/sales_screen.dart';
import '../../features/sales/presentation/customer_list_screen.dart';
import '../../features/sales/presentation/sales_invoices_list_screen.dart';
import '../../features/sales/presentation/create_tax_invoice_screen.dart';
import '../../features/sales/presentation/record_customer_receipt_screen.dart';
import '../../features/sales/presentation/delivery_note_list_screen.dart';
import '../../features/sales/presentation/delivery_note_form_screen.dart';
import '../../features/purchases/presentation/purchases_screen.dart';
import '../../features/purchases/presentation/bill_list_screen.dart';
import '../../features/purchases/presentation/bill_form_screen.dart';
import '../../features/purchases/presentation/vendor_list_screen.dart';
import '../../features/purchases/presentation/payment_form_screen.dart';
import '../../features/inventory/presentation/item_form_screen.dart';
import '../../features/inventory/presentation/items_and_stock_screen.dart';
import '../../features/inventory/presentation/stock_adjustment_form_screen.dart';
import '../../features/inventory/presentation/stock_transfer_form_screen.dart';
import '../../features/expenses/presentation/expenses_list_screen.dart';
import '../../features/expenses/presentation/new_expense_claim_screen.dart';
import '../../features/accounting/presentation/accounting_screen.dart';
import '../../features/accounting/presentation/chart_of_accounts_screen.dart';
import '../../features/accounting/presentation/journal_entries_list_screen.dart';
import '../../features/accounting/presentation/new_journal_entry_screen.dart';
import '../../features/accounting/presentation/ledger_screen.dart';
import '../../features/banking/presentation/banking_screen.dart';
import '../../features/banking/presentation/bank_reconciliation_screen.dart';
import '../../features/reports/data/services/report_service.dart';
import '../../features/reports/presentation/reports_viewer_screen.dart';
import '../../features/settings/presentation/company_settings_screen.dart';
import '../../features/settings/presentation/fiscal_years_screen.dart';
import '../../features/settings/presentation/master_setup_screen.dart';
import '../../features/settings/presentation/role_management_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/settings/presentation/user_management_screen.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');
final GlobalKey<NavigatorState> _shellNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'shell');

GoRouter createAppRouter(TokenService tokenService) {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: AppRoutes.dashboard,
    refreshListenable: tokenService,
    redirect: (context, state) {
      final isAuth = tokenService.isAuthenticated;
      final isLoggingIn = state.matchedLocation == AppRoutes.login;

      // If not authenticated and not on login page, redirect to login
      if (!isAuth && !isLoggingIn) {
        return AppRoutes.login;
      }

      // If already authenticated and trying to access login, redirect to dashboard
      if (isAuth && isLoggingIn) {
        return AppRoutes.dashboard;
      }

      // Permission Guard matching Angular auth.guard.ts when user profile & permissions are loaded
      final location = state.matchedLocation;
      if (isAuth &&
          tokenService.currentUser != null &&
          location != AppRoutes.dashboard &&
          location != AppRoutes.unauthorized) {
        final required = _requiredPermissionsForRoute(location);
        if (required.isNotEmpty && !tokenService.hasAnyPermission(required)) {
          return AppRoutes.unauthorized;
        }
      }

      return null;
    },
    routes: [
      // Public Auth Route (Outside Shell)
      GoRoute(
        path: AppRoutes.login,
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),

      // Protected Shell Routes (Inside FinLedger Application Shell)
      ShellRoute(
        navigatorKey: _shellNavigatorKey,
        builder: (context, state, child) => AppShell(child: child),
        routes: [
          GoRoute(
            path: AppRoutes.unauthorized,
            name: 'unauthorized',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: UnauthorizedScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.dashboard,
            name: 'dashboard',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: DashboardScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.crm,
            redirect: (context, state) => AppRoutes.crmPipeline,
          ),
          GoRoute(
            path: AppRoutes.crmPipeline,
            name: 'crmPipeline',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: PipelineBoardScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.crmLeads,
            name: 'crmLeads',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: LeadListScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.crmQuotations,
            name: 'crmQuotations',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: QuotationFormScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.crmQuotationsNew,
            name: 'crmQuotationsNew',
            pageBuilder: (context, state) {
              final oppId = int.tryParse(
                state.uri.queryParameters['opportunityId'] ?? '',
              );
              final custId = int.tryParse(
                state.uri.queryParameters['customerId'] ?? '',
              );
              final leadId = int.tryParse(
                state.uri.queryParameters['leadId'] ?? '',
              );
              return NoTransitionPage(
                child: QuotationFormScreen(
                  initialOpportunityId: oppId,
                  initialCustomerId: custId,
                  initialLeadId: leadId,
                ),
              );
            },
          ),
          GoRoute(
            path: AppRoutes.crmQuotationDetail,
            name: 'crmQuotationDetail',
            pageBuilder: (context, state) {
              final id = int.tryParse(state.pathParameters['id'] ?? '');
              return NoTransitionPage(
                child: QuotationFormScreen(quotationId: id),
              );
            },
          ),
          GoRoute(
            path: AppRoutes.crmOpportunityDetail,
            name: 'crmOpportunityDetail',
            pageBuilder: (context, state) {
              final idStr = state.pathParameters['id'] ?? '1';
              final id = int.tryParse(idStr) ?? 1;
              return NoTransitionPage(
                child: OpportunityDetailScreen(opportunityId: id),
              );
            },
          ),
          GoRoute(
            path: AppRoutes.sales,
            name: 'sales',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: SalesScreen(initialTab: 'invoices'),
            ),
          ),
          GoRoute(
            path: AppRoutes.salesCustomers,
            name: 'salesCustomers',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: CustomerListScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.salesInvoices,
            name: 'salesInvoices',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: SalesInvoicesListScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.salesInvoicesNew,
            name: 'createTaxInvoice',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: CreateTaxInvoiceScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.salesReceiptsNew,
            name: 'recordCustomerReceipt',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: RecordCustomerReceiptScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.salesDeliveryNotes,
            name: 'deliveryNotes',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: DeliveryNoteListScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.salesDeliveryNoteDetail,
            name: 'deliveryNoteDetail',
            pageBuilder: (context, state) {
              final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
              return NoTransitionPage(
                child: DeliveryNoteFormScreen(deliveryNoteId: id),
              );
            },
          ),
          GoRoute(
            path: AppRoutes.purchases,
            name: 'purchases',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: PurchasesScreen(initialTab: 'bills'),
            ),
          ),
          GoRoute(
            path: AppRoutes.purchasesBills,
            name: 'purchasesBills',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: BillListScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.purchasesBillsNew,
            name: 'purchasesBillsNew',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: BillFormScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.purchasesVendors,
            name: 'purchasesVendors',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: VendorListScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.purchasesPaymentsNew,
            name: 'purchasesPayments',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: PaymentFormScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.inventory,
            redirect: (context, state) => AppRoutes.inventoryItems,
          ),
          GoRoute(
            path: AppRoutes.inventoryItems,
            name: 'inventoryItems',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: ItemsAndStockScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.inventoryItemsNew,
            name: 'inventoryItemsNew',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: ItemFormScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.inventoryItemDetail,
            name: 'inventoryItemDetail',
            pageBuilder: (context, state) {
              final id = int.tryParse(state.pathParameters['id'] ?? '');
              return NoTransitionPage(
                child: ItemFormScreen(itemId: id),
              );
            },
          ),
          GoRoute(
            path: AppRoutes.inventoryAdjustmentsNew,
            name: 'newStockAdjustment',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: StockAdjustmentFormScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.inventoryTransfersNew,
            name: 'newStockTransfer',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: StockTransferFormScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.expenses,
            name: 'expenses',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: ExpensesListScreen(initialTab: 'all'),
            ),
          ),
          GoRoute(
            path: AppRoutes.expensesApprovals,
            name: 'expensesApprovals',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: ExpensesListScreen(initialTab: 'approvals'),
            ),
          ),
          GoRoute(
            path: AppRoutes.expensesNew,
            name: 'newExpenseClaim',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: NewExpenseClaimScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.accounting,
            name: 'accounting',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: AccountingScreen(initialTab: 'journals'),
            ),
          ),
          GoRoute(
            path: AppRoutes.accountingAccounts,
            name: 'chartOfAccounts',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: ChartOfAccountsScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.accountingJournals,
            name: 'journalEntries',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: JournalEntriesListScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.accountingJournalsNew,
            name: 'newJournalEntry',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: NewJournalEntryScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.accountingJournalsEdit,
            name: 'editJournalEntry',
            pageBuilder: (context, state) {
              final idStr = state.pathParameters['id'] ?? '';
              final id = int.tryParse(idStr);
              return NoTransitionPage(
                child: NewJournalEntryScreen(journalId: id),
              );
            },
          ),
          GoRoute(
            path: AppRoutes.accountingLedger,
            name: 'accountingLedger',
            pageBuilder: (context, state) {
              final accStr = state.uri.queryParameters['accountId'] ?? '';
              final accId = int.tryParse(accStr);
              final from = state.uri.queryParameters['from'];
              final to = state.uri.queryParameters['to'];
              return NoTransitionPage(
                child: LedgerScreen(
                  initialAccountId: accId,
                  initialFromDate: from,
                  initialToDate: to,
                ),
              );
            },
          ),
          GoRoute(
            path: AppRoutes.banking,
            name: 'banking',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: BankingScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.bankingAccounts,
            name: 'bankingAccounts',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: BankingScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.bankingReconciliation,
            name: 'bankReconciliation',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: BankReconciliationScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.reports,
            name: 'reports',
            pageBuilder: (context, state) => const NoTransitionPage(
              key: ValueKey('reports_page_pnl'),
              child: ReportsViewerScreen(
                key: ValueKey('reports_screen_pnl'),
                initialReportType: 'pnl',
              ),
            ),
          ),
          GoRoute(
            path: AppRoutes.reportsType,
            name: 'reportsViewer',
            pageBuilder: (context, state) {
              final type = state.pathParameters['type'] ?? 'pnl';
              final normalized = ReportService.normalizeCode(type);
              return NoTransitionPage(
                key: ValueKey('reports_page_$normalized'),
                child: ReportsViewerScreen(
                  key: ValueKey('reports_screen_$normalized'),
                  initialReportType: type,
                ),
              );
            },
          ),
          GoRoute(
            path: AppRoutes.settings,
            name: 'settings',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: SettingsScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.settingsCompany,
            name: 'settingsCompany',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: CompanySettingsScreen(initialTab: 'profile'),
            ),
          ),
          GoRoute(
            path: AppRoutes.settingsUsers,
            name: 'settingsUsers',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: UserManagementScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.settingsRoles,
            name: 'settingsRoles',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: RoleManagementScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.settingsFiscalYears,
            name: 'settingsFiscalYears',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: FiscalYearsScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.settingsAccounts,
            name: 'settingsAccounts',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: ChartOfAccountsScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.settingsSetup,
            name: 'settingsSetup',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: MasterSetupScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.settingsTab,
            name: 'settingsTab',
            pageBuilder: (context, state) {
              final tab = state.pathParameters['tab'] ?? 'profile';
              return NoTransitionPage(
                child: CompanySettingsScreen(initialTab: tab),
              );
            },
          ),
        ],
      ),
    ],
  );
}

List<String> _requiredPermissionsForRoute(String location) {
  if (location.startsWith('/crm')) {
    return const ['LEAD_VIEW', 'OPPORTUNITY_VIEW', 'QUOTATION_VIEW', 'CRM_VIEW_ALL'];
  }
  if (location.startsWith('/sales')) {
    return const [
      'INVOICE_VIEW',
      'INVOICE_CREATE',
      'RECEIPT_VIEW',
      'RECEIPT_CREATE',
      'CUSTOMER_VIEW',
      'CUSTOMER_CREATE',
    ];
  }
  if (location.startsWith('/purchases')) {
    return const [
      'BILL_VIEW',
      'BILL_CREATE',
      'PAYMENT_VIEW',
      'PAYMENT_CREATE',
      'VENDOR_VIEW',
      'VENDOR_CREATE',
    ];
  }
  if (location.startsWith('/inventory')) {
    return const ['ITEM_VIEW', 'STOCK_ADJUST', 'STOCK_TRANSFER'];
  }
  if (location.startsWith('/expenses')) {
    return const ['EXPENSE_VIEW', 'EXPENSE_CREATE', 'EXPENSE_APPROVE', 'EXPENSE_REIMBURSE'];
  }
  if (location.startsWith('/accounting')) {
    return const ['JOURNAL_VIEW', 'JOURNAL_CREATE', 'LEDGER_VIEW', 'ACCOUNT_VIEW'];
  }
  if (location.startsWith('/banking')) {
    return const ['BANK_RECONCILE', 'ACCOUNT_VIEW'];
  }
  if (location.startsWith('/reports')) {
    return const ['REPORT_VIEW', 'LEDGER_VIEW'];
  }
  if (location.startsWith('/settings')) {
    return const [
      'COMPANY_VIEW',
      'COMPANY_EDIT',
      'SETTINGS_VIEW',
      'SETTINGS_EDIT',
      'USER_VIEW',
      'ROLE_VIEW',
      'ACCOUNT_VIEW',
    ];
  }
  return const [];
}
