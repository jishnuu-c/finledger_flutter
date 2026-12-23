class Endpoints {
  static const String defaultBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://192.168.1.201:8080/api/v1',
    // defaultValue: 'http://192.168.1.142:8080/api/v1',
    // defaultValue: 'http://103.199.210.172:8080/api/v1',
  );

  // Auth
  static const String login = '/auth/login';
  static const String refresh = '/auth/refresh';
  static const String logout = '/auth/logout';
  static const String me = '/auth/me';
  static const String changePassword = '/auth/change-password';

  // Dashboard
  static const String dashboardSummary = '/dashboard/summary';

  // CRM
  static const String leads = '/leads';
  static const String crmStages = '/crm/stages';
  static const String contacts = '/contacts';
  static const String opportunities = '/opportunities';
  static const String opportunityBoard = '/opportunities/board';
  static const String activities = '/activities';
  static const String quotations = '/quotations';

  // Sales
  static const String customers = '/customers';
  static const String invoices = '/invoices';
  static const String receipts = '/receipts';
  static const String deliveryNotes = '/delivery-notes';

  // Purchases
  static const String vendors = '/vendors';
  static const String bills = '/bills';
  static const String payments = '/payments';

  // Inventory
  static const String items = '/items';
  static const String itemCategories = '/item-categories';
  static const String itemStockSummary = '/items/stock-summary';
  static const String warehouses = '/warehouses';
  static const String stockBalances = '/stock-balances';
  static const String stockAdjustments = '/stock-adjustments';
  static const String stockTransfers = '/stock-transfers';

  // Expenses
  static const String expenses = '/expenses';
  static const String expenseApprovals = '/expenses/approvals';
  static const String expenseCategories = '/expense-categories';
  static const String billableExpenses = '/expenses/billable';

  // Accounting
  static const String accounts = '/accounts';
  static const String accountTree = '/accounts/tree';
  static const String costCenters = '/cost-centers';
  static const String journalEntries = '/journal-entries';
  static const String generalLedger = '/reports/general-ledger';

  // Banking
  static const String bankAccounts = '/bank-accounts';
  static const String bankReconciliations = '/bank-reconciliations';
  static const String bankStatements = '/bank-statements';
  static const String bankStatementImport = '/bank-statements/import';
  static const String bankStatementMatch = '/bank-reconciliations/match';
  static const String bankStatementReconcile =
      '/bank-reconciliations/reconcile';

  // Reports
  static const String reports = '/reports';
  static const String reportProfitLoss = '/reports/profit-loss';
  static const String reportBalanceSheet = '/reports/balance-sheet';
  static const String reportTrialBalance = '/reports/trial-balance';
  static const String reportGeneralLedger = '/reports/general-ledger';
  static const String reportArAgeing = '/reports/ar-ageing';
  static const String reportApAgeing = '/reports/ap-ageing';
  static const String reportVatReturn = '/reports/vat-return';

  // Settings
  static const String companies = '/companies';
  static const String companyCurrent = '/companies/current';
  static const String companyCurrentLogo = '/companies/current/logo';
  static const String zatcaStatus = '/zatca/status';
  static const String zatcaOnboard = '/zatca/onboard';
  static const String zatcaRenew = '/zatca/renew';
  static const String users = '/users';
  static const String roles = '/roles';
  static const String rolePermissions = '/roles/permissions';
  static const String taxRates = '/tax-rates';
  static const String fiscalYears = '/fiscal-years';
  static const String fiscalPeriods = '/fiscal-periods';
  static const String currencies = '/currencies';
  static const String exchangeRates = '/currencies/exchange-rates';
  static const String expenseCategoriesAll = '/expense-categories/all';
  static const String attachments = '/attachments';
  static const String numberSeries = '/number-series';
  static const String auditLogs = '/audit-logs';
}
