import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';
import 'app_localizations_hi.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
    Locale('hi'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'FinLedger'**
  String get appTitle;

  /// No description provided for @tagline.
  ///
  /// In en, this message translates to:
  /// **'Double-Entry Accounting & ERP'**
  String get tagline;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @saveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save Changes'**
  String get saveChanges;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @create.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get create;

  /// No description provided for @apply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get apply;

  /// No description provided for @filter.
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get filter;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @searchPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Search by code, customer, reference...'**
  String get searchPlaceholder;

  /// No description provided for @status.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get status;

  /// No description provided for @action.
  ///
  /// In en, this message translates to:
  /// **'Action'**
  String get action;

  /// No description provided for @actions.
  ///
  /// In en, this message translates to:
  /// **'Actions'**
  String get actions;

  /// No description provided for @export.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get export;

  /// No description provided for @exportPdf.
  ///
  /// In en, this message translates to:
  /// **'Export PDF'**
  String get exportPdf;

  /// No description provided for @exportCsv.
  ///
  /// In en, this message translates to:
  /// **'Export CSV'**
  String get exportCsv;

  /// No description provided for @print.
  ///
  /// In en, this message translates to:
  /// **'Print'**
  String get print;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get loading;

  /// No description provided for @noData.
  ///
  /// In en, this message translates to:
  /// **'No records found'**
  String get noData;

  /// No description provided for @success.
  ///
  /// In en, this message translates to:
  /// **'Success'**
  String get success;

  /// No description provided for @error.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get error;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// Localization key for close
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @view.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get view;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @total.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get total;

  /// No description provided for @date.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get date;

  /// No description provided for @notes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get notes;

  /// No description provided for @amount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get amount;

  /// No description provided for @currencyAed.
  ///
  /// In en, this message translates to:
  /// **'AED'**
  String get currencyAed;

  /// No description provided for @dashboard.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get dashboard;

  /// No description provided for @crm.
  ///
  /// In en, this message translates to:
  /// **'CRM'**
  String get crm;

  /// No description provided for @leads.
  ///
  /// In en, this message translates to:
  /// **'Leads'**
  String get leads;

  /// No description provided for @pipeline.
  ///
  /// In en, this message translates to:
  /// **'Pipeline'**
  String get pipeline;

  /// No description provided for @quotations.
  ///
  /// In en, this message translates to:
  /// **'Quotations'**
  String get quotations;

  /// No description provided for @sales.
  ///
  /// In en, this message translates to:
  /// **'Sales'**
  String get sales;

  /// No description provided for @customers.
  ///
  /// In en, this message translates to:
  /// **'Customers'**
  String get customers;

  /// No description provided for @invoices.
  ///
  /// In en, this message translates to:
  /// **'Invoices'**
  String get invoices;

  /// Localization key for receipts
  ///
  /// In en, this message translates to:
  /// **'Receipts'**
  String get receipts;

  /// No description provided for @purchases.
  ///
  /// In en, this message translates to:
  /// **'Purchases'**
  String get purchases;

  /// No description provided for @vendors.
  ///
  /// In en, this message translates to:
  /// **'Vendors'**
  String get vendors;

  /// No description provided for @bills.
  ///
  /// In en, this message translates to:
  /// **'Bills'**
  String get bills;

  /// No description provided for @payments.
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get payments;

  /// No description provided for @inventory.
  ///
  /// In en, this message translates to:
  /// **'Inventory'**
  String get inventory;

  /// No description provided for @itemsAndStock.
  ///
  /// In en, this message translates to:
  /// **'Items & Stock'**
  String get itemsAndStock;

  /// No description provided for @adjustments.
  ///
  /// In en, this message translates to:
  /// **'Adjustments'**
  String get adjustments;

  /// No description provided for @transfers.
  ///
  /// In en, this message translates to:
  /// **'Transfers'**
  String get transfers;

  /// No description provided for @expenses.
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get expenses;

  /// No description provided for @expensesSection.
  ///
  /// In en, this message translates to:
  /// **'EXPENSES'**
  String get expensesSection;

  /// No description provided for @approvals.
  ///
  /// In en, this message translates to:
  /// **'Approvals'**
  String get approvals;

  /// No description provided for @accounting.
  ///
  /// In en, this message translates to:
  /// **'Accounting'**
  String get accounting;

  /// No description provided for @chartOfAccounts.
  ///
  /// In en, this message translates to:
  /// **'Chart of Accounts'**
  String get chartOfAccounts;

  /// No description provided for @journalEntries.
  ///
  /// In en, this message translates to:
  /// **'Journal Entries'**
  String get journalEntries;

  /// No description provided for @banking.
  ///
  /// In en, this message translates to:
  /// **'Banking'**
  String get banking;

  /// No description provided for @bankAccounts.
  ///
  /// In en, this message translates to:
  /// **'Bank Accounts'**
  String get bankAccounts;

  /// No description provided for @reconciliation.
  ///
  /// In en, this message translates to:
  /// **'Reconciliation'**
  String get reconciliation;

  /// No description provided for @reports.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get reports;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @companySettings.
  ///
  /// In en, this message translates to:
  /// **'Company Settings'**
  String get companySettings;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Logout'**
  String get logout;

  /// No description provided for @welcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Welcome back'**
  String get welcomeBack;

  /// No description provided for @loginSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your enterprise credentials to access FinLedger'**
  String get loginSubtitle;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @emailHint.
  ///
  /// In en, this message translates to:
  /// **'admin@finledger.com'**
  String get emailHint;

  /// No description provided for @emailRequired.
  ///
  /// In en, this message translates to:
  /// **'Email is required'**
  String get emailRequired;

  /// No description provided for @invalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid email address'**
  String get invalidEmail;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @passwordRequired.
  ///
  /// In en, this message translates to:
  /// **'Password is required'**
  String get passwordRequired;

  /// No description provided for @rememberMe.
  ///
  /// In en, this message translates to:
  /// **'Remember me'**
  String get rememberMe;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPassword;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get signIn;

  /// No description provided for @securedWithJwt.
  ///
  /// In en, this message translates to:
  /// **'Secured with JWT authentication'**
  String get securedWithJwt;

  /// No description provided for @accountLocked.
  ///
  /// In en, this message translates to:
  /// **'Account temporarily locked after 5 failed attempts.'**
  String get accountLocked;

  /// No description provided for @invalidCredentials.
  ///
  /// In en, this message translates to:
  /// **'Invalid email or password.'**
  String get invalidCredentials;

  /// No description provided for @connectionError.
  ///
  /// In en, this message translates to:
  /// **'Cannot connect to server. Check your network.'**
  String get connectionError;

  /// No description provided for @financialOverview.
  ///
  /// In en, this message translates to:
  /// **'Financial Overview'**
  String get financialOverview;

  /// No description provided for @operationalKpis.
  ///
  /// In en, this message translates to:
  /// **'Operational KPIs'**
  String get operationalKpis;

  /// No description provided for @totalRevenue.
  ///
  /// In en, this message translates to:
  /// **'Total Revenue'**
  String get totalRevenue;

  /// No description provided for @ytdExpenses.
  ///
  /// In en, this message translates to:
  /// **'YTD Expenses'**
  String get ytdExpenses;

  /// No description provided for @receivables.
  ///
  /// In en, this message translates to:
  /// **'Receivables'**
  String get receivables;

  /// No description provided for @cashAndBank.
  ///
  /// In en, this message translates to:
  /// **'Cash & Bank'**
  String get cashAndBank;

  /// No description provided for @openInvoices.
  ///
  /// In en, this message translates to:
  /// **'open invoices'**
  String get openInvoices;

  /// No description provided for @bankAccountsCount.
  ///
  /// In en, this message translates to:
  /// **'bank accounts'**
  String get bankAccountsCount;

  /// No description provided for @openPipelineCrm.
  ///
  /// In en, this message translates to:
  /// **'Open Pipeline CRM'**
  String get openPipelineCrm;

  /// No description provided for @opportunities.
  ///
  /// In en, this message translates to:
  /// **'opportunities'**
  String get opportunities;

  /// No description provided for @weightedProbability.
  ///
  /// In en, this message translates to:
  /// **'Weighted Probability'**
  String get weightedProbability;

  /// No description provided for @inventoryValue.
  ///
  /// In en, this message translates to:
  /// **'Inventory Value'**
  String get inventoryValue;

  /// No description provided for @lowStockAlert.
  ///
  /// In en, this message translates to:
  /// **'low stock alerts'**
  String get lowStockAlert;

  /// No description provided for @expensesAwaitingApproval.
  ///
  /// In en, this message translates to:
  /// **'Expenses Awaiting Approval'**
  String get expensesAwaitingApproval;

  /// No description provided for @pendingClaims.
  ///
  /// In en, this message translates to:
  /// **'pending claims'**
  String get pendingClaims;

  /// No description provided for @accountsPayable.
  ///
  /// In en, this message translates to:
  /// **'Accounts Payable'**
  String get accountsPayable;

  /// No description provided for @openBills.
  ///
  /// In en, this message translates to:
  /// **'open bills'**
  String get openBills;

  /// No description provided for @revenueVsExpenses.
  ///
  /// In en, this message translates to:
  /// **'6-Month Revenue vs Expenses'**
  String get revenueVsExpenses;

  /// No description provided for @quickActions.
  ///
  /// In en, this message translates to:
  /// **'Quick Actions'**
  String get quickActions;

  /// No description provided for @newInvoice.
  ///
  /// In en, this message translates to:
  /// **'New Invoice'**
  String get newInvoice;

  /// No description provided for @recordReceipt.
  ///
  /// In en, this message translates to:
  /// **'Record Receipt'**
  String get recordReceipt;

  /// No description provided for @enterBill.
  ///
  /// In en, this message translates to:
  /// **'Enter Bill'**
  String get enterBill;

  /// No description provided for @newExpense.
  ///
  /// In en, this message translates to:
  /// **'New Expense'**
  String get newExpense;

  /// No description provided for @recentActivity.
  ///
  /// In en, this message translates to:
  /// **'Recent Financial Activity'**
  String get recentActivity;

  /// No description provided for @crmPipeline.
  ///
  /// In en, this message translates to:
  /// **'CRM Deal Pipeline'**
  String get crmPipeline;

  /// No description provided for @newDeal.
  ///
  /// In en, this message translates to:
  /// **'New Deal'**
  String get newDeal;

  /// No description provided for @wonThisQuarter.
  ///
  /// In en, this message translates to:
  /// **'Won this quarter'**
  String get wonThisQuarter;

  /// No description provided for @winRate.
  ///
  /// In en, this message translates to:
  /// **'Win rate (90 days)'**
  String get winRate;

  /// No description provided for @stageLead.
  ///
  /// In en, this message translates to:
  /// **'Lead'**
  String get stageLead;

  /// No description provided for @stageQualified.
  ///
  /// In en, this message translates to:
  /// **'Qualified'**
  String get stageQualified;

  /// No description provided for @stageProposal.
  ///
  /// In en, this message translates to:
  /// **'Proposal'**
  String get stageProposal;

  /// No description provided for @stageNegotiation.
  ///
  /// In en, this message translates to:
  /// **'Negotiation'**
  String get stageNegotiation;

  /// No description provided for @stageWon.
  ///
  /// In en, this message translates to:
  /// **'Won'**
  String get stageWon;

  /// No description provided for @stageLost.
  ///
  /// In en, this message translates to:
  /// **'Lost'**
  String get stageLost;

  /// No description provided for @convertCustomer.
  ///
  /// In en, this message translates to:
  /// **'Convert to Customer Account'**
  String get convertCustomer;

  /// No description provided for @markWon.
  ///
  /// In en, this message translates to:
  /// **'Mark as Won'**
  String get markWon;

  /// Localization key for markLost
  ///
  /// In en, this message translates to:
  /// **'Mark Lost'**
  String get markLost;

  /// No description provided for @opportunityDetails.
  ///
  /// In en, this message translates to:
  /// **'Opportunity Details'**
  String get opportunityDetails;

  /// No description provided for @expectedClose.
  ///
  /// In en, this message translates to:
  /// **'Expected Close'**
  String get expectedClose;

  /// No description provided for @probability.
  ///
  /// In en, this message translates to:
  /// **'Probability'**
  String get probability;

  /// No description provided for @dealValue.
  ///
  /// In en, this message translates to:
  /// **'Deal Value'**
  String get dealValue;

  /// No description provided for @contactPerson.
  ///
  /// In en, this message translates to:
  /// **'Contact Person'**
  String get contactPerson;

  /// No description provided for @phone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get phone;

  /// No description provided for @taxInvoices.
  ///
  /// In en, this message translates to:
  /// **'Tax Invoices'**
  String get taxInvoices;

  /// No description provided for @createInvoice.
  ///
  /// In en, this message translates to:
  /// **'Create Invoice'**
  String get createInvoice;

  /// No description provided for @newTaxInvoice.
  ///
  /// In en, this message translates to:
  /// **'New Tax Invoice'**
  String get newTaxInvoice;

  /// No description provided for @customerReceipts.
  ///
  /// In en, this message translates to:
  /// **'Customer Receipts'**
  String get customerReceipts;

  /// No description provided for @recordCustomerReceipt.
  ///
  /// In en, this message translates to:
  /// **'Record Customer Receipt'**
  String get recordCustomerReceipt;

  /// No description provided for @invoiceNumber.
  ///
  /// In en, this message translates to:
  /// **'Invoice Number'**
  String get invoiceNumber;

  /// No description provided for @customer.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get customer;

  /// No description provided for @dueDate.
  ///
  /// In en, this message translates to:
  /// **'Due Date'**
  String get dueDate;

  /// No description provided for @issueDate.
  ///
  /// In en, this message translates to:
  /// **'Issue Date'**
  String get issueDate;

  /// No description provided for @subtotal.
  ///
  /// In en, this message translates to:
  /// **'Subtotal'**
  String get subtotal;

  /// Localization key for vat
  ///
  /// In en, this message translates to:
  /// **'VAT'**
  String get vat;

  /// No description provided for @totalAmount.
  ///
  /// In en, this message translates to:
  /// **'Total Amount'**
  String get totalAmount;

  /// No description provided for @paidAmount.
  ///
  /// In en, this message translates to:
  /// **'Paid Amount'**
  String get paidAmount;

  /// No description provided for @balanceDue.
  ///
  /// In en, this message translates to:
  /// **'Balance Due'**
  String get balanceDue;

  /// No description provided for @statusDraft.
  ///
  /// In en, this message translates to:
  /// **'Draft'**
  String get statusDraft;

  /// No description provided for @statusSent.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get statusSent;

  /// No description provided for @statusPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get statusPaid;

  /// No description provided for @statusPartiallyPaid.
  ///
  /// In en, this message translates to:
  /// **'Partially Paid'**
  String get statusPartiallyPaid;

  /// No description provided for @statusOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get statusOverdue;

  /// No description provided for @statusVoid.
  ///
  /// In en, this message translates to:
  /// **'Void'**
  String get statusVoid;

  /// No description provided for @paymentMethod.
  ///
  /// In en, this message translates to:
  /// **'Payment Method'**
  String get paymentMethod;

  /// No description provided for @reference.
  ///
  /// In en, this message translates to:
  /// **'Reference'**
  String get reference;

  /// No description provided for @lineItems.
  ///
  /// In en, this message translates to:
  /// **'Line Items'**
  String get lineItems;

  /// No description provided for @addItem.
  ///
  /// In en, this message translates to:
  /// **'Add Item'**
  String get addItem;

  /// Localization key for unitPrice
  ///
  /// In en, this message translates to:
  /// **'Unit Price'**
  String get unitPrice;

  /// No description provided for @quantity.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get quantity;

  /// No description provided for @vendorBills.
  ///
  /// In en, this message translates to:
  /// **'Vendor Bills'**
  String get vendorBills;

  /// No description provided for @enterVendorBill.
  ///
  /// In en, this message translates to:
  /// **'Enter Vendor Bill'**
  String get enterVendorBill;

  /// No description provided for @vendor.
  ///
  /// In en, this message translates to:
  /// **'Vendor'**
  String get vendor;

  /// No description provided for @billNumber.
  ///
  /// In en, this message translates to:
  /// **'Bill Number'**
  String get billNumber;

  /// No description provided for @vendorPayments.
  ///
  /// In en, this message translates to:
  /// **'Vendor Payments'**
  String get vendorPayments;

  /// Localization key for recordPayment
  ///
  /// In en, this message translates to:
  /// **'Record Payment'**
  String get recordPayment;

  /// No description provided for @itemsStock.
  ///
  /// In en, this message translates to:
  /// **'Items & Stock'**
  String get itemsStock;

  /// No description provided for @newItem.
  ///
  /// In en, this message translates to:
  /// **'New Item'**
  String get newItem;

  /// No description provided for @sku.
  ///
  /// In en, this message translates to:
  /// **'SKU'**
  String get sku;

  /// No description provided for @itemName.
  ///
  /// In en, this message translates to:
  /// **'Item Name'**
  String get itemName;

  /// No description provided for @category.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get category;

  /// Localization key for unitCost
  ///
  /// In en, this message translates to:
  /// **'Unit Cost'**
  String get unitCost;

  /// No description provided for @sellingPrice.
  ///
  /// In en, this message translates to:
  /// **'Selling Price'**
  String get sellingPrice;

  /// Localization key for onHand
  ///
  /// In en, this message translates to:
  /// **'ON HAND'**
  String get onHand;

  /// No description provided for @reorderPoint.
  ///
  /// In en, this message translates to:
  /// **'Reorder Point'**
  String get reorderPoint;

  /// No description provided for @warehouse.
  ///
  /// In en, this message translates to:
  /// **'Warehouse'**
  String get warehouse;

  /// No description provided for @stockAdjustment.
  ///
  /// In en, this message translates to:
  /// **'Stock Adjustment'**
  String get stockAdjustment;

  /// No description provided for @stockTransfer.
  ///
  /// In en, this message translates to:
  /// **'Stock Transfer'**
  String get stockTransfer;

  /// No description provided for @reason.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get reason;

  /// No description provided for @expenseClaims.
  ///
  /// In en, this message translates to:
  /// **'Expense Claims'**
  String get expenseClaims;

  /// No description provided for @newExpenseClaim.
  ///
  /// In en, this message translates to:
  /// **'New Expense Claim'**
  String get newExpenseClaim;

  /// No description provided for @expenseApprovals.
  ///
  /// In en, this message translates to:
  /// **'Expense Approvals'**
  String get expenseApprovals;

  /// No description provided for @claimNumber.
  ///
  /// In en, this message translates to:
  /// **'Claim Number'**
  String get claimNumber;

  /// No description provided for @claimant.
  ///
  /// In en, this message translates to:
  /// **'Claimant'**
  String get claimant;

  /// No description provided for @approve.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get approve;

  /// No description provided for @reject.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get reject;

  /// No description provided for @reimburse.
  ///
  /// In en, this message translates to:
  /// **'Reimburse'**
  String get reimburse;

  /// No description provided for @coa.
  ///
  /// In en, this message translates to:
  /// **'Chart of Accounts'**
  String get coa;

  /// No description provided for @newAccount.
  ///
  /// In en, this message translates to:
  /// **'New Account'**
  String get newAccount;

  /// No description provided for @accountCode.
  ///
  /// In en, this message translates to:
  /// **'Account Code'**
  String get accountCode;

  /// No description provided for @accountName.
  ///
  /// In en, this message translates to:
  /// **'Account Name'**
  String get accountName;

  /// No description provided for @accountType.
  ///
  /// In en, this message translates to:
  /// **'Account Type'**
  String get accountType;

  /// No description provided for @normalBalance.
  ///
  /// In en, this message translates to:
  /// **'Normal Balance'**
  String get normalBalance;

  /// No description provided for @debit.
  ///
  /// In en, this message translates to:
  /// **'Debit'**
  String get debit;

  /// No description provided for @credit.
  ///
  /// In en, this message translates to:
  /// **'Credit'**
  String get credit;

  /// No description provided for @balanced.
  ///
  /// In en, this message translates to:
  /// **'Balanced'**
  String get balanced;

  /// No description provided for @unbalanced.
  ///
  /// In en, this message translates to:
  /// **'Unbalanced'**
  String get unbalanced;

  /// No description provided for @postJournal.
  ///
  /// In en, this message translates to:
  /// **'Post Journal'**
  String get postJournal;

  /// No description provided for @saveDraft.
  ///
  /// In en, this message translates to:
  /// **'Save Draft'**
  String get saveDraft;

  /// No description provided for @journalNo.
  ///
  /// In en, this message translates to:
  /// **'Journal Number'**
  String get journalNo;

  /// No description provided for @description.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get description;

  /// No description provided for @bankingOverview.
  ///
  /// In en, this message translates to:
  /// **'Banking & Accounts'**
  String get bankingOverview;

  /// No description provided for @bankReconciliation.
  ///
  /// In en, this message translates to:
  /// **'Bank Reconciliation'**
  String get bankReconciliation;

  /// No description provided for @statementBalance.
  ///
  /// In en, this message translates to:
  /// **'Statement Ending Balance'**
  String get statementBalance;

  /// No description provided for @bookBalance.
  ///
  /// In en, this message translates to:
  /// **'GL Book Balance'**
  String get bookBalance;

  /// No description provided for @difference.
  ///
  /// In en, this message translates to:
  /// **'Difference'**
  String get difference;

  /// No description provided for @reconciled.
  ///
  /// In en, this message translates to:
  /// **'Reconciled'**
  String get reconciled;

  /// No description provided for @unreconciled.
  ///
  /// In en, this message translates to:
  /// **'Unreconciled'**
  String get unreconciled;

  /// Localization key for match
  ///
  /// In en, this message translates to:
  /// **'Match'**
  String get match;

  /// No description provided for @importCsv.
  ///
  /// In en, this message translates to:
  /// **'Import Statement (CSV)'**
  String get importCsv;

  /// Localization key for finishReconciliation
  ///
  /// In en, this message translates to:
  /// **'Finish Reconciliation'**
  String get finishReconciliation;

  /// No description provided for @financialReports.
  ///
  /// In en, this message translates to:
  /// **'Financial Reports'**
  String get financialReports;

  /// No description provided for @profitLoss.
  ///
  /// In en, this message translates to:
  /// **'Profit & Loss (P&L)'**
  String get profitLoss;

  /// No description provided for @balanceSheet.
  ///
  /// In en, this message translates to:
  /// **'Balance Sheet'**
  String get balanceSheet;

  /// No description provided for @trialBalance.
  ///
  /// In en, this message translates to:
  /// **'Trial Balance'**
  String get trialBalance;

  /// No description provided for @generalLedger.
  ///
  /// In en, this message translates to:
  /// **'General Ledger'**
  String get generalLedger;

  /// No description provided for @vatReturn.
  ///
  /// In en, this message translates to:
  /// **'UAE VAT 201 Return'**
  String get vatReturn;

  /// No description provided for @arAgeing.
  ///
  /// In en, this message translates to:
  /// **'A/R Ageing'**
  String get arAgeing;

  /// No description provided for @apAgeing.
  ///
  /// In en, this message translates to:
  /// **'A/P Ageing'**
  String get apAgeing;

  /// No description provided for @systemSettings.
  ///
  /// In en, this message translates to:
  /// **'Company & System Settings'**
  String get systemSettings;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @switchCompany.
  ///
  /// In en, this message translates to:
  /// **'Switch Company'**
  String get switchCompany;

  /// No description provided for @switchLanguage.
  ///
  /// In en, this message translates to:
  /// **'Switch Language'**
  String get switchLanguage;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign Out'**
  String get signOut;

  /// No description provided for @languageSelection.
  ///
  /// In en, this message translates to:
  /// **'Language Selection'**
  String get languageSelection;

  /// No description provided for @englishLang.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get englishLang;

  /// No description provided for @hindiLang.
  ///
  /// In en, this message translates to:
  /// **'हिन्दी (Hindi)'**
  String get hindiLang;

  /// No description provided for @arabicRtl.
  ///
  /// In en, this message translates to:
  /// **'العربية (Arabic - RTL)'**
  String get arabicRtl;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @selectLanguage.
  ///
  /// In en, this message translates to:
  /// **'Select Language'**
  String get selectLanguage;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageHindi.
  ///
  /// In en, this message translates to:
  /// **'हिन्दी (Hindi)'**
  String get languageHindi;

  /// No description provided for @languageArabic.
  ///
  /// In en, this message translates to:
  /// **'العربية (Arabic - RTL)'**
  String get languageArabic;

  /// No description provided for @companyProfile.
  ///
  /// In en, this message translates to:
  /// **'Company Profile'**
  String get companyProfile;

  /// No description provided for @fiscalYears.
  ///
  /// In en, this message translates to:
  /// **'Fiscal Years'**
  String get fiscalYears;

  /// No description provided for @taxRates.
  ///
  /// In en, this message translates to:
  /// **'Tax Rates'**
  String get taxRates;

  /// No description provided for @currencies.
  ///
  /// In en, this message translates to:
  /// **'Currencies'**
  String get currencies;

  /// No description provided for @numberSeries.
  ///
  /// In en, this message translates to:
  /// **'Number Series'**
  String get numberSeries;

  /// No description provided for @usersRoles.
  ///
  /// In en, this message translates to:
  /// **'Users & Roles'**
  String get usersRoles;

  /// No description provided for @auditLog.
  ///
  /// In en, this message translates to:
  /// **'Audit Log'**
  String get auditLog;

  /// No description provided for @languageChanged.
  ///
  /// In en, this message translates to:
  /// **'Language updated successfully'**
  String get languageChanged;

  /// No description provided for @salesPipelineCrm.
  ///
  /// In en, this message translates to:
  /// **'Sales Pipeline & CRM'**
  String get salesPipelineCrm;

  /// No description provided for @crmSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Lead-to-Cash progression: Opportunity stages, deal values, and weighted forecasts'**
  String get crmSubtitle;

  /// No description provided for @importLeads.
  ///
  /// In en, this message translates to:
  /// **'Import Leads'**
  String get importLeads;

  /// No description provided for @importLeadsAndDeals.
  ///
  /// In en, this message translates to:
  /// **'Import Leads & Deals'**
  String get importLeadsAndDeals;

  /// No description provided for @leadsImportSuccess.
  ///
  /// In en, this message translates to:
  /// **'Leads import completed. 6 new opportunities added to pipeline.'**
  String get leadsImportSuccess;

  /// No description provided for @newOpportunity.
  ///
  /// In en, this message translates to:
  /// **'New Opportunity'**
  String get newOpportunity;

  /// No description provided for @createDeal.
  ///
  /// In en, this message translates to:
  /// **'Create Deal'**
  String get createDeal;

  /// No description provided for @createOpportunity.
  ///
  /// In en, this message translates to:
  /// **'Create New Opportunity'**
  String get createOpportunity;

  /// No description provided for @openPipeline.
  ///
  /// In en, this message translates to:
  /// **'Open pipeline'**
  String get openPipeline;

  /// No description provided for @weightedForecast.
  ///
  /// In en, this message translates to:
  /// **'Weighted forecast'**
  String get weightedForecast;

  /// No description provided for @boardView.
  ///
  /// In en, this message translates to:
  /// **'Board'**
  String get boardView;

  /// No description provided for @listView.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get listView;

  /// No description provided for @dealTitle.
  ///
  /// In en, this message translates to:
  /// **'Deal / Opportunity Title'**
  String get dealTitle;

  /// No description provided for @prospectCustomerName.
  ///
  /// In en, this message translates to:
  /// **'Prospect / Customer Name'**
  String get prospectCustomerName;

  /// Localization key for salesOwner
  ///
  /// In en, this message translates to:
  /// **'Sales Owner'**
  String get salesOwner;

  /// No description provided for @expectedValueAed.
  ///
  /// In en, this message translates to:
  /// **'Expected Value (AED)'**
  String get expectedValueAed;

  /// No description provided for @winProbability.
  ///
  /// In en, this message translates to:
  /// **'Win Probability'**
  String get winProbability;

  /// Localization key for initialStage
  ///
  /// In en, this message translates to:
  /// **'Initial Stage'**
  String get initialStage;

  /// No description provided for @dealCannotBeWonWithoutCustomer.
  ///
  /// In en, this message translates to:
  /// **'Deal cannot be marked Won without an associated customer.'**
  String get dealCannotBeWonWithoutCustomer;

  /// No description provided for @dealCannotBeLostWithoutReason.
  ///
  /// In en, this message translates to:
  /// **'Deal cannot be marked Lost without a mandatory lost reason.'**
  String get dealCannotBeLostWithoutReason;

  /// No description provided for @primaryReason.
  ///
  /// In en, this message translates to:
  /// **'Primary Reason'**
  String get primaryReason;

  /// No description provided for @additionalNotes.
  ///
  /// In en, this message translates to:
  /// **'Additional Notes (Optional)'**
  String get additionalNotes;

  /// No description provided for @confirmMarkLost.
  ///
  /// In en, this message translates to:
  /// **'Confirm & Mark Lost'**
  String get confirmMarkLost;

  /// No description provided for @companyOrgName.
  ///
  /// In en, this message translates to:
  /// **'Company / Organization Name'**
  String get companyOrgName;

  /// No description provided for @billingEmail.
  ///
  /// In en, this message translates to:
  /// **'Billing Email'**
  String get billingEmail;

  /// No description provided for @trnTaxNumber.
  ///
  /// In en, this message translates to:
  /// **'Tax / TRN Number'**
  String get trnTaxNumber;

  /// No description provided for @backToPipeline.
  ///
  /// In en, this message translates to:
  /// **'Back to Pipeline'**
  String get backToPipeline;

  /// No description provided for @dealDetails.
  ///
  /// In en, this message translates to:
  /// **'Deal Details'**
  String get dealDetails;

  /// No description provided for @activities.
  ///
  /// In en, this message translates to:
  /// **'Activities'**
  String get activities;

  /// No description provided for @quotationsList.
  ///
  /// In en, this message translates to:
  /// **'Quotations'**
  String get quotationsList;

  /// No description provided for @generateQuotation.
  ///
  /// In en, this message translates to:
  /// **'Generate Quotation'**
  String get generateQuotation;

  /// No description provided for @activeDealsCount.
  ///
  /// In en, this message translates to:
  /// **'active deals'**
  String get activeDealsCount;

  /// No description provided for @closedDealsCount.
  ///
  /// In en, this message translates to:
  /// **'closed deals'**
  String get closedDealsCount;

  /// No description provided for @markOpportunityLost.
  ///
  /// In en, this message translates to:
  /// **'Mark Opportunity as Lost'**
  String get markOpportunityLost;

  /// No description provided for @lostReasonPrompt.
  ///
  /// In en, this message translates to:
  /// **'Please specify the reason why this deal was lost.'**
  String get lostReasonPrompt;

  /// No description provided for @lostReasonHint.
  ///
  /// In en, this message translates to:
  /// **'Enter details about competitor name, pricing gap, or client feedback...'**
  String get lostReasonHint;

  /// No description provided for @filterByOwner.
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get filterByOwner;

  /// No description provided for @filterByPeriod.
  ///
  /// In en, this message translates to:
  /// **'Close Period'**
  String get filterByPeriod;

  /// No description provided for @closeAll.
  ///
  /// In en, this message translates to:
  /// **'Close: All'**
  String get closeAll;

  /// No description provided for @closeThisMonth.
  ///
  /// In en, this message translates to:
  /// **'Close: This month'**
  String get closeThisMonth;

  /// No description provided for @closeThisQuarter.
  ///
  /// In en, this message translates to:
  /// **'Close: This quarter'**
  String get closeThisQuarter;

  /// No description provided for @closeNextQuarter.
  ///
  /// In en, this message translates to:
  /// **'Close: Next quarter'**
  String get closeNextQuarter;

  /// No description provided for @salesInvoicesTitle.
  ///
  /// In en, this message translates to:
  /// **'Sales Invoices'**
  String get salesInvoicesTitle;

  /// No description provided for @salesInvoicesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Manage UAE VAT compliant tax invoices, credit notes, and customer receipts'**
  String get salesInvoicesSubtitle;

  /// No description provided for @createTaxInvoice.
  ///
  /// In en, this message translates to:
  /// **'Create Tax Invoice'**
  String get createTaxInvoice;

  /// No description provided for @downloadTaxPdf.
  ///
  /// In en, this message translates to:
  /// **'Download Tax PDF'**
  String get downloadTaxPdf;

  /// No description provided for @sendToCustomer.
  ///
  /// In en, this message translates to:
  /// **'Send to Customer'**
  String get sendToCustomer;

  /// No description provided for @invoiceExportSuccess.
  ///
  /// In en, this message translates to:
  /// **'Invoices exported to CSV successfully.'**
  String get invoiceExportSuccess;

  /// Localization key for paymentTerms
  ///
  /// In en, this message translates to:
  /// **'Payment Terms'**
  String get paymentTerms;

  /// Localization key for dueOnReceipt
  ///
  /// In en, this message translates to:
  /// **'Due on Receipt'**
  String get dueOnReceipt;

  /// Localization key for net15
  ///
  /// In en, this message translates to:
  /// **'Net 15'**
  String get net15;

  /// Localization key for net30
  ///
  /// In en, this message translates to:
  /// **'Net 30'**
  String get net30;

  /// Localization key for net60
  ///
  /// In en, this message translates to:
  /// **'Net 60'**
  String get net60;

  /// Localization key for itemDescription
  ///
  /// In en, this message translates to:
  /// **'Item / Description'**
  String get itemDescription;

  /// No description provided for @taxRate.
  ///
  /// In en, this message translates to:
  /// **'Tax Rate'**
  String get taxRate;

  /// No description provided for @discount.
  ///
  /// In en, this message translates to:
  /// **'Discount'**
  String get discount;

  /// No description provided for @discountPct.
  ///
  /// In en, this message translates to:
  /// **'Disc %'**
  String get discountPct;

  /// No description provided for @deleteLine.
  ///
  /// In en, this message translates to:
  /// **'Delete line'**
  String get deleteLine;

  /// No description provided for @saveAndApprove.
  ///
  /// In en, this message translates to:
  /// **'Save & Approve'**
  String get saveAndApprove;

  /// No description provided for @billTo.
  ///
  /// In en, this message translates to:
  /// **'BILL TO:'**
  String get billTo;

  /// No description provided for @closePreview.
  ///
  /// In en, this message translates to:
  /// **'Close Preview'**
  String get closePreview;

  /// No description provided for @downloadPrintPdf.
  ///
  /// In en, this message translates to:
  /// **'Download / Print PDF'**
  String get downloadPrintPdf;

  /// No description provided for @bankTransfer.
  ///
  /// In en, this message translates to:
  /// **'Bank Transfer'**
  String get bankTransfer;

  /// Localization key for cash
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get cash;

  /// Localization key for cheque
  ///
  /// In en, this message translates to:
  /// **'Cheque'**
  String get cheque;

  /// No description provided for @creditCard.
  ///
  /// In en, this message translates to:
  /// **'Card'**
  String get creditCard;

  /// No description provided for @depositToAccount.
  ///
  /// In en, this message translates to:
  /// **'Deposit To Account'**
  String get depositToAccount;

  /// No description provided for @applyToOutstanding.
  ///
  /// In en, this message translates to:
  /// **'Apply to Outstanding Invoices'**
  String get applyToOutstanding;

  /// No description provided for @customerReceiptRecorded.
  ///
  /// In en, this message translates to:
  /// **'Customer receipt recorded and posted to ledger!'**
  String get customerReceiptRecorded;

  /// No description provided for @amountGreaterThanZero.
  ///
  /// In en, this message translates to:
  /// **'Amount received must be greater than zero'**
  String get amountGreaterThanZero;

  /// No description provided for @autoJournal.
  ///
  /// In en, this message translates to:
  /// **'Auto journal entry:'**
  String get autoJournal;

  /// No description provided for @purchasesTitle.
  ///
  /// In en, this message translates to:
  /// **'Purchases & Accounts Payable'**
  String get purchasesTitle;

  /// New Vendor Bill page subtitle
  ///
  /// In en, this message translates to:
  /// **'Track vendor payables, input tax, and settlement deadlines'**
  String get purchasesSubtitle;

  /// No description provided for @openPayables.
  ///
  /// In en, this message translates to:
  /// **'Open Payables'**
  String get openPayables;

  /// No description provided for @activeVendors.
  ///
  /// In en, this message translates to:
  /// **'Approved Vendors'**
  String get activeVendors;

  /// No description provided for @billDate.
  ///
  /// In en, this message translates to:
  /// **'Bill Date'**
  String get billDate;

  /// No description provided for @againstBill.
  ///
  /// In en, this message translates to:
  /// **'Against Bill'**
  String get againstBill;

  /// No description provided for @disbursementMethod.
  ///
  /// In en, this message translates to:
  /// **'Method'**
  String get disbursementMethod;

  /// No description provided for @vendorBillRecorded.
  ///
  /// In en, this message translates to:
  /// **'Vendor bill saved successfully'**
  String get vendorBillRecorded;

  /// No description provided for @inventoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Inventory & Stock Valuation'**
  String get inventoryTitle;

  /// No description provided for @inventorySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Perpetual weighted-average costing, stock movements, and low stock tracking'**
  String get inventorySubtitle;

  /// No description provided for @activeWarehouses.
  ///
  /// In en, this message translates to:
  /// **'Active Warehouses'**
  String get activeWarehouses;

  /// No description provided for @lowStockAlerts.
  ///
  /// In en, this message translates to:
  /// **'Low Stock Alerts'**
  String get lowStockAlerts;

  /// No description provided for @stockMovementLog.
  ///
  /// In en, this message translates to:
  /// **'Stock Movement Log'**
  String get stockMovementLog;

  /// No description provided for @barcodeScanner.
  ///
  /// In en, this message translates to:
  /// **'Barcode Scanner'**
  String get barcodeScanner;

  /// No description provided for @stockLedger.
  ///
  /// In en, this message translates to:
  /// **'Stock Ledger'**
  String get stockLedger;

  /// No description provided for @sourceWarehouse.
  ///
  /// In en, this message translates to:
  /// **'Source Warehouse'**
  String get sourceWarehouse;

  /// No description provided for @destinationWarehouse.
  ///
  /// In en, this message translates to:
  /// **'Destination Warehouse'**
  String get destinationWarehouse;

  /// No description provided for @adjustmentType.
  ///
  /// In en, this message translates to:
  /// **'Adjustment Type'**
  String get adjustmentType;

  /// No description provided for @increaseStock.
  ///
  /// In en, this message translates to:
  /// **'Stock Increase (Surplus)'**
  String get increaseStock;

  /// No description provided for @decreaseStock.
  ///
  /// In en, this message translates to:
  /// **'Stock Decrease (Damaged/Lost)'**
  String get decreaseStock;

  /// No description provided for @initialStock.
  ///
  /// In en, this message translates to:
  /// **'Initial Stock Count'**
  String get initialStock;

  /// No description provided for @postAdjustment.
  ///
  /// In en, this message translates to:
  /// **'Post Adjustment'**
  String get postAdjustment;

  /// No description provided for @postTransfer.
  ///
  /// In en, this message translates to:
  /// **'Post Transfer'**
  String get postTransfer;

  /// No description provided for @expensesTitle.
  ///
  /// In en, this message translates to:
  /// **'Expense Management & Claims'**
  String get expensesTitle;

  /// No description provided for @expensesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Employee expense claims, policy compliance, approvals, and reimbursements'**
  String get expensesSubtitle;

  /// No description provided for @claimsAwaitingApproval.
  ///
  /// In en, this message translates to:
  /// **'Awaiting Approval'**
  String get claimsAwaitingApproval;

  /// No description provided for @reimbursedYtd.
  ///
  /// In en, this message translates to:
  /// **'Reimbursed YTD'**
  String get reimbursedYtd;

  /// No description provided for @expenseCategory.
  ///
  /// In en, this message translates to:
  /// **'Expense Category'**
  String get expenseCategory;

  /// No description provided for @merchant.
  ///
  /// In en, this message translates to:
  /// **'Merchant / Payee'**
  String get merchant;

  /// No description provided for @receiptAttached.
  ///
  /// In en, this message translates to:
  /// **'Receipt Attached'**
  String get receiptAttached;

  /// No description provided for @scanReceipt.
  ///
  /// In en, this message translates to:
  /// **'Scan Receipt'**
  String get scanReceipt;

  /// No description provided for @takePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take Photo'**
  String get takePhoto;

  /// No description provided for @uploadReceipt.
  ///
  /// In en, this message translates to:
  /// **'Upload Receipt'**
  String get uploadReceipt;

  /// No description provided for @approveClaim.
  ///
  /// In en, this message translates to:
  /// **'Approve Claim'**
  String get approveClaim;

  /// No description provided for @rejectClaim.
  ///
  /// In en, this message translates to:
  /// **'Reject Claim'**
  String get rejectClaim;

  /// No description provided for @approvalStepManager.
  ///
  /// In en, this message translates to:
  /// **'Line Manager Review'**
  String get approvalStepManager;

  /// No description provided for @approvalStepFinance.
  ///
  /// In en, this message translates to:
  /// **'Finance Audit'**
  String get approvalStepFinance;

  /// No description provided for @approvalStepPayment.
  ///
  /// In en, this message translates to:
  /// **'Disbursement'**
  String get approvalStepPayment;

  /// No description provided for @accountingTitle.
  ///
  /// In en, this message translates to:
  /// **'General Ledger & Accounting'**
  String get accountingTitle;

  /// No description provided for @accountingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Chart of accounts hierarchy, manual journal vouchers, and audit trails'**
  String get accountingSubtitle;

  /// Localization key for newJournalEntry
  ///
  /// In en, this message translates to:
  /// **'New Journal Entry'**
  String get newJournalEntry;

  /// No description provided for @newGlAccount.
  ///
  /// In en, this message translates to:
  /// **'New General Ledger Account'**
  String get newGlAccount;

  /// No description provided for @parentAccount.
  ///
  /// In en, this message translates to:
  /// **'Parent Account'**
  String get parentAccount;

  /// No description provided for @isGroupAccount.
  ///
  /// In en, this message translates to:
  /// **'Header / Group Account'**
  String get isGroupAccount;

  /// No description provided for @groupAccountNote.
  ///
  /// In en, this message translates to:
  /// **'Header account used for grouping; cannot be posted to directly.'**
  String get groupAccountNote;

  /// Localization key for costCenter
  ///
  /// In en, this message translates to:
  /// **'Cost center'**
  String get costCenter;

  /// No description provided for @narration.
  ///
  /// In en, this message translates to:
  /// **'Narration / Memo'**
  String get narration;

  /// No description provided for @entryNumber.
  ///
  /// In en, this message translates to:
  /// **'Entry Number'**
  String get entryNumber;

  /// No description provided for @minTwoLinesRequired.
  ///
  /// In en, this message translates to:
  /// **'A double-entry journal entry requires a minimum of 2 lines.'**
  String get minTwoLinesRequired;

  /// No description provided for @debitsMustEqualCredits.
  ///
  /// In en, this message translates to:
  /// **'Total Debits must equal Total Credits.'**
  String get debitsMustEqualCredits;

  /// No description provided for @postingAccount.
  ///
  /// In en, this message translates to:
  /// **'Posting Account'**
  String get postingAccount;

  /// No description provided for @bankingTitle.
  ///
  /// In en, this message translates to:
  /// **'Banking & Treasury'**
  String get bankingTitle;

  /// No description provided for @bankingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Bank feeds, statement reconciliation, transaction matching & auto-clearing'**
  String get bankingSubtitle;

  /// No description provided for @bankStatementLines.
  ///
  /// In en, this message translates to:
  /// **'Bank Statement Lines'**
  String get bankStatementLines;

  /// No description provided for @bookTransactions.
  ///
  /// In en, this message translates to:
  /// **'Book Transactions (Unreconciled)'**
  String get bookTransactions;

  /// No description provided for @createBankEntry.
  ///
  /// In en, this message translates to:
  /// **'Create Bank Charge / Entry'**
  String get createBankEntry;

  /// No description provided for @importBankStatement.
  ///
  /// In en, this message translates to:
  /// **'Import Statement (CSV)'**
  String get importBankStatement;

  /// No description provided for @autoMatch.
  ///
  /// In en, this message translates to:
  /// **'Auto-Match'**
  String get autoMatch;

  /// No description provided for @matched.
  ///
  /// In en, this message translates to:
  /// **'Matched'**
  String get matched;

  /// No description provided for @clearTransaction.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clearTransaction;

  /// No description provided for @reconciliationDifferenceError.
  ///
  /// In en, this message translates to:
  /// **'Difference must be 0.00 AED before finishing reconciliation.'**
  String get reconciliationDifferenceError;

  /// No description provided for @reportsTitle.
  ///
  /// In en, this message translates to:
  /// **'Financial Reports & UAE VAT 201'**
  String get reportsTitle;

  /// No description provided for @reportsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Certified double-entry reports, UAE VAT 201 statements, and management intelligence'**
  String get reportsSubtitle;

  /// No description provided for @glDrilldownTitle.
  ///
  /// In en, this message translates to:
  /// **'General Ledger Drill-Down'**
  String get glDrilldownTitle;

  /// No description provided for @exportBoardPackPdf.
  ///
  /// In en, this message translates to:
  /// **'Export Board Pack PDF'**
  String get exportBoardPackPdf;

  /// No description provided for @comparePeriod.
  ///
  /// In en, this message translates to:
  /// **'Compare: Prior Period'**
  String get comparePeriod;

  /// No description provided for @compareYear.
  ///
  /// In en, this message translates to:
  /// **'Compare: Prior Year'**
  String get compareYear;

  /// Localization key for allCostCenters
  ///
  /// In en, this message translates to:
  /// **'All Cost Centers'**
  String get allCostCenters;

  /// Localization key for companyProfileTitle
  ///
  /// In en, this message translates to:
  /// **'Company Profile & Legal Entity'**
  String get companyProfileTitle;

  /// Localization key for companyProfileSubtitle
  ///
  /// In en, this message translates to:
  /// **'Primary trading entity information for official invoice headers, receipts, and UAE tax reports'**
  String get companyProfileSubtitle;

  /// No description provided for @trnNumberLabel.
  ///
  /// In en, this message translates to:
  /// **'Tax Registration Number (TRN)'**
  String get trnNumberLabel;

  /// No description provided for @lockBooksPriorTo.
  ///
  /// In en, this message translates to:
  /// **'Books Locked Prior to:'**
  String get lockBooksPriorTo;

  /// No description provided for @saveSettingsSuccess.
  ///
  /// In en, this message translates to:
  /// **'Settings updated successfully'**
  String get saveSettingsSuccess;

  /// No description provided for @runReport.
  ///
  /// In en, this message translates to:
  /// **'Run Report'**
  String get runReport;

  /// No description provided for @batchApprove.
  ///
  /// In en, this message translates to:
  /// **'Batch Approve'**
  String get batchApprove;

  /// No description provided for @saveBill.
  ///
  /// In en, this message translates to:
  /// **'Save Bill'**
  String get saveBill;

  /// No description provided for @saveAccount.
  ///
  /// In en, this message translates to:
  /// **'Save Account'**
  String get saveAccount;

  /// No description provided for @optimalStock.
  ///
  /// In en, this message translates to:
  /// **'Optimal'**
  String get optimalStock;

  /// Localization key for lowStock
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get lowStock;

  /// No description provided for @generalLedgerTrail.
  ///
  /// In en, this message translates to:
  /// **'General Ledger Trail'**
  String get generalLedgerTrail;

  /// No description provided for @selectCsvFile.
  ///
  /// In en, this message translates to:
  /// **'Select CSV File'**
  String get selectCsvFile;

  /// No description provided for @uploadReceiptPrompt.
  ///
  /// In en, this message translates to:
  /// **'Upload a CSV file containing lead coordinates, estimated deal amounts, and sales owners. Records will be automatically parsed and mapped into the Sales Pipeline.'**
  String get uploadReceiptPrompt;

  /// Localization key for inStock
  ///
  /// In en, this message translates to:
  /// **'In stock'**
  String get inStock;

  /// Localization key for outOfStock
  ///
  /// In en, this message translates to:
  /// **'Out of stock'**
  String get outOfStock;

  /// No description provided for @statusSubmitted.
  ///
  /// In en, this message translates to:
  /// **'Submitted'**
  String get statusSubmitted;

  /// No description provided for @statusReimbursed.
  ///
  /// In en, this message translates to:
  /// **'Reimbursed'**
  String get statusReimbursed;

  /// No description provided for @statusPosted.
  ///
  /// In en, this message translates to:
  /// **'Posted'**
  String get statusPosted;

  /// No description provided for @salesPipeline.
  ///
  /// In en, this message translates to:
  /// **'Sales Pipeline'**
  String get salesPipeline;

  /// No description provided for @searchOpportunity.
  ///
  /// In en, this message translates to:
  /// **'Search opportunity...'**
  String get searchOpportunity;

  /// No description provided for @totalStockValue.
  ///
  /// In en, this message translates to:
  /// **'Total stock value'**
  String get totalStockValue;

  /// No description provided for @statusApproved.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get statusApproved;

  /// No description provided for @statusRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get statusRejected;

  /// No description provided for @invoicePdfPreview.
  ///
  /// In en, this message translates to:
  /// **'Tax Invoice PDF Preview'**
  String get invoicePdfPreview;

  /// No description provided for @statusUnpaid.
  ///
  /// In en, this message translates to:
  /// **'Unpaid'**
  String get statusUnpaid;

  /// KPI label for payments this month
  ///
  /// In en, this message translates to:
  /// **'Paid This Month'**
  String get paidThisMonth;

  /// No description provided for @activeSkus.
  ///
  /// In en, this message translates to:
  /// **'Active SKUs'**
  String get activeSkus;

  /// No description provided for @belowReorderLevel.
  ///
  /// In en, this message translates to:
  /// **'Below reorder level'**
  String get belowReorderLevel;

  /// No description provided for @weightedAverageCost.
  ///
  /// In en, this message translates to:
  /// **'Weighted average cost'**
  String get weightedAverageCost;

  /// No description provided for @suggestedPoValue.
  ///
  /// In en, this message translates to:
  /// **'Suggested PO value'**
  String get suggestedPoValue;

  /// No description provided for @withOpenQuotations.
  ///
  /// In en, this message translates to:
  /// **'with open quotations'**
  String get withOpenQuotations;

  /// No description provided for @warehouses.
  ///
  /// In en, this message translates to:
  /// **'warehouses'**
  String get warehouses;

  /// No description provided for @statusPartial.
  ///
  /// In en, this message translates to:
  /// **'Partial'**
  String get statusPartial;

  /// No description provided for @statusLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get statusLow;

  /// No description provided for @allExpenses.
  ///
  /// In en, this message translates to:
  /// **'All Expenses'**
  String get allExpenses;

  /// No description provided for @myExpenses.
  ///
  /// In en, this message translates to:
  /// **'My expenses'**
  String get myExpenses;

  /// No description provided for @awaitingMyApproval.
  ///
  /// In en, this message translates to:
  /// **'Awaiting my approval'**
  String get awaitingMyApproval;

  /// No description provided for @toReimburse.
  ///
  /// In en, this message translates to:
  /// **'To reimburse'**
  String get toReimburse;

  /// No description provided for @topCategory.
  ///
  /// In en, this message translates to:
  /// **'Top category'**
  String get topCategory;

  /// No description provided for @thisMonth.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get thisMonth;

  /// No description provided for @approveSelected.
  ///
  /// In en, this message translates to:
  /// **'Approve selected'**
  String get approveSelected;

  /// No description provided for @reimburseSelected.
  ///
  /// In en, this message translates to:
  /// **'Reimburse selected'**
  String get reimburseSelected;

  /// No description provided for @newStockAdjustment.
  ///
  /// In en, this message translates to:
  /// **'New Stock Adjustment'**
  String get newStockAdjustment;

  /// No description provided for @newStockTransfer.
  ///
  /// In en, this message translates to:
  /// **'New Stock Transfer'**
  String get newStockTransfer;

  /// No description provided for @scanItemBarcode.
  ///
  /// In en, this message translates to:
  /// **'Scan Item Barcode'**
  String get scanItemBarcode;

  /// No description provided for @mobileReceiptCamera.
  ///
  /// In en, this message translates to:
  /// **'Mobile Receipt Camera'**
  String get mobileReceiptCamera;

  /// No description provided for @vsLastYear.
  ///
  /// In en, this message translates to:
  /// **'vs last year'**
  String get vsLastYear;

  /// No description provided for @revenueVsExpenses6Months.
  ///
  /// In en, this message translates to:
  /// **'Revenue vs Expenses (last 6 months)'**
  String get revenueVsExpenses6Months;

  /// No description provided for @revenue.
  ///
  /// In en, this message translates to:
  /// **'Revenue'**
  String get revenue;

  /// No description provided for @receivablesAgeing.
  ///
  /// In en, this message translates to:
  /// **'Receivables Ageing'**
  String get receivablesAgeing;

  /// No description provided for @ageingCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current'**
  String get ageingCurrent;

  /// No description provided for @ageing1to30Days.
  ///
  /// In en, this message translates to:
  /// **'1-30 days'**
  String get ageing1to30Days;

  /// No description provided for @ageing31to60Days.
  ///
  /// In en, this message translates to:
  /// **'31-60 days'**
  String get ageing31to60Days;

  /// No description provided for @ageing61to90Days.
  ///
  /// In en, this message translates to:
  /// **'61-90 days'**
  String get ageing61to90Days;

  /// No description provided for @ageing90PlusDays.
  ///
  /// In en, this message translates to:
  /// **'90+ days'**
  String get ageing90PlusDays;

  /// No description provided for @typeInvoice.
  ///
  /// In en, this message translates to:
  /// **'Invoice'**
  String get typeInvoice;

  /// No description provided for @typeReceipt.
  ///
  /// In en, this message translates to:
  /// **'Receipt'**
  String get typeReceipt;

  /// No description provided for @typeBill.
  ///
  /// In en, this message translates to:
  /// **'Bill'**
  String get typeBill;

  /// No description provided for @statusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get statusPending;

  /// No description provided for @statusActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get statusActive;

  /// No description provided for @statusMatched.
  ///
  /// In en, this message translates to:
  /// **'Matched'**
  String get statusMatched;

  /// No description provided for @statusUnreconciled.
  ///
  /// In en, this message translates to:
  /// **'Unreconciled'**
  String get statusUnreconciled;

  /// No description provided for @statusInStock.
  ///
  /// In en, this message translates to:
  /// **'In stock'**
  String get statusInStock;

  /// No description provided for @statusOutOfStock.
  ///
  /// In en, this message translates to:
  /// **'Out of stock'**
  String get statusOutOfStock;

  /// No description provided for @statusOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get statusOpen;

  /// No description provided for @statusClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get statusClosed;

  /// No description provided for @colCode.
  ///
  /// In en, this message translates to:
  /// **'CODE'**
  String get colCode;

  /// No description provided for @colVendorName.
  ///
  /// In en, this message translates to:
  /// **'VENDOR NAME'**
  String get colVendorName;

  /// No description provided for @colTrn.
  ///
  /// In en, this message translates to:
  /// **'TRN'**
  String get colTrn;

  /// No description provided for @colPaymentTerms.
  ///
  /// In en, this message translates to:
  /// **'PAYMENT TERMS'**
  String get colPaymentTerms;

  /// No description provided for @colOpenPayables.
  ///
  /// In en, this message translates to:
  /// **'OPEN PAYABLES'**
  String get colOpenPayables;

  /// No description provided for @colActions.
  ///
  /// In en, this message translates to:
  /// **'ACTIONS'**
  String get colActions;

  /// No description provided for @colBillNo.
  ///
  /// In en, this message translates to:
  /// **'BILL #'**
  String get colBillNo;

  /// No description provided for @colBillDate.
  ///
  /// In en, this message translates to:
  /// **'BILL DATE'**
  String get colBillDate;

  /// No description provided for @colDueDate.
  ///
  /// In en, this message translates to:
  /// **'DUE DATE'**
  String get colDueDate;

  /// No description provided for @colPaymentNo.
  ///
  /// In en, this message translates to:
  /// **'PAYMENT #'**
  String get colPaymentNo;

  /// No description provided for @colMethod.
  ///
  /// In en, this message translates to:
  /// **'METHOD'**
  String get colMethod;

  /// No description provided for @colClaimNo.
  ///
  /// In en, this message translates to:
  /// **'CLAIM #'**
  String get colClaimNo;

  /// No description provided for @colCategory.
  ///
  /// In en, this message translates to:
  /// **'CATEGORY'**
  String get colCategory;

  /// No description provided for @colReceipt.
  ///
  /// In en, this message translates to:
  /// **'RECEIPT'**
  String get colReceipt;

  /// Localization key for colItem
  ///
  /// In en, this message translates to:
  /// **'Item'**
  String get colItem;

  /// No description provided for @colOnHand.
  ///
  /// In en, this message translates to:
  /// **'ON HAND'**
  String get colOnHand;

  /// No description provided for @colReorderLevel.
  ///
  /// In en, this message translates to:
  /// **'REORDER LEVEL'**
  String get colReorderLevel;

  /// No description provided for @colAccountName.
  ///
  /// In en, this message translates to:
  /// **'Account Name'**
  String get colAccountName;

  /// No description provided for @colParent.
  ///
  /// In en, this message translates to:
  /// **'Parent'**
  String get colParent;

  /// No description provided for @colBalanceAed.
  ///
  /// In en, this message translates to:
  /// **'Balance (AED)'**
  String get colBalanceAed;

  /// No description provided for @searchAccount.
  ///
  /// In en, this message translates to:
  /// **'Search account...'**
  String get searchAccount;

  /// No description provided for @termsDueOnReceipt.
  ///
  /// In en, this message translates to:
  /// **'Due on Receipt'**
  String get termsDueOnReceipt;

  /// No description provided for @termsNet15.
  ///
  /// In en, this message translates to:
  /// **'Net 15'**
  String get termsNet15;

  /// No description provided for @termsNet30.
  ///
  /// In en, this message translates to:
  /// **'Net 30'**
  String get termsNet30;

  /// No description provided for @termsNet60.
  ///
  /// In en, this message translates to:
  /// **'Net 60'**
  String get termsNet60;

  /// No description provided for @previewPdf.
  ///
  /// In en, this message translates to:
  /// **'Preview PDF'**
  String get previewPdf;

  /// Localization key for saveAndSend
  ///
  /// In en, this message translates to:
  /// **'Save & Send'**
  String get saveAndSend;

  /// Localization key for importAndAutoMatch
  ///
  /// In en, this message translates to:
  /// **'Import & Auto-Match'**
  String get importAndAutoMatch;

  /// Localization key for loadSampleCsv
  ///
  /// In en, this message translates to:
  /// **'Load Sample CSV'**
  String get loadSampleCsv;

  /// No description provided for @quickQuotation.
  ///
  /// In en, this message translates to:
  /// **'Quick Quotation'**
  String get quickQuotation;

  /// No description provided for @menuTooltip.
  ///
  /// In en, this message translates to:
  /// **'Menu'**
  String get menuTooltip;

  /// No description provided for @exportCoaXlsxPrompt.
  ///
  /// In en, this message translates to:
  /// **'Exporting Chart of Accounts to Excel (.xlsx)'**
  String get exportCoaXlsxPrompt;

  /// No description provided for @importCoaXlsxPrompt.
  ///
  /// In en, this message translates to:
  /// **'Importing Chart of Accounts from Excel template (.xlsx)'**
  String get importCoaXlsxPrompt;

  /// No description provided for @importAction.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get importAction;

  /// No description provided for @colEmployee.
  ///
  /// In en, this message translates to:
  /// **'EMPLOYEE'**
  String get colEmployee;

  /// No description provided for @whDubai.
  ///
  /// In en, this message translates to:
  /// **'Dubai WH'**
  String get whDubai;

  /// No description provided for @whRiyadh.
  ///
  /// In en, this message translates to:
  /// **'Riyadh WH'**
  String get whRiyadh;

  /// No description provided for @colAvgCost.
  ///
  /// In en, this message translates to:
  /// **'Avg cost'**
  String get colAvgCost;

  /// No description provided for @colValueAed.
  ///
  /// In en, this message translates to:
  /// **'Value (AED)'**
  String get colValueAed;

  /// No description provided for @newInventorySku.
  ///
  /// In en, this message translates to:
  /// **'New Inventory SKU'**
  String get newInventorySku;

  /// No description provided for @saveSku.
  ///
  /// In en, this message translates to:
  /// **'Save SKU'**
  String get saveSku;

  /// No description provided for @collapseSidebar.
  ///
  /// In en, this message translates to:
  /// **'Collapse sidebar'**
  String get collapseSidebar;

  /// No description provided for @expandSidebar.
  ///
  /// In en, this message translates to:
  /// **'Expand sidebar'**
  String get expandSidebar;

  /// No description provided for @languageAndRegion.
  ///
  /// In en, this message translates to:
  /// **'Language & Region'**
  String get languageAndRegion;

  /// No description provided for @usersAndRoles.
  ///
  /// In en, this message translates to:
  /// **'Users & Roles'**
  String get usersAndRoles;

  /// No description provided for @companyAndSystemSettings.
  ///
  /// In en, this message translates to:
  /// **'Company & System Settings'**
  String get companyAndSystemSettings;

  /// No description provided for @companyProfileUpdated.
  ///
  /// In en, this message translates to:
  /// **'Company profile updated successfully'**
  String get companyProfileUpdated;

  /// No description provided for @companyLogoUploaded.
  ///
  /// In en, this message translates to:
  /// **'Company logo uploaded successfully'**
  String get companyLogoUploaded;

  /// No description provided for @companyLogoRemoved.
  ///
  /// In en, this message translates to:
  /// **'Company logo removed'**
  String get companyLogoRemoved;

  /// No description provided for @uploadNewLogo.
  ///
  /// In en, this message translates to:
  /// **'Upload New Logo'**
  String get uploadNewLogo;

  /// No description provided for @removeLogo.
  ///
  /// In en, this message translates to:
  /// **'Remove Logo'**
  String get removeLogo;

  /// No description provided for @reset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get reset;

  /// No description provided for @validationRequired.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get validationRequired;

  /// No description provided for @validationTrn15Digits.
  ///
  /// In en, this message translates to:
  /// **'UAE TRN must be 15 digits'**
  String get validationTrn15Digits;

  /// No description provided for @emirateDubai.
  ///
  /// In en, this message translates to:
  /// **'Dubai'**
  String get emirateDubai;

  /// No description provided for @emirateAbuDhabi.
  ///
  /// In en, this message translates to:
  /// **'Abu Dhabi'**
  String get emirateAbuDhabi;

  /// No description provided for @emirateSharjah.
  ///
  /// In en, this message translates to:
  /// **'Sharjah'**
  String get emirateSharjah;

  /// No description provided for @emirateAjman.
  ///
  /// In en, this message translates to:
  /// **'Ajman'**
  String get emirateAjman;

  /// No description provided for @emirateRasAlKhaimah.
  ///
  /// In en, this message translates to:
  /// **'Ras Al Khaimah'**
  String get emirateRasAlKhaimah;

  /// No description provided for @emirateFujairah.
  ///
  /// In en, this message translates to:
  /// **'Fujairah'**
  String get emirateFujairah;

  /// No description provided for @emirateUmmAlQuwain.
  ///
  /// In en, this message translates to:
  /// **'Umm Al Quwain'**
  String get emirateUmmAlQuwain;

  /// No description provided for @currencyAedFull.
  ///
  /// In en, this message translates to:
  /// **'AED - United Arab Emirates Dirham'**
  String get currencyAedFull;

  /// No description provided for @currencyUsdFull.
  ///
  /// In en, this message translates to:
  /// **'USD - US Dollar'**
  String get currencyUsdFull;

  /// No description provided for @currencyAedParen.
  ///
  /// In en, this message translates to:
  /// **'AED (UAE Dirham)'**
  String get currencyAedParen;

  /// No description provided for @currencySarParen.
  ///
  /// In en, this message translates to:
  /// **'SAR (Saudi Riyal)'**
  String get currencySarParen;

  /// No description provided for @currencyUsdParen.
  ///
  /// In en, this message translates to:
  /// **'USD (US Dollar)'**
  String get currencyUsdParen;

  /// No description provided for @fiscalYearsAndLocking.
  ///
  /// In en, this message translates to:
  /// **'Fiscal Years & Period Locking'**
  String get fiscalYearsAndLocking;

  /// No description provided for @fiscalYearsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Configure accounting financial periods and book closure cutoffs'**
  String get fiscalYearsSubtitle;

  /// No description provided for @fiscalYear.
  ///
  /// In en, this message translates to:
  /// **'Fiscal Year'**
  String get fiscalYear;

  /// No description provided for @startDate.
  ///
  /// In en, this message translates to:
  /// **'Start Date'**
  String get startDate;

  /// No description provided for @endDate.
  ///
  /// In en, this message translates to:
  /// **'End Date'**
  String get endDate;

  /// No description provided for @uaeVatRatesRegs.
  ///
  /// In en, this message translates to:
  /// **'UAE FTA VAT Rates & Regulations'**
  String get uaeVatRatesRegs;

  /// No description provided for @uaeVatSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Federal Tax Authority (FTA) statutory rates for VAT 201 return reporting'**
  String get uaeVatSubtitle;

  /// No description provided for @currenciesAndRates.
  ///
  /// In en, this message translates to:
  /// **'Currencies & Exchange Rates'**
  String get currenciesAndRates;

  /// No description provided for @currenciesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Multi-currency conversion rates with AED functional base currency'**
  String get currenciesSubtitle;

  /// No description provided for @updateRates.
  ///
  /// In en, this message translates to:
  /// **'Update Rates'**
  String get updateRates;

  /// No description provided for @ratesSynced.
  ///
  /// In en, this message translates to:
  /// **'Central Bank of the UAE exchange rates synced'**
  String get ratesSynced;

  /// No description provided for @rateToAed.
  ///
  /// In en, this message translates to:
  /// **'Rate (to 1.00 AED)'**
  String get rateToAed;

  /// No description provided for @docNumberSeries.
  ///
  /// In en, this message translates to:
  /// **'Document Number Series'**
  String get docNumberSeries;

  /// No description provided for @docNumberSeriesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sequential numbering patterns and prefixes across all modules'**
  String get docNumberSeriesSubtitle;

  /// No description provided for @docType.
  ///
  /// In en, this message translates to:
  /// **'Document Type'**
  String get docType;

  /// No description provided for @prefix.
  ///
  /// In en, this message translates to:
  /// **'Prefix'**
  String get prefix;

  /// No description provided for @nextSequential.
  ///
  /// In en, this message translates to:
  /// **'Next Sequential'**
  String get nextSequential;

  /// No description provided for @sampleDocNumber.
  ///
  /// In en, this message translates to:
  /// **'Sample Document Number'**
  String get sampleDocNumber;

  /// No description provided for @usersAndPermissions.
  ///
  /// In en, this message translates to:
  /// **'Users & Role-Based Permissions'**
  String get usersAndPermissions;

  /// No description provided for @usersAndPermissionsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Manage authorized users, segregation of duties, and module rights'**
  String get usersAndPermissionsSubtitle;

  /// No description provided for @inviteUserBtn.
  ///
  /// In en, this message translates to:
  /// **'+ Invite User'**
  String get inviteUserBtn;

  /// No description provided for @inviteTeamMember.
  ///
  /// In en, this message translates to:
  /// **'Invite Team Member'**
  String get inviteTeamMember;

  /// No description provided for @fullName.
  ///
  /// In en, this message translates to:
  /// **'Full Name'**
  String get fullName;

  /// No description provided for @emailAddress.
  ///
  /// In en, this message translates to:
  /// **'Email Address'**
  String get emailAddress;

  /// No description provided for @roleDirective.
  ///
  /// In en, this message translates to:
  /// **'Role Directive'**
  String get roleDirective;

  /// No description provided for @roleAccountant.
  ///
  /// In en, this message translates to:
  /// **'Accountant'**
  String get roleAccountant;

  /// No description provided for @roleSalesRepresentative.
  ///
  /// In en, this message translates to:
  /// **'Sales Representative'**
  String get roleSalesRepresentative;

  /// No description provided for @roleWarehouseManager.
  ///
  /// In en, this message translates to:
  /// **'Warehouse Manager'**
  String get roleWarehouseManager;

  /// No description provided for @roleController.
  ///
  /// In en, this message translates to:
  /// **'Controller'**
  String get roleController;

  /// No description provided for @sendInvite.
  ///
  /// In en, this message translates to:
  /// **'Send Invite'**
  String get sendInvite;

  /// No description provided for @securityAuditTrail.
  ///
  /// In en, this message translates to:
  /// **'Security & Audit Log Trail'**
  String get securityAuditTrail;

  /// No description provided for @securityAuditSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Immutable chronological trace of user operations and system posts'**
  String get securityAuditSubtitle;

  /// No description provided for @colTimestamp.
  ///
  /// In en, this message translates to:
  /// **'Timestamp'**
  String get colTimestamp;

  /// No description provided for @colUser.
  ///
  /// In en, this message translates to:
  /// **'User'**
  String get colUser;

  /// No description provided for @colAction.
  ///
  /// In en, this message translates to:
  /// **'Action'**
  String get colAction;

  /// No description provided for @colDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get colDetails;

  /// No description provided for @colIpAddress.
  ///
  /// In en, this message translates to:
  /// **'IP Address'**
  String get colIpAddress;

  /// No description provided for @adjustmentNo.
  ///
  /// In en, this message translates to:
  /// **'Adjustment No.'**
  String get adjustmentNo;

  /// No description provided for @reasonLabel.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get reasonLabel;

  /// Adjustment reason Stock Count Variance
  ///
  /// In en, this message translates to:
  /// **'Stock Count Variance'**
  String get reasonStockCount;

  /// No description provided for @reasonDamagedGoods.
  ///
  /// In en, this message translates to:
  /// **'Damaged goods'**
  String get reasonDamagedGoods;

  /// No description provided for @reasonSurplus.
  ///
  /// In en, this message translates to:
  /// **'Surplus'**
  String get reasonSurplus;

  /// No description provided for @reasonWriteOff.
  ///
  /// In en, this message translates to:
  /// **'Write-off'**
  String get reasonWriteOff;

  /// No description provided for @reasonInternalConsumption.
  ///
  /// In en, this message translates to:
  /// **'Internal consumption'**
  String get reasonInternalConsumption;

  /// No description provided for @reasonTheftLoss.
  ///
  /// In en, this message translates to:
  /// **'Theft / Loss'**
  String get reasonTheftLoss;

  /// No description provided for @physicalInventoryCount.
  ///
  /// In en, this message translates to:
  /// **'Physical Inventory Count (Load All)'**
  String get physicalInventoryCount;

  /// No description provided for @pleaseAddLineItem.
  ///
  /// In en, this message translates to:
  /// **'Please add at least one line item.'**
  String get pleaseAddLineItem;

  /// No description provided for @warehousesCannotBeIdentical.
  ///
  /// In en, this message translates to:
  /// **'From and To warehouse cannot be identical.'**
  String get warehousesCannotBeIdentical;

  /// No description provided for @fromWarehouse.
  ///
  /// In en, this message translates to:
  /// **'From Warehouse'**
  String get fromWarehouse;

  /// No description provided for @toWarehouse.
  ///
  /// In en, this message translates to:
  /// **'To Warehouse'**
  String get toWarehouse;

  /// No description provided for @transferNo.
  ///
  /// In en, this message translates to:
  /// **'Transfer No.'**
  String get transferNo;

  /// No description provided for @dispatchTransfer.
  ///
  /// In en, this message translates to:
  /// **'Dispatch Transfer'**
  String get dispatchTransfer;

  /// No description provided for @saveProgress.
  ///
  /// In en, this message translates to:
  /// **'Save Progress'**
  String get saveProgress;

  /// No description provided for @scanBarcode.
  ///
  /// In en, this message translates to:
  /// **'Scan Barcode'**
  String get scanBarcode;

  /// No description provided for @addLineItem.
  ///
  /// In en, this message translates to:
  /// **'Add Line Item'**
  String get addLineItem;

  /// No description provided for @systemQty.
  ///
  /// In en, this message translates to:
  /// **'System Qty'**
  String get systemQty;

  /// No description provided for @countedQty.
  ///
  /// In en, this message translates to:
  /// **'Counted Qty'**
  String get countedQty;

  /// No description provided for @totalTransferValue.
  ///
  /// In en, this message translates to:
  /// **'Total transfer value'**
  String get totalTransferValue;

  /// No description provided for @netValueImpact.
  ///
  /// In en, this message translates to:
  /// **'Net value impact'**
  String get netValueImpact;

  /// No description provided for @searchSkuBarcode.
  ///
  /// In en, this message translates to:
  /// **'Search SKU / name / barcode...'**
  String get searchSkuBarcode;

  /// No description provided for @allWarehouses.
  ///
  /// In en, this message translates to:
  /// **'All warehouses'**
  String get allWarehouses;

  /// No description provided for @allCategories.
  ///
  /// In en, this message translates to:
  /// **'All categories'**
  String get allCategories;

  /// No description provided for @allStatus.
  ///
  /// In en, this message translates to:
  /// **'All Status'**
  String get allStatus;

  /// No description provided for @quickTestBarcodes.
  ///
  /// In en, this message translates to:
  /// **'Quick Test Barcodes:'**
  String get quickTestBarcodes;

  /// No description provided for @enterBarcodeSku.
  ///
  /// In en, this message translates to:
  /// **'Enter barcode or SKU (e.g. 629104800130)'**
  String get enterBarcodeSku;

  /// Scan button label
  ///
  /// In en, this message translates to:
  /// **'Scan'**
  String get scanBtn;

  /// No description provided for @noInventoryItemsFound.
  ///
  /// In en, this message translates to:
  /// **'No inventory items found matching filters.'**
  String get noInventoryItemsFound;

  /// No description provided for @noStockMovementsRecorded.
  ///
  /// In en, this message translates to:
  /// **'No stock movements recorded for this filter.'**
  String get noStockMovementsRecorded;

  /// No description provided for @exportStockSummaryExcel.
  ///
  /// In en, this message translates to:
  /// **'Exporting stock summary to Excel/CSV...'**
  String get exportStockSummaryExcel;

  /// No description provided for @adjustmentAccount.
  ///
  /// In en, this message translates to:
  /// **'Adjustment Account'**
  String get adjustmentAccount;

  /// No description provided for @balanceQty.
  ///
  /// In en, this message translates to:
  /// **'Balance Qty'**
  String get balanceQty;

  /// No description provided for @transferQty.
  ///
  /// In en, this message translates to:
  /// **'Transfer Qty'**
  String get transferQty;

  /// No description provided for @claimApproved.
  ///
  /// In en, this message translates to:
  /// **'Expense claim approved.'**
  String get claimApproved;

  /// No description provided for @claimReimbursedPayroll.
  ///
  /// In en, this message translates to:
  /// **'Expense reimbursed via payroll / bank transfer.'**
  String get claimReimbursedPayroll;

  /// No description provided for @rejectExpenseClaim.
  ///
  /// In en, this message translates to:
  /// **'Reject Expense Claim'**
  String get rejectExpenseClaim;

  /// No description provided for @enterRejectionReason.
  ///
  /// In en, this message translates to:
  /// **'Enter rejection reason for the employee:'**
  String get enterRejectionReason;

  /// No description provided for @postToGl.
  ///
  /// In en, this message translates to:
  /// **'Post to General Ledger'**
  String get postToGl;

  /// No description provided for @selectReceiptDocument.
  ///
  /// In en, this message translates to:
  /// **'Select Receipt Document:'**
  String get selectReceiptDocument;

  /// No description provided for @tapToCaptureAttach.
  ///
  /// In en, this message translates to:
  /// **'Tap to capture & attach'**
  String get tapToCaptureAttach;

  /// No description provided for @noExpensesFoundTab.
  ///
  /// In en, this message translates to:
  /// **'No expenses found for this tab.'**
  String get noExpensesFoundTab;

  /// No description provided for @exportingExpensesExcel.
  ///
  /// In en, this message translates to:
  /// **'Exporting expenses to Excel...'**
  String get exportingExpensesExcel;

  /// No description provided for @employeePayee.
  ///
  /// In en, this message translates to:
  /// **'Employee / Payee'**
  String get employeePayee;

  /// No description provided for @paidBy.
  ///
  /// In en, this message translates to:
  /// **'Paid by'**
  String get paidBy;

  /// No description provided for @purpose.
  ///
  /// In en, this message translates to:
  /// **'Purpose'**
  String get purpose;

  /// No description provided for @receiptDate.
  ///
  /// In en, this message translates to:
  /// **'Receipt Date'**
  String get receiptDate;

  /// No description provided for @submitForApproval.
  ///
  /// In en, this message translates to:
  /// **'Submit for Approval'**
  String get submitForApproval;

  /// No description provided for @expenseAccount.
  ///
  /// In en, this message translates to:
  /// **'Expense Account'**
  String get expenseAccount;

  /// No description provided for @expenseNo.
  ///
  /// In en, this message translates to:
  /// **'Expense No.'**
  String get expenseNo;

  /// No description provided for @pleaseSelectCustomer.
  ///
  /// In en, this message translates to:
  /// **'Please select a customer'**
  String get pleaseSelectCustomer;

  /// No description provided for @exportingInvoicesCsv.
  ///
  /// In en, this message translates to:
  /// **'Exporting invoices to CSV...'**
  String get exportingInvoicesCsv;

  /// No description provided for @noInvoicesFound.
  ///
  /// In en, this message translates to:
  /// **'No invoices found matching criteria'**
  String get noInvoicesFound;

  /// No description provided for @noOpenInvoicesCustomer.
  ///
  /// In en, this message translates to:
  /// **'No open invoices found for this customer.'**
  String get noOpenInvoicesCustomer;

  /// No description provided for @searchInvoiceCustomer.
  ///
  /// In en, this message translates to:
  /// **'Search invoice / customer...'**
  String get searchInvoiceCustomer;

  /// No description provided for @amountReceivedGreaterZero.
  ///
  /// In en, this message translates to:
  /// **'Amount received must be greater than zero'**
  String get amountReceivedGreaterZero;

  /// No description provided for @appliedExceedsReceived.
  ///
  /// In en, this message translates to:
  /// **'Total applied exceeds amount received.'**
  String get appliedExceedsReceived;

  /// No description provided for @depositTo.
  ///
  /// In en, this message translates to:
  /// **'Deposit To'**
  String get depositTo;

  /// No description provided for @amountReceived.
  ///
  /// In en, this message translates to:
  /// **'Amount Received'**
  String get amountReceived;

  /// No description provided for @referenceChequeNo.
  ///
  /// In en, this message translates to:
  /// **'Reference / Cheque No.'**
  String get referenceChequeNo;

  /// No description provided for @invoiceDate.
  ///
  /// In en, this message translates to:
  /// **'Invoice Date'**
  String get invoiceDate;

  /// No description provided for @notesToCustomer.
  ///
  /// In en, this message translates to:
  /// **'Notes to customer'**
  String get notesToCustomer;

  /// No description provided for @discPct.
  ///
  /// In en, this message translates to:
  /// **'Disc %'**
  String get discPct;

  /// No description provided for @vatRate.
  ///
  /// In en, this message translates to:
  /// **'VAT %'**
  String get vatRate;

  /// No description provided for @lineTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get lineTotal;

  /// No description provided for @taxInvoiceTitle.
  ///
  /// In en, this message translates to:
  /// **'TAX INVOICE'**
  String get taxInvoiceTitle;

  /// No description provided for @invoiceTo.
  ///
  /// In en, this message translates to:
  /// **'BILL TO:'**
  String get invoiceTo;

  /// No description provided for @notesAndBankDetails.
  ///
  /// In en, this message translates to:
  /// **'Notes & Bank Details:'**
  String get notesAndBankDetails;

  /// No description provided for @paymentTermsHeader.
  ///
  /// In en, this message translates to:
  /// **'PAYMENT TERMS:'**
  String get paymentTermsHeader;

  /// No description provided for @stageChangedTo.
  ///
  /// In en, this message translates to:
  /// **'Stage changed to'**
  String get stageChangedTo;

  /// No description provided for @oppMarkedLost.
  ///
  /// In en, this message translates to:
  /// **'Opportunity marked as Lost'**
  String get oppMarkedLost;

  /// No description provided for @logCallMeetingNote.
  ///
  /// In en, this message translates to:
  /// **'Log a call, meeting or note...'**
  String get logCallMeetingNote;

  /// No description provided for @noQuotationsGenerated.
  ///
  /// In en, this message translates to:
  /// **'No quotations generated yet.'**
  String get noQuotationsGenerated;

  /// No description provided for @noPrimaryContactLinked.
  ///
  /// In en, this message translates to:
  /// **'No primary contact linked.'**
  String get noPrimaryContactLinked;

  /// No description provided for @createQuotation.
  ///
  /// In en, this message translates to:
  /// **'+ Quotation'**
  String get createQuotation;

  /// No description provided for @winProbabilityLabel.
  ///
  /// In en, this message translates to:
  /// **'Win Probability'**
  String get winProbabilityLabel;

  /// No description provided for @journalReference.
  ///
  /// In en, this message translates to:
  /// **'Journal Reference'**
  String get journalReference;

  /// No description provided for @noJournalTransactionsFound.
  ///
  /// In en, this message translates to:
  /// **'No journal transactions found for this account.'**
  String get noJournalTransactionsFound;

  /// No description provided for @reconciliationComplete.
  ///
  /// In en, this message translates to:
  /// **'Reconciliation Complete'**
  String get reconciliationComplete;

  /// No description provided for @reconciliationProgressSaved.
  ///
  /// In en, this message translates to:
  /// **'Reconciliation progress saved successfully'**
  String get reconciliationProgressSaved;

  /// No description provided for @postAndClearEntry.
  ///
  /// In en, this message translates to:
  /// **'Post & Clear Entry'**
  String get postAndClearEntry;

  /// No description provided for @card.
  ///
  /// In en, this message translates to:
  /// **'Card'**
  String get card;

  /// No description provided for @topLevelGroup.
  ///
  /// In en, this message translates to:
  /// **'— None (Top-level Group) —'**
  String get topLevelGroup;

  /// No description provided for @accountTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Account Type'**
  String get accountTypeLabel;

  /// No description provided for @selectPeriod.
  ///
  /// In en, this message translates to:
  /// **'Select Period'**
  String get selectPeriod;

  /// No description provided for @periodYtd.
  ///
  /// In en, this message translates to:
  /// **'Year to Date (01-Jan to 31-Oct 2026)'**
  String get periodYtd;

  /// No description provided for @periodThisMonth.
  ///
  /// In en, this message translates to:
  /// **'This Month (October 2026)'**
  String get periodThisMonth;

  /// No description provided for @periodQ3.
  ///
  /// In en, this message translates to:
  /// **'Q3 2026 (01-Jul to 30-Sep 2026)'**
  String get periodQ3;

  /// No description provided for @comparePriorYear.
  ///
  /// In en, this message translates to:
  /// **'Compare: Prior Year'**
  String get comparePriorYear;

  /// No description provided for @comparePriorPeriod.
  ///
  /// In en, this message translates to:
  /// **'Compare: Prior Period'**
  String get comparePriorPeriod;

  /// No description provided for @compareBudget.
  ///
  /// In en, this message translates to:
  /// **'Compare: Budget'**
  String get compareBudget;

  /// No description provided for @compareNone.
  ///
  /// In en, this message translates to:
  /// **'Compare: None'**
  String get compareNone;

  /// No description provided for @costCenterSales.
  ///
  /// In en, this message translates to:
  /// **'Sales'**
  String get costCenterSales;

  /// No description provided for @costCenterOperations.
  ///
  /// In en, this message translates to:
  /// **'Operations'**
  String get costCenterOperations;

  /// No description provided for @costCenterAdmin.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get costCenterAdmin;

  /// No description provided for @run.
  ///
  /// In en, this message translates to:
  /// **'Run'**
  String get run;

  /// No description provided for @colAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get colAccount;

  /// No description provided for @colChangePct.
  ///
  /// In en, this message translates to:
  /// **'Change %'**
  String get colChangePct;

  /// No description provided for @entryNo.
  ///
  /// In en, this message translates to:
  /// **'Entry #'**
  String get entryNo;

  /// No description provided for @boardPackSuccess.
  ///
  /// In en, this message translates to:
  /// **'Board Pack PDF generated and downloaded successfully.'**
  String get boardPackSuccess;

  /// No description provided for @financialStatements.
  ///
  /// In en, this message translates to:
  /// **'Financial Statements'**
  String get financialStatements;

  /// No description provided for @taxCompliance.
  ///
  /// In en, this message translates to:
  /// **'Tax & Compliance'**
  String get taxCompliance;

  /// No description provided for @pnlDesc.
  ///
  /// In en, this message translates to:
  /// **'Trading revenue, cost of goods sold (COGS), operating expenses, and net profit margins'**
  String get pnlDesc;

  /// No description provided for @balanceSheetDesc.
  ///
  /// In en, this message translates to:
  /// **'Assets, liabilities, and retained earnings equity summary'**
  String get balanceSheetDesc;

  /// No description provided for @trialBalanceDesc.
  ///
  /// In en, this message translates to:
  /// **'Complete listing of all debit and credit account balances verifying ledger equilibrium'**
  String get trialBalanceDesc;

  /// No description provided for @vatReturnDesc.
  ///
  /// In en, this message translates to:
  /// **'Box-by-box breakdown of 5% standard rated sales, zero rated supplies, and recoverable input VAT'**
  String get vatReturnDesc;

  /// No description provided for @bankStatementImportedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Bank statement imported successfully.'**
  String get bankStatementImportedSuccess;

  /// Localization key for companyLegalName
  ///
  /// In en, this message translates to:
  /// **'Company Legal Name *'**
  String get companyLegalName;

  /// Localization key for taxRegistrationNumberTrn
  ///
  /// In en, this message translates to:
  /// **'Tax Registration Number (TRN) *'**
  String get taxRegistrationNumberTrn;

  /// Localization key for tradeLicenseCommercialReg
  ///
  /// In en, this message translates to:
  /// **'Trade License / Commercial Reg *'**
  String get tradeLicenseCommercialReg;

  /// Localization key for corporateTaxTrn
  ///
  /// In en, this message translates to:
  /// **'Corporate Tax TRN'**
  String get corporateTaxTrn;

  /// Localization key for registeredAddress
  ///
  /// In en, this message translates to:
  /// **'Registered Address *'**
  String get registeredAddress;

  /// Localization key for emirateLabel
  ///
  /// In en, this message translates to:
  /// **'Emirate *'**
  String get emirateLabel;

  /// Localization key for primaryEmailLabel
  ///
  /// In en, this message translates to:
  /// **'Primary Email *'**
  String get primaryEmailLabel;

  /// Localization key for validEmailRequired
  ///
  /// In en, this message translates to:
  /// **'Valid email required'**
  String get validEmailRequired;

  /// Localization key for phoneNumberLabel
  ///
  /// In en, this message translates to:
  /// **'Phone Number *'**
  String get phoneNumberLabel;

  /// Localization key for websiteLabel
  ///
  /// In en, this message translates to:
  /// **'Website'**
  String get websiteLabel;

  /// Localization key for functionalBaseCurrency
  ///
  /// In en, this message translates to:
  /// **'Functional Base Currency *'**
  String get functionalBaseCurrency;

  /// Localization key for companyLogo
  ///
  /// In en, this message translates to:
  /// **'Company Logo'**
  String get companyLogo;

  /// Localization key for companyLogoHint
  ///
  /// In en, this message translates to:
  /// **'Displayed on printed tax invoices, quotations, customer receipts, and financial reports. Recommended size: 300x100px. PNG, JPG or SVG format.'**
  String get companyLogoHint;

  /// Localization key for ftaActive
  ///
  /// In en, this message translates to:
  /// **'FTA Active'**
  String get ftaActive;

  /// Localization key for booksLockedPriorTo
  ///
  /// In en, this message translates to:
  /// **'Books Locked Prior to: 31-Dec-2025'**
  String get booksLockedPriorTo;

  /// Localization key for booksLockedDesc
  ///
  /// In en, this message translates to:
  /// **'General Ledger journal vouchers and invoices dated on or prior to this date cannot be modified or deleted without financial controller clearance.'**
  String get booksLockedDesc;

  /// Localization key for openCurrentStatus
  ///
  /// In en, this message translates to:
  /// **'Open (Current)'**
  String get openCurrentStatus;

  /// Localization key for activeRate
  ///
  /// In en, this message translates to:
  /// **'Active Rate'**
  String get activeRate;

  /// Localization key for baseCurrency
  ///
  /// In en, this message translates to:
  /// **'Base Currency'**
  String get baseCurrency;

  /// Localization key for colRateAed
  ///
  /// In en, this message translates to:
  /// **'Rate (to 1.00 AED)'**
  String get colRateAed;

  /// Localization key for invitationSent
  ///
  /// In en, this message translates to:
  /// **'Invitation sent to'**
  String get invitationSent;

  /// Localization key for asRole
  ///
  /// In en, this message translates to:
  /// **'as'**
  String get asRole;

  /// Localization key for immutableAuditTrace
  ///
  /// In en, this message translates to:
  /// **'Immutable chronological trace of user operations and system posts'**
  String get immutableAuditTrace;

  /// Localization key for currency
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get currency;

  /// Localization key for currencyName
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get currencyName;

  /// Localization key for colCurrency
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get colCurrency;

  /// Localization key for colCurrencyName
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get colCurrencyName;

  /// Adjustment reason Expired
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get reasonExpired;

  /// Localization key for reasonOpeningBalance
  ///
  /// In en, this message translates to:
  /// **'Opening balance'**
  String get reasonOpeningBalance;

  /// Adjustment reason Other
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get reasonOther;

  /// Localization key for valueImpactAed
  ///
  /// In en, this message translates to:
  /// **'Value impact (AED)'**
  String get valueImpactAed;

  /// Localization key for removeLineTooltip
  ///
  /// In en, this message translates to:
  /// **'Remove line'**
  String get removeLineTooltip;

  /// Localization key for deleteLineTooltip
  ///
  /// In en, this message translates to:
  /// **'Delete line'**
  String get deleteLineTooltip;

  /// Localization key for journalPreviewOnPost
  ///
  /// In en, this message translates to:
  /// **'Journal preview (on post)'**
  String get journalPreviewOnPost;

  /// Localization key for stockEffect
  ///
  /// In en, this message translates to:
  /// **'Stock effect'**
  String get stockEffect;

  /// Localization key for availableQty
  ///
  /// In en, this message translates to:
  /// **'Available Qty'**
  String get availableQty;

  /// Localization key for transferValueAed
  ///
  /// In en, this message translates to:
  /// **'Transfer Value (AED)'**
  String get transferValueAed;

  /// Localization key for stockTransferImpact
  ///
  /// In en, this message translates to:
  /// **'Stock Transfer Impact'**
  String get stockTransferImpact;

  /// Localization key for billableTo
  ///
  /// In en, this message translates to:
  /// **'Billable to'**
  String get billableTo;

  /// Localization key for totalAed
  ///
  /// In en, this message translates to:
  /// **'Total (AED)'**
  String get totalAed;

  /// Localization key for receipt
  ///
  /// In en, this message translates to:
  /// **'Receipt'**
  String get receipt;

  /// Localization key for expenseNumber
  ///
  /// In en, this message translates to:
  /// **'Expense #'**
  String get expenseNumber;

  /// Localization key for net
  ///
  /// In en, this message translates to:
  /// **'Net'**
  String get net;

  /// Localization key for amountAed
  ///
  /// In en, this message translates to:
  /// **'Amount (AED)'**
  String get amountAed;

  /// Localization key for vat5Pct
  ///
  /// In en, this message translates to:
  /// **'VAT 5%'**
  String get vat5Pct;

  /// Localization key for vat0Pct
  ///
  /// In en, this message translates to:
  /// **'VAT 0%'**
  String get vat0Pct;

  /// Localization key for outstanding
  ///
  /// In en, this message translates to:
  /// **'Outstanding'**
  String get outstanding;

  /// Localization key for payment
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get payment;

  /// Localization key for convertToCustomer
  ///
  /// In en, this message translates to:
  /// **'Convert to Customer'**
  String get convertToCustomer;

  /// Localization key for allTasksCompleted
  ///
  /// In en, this message translates to:
  /// **'All tasks completed! Great job.'**
  String get allTasksCompleted;

  /// Localization key for standardAvgCostAed
  ///
  /// In en, this message translates to:
  /// **'Standard / Avg Cost (AED) *'**
  String get standardAvgCostAed;

  /// Localization key for reorderLevelLabel
  ///
  /// In en, this message translates to:
  /// **'Reorder Level *'**
  String get reorderLevelLabel;

  /// Localization key for subTypeOptional
  ///
  /// In en, this message translates to:
  /// **'Sub-Type (Optional)'**
  String get subTypeOptional;

  /// Localization key for operations
  ///
  /// In en, this message translates to:
  /// **'Operations'**
  String get operations;

  /// Localization key for admin
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get admin;

  /// Localization key for invoiceNo
  ///
  /// In en, this message translates to:
  /// **'Invoice No.'**
  String get invoiceNo;

  /// Localization key for tax
  ///
  /// In en, this message translates to:
  /// **'Tax'**
  String get tax;

  /// Localization key for statementDate
  ///
  /// In en, this message translates to:
  /// **'Statement Date'**
  String get statementDate;

  /// Localization key for statementEndingBalance
  ///
  /// In en, this message translates to:
  /// **'Statement Ending Balance'**
  String get statementEndingBalance;

  /// Localization key for importStatementCsv
  ///
  /// In en, this message translates to:
  /// **'Import Statement (CSV)'**
  String get importStatementCsv;

  /// Localization key for bankAccount
  ///
  /// In en, this message translates to:
  /// **'Bank Account'**
  String get bankAccount;

  /// Localization key for balanceAed
  ///
  /// In en, this message translates to:
  /// **'Balance (AED)'**
  String get balanceAed;

  /// Localization key for qtyInOut
  ///
  /// In en, this message translates to:
  /// **'Qty In/Out'**
  String get qtyInOut;

  /// Localization key for totalCostAed
  ///
  /// In en, this message translates to:
  /// **'Total Cost (AED)'**
  String get totalCostAed;

  /// Localization key for balance
  ///
  /// In en, this message translates to:
  /// **'Balance'**
  String get balance;

  /// Localization key for reorderLevel
  ///
  /// In en, this message translates to:
  /// **'REORDER LEVEL'**
  String get reorderLevel;

  /// Localization key for weightedAvgCost
  ///
  /// In en, this message translates to:
  /// **'WEIGHTED AVG COST'**
  String get weightedAvgCost;

  /// Localization key for type
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get type;

  /// Localization key for stockStatus
  ///
  /// In en, this message translates to:
  /// **'Stock status'**
  String get stockStatus;

  /// Placeholder text for Global Search input
  ///
  /// In en, this message translates to:
  /// **'Search invoices, customers, items, leads...'**
  String get globalSearchPlaceholder;

  /// Title for Global Search sheet and tooltip
  ///
  /// In en, this message translates to:
  /// **'Global Search'**
  String get globalSearchTitle;

  /// Hint when search query is empty or fewer than 2 characters
  ///
  /// In en, this message translates to:
  /// **'Type at least 2 characters to search across ERP modules'**
  String get searchMinCharsHint;

  /// Message shown when global search returns no results
  ///
  /// In en, this message translates to:
  /// **'No matching records found for \"{query}\"'**
  String searchNoResultsFor(String query);

  /// Tooltip for clear search button
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get clearSearchTooltip;

  /// Fallback subtitle for invoice search results
  ///
  /// In en, this message translates to:
  /// **'Customer Invoice'**
  String get customerInvoice;

  /// Fallback subtitle for lead search results
  ///
  /// In en, this message translates to:
  /// **'Lead'**
  String get leadLabel;

  /// SKU label prefix in search results
  ///
  /// In en, this message translates to:
  /// **'SKU'**
  String get skuPrefix;

  /// On Hand label in search results
  ///
  /// In en, this message translates to:
  /// **'On Hand'**
  String get onHandLabel;

  /// Label for language section in drawer
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageLabel;

  /// Header for drawer navigation modules
  ///
  /// In en, this message translates to:
  /// **'All Modules'**
  String get allModules;

  /// Version footer label
  ///
  /// In en, this message translates to:
  /// **'FinLedger ERP v2.0'**
  String get finLedgerVersion;

  /// Action and modal title for changing password
  ///
  /// In en, this message translates to:
  /// **'Change Password'**
  String get changePassword;

  /// Label for current password input
  ///
  /// In en, this message translates to:
  /// **'Current Password'**
  String get currentPassword;

  /// Label for new password input
  ///
  /// In en, this message translates to:
  /// **'New Password'**
  String get newPassword;

  /// Label for confirm new password input
  ///
  /// In en, this message translates to:
  /// **'Confirm New Password'**
  String get confirmPassword;

  /// Validation error when current password is empty
  ///
  /// In en, this message translates to:
  /// **'Current password is required'**
  String get currentPasswordRequired;

  /// Validation error when new password is shorter than 8 chars
  ///
  /// In en, this message translates to:
  /// **'New password must be at least 8 characters'**
  String get newPasswordMinChars;

  /// Validation error when confirm password does not match
  ///
  /// In en, this message translates to:
  /// **'New passwords do not match'**
  String get passwordsDoNotMatch;

  /// Success message after changing password
  ///
  /// In en, this message translates to:
  /// **'Password updated successfully'**
  String get passwordUpdatedSuccess;

  /// Title on Unauthorized 403 screen
  ///
  /// In en, this message translates to:
  /// **'Access Restricted'**
  String get accessRestricted;

  /// Explanation text on Unauthorized 403 screen
  ///
  /// In en, this message translates to:
  /// **'Your current user role does not include the required permissions to open this page. Please contact your FinLedger Administrator if you need access.'**
  String get accessRestrictedDesc;

  /// Primary action button on Unauthorized 403 screen
  ///
  /// In en, this message translates to:
  /// **'Return to Dashboard'**
  String get returnToDashboard;

  /// Secondary action button on Unauthorized 403 screen
  ///
  /// In en, this message translates to:
  /// **'Switch Account'**
  String get switchAccount;

  /// Notice shown when tapping forgot password
  ///
  /// In en, this message translates to:
  /// **'Password reset instructions sent to registered administrator.'**
  String get passwordResetNotice;

  /// Hero badge on login screen
  ///
  /// In en, this message translates to:
  /// **'Enterprise ERP & Financial Ledger'**
  String get enterpriseErpBadge;

  /// Hero headline on login screen
  ///
  /// In en, this message translates to:
  /// **'Accounting made simple.'**
  String get accountingMadeSimple;

  /// Hero description on login screen
  ///
  /// In en, this message translates to:
  /// **'Double-entry bookkeeping, VAT-ready invoicing, bank reconciliation and real-time financial reports in one place.'**
  String get loginHeroDesc;

  /// Vendors page title
  ///
  /// In en, this message translates to:
  /// **'Vendors & Suppliers'**
  String get vendorsTitle;

  /// Vendors page subtitle
  ///
  /// In en, this message translates to:
  /// **'Manage vendor profiles, tax registration, bank IBAN, and AP accounts'**
  String get vendorsSubtitle;

  /// Button label to create a vendor
  ///
  /// In en, this message translates to:
  /// **'New Vendor'**
  String get newVendor;

  /// Modal title to edit a vendor
  ///
  /// In en, this message translates to:
  /// **'Edit Vendor'**
  String get editVendor;

  /// Vendor code field label
  ///
  /// In en, this message translates to:
  /// **'Vendor Code'**
  String get vendorCode;

  /// Vendor name field label
  ///
  /// In en, this message translates to:
  /// **'Vendor Legal / Trade Name'**
  String get vendorNameLabel;

  /// Tax Registration Number label
  ///
  /// In en, this message translates to:
  /// **'TRN'**
  String get trnLabel;

  /// Bank IBAN label
  ///
  /// In en, this message translates to:
  /// **'Bank IBAN'**
  String get bankIbanLabel;

  /// Accounts Payable GL account label
  ///
  /// In en, this message translates to:
  /// **'AP GL Account'**
  String get apAccountLabel;

  /// Payment terms in days label
  ///
  /// In en, this message translates to:
  /// **'Payment Terms (Days)'**
  String get paymentTermsDays;

  /// Days unit suffix
  ///
  /// In en, this message translates to:
  /// **'Days'**
  String get daysSuffix;

  /// Label when TRN is missing
  ///
  /// In en, this message translates to:
  /// **'Non-registered'**
  String get nonRegistered;

  /// Search placeholder on vendors screen
  ///
  /// In en, this message translates to:
  /// **'Search by code, vendor name, TRN, or IBAN...'**
  String get searchVendorsHint;

  /// Empty state for vendors list
  ///
  /// In en, this message translates to:
  /// **'No Vendors Found'**
  String get noVendorsFound;

  /// Success notice after vendor create/update
  ///
  /// In en, this message translates to:
  /// **'Vendor saved successfully'**
  String get vendorSavedSuccess;

  /// Action button to view open vendor bills
  ///
  /// In en, this message translates to:
  /// **'Open Bills'**
  String get viewOpenBills;

  /// Empty state when vendor has no unpaid bills
  ///
  /// In en, this message translates to:
  /// **'No open bills for this vendor. All bills are settled!'**
  String get noOpenBillsForVendor;

  /// Toggle label for active vendor
  ///
  /// In en, this message translates to:
  /// **'Vendor is active and available for purchasing'**
  String get activeVendorSwitch;

  /// KPI label for draft bills count
  ///
  /// In en, this message translates to:
  /// **'Draft Bills'**
  String get draftBills;

  /// KPI label for unpaid payables total
  ///
  /// In en, this message translates to:
  /// **'Unpaid Payables'**
  String get unpaidPayables;

  /// KPI label for overdue bills total
  ///
  /// In en, this message translates to:
  /// **'Overdue Bills'**
  String get overdueBills;

  /// Page title for creating a vendor bill
  ///
  /// In en, this message translates to:
  /// **'New Vendor Bill'**
  String get newBillTitle;

  /// Supplier invoice number field label
  ///
  /// In en, this message translates to:
  /// **'Vendor Invoice #'**
  String get vendorInvNoLabel;

  /// Document type Debit Note
  ///
  /// In en, this message translates to:
  /// **'Debit Note'**
  String get debitNoteLabel;

  /// Button to create and post bill to GL
  ///
  /// In en, this message translates to:
  /// **'Post & Approve Bill'**
  String get postAndApproveBill;

  /// Action button to void a bill
  ///
  /// In en, this message translates to:
  /// **'Void Bill'**
  String get voidBillLabel;

  /// Placeholder for void reason input
  ///
  /// In en, this message translates to:
  /// **'Reason for voiding (e.g. duplicate invoice)...'**
  String get voidReasonHint;

  /// Success message after approving bill
  ///
  /// In en, this message translates to:
  /// **'Bill approved and posted to General Ledger'**
  String get billApprovedMsg;

  /// Success message after voiding bill
  ///
  /// In en, this message translates to:
  /// **'Bill voided and reversing entry created'**
  String get billVoidedMsg;

  /// Prompt to select a vendor
  ///
  /// In en, this message translates to:
  /// **'Select Vendor'**
  String get selectVendorLabel;

  /// Prompt to select expense GL account
  ///
  /// In en, this message translates to:
  /// **'Select Expense Account'**
  String get selectExpenseAccount;

  /// Filter chip for Expense accounts
  ///
  /// In en, this message translates to:
  /// **'Expense Accounts'**
  String get expenseAccountsFilter;

  /// Filter chip for all leaf accounts
  ///
  /// In en, this message translates to:
  /// **'All Posting Accounts'**
  String get allLeafAccountsFilter;

  /// Prompt to pick optional inventory catalog item
  ///
  /// In en, this message translates to:
  /// **'Select Catalog Item (Optional)'**
  String get selectCatalogItem;

  /// Zero/Out of scope tax dropdown option
  ///
  /// In en, this message translates to:
  /// **'Out of Scope (0%)'**
  String get outOfScopeTax;

  /// Title for bill totals summary card
  ///
  /// In en, this message translates to:
  /// **'Payable Summary'**
  String get payableSummary;

  /// Section title for allocating vendor payments to bills
  ///
  /// In en, this message translates to:
  /// **'Open Bills Allocation'**
  String get openBillsAllocation;

  /// Button to auto-allocate oldest open bills first
  ///
  /// In en, this message translates to:
  /// **'Auto-Allocate'**
  String get autoAllocateOldest;

  /// Button to clear allocations
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clearAllocations;

  /// Button to apply full balance due
  ///
  /// In en, this message translates to:
  /// **'Apply Full'**
  String get applyFull;

  /// Label when full amount is allocated
  ///
  /// In en, this message translates to:
  /// **'Allocated'**
  String get allocatedLabel;

  /// Label for unallocated advance amount
  ///
  /// In en, this message translates to:
  /// **'Unapplied Advance'**
  String get unappliedAmountLabel;

  /// Total Disbursed summary row label
  ///
  /// In en, this message translates to:
  /// **'Total Disbursed'**
  String get totalDisbursedLabel;

  /// Applied to Bills summary row label
  ///
  /// In en, this message translates to:
  /// **'Applied to Bills'**
  String get appliedToBillsLabel;

  /// Validation warning when allocations exceed payment
  ///
  /// In en, this message translates to:
  /// **'Total allocated exceeds payment amount'**
  String get overAllocatedMsg;

  /// Card title for auto GL journal entry preview
  ///
  /// In en, this message translates to:
  /// **'Auto Journal Preview'**
  String get journalPreviewTitle;

  /// Success message when vendor payment posts
  ///
  /// In en, this message translates to:
  /// **'Vendor payment posted successfully'**
  String get paymentPostedSuccess;

  /// Success message when payment voucher is voided
  ///
  /// In en, this message translates to:
  /// **'Payment voucher voided'**
  String get paymentVoidedMsg;

  /// Empty state for vendor bills list
  ///
  /// In en, this message translates to:
  /// **'No Vendor Bills Found'**
  String get noBillsFound;

  /// Empty state for vendor payments list
  ///
  /// In en, this message translates to:
  /// **'No Vendor Payments Found'**
  String get noPaymentsFound;

  /// Retry action button label
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retryLabel;

  /// Customers page title
  ///
  /// In en, this message translates to:
  /// **'Customers & Receivables'**
  String get customersTitle;

  /// Customers page subtitle
  ///
  /// In en, this message translates to:
  /// **'Manage customer profiles, tax registration, credit limits, and AR accounts'**
  String get customersSubtitle;

  /// Button label to create a customer
  ///
  /// In en, this message translates to:
  /// **'New Customer'**
  String get newCustomer;

  /// Modal title to edit a customer
  ///
  /// In en, this message translates to:
  /// **'Edit Customer'**
  String get editCustomer;

  /// Customer code field label
  ///
  /// In en, this message translates to:
  /// **'Customer Code'**
  String get customerCode;

  /// Customer name field label
  ///
  /// In en, this message translates to:
  /// **'Customer Legal / Trade Name'**
  String get customerNameLabel;

  /// Billing address field label
  ///
  /// In en, this message translates to:
  /// **'Billing Address'**
  String get billingAddressLabel;

  /// Country dropdown field label
  ///
  /// In en, this message translates to:
  /// **'Country'**
  String get countryLabel;

  /// Credit limit field label
  ///
  /// In en, this message translates to:
  /// **'Credit Limit'**
  String get creditLimitLabel;

  /// Accounts Receivable GL account label
  ///
  /// In en, this message translates to:
  /// **'AR GL Account'**
  String get arAccountLabel;

  /// Search placeholder on customers screen
  ///
  /// In en, this message translates to:
  /// **'Search by code, customer name, or TRN...'**
  String get searchCustomersHint;

  /// Empty state for customers list
  ///
  /// In en, this message translates to:
  /// **'No Customers Found'**
  String get noCustomersFound;

  /// Success notice after customer create/update
  ///
  /// In en, this message translates to:
  /// **'Customer saved successfully'**
  String get customerSavedSuccess;

  /// Toggle label for active customer
  ///
  /// In en, this message translates to:
  /// **'Customer is active and available for billing'**
  String get activeCustomerSwitch;

  /// Button and modal title for customer open invoices
  ///
  /// In en, this message translates to:
  /// **'Open Invoices'**
  String get viewOpenInvoices;

  /// Empty state when customer has no unpaid invoices
  ///
  /// In en, this message translates to:
  /// **'No unpaid or open invoices for this customer. All invoices are settled!'**
  String get noOpenInvoicesForCustomer;

  /// Document type Credit Note
  ///
  /// In en, this message translates to:
  /// **'Credit Note'**
  String get creditNoteLabel;

  /// Filter chip for Revenue GL accounts
  ///
  /// In en, this message translates to:
  /// **'Revenue Accounts'**
  String get incomeAccountsFilter;

  /// Prompt to pick Revenue GL account
  ///
  /// In en, this message translates to:
  /// **'Select Revenue Account'**
  String get selectRevenueAccount;

  /// Section title for customer billable expenses
  ///
  /// In en, this message translates to:
  /// **'Billable Expenses'**
  String get billableExpensesTitle;

  /// Button to add all billable expenses
  ///
  /// In en, this message translates to:
  /// **'Add All'**
  String get addAllLabel;

  /// Success message after posting/sending invoice
  ///
  /// In en, this message translates to:
  /// **'Invoice posted to General Ledger and marked Sent'**
  String get invoiceSentMsg;

  /// Success message after voiding invoice
  ///
  /// In en, this message translates to:
  /// **'Invoice voided and reversing entry created'**
  String get invoiceVoidedMsg;

  /// Action button to void an invoice
  ///
  /// In en, this message translates to:
  /// **'Void Invoice'**
  String get voidInvoiceLabel;

  /// KPI label for draft invoices count
  ///
  /// In en, this message translates to:
  /// **'Draft Invoices'**
  String get draftInvoices;

  /// KPI label for unpaid receivables total
  ///
  /// In en, this message translates to:
  /// **'Unpaid Receivables'**
  String get unpaidReceivables;

  /// KPI label for overdue invoices total
  ///
  /// In en, this message translates to:
  /// **'Overdue Invoices'**
  String get overdueInvoices;

  /// KPI label for collections this month
  ///
  /// In en, this message translates to:
  /// **'Collected This Month'**
  String get collectedThisMonth;

  /// Success message when customer receipt is voided
  ///
  /// In en, this message translates to:
  /// **'Customer receipt voided'**
  String get receiptVoidedMsg;

  /// Empty state for customer receipts list
  ///
  /// In en, this message translates to:
  /// **'No Customer Receipts Found'**
  String get noReceiptsFound;

  /// Label for total receipt amount
  ///
  /// In en, this message translates to:
  /// **'Total Received'**
  String get totalReceivedLabel;

  /// Label for total applied to invoices
  ///
  /// In en, this message translates to:
  /// **'Applied to Invoices'**
  String get appliedToInvoicesLabel;

  /// Validation warning when receipt allocation exceeds received amount
  ///
  /// In en, this message translates to:
  /// **'Total allocated exceeds received amount'**
  String get overAppliedMsg;

  /// Warning when requested invoice qty exceeds stock on hand
  ///
  /// In en, this message translates to:
  /// **'Insufficient warehouse stock'**
  String get insufficientStockWarn;

  /// General Ledger screen title
  ///
  /// In en, this message translates to:
  /// **'General Ledger'**
  String get ledgerTitle;

  /// General Ledger screen subtitle
  ///
  /// In en, this message translates to:
  /// **'Account-by-account transaction statement with running balances'**
  String get ledgerSubtitle;

  /// Prompt to select a posting GL account
  ///
  /// In en, this message translates to:
  /// **'Select GL Account'**
  String get selectGlAccountLabel;

  /// Opening balance metric label
  ///
  /// In en, this message translates to:
  /// **'Opening Balance'**
  String get openingBalanceLabel;

  /// Opening balance row label
  ///
  /// In en, this message translates to:
  /// **'Opening Balance Brought Forward'**
  String get openingBalanceBfLabel;

  /// Sum of period debits label
  ///
  /// In en, this message translates to:
  /// **'Period Debits'**
  String get periodDebitsLabel;

  /// Sum of period credits label
  ///
  /// In en, this message translates to:
  /// **'Period Credits'**
  String get periodCreditsLabel;

  /// Closing balance metric label
  ///
  /// In en, this message translates to:
  /// **'Closing Balance'**
  String get closingBalanceLabel;

  /// Running balance label
  ///
  /// In en, this message translates to:
  /// **'Running Balance'**
  String get runningBalanceLabel;

  /// Footer summary label on General Ledger
  ///
  /// In en, this message translates to:
  /// **'Period Totals & Closing Balance'**
  String get periodTotalsClosingLabel;

  /// Empty state when ledger has no lines in period
  ///
  /// In en, this message translates to:
  /// **'No posted transactions found for this account in the selected date range.'**
  String get noTransactionsPeriod;

  /// Title when editing a draft journal entry
  ///
  /// In en, this message translates to:
  /// **'Edit Journal Entry'**
  String get editJournalEntry;

  /// Double-entry line validation error
  ///
  /// In en, this message translates to:
  /// **'Each line must have either a positive debit or credit (never both, and not both zero).'**
  String get invalidLineAmountsMsg;

  /// Validation error for negative journal amounts
  ///
  /// In en, this message translates to:
  /// **'Debit and credit amounts cannot be negative.'**
  String get negativeAmountsMsg;

  /// Success snackbar after posting journal
  ///
  /// In en, this message translates to:
  /// **'Journal entry posted to General Ledger'**
  String get journalPostedSuccess;

  /// Success snackbar after saving draft journal
  ///
  /// In en, this message translates to:
  /// **'Journal entry saved as draft'**
  String get journalDraftSaved;

  /// Success snackbar after reversing journal
  ///
  /// In en, this message translates to:
  /// **'Reversal journal entry created and original entry voided'**
  String get journalReversedMsg;

  /// Button label to reverse a posted journal entry
  ///
  /// In en, this message translates to:
  /// **'Reverse Entry'**
  String get reverseEntryLabel;

  /// Placeholder for reversal reason input
  ///
  /// In en, this message translates to:
  /// **'Reason for reversal (optional)...'**
  String get reversalReasonHint;

  /// Journal source type filter label
  ///
  /// In en, this message translates to:
  /// **'Source Type'**
  String get sourceTypeLabel;

  /// Default option in lead source dropdown
  ///
  /// In en, this message translates to:
  /// **'All Sources'**
  String get allSourcesLabel;

  /// Empty state for journal entries list
  ///
  /// In en, this message translates to:
  /// **'No Journal Entries Found'**
  String get noJournalsFound;

  /// Option when no cost center is assigned
  ///
  /// In en, this message translates to:
  /// **'No Cost Center'**
  String get noCostCenterLabel;

  /// Exchange rate field label on invoice form
  ///
  /// In en, this message translates to:
  /// **'Exchange Rate'**
  String get exchangeRateLabel;

  /// Total Debit column header
  ///
  /// In en, this message translates to:
  /// **'Total Debit'**
  String get totalDebitLabel;

  /// Total Credit column header
  ///
  /// In en, this message translates to:
  /// **'Total Credit'**
  String get totalCreditLabel;

  /// Subtitle on Lead List screen
  ///
  /// In en, this message translates to:
  /// **'Capture, qualify, and convert prospects into active customers'**
  String get leadDirectorySubtitle;

  /// Create new lead button label
  ///
  /// In en, this message translates to:
  /// **'New Lead'**
  String get newLead;

  /// Edit lead sheet title
  ///
  /// In en, this message translates to:
  /// **'Edit Lead'**
  String get editLead;

  /// Lead contact full name field label
  ///
  /// In en, this message translates to:
  /// **'Contact Name'**
  String get contactNameLabel;

  /// Lead company name field label
  ///
  /// In en, this message translates to:
  /// **'Company Name'**
  String get leadCompanyName;

  /// Lead acquisition source label
  ///
  /// In en, this message translates to:
  /// **'Lead Source'**
  String get leadSourceLabel;

  /// Industry field label
  ///
  /// In en, this message translates to:
  /// **'Industry'**
  String get industryLabel;

  /// City field label
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get cityLabel;

  /// Button to qualify a lead into an opportunity
  ///
  /// In en, this message translates to:
  /// **'Qualify to Deal'**
  String get qualifyLeadLabel;

  /// Action to view qualified opportunity
  ///
  /// In en, this message translates to:
  /// **'Open Opportunity'**
  String get viewDealLabel;

  /// Lead status NEW
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get leadStatusNew;

  /// Lead status CONTACTED
  ///
  /// In en, this message translates to:
  /// **'Contacted'**
  String get leadStatusContacted;

  /// Lead status QUALIFIED
  ///
  /// In en, this message translates to:
  /// **'Qualified'**
  String get leadStatusQualified;

  /// Lead status DISQUALIFIED
  ///
  /// In en, this message translates to:
  /// **'Disqualified'**
  String get leadStatusDisqualified;

  /// Lead status CONVERTED
  ///
  /// In en, this message translates to:
  /// **'Converted'**
  String get leadStatusConverted;

  /// Lead source WEBSITE
  ///
  /// In en, this message translates to:
  /// **'Website'**
  String get leadSourceWebsite;

  /// Lead source REFERRAL
  ///
  /// In en, this message translates to:
  /// **'Referral'**
  String get leadSourceReferral;

  /// Lead source EXHIBITION
  ///
  /// In en, this message translates to:
  /// **'Exhibition'**
  String get leadSourceExhibition;

  /// Lead source SOCIAL
  ///
  /// In en, this message translates to:
  /// **'Social Media'**
  String get leadSourceSocial;

  /// Lead source COLD_CALL
  ///
  /// In en, this message translates to:
  /// **'Cold Call'**
  String get leadSourceColdCall;

  /// Lead source IMPORT
  ///
  /// In en, this message translates to:
  /// **'CSV Import'**
  String get leadSourceImport;

  /// Lead source OTHER
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get leadSourceOther;

  /// Search input hint on Lead List screen
  ///
  /// In en, this message translates to:
  /// **'Search leads by contact, company, email...'**
  String get searchLeadsHint;

  /// Empty state title when no leads match
  ///
  /// In en, this message translates to:
  /// **'No Leads Found'**
  String get noLeadsFound;

  /// Toast when lead is created or updated
  ///
  /// In en, this message translates to:
  /// **'Lead saved successfully'**
  String get leadSavedSuccess;

  /// Toast after qualifying a lead
  ///
  /// In en, this message translates to:
  /// **'Lead qualified and opportunity created'**
  String get leadQualifiedSuccess;

  /// Toast after converting a lead
  ///
  /// In en, this message translates to:
  /// **'Lead converted to customer'**
  String get leadConvertedSuccess;

  /// Section label for changing lead status
  ///
  /// In en, this message translates to:
  /// **'Update Status'**
  String get updateLeadStatusLabel;

  /// Button to import leads from CSV
  ///
  /// In en, this message translates to:
  /// **'Import CSV'**
  String get importLeadsCsvLabel;

  /// Instructions in CSV lead import modal
  ///
  /// In en, this message translates to:
  /// **'Select a .csv file matching company, contactName, email, phone columns'**
  String get importCsvHint;

  /// Title of quotation builder screen
  ///
  /// In en, this message translates to:
  /// **'Sales Quotation'**
  String get quotationFormTitle;

  /// Title when editing existing quotation
  ///
  /// In en, this message translates to:
  /// **'Edit Quotation'**
  String get editQuotationTitle;

  /// Button to start a fresh quotation
  ///
  /// In en, this message translates to:
  /// **'New Quotation'**
  String get newQuotationLabel;

  /// Quotation issue date field label
  ///
  /// In en, this message translates to:
  /// **'Quote Date'**
  String get quoteDateLabel;

  /// Quotation expiry date field label
  ///
  /// In en, this message translates to:
  /// **'Valid Until'**
  String get validUntilLabel;

  /// Toggle/sheet label for recent quotations
  ///
  /// In en, this message translates to:
  /// **'Recent Quotations'**
  String get recentQuotationsLabel;

  /// Empty state for quotations list
  ///
  /// In en, this message translates to:
  /// **'No Quotations Found'**
  String get noQuotationsFound;

  /// Toast when quotation is saved
  ///
  /// In en, this message translates to:
  /// **'Quotation saved successfully'**
  String get quotationSavedSuccess;

  /// Toast when quotation is sent
  ///
  /// In en, this message translates to:
  /// **'Quotation marked as Sent'**
  String get quotationSentSuccess;

  /// Toast when quotation is accepted
  ///
  /// In en, this message translates to:
  /// **'Quotation accepted'**
  String get quotationAcceptedSuccess;

  /// Toast when quotation is converted to invoice
  ///
  /// In en, this message translates to:
  /// **'Quotation converted to Sales Invoice'**
  String get quotationConvertedSuccess;

  /// Button to send quotation
  ///
  /// In en, this message translates to:
  /// **'Send Quote'**
  String get sendQuotationLabel;

  /// Button to accept quotation
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get acceptQuotationLabel;

  /// Button to convert accepted quotation to invoice
  ///
  /// In en, this message translates to:
  /// **'Convert to Invoice'**
  String get convertToInvoiceLabel;

  /// Button to download quotation PDF
  ///
  /// In en, this message translates to:
  /// **'Download PDF'**
  String get downloadPdfLabel;

  /// Button to add a line item to quotation
  ///
  /// In en, this message translates to:
  /// **'Add Line Item'**
  String get addQuotationLineLabel;

  /// Optional inventory item picker label
  ///
  /// In en, this message translates to:
  /// **'Catalog Item (Optional)'**
  String get selectItemOptionalLabel;

  /// Tax rate selector label
  ///
  /// In en, this message translates to:
  /// **'Tax Rate'**
  String get taxRateLabel;

  /// Total tax summary label
  ///
  /// In en, this message translates to:
  /// **'Tax Total'**
  String get taxTotalLabel;

  /// Grand total summary label
  ///
  /// In en, this message translates to:
  /// **'Grand Total'**
  String get grandTotalLabel;

  /// Action to move an opportunity to another stage
  ///
  /// In en, this message translates to:
  /// **'Move Stage'**
  String get moveStageLabel;

  /// Confirmation dialog title when moving deal to Won stage
  ///
  /// In en, this message translates to:
  /// **'Mark Deal as Won'**
  String get confirmWonTitle;

  /// Confirmation prompt when moving deal to Won stage
  ///
  /// In en, this message translates to:
  /// **'Confirm marking this opportunity as Won? This will close the deal and lock win metrics.'**
  String get confirmWonMessage;

  /// Toast after moving deal between stages
  ///
  /// In en, this message translates to:
  /// **'Opportunity moved to new stage'**
  String get dealMovedSuccess;

  /// Empty state for a pipeline stage tab or column
  ///
  /// In en, this message translates to:
  /// **'No opportunities in this stage'**
  String get pipelineEmptyStage;

  /// Empty state for CRM activity timeline
  ///
  /// In en, this message translates to:
  /// **'No activities recorded yet'**
  String get noActivitiesYet;

  /// Tooltip/action to complete a CRM task
  ///
  /// In en, this message translates to:
  /// **'Mark Complete'**
  String get completeTaskLabel;

  /// Activity subject field label
  ///
  /// In en, this message translates to:
  /// **'Subject'**
  String get subjectLabel;

  /// Optional due date input label
  ///
  /// In en, this message translates to:
  /// **'Due Date (Optional)'**
  String get dueDateOptionalLabel;

  /// Quick action label to log call
  ///
  /// In en, this message translates to:
  /// **'Log Call'**
  String get logCallLabel;

  /// Quick action label to log meeting
  ///
  /// In en, this message translates to:
  /// **'Meeting'**
  String get logMeetingLabel;

  /// Quick log Email chip label
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get logEmailLabel;

  /// Quick action label to log WhatsApp message
  ///
  /// In en, this message translates to:
  /// **'WhatsApp'**
  String get logWhatsappLabel;

  /// Quick action label to add note
  ///
  /// In en, this message translates to:
  /// **'Add Note'**
  String get logNoteLabel;

  /// Quick action label to create task
  ///
  /// In en, this message translates to:
  /// **'New Task'**
  String get logTaskLabel;

  /// Error banner message when CRM API call fails
  ///
  /// In en, this message translates to:
  /// **'Unable to load CRM data. Check connection and retry.'**
  String get failedToLoadCrm;

  /// Header for open CRM tasks section
  ///
  /// In en, this message translates to:
  /// **'Open Tasks'**
  String get openTasksLabel;

  /// None label when no warehouses have stock
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get noneLabel;

  /// Title on CompanySettingsScreen
  ///
  /// In en, this message translates to:
  /// **'Company Profile & Legal Details'**
  String get companyCurrentTitle;

  /// Subtitle on CompanySettingsScreen
  ///
  /// In en, this message translates to:
  /// **'Manage legal entity details, tax registration, base currency, and stock rules'**
  String get companyCurrentSubtitle;

  /// Fiscal year start month field label
  ///
  /// In en, this message translates to:
  /// **'Fiscal Year Start Month'**
  String get fiscalYearStartMonthLabel;

  /// Toggle label for allowNegativeStock
  ///
  /// In en, this message translates to:
  /// **'Allow negative stock quantities on sales and transfers'**
  String get allowNegativeStockLabel;

  /// Success message after saving company settings
  ///
  /// In en, this message translates to:
  /// **'Company profile saved successfully'**
  String get companySavedSuccess;

  /// Label prefix for fiscal period number
  ///
  /// In en, this message translates to:
  /// **'Period'**
  String get fiscalPeriodLabel;

  /// Button label to create a fiscal year
  ///
  /// In en, this message translates to:
  /// **'New Fiscal Year'**
  String get newFiscalYearLabel;

  /// Checkbox label when creating a fiscal year
  ///
  /// In en, this message translates to:
  /// **'Auto-generate 12 monthly periods'**
  String get autoGeneratePeriodsLabel;

  /// Action button to close an open fiscal period
  ///
  /// In en, this message translates to:
  /// **'Close Period'**
  String get closePeriodLabel;

  /// Action button to permanently lock a fiscal period
  ///
  /// In en, this message translates to:
  /// **'Lock Period'**
  String get lockPeriodLabel;

  /// Confirmation prompt before closing fiscal period
  ///
  /// In en, this message translates to:
  /// **'Close this fiscal period? No further postings will be permitted in this date range.'**
  String get closePeriodConfirmMsg;

  /// Success toast after creating fiscal year
  ///
  /// In en, this message translates to:
  /// **'Fiscal year created successfully'**
  String get fiscalYearCreatedSuccess;

  /// Success toast after closing period
  ///
  /// In en, this message translates to:
  /// **'Fiscal period closed'**
  String get periodClosedSuccess;

  /// Title for MasterSetupScreen
  ///
  /// In en, this message translates to:
  /// **'Master Data & System Setup'**
  String get masterSetupTitle;

  /// Subtitle for MasterSetupScreen
  ///
  /// In en, this message translates to:
  /// **'Configure bank accounts, tax rates, currencies, categories, warehouses, CRM stages, number series, and audit logs'**
  String get masterSetupSubtitle;

  /// Master setup tab for bank accounts
  ///
  /// In en, this message translates to:
  /// **'Banks'**
  String get tabBanksLabel;

  /// Master setup tab for tax rates
  ///
  /// In en, this message translates to:
  /// **'Tax Rates'**
  String get tabTaxesLabel;

  /// Master setup tab for currencies
  ///
  /// In en, this message translates to:
  /// **'Currencies & FX'**
  String get tabCurrenciesLabel;

  /// Master setup tab for expense categories
  ///
  /// In en, this message translates to:
  /// **'Expense Categories'**
  String get tabCategoriesLabel;

  /// Master setup tab for warehouses
  ///
  /// In en, this message translates to:
  /// **'Warehouses'**
  String get tabWarehousesLabel;

  /// Master setup tab for CRM stages
  ///
  /// In en, this message translates to:
  /// **'CRM Stages'**
  String get tabStagesLabel;

  /// Master setup tab for number series
  ///
  /// In en, this message translates to:
  /// **'Number Series'**
  String get tabSeriesLabel;

  /// Master setup tab for audit logs
  ///
  /// In en, this message translates to:
  /// **'Audit Logs'**
  String get tabAuditLabel;

  /// Button/sheet title to add bank account
  ///
  /// In en, this message translates to:
  /// **'Add Bank Account'**
  String get addBankAccountLabel;

  /// Dropdown label for linked GL account
  ///
  /// In en, this message translates to:
  /// **'Linked GL Account'**
  String get linkedGlAccountLabel;

  /// Dropdown label for bank account kind
  ///
  /// In en, this message translates to:
  /// **'Account Kind'**
  String get accountKindLabel;

  /// Button/sheet title to add tax rate
  ///
  /// In en, this message translates to:
  /// **'Add Tax Rate'**
  String get addTaxRateLabel;

  /// Dropdown label for tax type
  ///
  /// In en, this message translates to:
  /// **'Tax Type'**
  String get taxTypeLabel;

  /// Tax percentage rate field label
  ///
  /// In en, this message translates to:
  /// **'Rate (%)'**
  String get taxRatePctLabel;

  /// Button/sheet title to set exchange rate
  ///
  /// In en, this message translates to:
  /// **'Record Exchange Rate'**
  String get recordExchangeRateLabel;

  /// Source currency field label
  ///
  /// In en, this message translates to:
  /// **'From Currency'**
  String get fromCurrencyLabel;

  /// Target currency field label
  ///
  /// In en, this message translates to:
  /// **'To Currency'**
  String get toCurrencyLabel;

  /// Exchange rate effective date field label
  ///
  /// In en, this message translates to:
  /// **'Effective Date'**
  String get effectiveDateLabel;

  /// Empty state for FX rates list
  ///
  /// In en, this message translates to:
  /// **'No custom exchange rates recorded yet.'**
  String get noCustomRatesMsg;

  /// Button/sheet title to add expense category
  ///
  /// In en, this message translates to:
  /// **'Add Expense Category'**
  String get addExpenseCategoryLabel;

  /// GL account selector for expense category
  ///
  /// In en, this message translates to:
  /// **'Expense GL Account'**
  String get expenseGlAccountLabel;

  /// Optional per claim limit field label
  ///
  /// In en, this message translates to:
  /// **'Per-Claim Limit (Optional)'**
  String get perClaimLimitLabel;

  /// Switch label for receipt required policy
  ///
  /// In en, this message translates to:
  /// **'Require receipt attachment'**
  String get requireReceiptLabel;

  /// Label shown when expense category has no claim limit
  ///
  /// In en, this message translates to:
  /// **'No limit'**
  String get policyNoLimitLabel;

  /// Button/sheet title to add warehouse
  ///
  /// In en, this message translates to:
  /// **'Add Warehouse'**
  String get addWarehouseLabel;

  /// Warehouse code field label
  ///
  /// In en, this message translates to:
  /// **'Warehouse Code'**
  String get warehouseCodeLabel;

  /// Warehouse name field label
  ///
  /// In en, this message translates to:
  /// **'Warehouse Name'**
  String get warehouseNameLabel;

  /// Default warehouse placeholder/option
  ///
  /// In en, this message translates to:
  /// **'Default Warehouse'**
  String get defaultWarehouseLabel;

  /// Button/sheet title to add CRM pipeline stage
  ///
  /// In en, this message translates to:
  /// **'Add Pipeline Stage'**
  String get addPipelineStageLabel;

  /// Numeric sort order field label
  ///
  /// In en, this message translates to:
  /// **'Sort Order'**
  String get sortOrderLabel;

  /// Dropdown label for CRM stage type
  ///
  /// In en, this message translates to:
  /// **'Stage Type'**
  String get stageTypeLabel;

  /// Sheet title for editing document number series
  ///
  /// In en, this message translates to:
  /// **'Update Series'**
  String get updateSeriesLabel;

  /// Next sequence number label
  ///
  /// In en, this message translates to:
  /// **'Next Number'**
  String get nextSequenceLabel;

  /// Zero padding digits label
  ///
  /// In en, this message translates to:
  /// **'Zero Padding'**
  String get zeroPaddingLabel;

  /// Filter input placeholder on Audit Logs tab
  ///
  /// In en, this message translates to:
  /// **'Filter by entity (e.g. INVOICE, USER)...'**
  String get auditFilterEntityHint;

  /// Empty state for Audit Logs tab
  ///
  /// In en, this message translates to:
  /// **'No audit log entries found.'**
  String get noAuditEntriesMsg;

  /// Title for RoleManagementScreen
  ///
  /// In en, this message translates to:
  /// **'Role & Permission Matrix'**
  String get rolesTitle;

  /// Subtitle for RoleManagementScreen
  ///
  /// In en, this message translates to:
  /// **'Define RBAC roles and toggle granular module permissions'**
  String get rolesSubtitle;

  /// Button label to create a role
  ///
  /// In en, this message translates to:
  /// **'New Role'**
  String get newRoleLabel;

  /// Button/sheet title to edit a role
  ///
  /// In en, this message translates to:
  /// **'Configure Role'**
  String get editRoleLabel;

  /// Section header in role permission matrix
  ///
  /// In en, this message translates to:
  /// **'Permissions by Module'**
  String get permissionsByModuleLabel;

  /// Submit button for saving role
  ///
  /// In en, this message translates to:
  /// **'Save Role & Permissions'**
  String get saveRolePermissionsLabel;

  /// Title for UserManagementScreen
  ///
  /// In en, this message translates to:
  /// **'User Management'**
  String get usersTitle;

  /// Subtitle for UserManagementScreen
  ///
  /// In en, this message translates to:
  /// **'Create users, assign RBAC roles, and unlock or disable accounts'**
  String get usersSubtitle;

  /// Button label to create a user
  ///
  /// In en, this message translates to:
  /// **'New User'**
  String get newUserLabel;

  /// Sheet title for editing user
  ///
  /// In en, this message translates to:
  /// **'Edit User'**
  String get editUserLabel;

  /// Password field label when creating a user
  ///
  /// In en, this message translates to:
  /// **'Temporary Password (min 8 chars)'**
  String get tempPasswordLabel;

  /// Section header for role selection
  ///
  /// In en, this message translates to:
  /// **'Assigned Roles'**
  String get assignedRolesLabel;

  /// Action button to unlock a locked or disabled user
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get unlockUserLabel;

  /// User status LOCKED
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get userStatusLocked;

  /// User status DISABLED
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get userStatusDisabled;

  /// Dialog title for editing Chart of Accounts item
  ///
  /// In en, this message translates to:
  /// **'Edit Account'**
  String get editAccountTitle;

  /// Button to import Chart of Accounts from CSV
  ///
  /// In en, this message translates to:
  /// **'Import CSV'**
  String get importAccountsCsvLabel;

  /// Button to export Chart of Accounts to CSV
  ///
  /// In en, this message translates to:
  /// **'Export CSV'**
  String get exportCoaCsvLabel;

  /// Message when COA CSV export finishes
  ///
  /// In en, this message translates to:
  /// **'Chart of Accounts CSV generated'**
  String get coaExportedMsg;

  /// Success message after importing COA accounts
  ///
  /// In en, this message translates to:
  /// **'Accounts imported to Chart of Accounts'**
  String get coaImportedMsg;

  /// Action label to open account general ledger
  ///
  /// In en, this message translates to:
  /// **'Ledger'**
  String get viewLedgerLabel;

  /// Account normal balance selector label
  ///
  /// In en, this message translates to:
  /// **'Normal Balance'**
  String get normalBalanceLabel;

  /// Parent header group selector label
  ///
  /// In en, this message translates to:
  /// **'Parent Group Account'**
  String get parentGroupLabel;

  /// Toggle for group account in Chart of Accounts
  ///
  /// In en, this message translates to:
  /// **'Header / Group Account (cannot post directly)'**
  String get isGroupLabel;

  /// Error banner when Settings API call fails
  ///
  /// In en, this message translates to:
  /// **'Unable to load settings data. Check connection and retry.'**
  String get failedToLoadSettings;

  /// Generic success snackbar when settings resource saves
  ///
  /// In en, this message translates to:
  /// **'Settings saved successfully'**
  String get settingsSavedSuccess;

  /// Title when editing an inventory item
  ///
  /// In en, this message translates to:
  /// **'Edit Item'**
  String get editItemTitle;

  /// SKU code input label
  ///
  /// In en, this message translates to:
  /// **'SKU Code'**
  String get skuCodeLabel;

  /// Barcode input label
  ///
  /// In en, this message translates to:
  /// **'Barcode'**
  String get barcodeLabel;

  /// Item type dropdown label
  ///
  /// In en, this message translates to:
  /// **'Item Type'**
  String get itemTypeLabel;

  /// Unit of measure dropdown label
  ///
  /// In en, this message translates to:
  /// **'Unit'**
  String get unitOfMeasureLabel;

  /// Inventory valuation method label
  ///
  /// In en, this message translates to:
  /// **'Costing Method'**
  String get costingMethodLabel;

  /// Sales selling price field label
  ///
  /// In en, this message translates to:
  /// **'Sales Price'**
  String get salesPriceLabel;

  /// Purchase cost price field label
  ///
  /// In en, this message translates to:
  /// **'Purchase Price'**
  String get purchasePriceLabel;

  /// Reorder quantity field label
  ///
  /// In en, this message translates to:
  /// **'Reorder Qty'**
  String get reorderQtyLabel;

  /// Sales income GL account dropdown label
  ///
  /// In en, this message translates to:
  /// **'Income GL Account'**
  String get incomeAccountLabel;

  /// Cost of goods sold GL account label
  ///
  /// In en, this message translates to:
  /// **'COGS GL Account'**
  String get cogsAccountLabel;

  /// Inventory asset GL account label
  ///
  /// In en, this message translates to:
  /// **'Inventory Asset Account'**
  String get inventoryAccountLabel;

  /// Toast after creating or updating an item
  ///
  /// In en, this message translates to:
  /// **'Item saved successfully'**
  String get itemSavedSuccess;

  /// Report point-in-time date label
  ///
  /// In en, this message translates to:
  /// **'As Of Date'**
  String get asOfDateLabel;

  /// Item selector label on Stock Movement report
  ///
  /// In en, this message translates to:
  /// **'Item'**
  String get selectItemFilterLabel;

  /// Warehouse filter label on Stock Valuation report
  ///
  /// In en, this message translates to:
  /// **'Warehouse'**
  String get selectWarehouseFilterLabel;

  /// Option to select all warehouses
  ///
  /// In en, this message translates to:
  /// **'All Warehouses'**
  String get allWarehousesLabel;

  /// Grouping selector on Expense Analysis report
  ///
  /// In en, this message translates to:
  /// **'Group By'**
  String get groupByFilterLabel;

  /// Group expense analysis by category
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get groupByCategory;

  /// Group expense analysis by employee
  ///
  /// In en, this message translates to:
  /// **'Employee'**
  String get groupByEmployee;

  /// Group expense analysis by cost center
  ///
  /// In en, this message translates to:
  /// **'Cost Center'**
  String get groupByCostCenter;

  /// Option to select all owners on Pipeline Forecast report
  ///
  /// In en, this message translates to:
  /// **'All Owners'**
  String get allOwnersLabel;

  /// Drilldown button to open full General Ledger report
  ///
  /// In en, this message translates to:
  /// **'Open General Ledger'**
  String get openGlReportLabel;

  /// Bottom sheet header for mobile row actions
  ///
  /// In en, this message translates to:
  /// **'Quick Actions'**
  String get quickActionsLabel;

  /// Search placeholder for Dashboard recent activity
  ///
  /// In en, this message translates to:
  /// **'Search reference or description...'**
  String get searchActivityHint;

  /// Search placeholder on Expenses screen
  ///
  /// In en, this message translates to:
  /// **'Search claim, employee, or category...'**
  String get searchExpensesHint;

  /// Button label to approve an expense claim
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get approveClaimLabel;

  /// Button label to reject an expense claim
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get rejectClaimLabel;

  /// Main heading on Executive Dashboard
  ///
  /// In en, this message translates to:
  /// **'Executive Financial Dashboard'**
  String get executiveDashboardTitle;

  /// Subtitle on Executive Dashboard
  ///
  /// In en, this message translates to:
  /// **'Real-time overview of key financial and operational indicators'**
  String get executiveDashboardSubtitle;

  /// Header action button linking to Profit & Loss report
  ///
  /// In en, this message translates to:
  /// **'View All'**
  String get viewAllLabel;

  /// Section title for YTD financial KPI cards
  ///
  /// In en, this message translates to:
  /// **'Financial Performance (YTD)'**
  String get financialPerformanceYtd;

  /// Section title for operational KPI cards
  ///
  /// In en, this message translates to:
  /// **'Operational Efficiency & Pipeline'**
  String get operationalEfficiencyPipeline;

  /// Operating expenses KPI and chart legend label
  ///
  /// In en, this message translates to:
  /// **'Operating Expenses'**
  String get operatingExpensesLabel;

  /// Operating revenue hint below Total Revenue
  ///
  /// In en, this message translates to:
  /// **'Operating Revenue'**
  String get operatingRevenueLabel;

  /// Cash at Bank KPI label
  ///
  /// In en, this message translates to:
  /// **'Cash at Bank'**
  String get cashAtBankLabel;

  /// Open CRM Pipeline KPI label
  ///
  /// In en, this message translates to:
  /// **'Open CRM Pipeline'**
  String get openCrmPipelineLabel;

  /// Suffix for active opportunities count
  ///
  /// In en, this message translates to:
  /// **'active opportunities'**
  String get activeOpportunitiesCount;

  /// Inventory Valuation KPI label
  ///
  /// In en, this message translates to:
  /// **'Inventory Valuation'**
  String get inventoryValuationLabel;

  /// Healthy stock badge when lowStockItemCount is 0
  ///
  /// In en, this message translates to:
  /// **'Stock levels healthy'**
  String get stockHealthyLabel;

  /// Warning text when items are below reorder level
  ///
  /// In en, this message translates to:
  /// **'items below reorder'**
  String get itemsBelowReorderLabel;

  /// Conditional overdue tasks KPI label
  ///
  /// In en, this message translates to:
  /// **'Overdue Tasks'**
  String get overdueTasksLabel;

  /// Hint on Overdue Tasks KPI card
  ///
  /// In en, this message translates to:
  /// **'Require follow-up'**
  String get requireFollowUpLabel;

  /// Chart card header title
  ///
  /// In en, this message translates to:
  /// **'Monthly Revenue vs. Expenses'**
  String get monthlyRevenueVsExpenses;

  /// Badge in Monthly Revenue vs Expenses card header
  ///
  /// In en, this message translates to:
  /// **'Last 6 Months'**
  String get last6MonthsLabel;

  /// Receivables ageing card header title
  ///
  /// In en, this message translates to:
  /// **'Receivables Ageing Buckets'**
  String get receivablesAgeingBuckets;

  /// Link label to open full AR Ageing report
  ///
  /// In en, this message translates to:
  /// **'View Report'**
  String get viewReportLabel;

  /// Summary label in Receivables Ageing card
  ///
  /// In en, this message translates to:
  /// **'Total Outstanding AR'**
  String get totalOutstandingArLabel;

  /// Current bucket label in Receivables Ageing card
  ///
  /// In en, this message translates to:
  /// **'Current (Not Overdue)'**
  String get currentNotOverdueLabel;

  /// 1-30 days bucket label in Receivables Ageing card
  ///
  /// In en, this message translates to:
  /// **'1 — 30 Days Overdue'**
  String get days1To30OverdueLabel;

  /// 31-60 days bucket label in Receivables Ageing card
  ///
  /// In en, this message translates to:
  /// **'31 — 60 Days Overdue'**
  String get days31To60OverdueLabel;

  /// 61-90 days bucket label in Receivables Ageing card
  ///
  /// In en, this message translates to:
  /// **'61 — 90 Days Overdue'**
  String get days61To90OverdueLabel;

  /// Over 90 days bucket label in Receivables Ageing card
  ///
  /// In en, this message translates to:
  /// **'Over 90 Days'**
  String get over90DaysLabel;

  /// Recent Transactions card header title
  ///
  /// In en, this message translates to:
  /// **'Recent Transactions'**
  String get recentTransactionsLabel;

  /// Empty state text in Recent Transactions card
  ///
  /// In en, this message translates to:
  /// **'No recent transactions recorded'**
  String get noRecentTransactionsLabel;

  /// Version badge in FinLedger sidebar brand
  ///
  /// In en, this message translates to:
  /// **'ERP v2.0'**
  String get erpVersionTag;

  /// Sidebar section heading for Overview
  ///
  /// In en, this message translates to:
  /// **'OVERVIEW'**
  String get navOverviewLabel;

  /// Sidebar item for Executive Dashboard
  ///
  /// In en, this message translates to:
  /// **'Executive Dashboard'**
  String get navExecutiveDashboardLabel;

  /// Sidebar section heading for Banking & Treasury
  ///
  /// In en, this message translates to:
  /// **'BANKING & TREASURY'**
  String get navBankingTreasuryLabel;

  /// Sidebar section heading for Financial Reports
  ///
  /// In en, this message translates to:
  /// **'FINANCIAL REPORTS'**
  String get navFinancialReportsLabel;

  /// Sidebar section heading for CRM & Pipeline
  ///
  /// In en, this message translates to:
  /// **'CRM & PIPELINE'**
  String get navCrmPipelineLabel;

  /// Sidebar item for Sales Pipeline
  ///
  /// In en, this message translates to:
  /// **'Sales Pipeline'**
  String get navSalesPipelineLabel;

  /// Sidebar item for Leads Management
  ///
  /// In en, this message translates to:
  /// **'Leads Management'**
  String get navLeadsManagementLabel;

  /// Sidebar section heading for Sales & AR
  ///
  /// In en, this message translates to:
  /// **'SALES & ACCOUNTS RECEIVABLE'**
  String get navSalesArLabel;

  /// Sidebar item for Customer Accounts
  ///
  /// In en, this message translates to:
  /// **'Customer Accounts'**
  String get navCustomerAccountsLabel;

  /// Sidebar section heading for Purchases & AP
  ///
  /// In en, this message translates to:
  /// **'PURCHASES & ACCOUNTS PAYABLE'**
  String get navPurchasesApLabel;

  /// Sidebar item for New Vendor Bill
  ///
  /// In en, this message translates to:
  /// **'New Vendor Bill'**
  String get navNewVendorBillLabel;

  /// Sidebar item for Vendor Accounts
  ///
  /// In en, this message translates to:
  /// **'Vendor Accounts'**
  String get navVendorAccountsLabel;

  /// Sidebar section heading for Inventory & Stock
  ///
  /// In en, this message translates to:
  /// **'INVENTORY & STOCK'**
  String get navInventoryStockLabel;

  /// Sidebar item for Stock Overview
  ///
  /// In en, this message translates to:
  /// **'Stock Overview'**
  String get navStockOverviewLabel;

  /// Sidebar section heading and item for Expenses & Approvals
  ///
  /// In en, this message translates to:
  /// **'Expenses & Approvals'**
  String get navExpensesApprovalsLabel;

  /// Sidebar item for Approval Queue
  ///
  /// In en, this message translates to:
  /// **'Approval Queue'**
  String get navApprovalQueueLabel;

  /// Sidebar section heading for General Ledger
  ///
  /// In en, this message translates to:
  /// **'GENERAL LEDGER'**
  String get navGeneralLedgerLabel;

  /// Sidebar item for General Ledger Enquiry
  ///
  /// In en, this message translates to:
  /// **'General Ledger Enquiry'**
  String get navLedgerEnquiryLabel;

  /// Sidebar section heading for Administration
  ///
  /// In en, this message translates to:
  /// **'ADMINISTRATION'**
  String get navAdministrationLabel;

  /// Sidebar item for Users & Access
  ///
  /// In en, this message translates to:
  /// **'Users & Access'**
  String get navUsersAccessLabel;

  /// Sidebar item for Roles & Permissions
  ///
  /// In en, this message translates to:
  /// **'Roles & Permissions'**
  String get navRolesPermissionsLabel;

  /// Sidebar item for Fiscal Years & Periods
  ///
  /// In en, this message translates to:
  /// **'Fiscal Years & Periods'**
  String get navFiscalYearsPeriodsLabel;

  /// Sidebar item for Master Setup
  ///
  /// In en, this message translates to:
  /// **'Banks, Tax & Master Setup'**
  String get navMasterSetupLabel;

  /// Subtitle on Bank Reconciliation screen
  ///
  /// In en, this message translates to:
  /// **'Match bank statement lines with ledger transactions to ensure zero variance'**
  String get reconSubtitle;

  /// Auto-match button label
  ///
  /// In en, this message translates to:
  /// **'Auto-Match Transactions'**
  String get autoMatchTransactionsLabel;

  /// Complete and lock reconciliation button label
  ///
  /// In en, this message translates to:
  /// **'Finalize & Lock Reconciliation'**
  String get finalizeLockReconLabel;

  /// Setup bar field label for Bank Account
  ///
  /// In en, this message translates to:
  /// **'BANK ACCOUNT'**
  String get bankAccountLabel;

  /// Setup bar field label for Statement Cut-Off Date
  ///
  /// In en, this message translates to:
  /// **'STATEMENT CUT-OFF DATE'**
  String get statementCutOffDateLabel;

  /// Setup bar field label for Ending Statement Balance
  ///
  /// In en, this message translates to:
  /// **'ENDING STATEMENT BALANCE'**
  String get endingStatementBalanceLabel;

  /// Button label to refresh reconciliation
  ///
  /// In en, this message translates to:
  /// **'Refresh Reconciliation'**
  String get refreshReconciliationLabel;

  /// Button label to start reconciliation
  ///
  /// In en, this message translates to:
  /// **'Start Reconciliation'**
  String get startReconciliationLabel;

  /// KPI label for Statement Balance
  ///
  /// In en, this message translates to:
  /// **'STATEMENT BALANCE'**
  String get statementBalanceLabel;

  /// Subtitle under Statement Balance KPI
  ///
  /// In en, this message translates to:
  /// **'Per imported bank statement'**
  String get perImportedStatementLabel;

  /// KPI label for Cleared Book Balance
  ///
  /// In en, this message translates to:
  /// **'CLEARED BOOK BALANCE'**
  String get clearedBookBalanceLabel;

  /// Subtitle under Cleared Book Balance KPI
  ///
  /// In en, this message translates to:
  /// **'Cleared ledger balance'**
  String get clearedLedgerBalanceLabel;

  /// KPI label for Reconciliation Difference
  ///
  /// In en, this message translates to:
  /// **'RECONCILIATION DIFFERENCE'**
  String get reconciliationDifferenceLabel;

  /// Success badge when difference is 0.00
  ///
  /// In en, this message translates to:
  /// **'STRICTLY BALANCED (0.00)'**
  String get strictlyBalancedLabel;

  /// Warning badge when difference is non-zero
  ///
  /// In en, this message translates to:
  /// **'UNRECONCILED DIFFERENCE'**
  String get unreconciledDifferenceLabel;

  /// KPI label for Reconciliation Status
  ///
  /// In en, this message translates to:
  /// **'RECONCILIATION STATUS'**
  String get reconciliationStatusLabel;

  /// Left panel header title
  ///
  /// In en, this message translates to:
  /// **'Statement Transactions'**
  String get statementTransactionsLabel;

  /// Right panel header title
  ///
  /// In en, this message translates to:
  /// **'Book Transactions'**
  String get bookTransactionsLabel;

  /// Suffix in panel count badge
  ///
  /// In en, this message translates to:
  /// **'Records'**
  String get recordsCountLabel;

  /// Manual match confirm button
  ///
  /// In en, this message translates to:
  /// **'Confirm Match'**
  String get confirmMatchLabel;

  /// Unmatch statement line button
  ///
  /// In en, this message translates to:
  /// **'Clear Match'**
  String get clearMatchLabel;

  /// Quick bank fee button label
  ///
  /// In en, this message translates to:
  /// **'Bank Fee'**
  String get bankFeeLabel;

  /// Modal title for creating a bank charge
  ///
  /// In en, this message translates to:
  /// **'Quick Bank Fee / Charge Entry'**
  String get quickBankFeeTitle;

  /// Submit button inside Quick Bank Fee modal
  ///
  /// In en, this message translates to:
  /// **'Create Entry & Match'**
  String get createEntryAndMatchLabel;

  /// Table column header in Book Transactions
  ///
  /// In en, this message translates to:
  /// **'Voucher / Entry No / Reference'**
  String get voucherEntryNoRefLabel;

  /// Sidebar item for Stock Valuation report
  ///
  /// In en, this message translates to:
  /// **'Stock Valuation'**
  String get navStockValuationLabel;

  /// Sidebar item for Profit & Loss report
  ///
  /// In en, this message translates to:
  /// **'Profit & Loss'**
  String get navProfitLossLabel;

  /// Sidebar item for VAT 201 Return report
  ///
  /// In en, this message translates to:
  /// **'VAT 201 Return'**
  String get navVatReturnLabel;

  /// Export report to Excel button label
  ///
  /// In en, this message translates to:
  /// **'Export Excel'**
  String get exportExcel;

  /// Filter label for Compare Period
  ///
  /// In en, this message translates to:
  /// **'Compare Period'**
  String get comparePeriodFieldLabel;

  /// From Date filter label
  ///
  /// In en, this message translates to:
  /// **'From Date'**
  String get fromDateLabel;

  /// To Date filter label
  ///
  /// In en, this message translates to:
  /// **'To Date'**
  String get toDateLabel;

  /// Pipeline board page title
  ///
  /// In en, this message translates to:
  /// **'Sales Opportunity Pipeline'**
  String get pipelineTitleLabel;

  /// Pipeline board page subtitle
  ///
  /// In en, this message translates to:
  /// **'Track deals across stage progression from qualification to close'**
  String get pipelineSubtitleLabel;

  /// Kanban view toggle label
  ///
  /// In en, this message translates to:
  /// **'Kanban'**
  String get kanbanLabel;

  /// Primary CTA button on pipeline board
  ///
  /// In en, this message translates to:
  /// **'New Prospect Lead'**
  String get newProspectLeadLabel;

  /// Open Pipeline KPI hint
  ///
  /// In en, this message translates to:
  /// **'Active deals in negotiation'**
  String get activeDealsInNegotiationHint;

  /// Weighted Forecast KPI hint
  ///
  /// In en, this message translates to:
  /// **'Probability-adjusted revenue'**
  String get probabilityAdjustedRevenueHint;

  /// Won This Quarter KPI hint
  ///
  /// In en, this message translates to:
  /// **'Closed revenue booked'**
  String get closedRevenueBookedHint;

  /// Win Rate KPI label
  ///
  /// In en, this message translates to:
  /// **'Win Rate'**
  String get winRateLabel;

  /// Win Rate KPI hint
  ///
  /// In en, this message translates to:
  /// **'Won vs closed ratio'**
  String get wonVsClosedRatioHint;

  /// Empty Kanban column hint
  ///
  /// In en, this message translates to:
  /// **'Drag deals here'**
  String get dragDealsHereLabel;

  /// Singular word for deal
  ///
  /// In en, this message translates to:
  /// **'deal'**
  String get dealSingularLabel;

  /// Plural word for deals
  ///
  /// In en, this message translates to:
  /// **'deals'**
  String get dealsPluralLabel;

  /// Search input placeholder on pipeline list view
  ///
  /// In en, this message translates to:
  /// **'Search deals, opportunity number, or customer...'**
  String get searchDealsHint;

  /// Stage filter default option
  ///
  /// In en, this message translates to:
  /// **'All Stages'**
  String get allStagesLabel;

  /// Empty list view message
  ///
  /// In en, this message translates to:
  /// **'No sales opportunities found matching current filters.'**
  String get noOpportunitiesMatchingFilters;

  /// Button to view opportunity detail
  ///
  /// In en, this message translates to:
  /// **'View Detail'**
  String get viewDetailLabel;

  /// Won confirmation modal title
  ///
  /// In en, this message translates to:
  /// **'Confirm Deal Won'**
  String get confirmDealWonTitle;

  /// Won confirmation modal prompt
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to mark \"{title}\" as WON?'**
  String confirmDealWonPrompt(String title);

  /// Won confirmation modal submit button
  ///
  /// In en, this message translates to:
  /// **'Yes, Mark as Won'**
  String get yesMarkAsWonLabel;

  /// Lost confirmation modal title
  ///
  /// In en, this message translates to:
  /// **'Mark Deal as Lost'**
  String get markDealLostTitle;

  /// Lost confirmation modal prompt
  ///
  /// In en, this message translates to:
  /// **'You are moving \"{title}\" to LOST.'**
  String movingToLostPrompt(String title);

  /// Lost reason field label
  ///
  /// In en, this message translates to:
  /// **'Reason for Lost Deal'**
  String get reasonForLostDealLabel;

  /// Lost reason field placeholder
  ///
  /// In en, this message translates to:
  /// **'e.g. Competitor lower pricing, project canceled, budget cuts...'**
  String get lostReasonInputHint;

  /// Lost confirmation submit button
  ///
  /// In en, this message translates to:
  /// **'Confirm Lost'**
  String get confirmLostLabel;

  /// Import leads modal title
  ///
  /// In en, this message translates to:
  /// **'Import Leads from CSV'**
  String get importLeadsFromCsvTitle;

  /// Import leads modal description
  ///
  /// In en, this message translates to:
  /// **'Upload a CSV file containing unqualified prospects. Contacts will be created and placed in the New lead queue.'**
  String get importLeadsModalDesc;

  /// Button to populate or download sample CSV
  ///
  /// In en, this message translates to:
  /// **'Download Sample CSV Template'**
  String get downloadSampleCsvTemplateLabel;

  /// Submit button for CSV import
  ///
  /// In en, this message translates to:
  /// **'Upload & Import'**
  String get uploadAndImportLabel;

  /// Loading label during CSV import
  ///
  /// In en, this message translates to:
  /// **'Importing...'**
  String get importingLabel;

  /// Heading for CSV import result summary
  ///
  /// In en, this message translates to:
  /// **'Import Summary'**
  String get importSummaryLabel;

  /// Button to navigate to leads queue after import
  ///
  /// In en, this message translates to:
  /// **'View Leads Queue'**
  String get viewLeadsQueueLabel;

  /// Submit button for New Deal modal
  ///
  /// In en, this message translates to:
  /// **'Save Deal'**
  String get saveDealLabel;

  /// Validation error when deal title is empty
  ///
  /// In en, this message translates to:
  /// **'Title is required'**
  String get titleRequiredError;

  /// Optional customer dropdown placeholder
  ///
  /// In en, this message translates to:
  /// **'-- Select Customer (Optional) --'**
  String get selectCustomerOptional;

  /// Value column/field label
  ///
  /// In en, this message translates to:
  /// **'Value'**
  String get valueLabel;

  /// Validation error for invalid amount
  ///
  /// In en, this message translates to:
  /// **'Invalid amount'**
  String get invalidAmount;

  /// Expected close date field label
  ///
  /// In en, this message translates to:
  /// **'Expected Close Date'**
  String get expectedCloseDateLabel;

  /// Title column header
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get titleLabel;

  /// Stage column header
  ///
  /// In en, this message translates to:
  /// **'Stage'**
  String get stageLabel;

  /// Close date column header
  ///
  /// In en, this message translates to:
  /// **'Close Date'**
  String get closeDateLabel;

  /// Fallback when owner is unassigned
  ///
  /// In en, this message translates to:
  /// **'Unassigned'**
  String get unassignedLabel;

  /// Lead management page title
  ///
  /// In en, this message translates to:
  /// **'Lead Management Queue'**
  String get leadQueueTitle;

  /// Lead management page subtitle
  ///
  /// In en, this message translates to:
  /// **'Capture, qualify, and convert prospective sales opportunities'**
  String get leadQueueSubtitle;

  /// Default option in lead status dropdown
  ///
  /// In en, this message translates to:
  /// **'All Statuses'**
  String get allStatusesLabel;

  /// Filter button label
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get filterActionLabel;

  /// Contact Person column header
  ///
  /// In en, this message translates to:
  /// **'Contact Person'**
  String get contactPersonLabel;

  /// Company column header
  ///
  /// In en, this message translates to:
  /// **'Company'**
  String get companyLabel;

  /// Created date column header
  ///
  /// In en, this message translates to:
  /// **'Created'**
  String get createdLabel;

  /// Inspect row button label
  ///
  /// In en, this message translates to:
  /// **'Inspect'**
  String get inspectLabel;

  /// Country Code field label
  ///
  /// In en, this message translates to:
  /// **'Country Code'**
  String get countryCodeLabel;

  /// Submit button for New Lead modal
  ///
  /// In en, this message translates to:
  /// **'Save Lead'**
  String get saveLeadLabel;

  /// Quotation form page subtitle
  ///
  /// In en, this message translates to:
  /// **'Draft, send, and convert formal commercial quotations'**
  String get quotesSubtitle;

  /// Button to toggle recent sales quotations
  ///
  /// In en, this message translates to:
  /// **'Sales Quotations'**
  String get salesQuotationsTitle;

  /// Quotation details card title
  ///
  /// In en, this message translates to:
  /// **'Quotation Details'**
  String get quoteDetailsTitle;

  /// Customer dropdown placeholder
  ///
  /// In en, this message translates to:
  /// **'-- Select Customer --'**
  String get selectCustomerPlaceholder;

  /// Opportunity dropdown label
  ///
  /// In en, this message translates to:
  /// **'Linked Sales Opportunity'**
  String get linkedOpportunityLabel;

  /// Opportunity dropdown placeholder
  ///
  /// In en, this message translates to:
  /// **'-- No Opportunity Linked --'**
  String get noOpportunityLinked;

  /// Quotation expiry date field label
  ///
  /// In en, this message translates to:
  /// **'Expiry Date'**
  String get expiryDateLabel;

  /// Line items card title
  ///
  /// In en, this message translates to:
  /// **'Line Items'**
  String get lineItemsTitle;

  /// Default item dropdown option
  ///
  /// In en, this message translates to:
  /// **'Custom / Non-Inventory'**
  String get customNonInventoryLabel;

  /// Description input hint on quotation line
  ///
  /// In en, this message translates to:
  /// **'Line item description...'**
  String get lineItemDescriptionHint;

  /// Default VAT dropdown option
  ///
  /// In en, this message translates to:
  /// **'Standard 5% VAT'**
  String get standard5VatLabel;

  /// Subtotal Net row
  ///
  /// In en, this message translates to:
  /// **'Subtotal (Net)'**
  String get subtotalNetLabel;

  /// VAT label in quotation totals box
  ///
  /// In en, this message translates to:
  /// **'VAT / Tax (5%):'**
  String get vatTax5Label;

  /// Grand total label in quotation totals box
  ///
  /// In en, this message translates to:
  /// **'Grand Total:'**
  String get grandTotalColonLabel;

  /// Recent quotations section title
  ///
  /// In en, this message translates to:
  /// **'Commercial Quotations Directory'**
  String get commercialQuotationsDirectory;

  /// New quote button label
  ///
  /// In en, this message translates to:
  /// **'New Quote'**
  String get newQuoteShortLabel;

  /// Button to view converted invoice in Sales
  ///
  /// In en, this message translates to:
  /// **'View in Sales'**
  String get viewInSalesLabel;

  /// Warning when trying to delete the only line
  ///
  /// In en, this message translates to:
  /// **'Quotation must contain at least one line item'**
  String get minOneLineWarning;

  /// Draft Invoices KPI subtext
  ///
  /// In en, this message translates to:
  /// **'Pending dispatch & posting'**
  String get pendingDispatchPostingHint;

  /// Unpaid Receivables KPI subtext
  ///
  /// In en, this message translates to:
  /// **'Open customer balances'**
  String get openCustomerBalancesHint;

  /// Overdue Balance KPI label
  ///
  /// In en, this message translates to:
  /// **'Overdue Balance'**
  String get overdueBalanceTitle;

  /// Overdue Balance KPI subtext
  ///
  /// In en, this message translates to:
  /// **'Past due payment terms'**
  String get pastDuePaymentTermsHint;

  /// Paid This Month KPI label
  ///
  /// In en, this message translates to:
  /// **'Paid This Month'**
  String get paidThisMonthTitle;

  /// Paid This Month KPI subtext
  ///
  /// In en, this message translates to:
  /// **'Current month collections'**
  String get currentMonthCollectionsHint;

  /// Invoice # table column
  ///
  /// In en, this message translates to:
  /// **'Invoice #'**
  String get invoiceNumberCol;

  /// Type table column
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get typeCol;

  /// Amount Paid table column
  ///
  /// In en, this message translates to:
  /// **'Amount Paid'**
  String get amountPaidCol;

  /// Actions table column
  ///
  /// In en, this message translates to:
  /// **'Actions'**
  String get actionsCol;

  /// Short PDF button label
  ///
  /// In en, this message translates to:
  /// **'PDF'**
  String get pdfShortLabel;

  /// Short Void button label
  ///
  /// In en, this message translates to:
  /// **'Void'**
  String get voidShortLabel;

  /// Short Send button label
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get sendShortLabel;

  /// Empty state subtitle on invoices list
  ///
  /// In en, this message translates to:
  /// **'Create your first tax invoice or adjust your search filters.'**
  String get noInvoicesHint;

  /// Empty state CTA on invoices list
  ///
  /// In en, this message translates to:
  /// **'Create Invoice'**
  String get createInvoiceBtn;

  /// Warning in void invoice modal
  ///
  /// In en, this message translates to:
  /// **'Warning: Voiding this invoice will generate an automatic reversing journal entry in the General Ledger and invalidate any outstanding balance.'**
  String get voidWarningText;

  /// Textarea label in void invoice modal
  ///
  /// In en, this message translates to:
  /// **'Reason for Voiding'**
  String get reasonForVoidingLabel;

  /// Submit button in void invoice modal
  ///
  /// In en, this message translates to:
  /// **'Confirm Void'**
  String get confirmVoidBtn;

  /// Issue warehouse field label on invoice form
  ///
  /// In en, this message translates to:
  /// **'Issue Warehouse'**
  String get issueWarehouseLabel;

  /// Notes textarea label on invoice form
  ///
  /// In en, this message translates to:
  /// **'Narration / Payment Terms / Notes'**
  String get narrationNotesLabel;

  /// Save draft invoice button label
  ///
  /// In en, this message translates to:
  /// **'Save Invoice'**
  String get saveInvoiceBtn;

  /// Download Tax Invoice PDF button label
  ///
  /// In en, this message translates to:
  /// **'Download Tax Invoice PDF'**
  String get downloadTaxInvoicePdfBtn;

  /// Post to General Ledger button label
  ///
  /// In en, this message translates to:
  /// **'Post to General Ledger'**
  String get postToGeneralLedgerBtn;

  /// Warning when trying to delete the only invoice line
  ///
  /// In en, this message translates to:
  /// **'An invoice must contain at least one line item.'**
  String get minOneInvoiceLineWarning;

  /// Page title for New Customer Receipt
  ///
  /// In en, this message translates to:
  /// **'New Customer Receipt'**
  String get newCustomerReceiptTitle;

  /// Page subtitle for New Customer Receipt
  ///
  /// In en, this message translates to:
  /// **'Record collections, bank deposits, and invoice settlements'**
  String get receiptsSubtitle;

  /// Card title for Receipt Header
  ///
  /// In en, this message translates to:
  /// **'Receipt Header'**
  String get receiptHeaderTitle;

  /// Card title for Open Invoices Allocation
  ///
  /// In en, this message translates to:
  /// **'Open Invoices & Settlement Allocation'**
  String get openInvoicesAllocationTitle;

  /// Card subtitle for Open Invoices Allocation
  ///
  /// In en, this message translates to:
  /// **'Oldest-first auto-allocation enabled. You can manually adjust allocation amounts per invoice.'**
  String get openInvoicesAllocationSubtitle;

  /// Prompt when no customer is selected on receipt screen
  ///
  /// In en, this message translates to:
  /// **'Please select a customer above to view their open invoices.'**
  String get selectCustomerPrompt;

  /// GL Posting badge in journal preview
  ///
  /// In en, this message translates to:
  /// **'GL Posting'**
  String get glPostingBadge;

  /// Hint below Unallocated Amount when > 0
  ///
  /// In en, this message translates to:
  /// **'Unapplied amount will be recorded as Customer Advance / Credit.'**
  String get unappliedCreditNoteHint;

  /// Reference / Cheque # field label
  ///
  /// In en, this message translates to:
  /// **'Reference / Cheque #'**
  String get referenceChequeLabel;

  /// Bill header card title
  ///
  /// In en, this message translates to:
  /// **'Bill & Supplier Details'**
  String get billSupplierDetailsTitle;

  /// Vendor dropdown placeholder
  ///
  /// In en, this message translates to:
  /// **'-- Select Vendor --'**
  String get selectVendorPlaceholder;

  /// Destination Warehouse field label
  ///
  /// In en, this message translates to:
  /// **'Destination Warehouse'**
  String get destinationWarehouseLabel;

  /// Bill line items card title
  ///
  /// In en, this message translates to:
  /// **'Expense Allocation & Line Items'**
  String get expenseAllocationLineItemsTitle;

  /// Bill notes card title
  ///
  /// In en, this message translates to:
  /// **'Bill Notes & Remarks'**
  String get billNotesRemarksTitle;

  /// Save draft vendor bill button label
  ///
  /// In en, this message translates to:
  /// **'Save Vendor Bill'**
  String get saveVendorBillBtn;

  /// Warning when trying to delete the only bill line
  ///
  /// In en, this message translates to:
  /// **'A bill must contain at least one line item.'**
  String get minOneBillLineWarning;

  /// Page title for New Vendor Payment
  ///
  /// In en, this message translates to:
  /// **'New Vendor Payment'**
  String get newVendorPaymentTitle;

  /// Page subtitle for New Vendor Payment
  ///
  /// In en, this message translates to:
  /// **'Process disbursement vouchers and settle outstanding vendor bills'**
  String get paymentsSubtitle;

  /// Card title for Payment Header
  ///
  /// In en, this message translates to:
  /// **'Payment Header'**
  String get paymentHeaderTitle;

  /// Disbursing bank account field label
  ///
  /// In en, this message translates to:
  /// **'Payment Account (Bank / Cash)'**
  String get paymentAccountLabel;

  /// Payment amount field label
  ///
  /// In en, this message translates to:
  /// **'Payment Amount'**
  String get payAmountLabel;

  /// Card title for Open Bills Allocation
  ///
  /// In en, this message translates to:
  /// **'Open Vendor Bills & Settlement Allocation'**
  String get openBillsAllocationTitle;

  /// Card subtitle for Open Bills Allocation
  ///
  /// In en, this message translates to:
  /// **'Oldest-first auto-allocation enabled. You can manually adjust allocation amounts per bill.'**
  String get openBillsAllocationSubtitle;

  /// Prompt when no vendor is selected on payment screen
  ///
  /// In en, this message translates to:
  /// **'Please select a vendor above to load open bills and payables.'**
  String get selectVendorPrompt;

  /// Hint below Unallocated Amount when > 0
  ///
  /// In en, this message translates to:
  /// **'Unapplied amount will be posted as Vendor Advance / Credit.'**
  String get unappliedAdvanceNoteHint;

  /// Payment date field label
  ///
  /// In en, this message translates to:
  /// **'Payment Date'**
  String get paymentDateLabel;

  /// Inventory Stock Overview page title
  ///
  /// In en, this message translates to:
  /// **'Inventory Stock Overview'**
  String get stockOverviewTitle;

  /// Inventory Stock Overview page subtitle
  ///
  /// In en, this message translates to:
  /// **'Monitor stock levels, reorder alerts, and warehouse distribution'**
  String get stockOverviewSubtitle;

  /// Button to create a new catalog item
  ///
  /// In en, this message translates to:
  /// **'New Catalog Item'**
  String get newCatalogItem;

  /// Subtitle for Total Stock Value KPI
  ///
  /// In en, this message translates to:
  /// **'Across all warehouses'**
  String get acrossAllWarehouses;

  /// Subtitle for Active SKUs KPI
  ///
  /// In en, this message translates to:
  /// **'Catalog inventory items'**
  String get catalogInventoryItems;

  /// Subtitle for Below Reorder Level KPI
  ///
  /// In en, this message translates to:
  /// **'Needs replenishment'**
  String get needsReplenishment;

  /// Subtitle for Out of Stock KPI
  ///
  /// In en, this message translates to:
  /// **'Zero available quantity'**
  String get zeroAvailableQuantity;

  /// Search input placeholder on Stock Overview
  ///
  /// In en, this message translates to:
  /// **'Search by SKU, barcode, or item name...'**
  String get searchBySkuBarcodeName;

  /// Filter pill for all stock items
  ///
  /// In en, this message translates to:
  /// **'All Stock'**
  String get allStock;

  /// SKU Code table column header
  ///
  /// In en, this message translates to:
  /// **'SKU CODE'**
  String get skuCode;

  /// Warehouses table column header
  ///
  /// In en, this message translates to:
  /// **'WAREHOUSES'**
  String get warehousesCol;

  /// Standard Cost table column header
  ///
  /// In en, this message translates to:
  /// **'STANDARD COST'**
  String get standardCost;

  /// Stock Value table column header
  ///
  /// In en, this message translates to:
  /// **'STOCK VALUE'**
  String get stockValueCol;

  /// General Ledger Enquiry table column header
  ///
  /// In en, this message translates to:
  /// **'GENERAL LEDGER ENQUIRY'**
  String get generalLedgerEnquiry;

  /// Fallback category name
  ///
  /// In en, this message translates to:
  /// **'Uncategorized'**
  String get uncategorized;

  /// Empty state for Stock Overview table
  ///
  /// In en, this message translates to:
  /// **'No inventory items found matching your criteria.'**
  String get noInventoryItemsMatching;

  /// Stock Movement Ledger modal title
  ///
  /// In en, this message translates to:
  /// **'Stock Movement Ledger'**
  String get stockMovementLedger;

  /// All Locations dropdown option in Stock Movement Ledger
  ///
  /// In en, this message translates to:
  /// **'All Locations'**
  String get allLocations;

  /// Current On Hand label in Stock Movement Ledger
  ///
  /// In en, this message translates to:
  /// **'Current On Hand'**
  String get currentOnHand;

  /// Total Value label in Stock Movement Ledger
  ///
  /// In en, this message translates to:
  /// **'Total Value'**
  String get totalValue;

  /// Empty state for Stock Movement Ledger
  ///
  /// In en, this message translates to:
  /// **'No stock movements recorded for this item in the selected period.'**
  String get noStockMovementsPeriod;

  /// Running Balance column header
  ///
  /// In en, this message translates to:
  /// **'Running Balance'**
  String get runningBalance;

  /// Unit Cost column header
  ///
  /// In en, this message translates to:
  /// **'Unit Cost'**
  String get unitCostCol;

  /// Total Cost column header
  ///
  /// In en, this message translates to:
  /// **'Total Cost'**
  String get totalCostCol;

  /// Name table column header
  ///
  /// In en, this message translates to:
  /// **'NAME'**
  String get nameCol;

  /// From date filter label
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get fromLabel;

  /// To date filter label
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get toLabel;

  /// Quantity column header
  ///
  /// In en, this message translates to:
  /// **'Qty'**
  String get qtyCol;

  /// Subtitle on New Stock Adjustment screen
  ///
  /// In en, this message translates to:
  /// **'Record physical inventory count adjustments, write-offs, and damages'**
  String get adjustmentsSubtitle;

  /// Card title for Adjustment Details
  ///
  /// In en, this message translates to:
  /// **'Adjustment Details'**
  String get adjustmentDetails;

  /// Adjustment Date field label
  ///
  /// In en, this message translates to:
  /// **'Adjustment Date'**
  String get adjustmentDateLabel;

  /// Placeholder for Warehouse dropdown
  ///
  /// In en, this message translates to:
  /// **'-- Select Warehouse --'**
  String get selectWarehousePlaceholder;

  /// Reason Code field label
  ///
  /// In en, this message translates to:
  /// **'Reason Code'**
  String get reasonCodeLabel;

  /// Adjustment reason Damaged
  ///
  /// In en, this message translates to:
  /// **'Damaged / Spoiled'**
  String get reasonDamaged;

  /// Adjustment reason Theft
  ///
  /// In en, this message translates to:
  /// **'Theft / Shrinkage'**
  String get reasonTheft;

  /// Adjustment reason Opening Stock
  ///
  /// In en, this message translates to:
  /// **'Opening Stock'**
  String get reasonOpening;

  /// Adjustment GL Account field label
  ///
  /// In en, this message translates to:
  /// **'Adjustment GL Account'**
  String get adjustmentGlAccountLabel;

  /// Placeholder for Adjustment GL Account dropdown
  ///
  /// In en, this message translates to:
  /// **'-- Select Adjustment Account --'**
  String get selectAdjustmentAccountPlaceholder;

  /// Notes textarea placeholder on Stock Adjustment
  ///
  /// In en, this message translates to:
  /// **'Reason for adjustment, physical audit notes, or discrepancy findings...'**
  String get adjustmentNotesPlaceholder;

  /// Barcode/SKU input placeholder
  ///
  /// In en, this message translates to:
  /// **'Scan barcode or type exact SKU...'**
  String get scanBarcodeExactHint;

  /// Catalog item dropdown placeholder
  ///
  /// In en, this message translates to:
  /// **'-- Select item to add... --'**
  String get selectItemToAddPlaceholder;

  /// Button to load all items from selected warehouse
  ///
  /// In en, this message translates to:
  /// **'Load Entire Warehouse for Count'**
  String get loadEntireWarehouseBtn;

  /// Counted Items & Discrepancies card title
  ///
  /// In en, this message translates to:
  /// **'Counted Items & Discrepancies'**
  String get countedItemsTitle;

  /// Records count badge suffix
  ///
  /// In en, this message translates to:
  /// **'Records'**
  String get recordsSuffix;

  /// Difference column header
  ///
  /// In en, this message translates to:
  /// **'Difference'**
  String get differenceCol;

  /// Unit Price column header
  ///
  /// In en, this message translates to:
  /// **'Unit Price'**
  String get unitPriceCol;

  /// Value Impact column header
  ///
  /// In en, this message translates to:
  /// **'Value Impact'**
  String get valueImpactCol;

  /// Empty state for Counted Items table
  ///
  /// In en, this message translates to:
  /// **'No items in this adjustment yet. Scan a barcode, search an item, or load the entire warehouse.'**
  String get noAdjustmentItemsMsg;

  /// Stock Effect Summary card title
  ///
  /// In en, this message translates to:
  /// **'Stock Effect Summary'**
  String get stockEffectSummary;

  /// Total Shortage row label
  ///
  /// In en, this message translates to:
  /// **'Total Shortage'**
  String get totalShortage;

  /// Total Surplus row label
  ///
  /// In en, this message translates to:
  /// **'Total Surplus'**
  String get totalSurplus;

  /// Net Impact row label
  ///
  /// In en, this message translates to:
  /// **'Net Impact'**
  String get netImpact;

  /// Journal Entry Preview card title
  ///
  /// In en, this message translates to:
  /// **'Journal Entry Preview'**
  String get journalEntryPreview;

  /// Message when no GL journal lines are needed
  ///
  /// In en, this message translates to:
  /// **'Counted quantities match system quantities — no GL posting required.'**
  String get countedMatchSystemMsg;

  /// Validation error on Stock Adjustment
  ///
  /// In en, this message translates to:
  /// **'Please complete all required fields and add at least one line.'**
  String get completeRequiredAdjustmentMsg;

  /// Success message after saving draft adjustment
  ///
  /// In en, this message translates to:
  /// **'Draft stock adjustment saved successfully.'**
  String get adjustmentSavedMsg;

  /// Success message after posting adjustment
  ///
  /// In en, this message translates to:
  /// **'Stock adjustment posted to General Ledger successfully.'**
  String get adjustmentPostedMsg;

  /// Add Line button label
  ///
  /// In en, this message translates to:
  /// **'Add Line'**
  String get addLineBtn;

  /// Subtitle on New Stock Transfer screen
  ///
  /// In en, this message translates to:
  /// **'Transfer inventory batches between internal warehouses'**
  String get transfersSubtitle;

  /// Saving draft button state
  ///
  /// In en, this message translates to:
  /// **'Saving...'**
  String get savingDraft;

  /// Save and Dispatch button label
  ///
  /// In en, this message translates to:
  /// **'Save & Dispatch'**
  String get saveAndDispatch;

  /// Dispatching button state
  ///
  /// In en, this message translates to:
  /// **'Dispatching...'**
  String get dispatching;

  /// Card title for Transfer Locations
  ///
  /// In en, this message translates to:
  /// **'Transfer Locations'**
  String get transferLocations;

  /// Transfer Date field label
  ///
  /// In en, this message translates to:
  /// **'Transfer Date'**
  String get transferDateLabel;

  /// Source Warehouse field label
  ///
  /// In en, this message translates to:
  /// **'Source Warehouse'**
  String get sourceWarehouseLabel;

  /// Placeholder for Source Warehouse
  ///
  /// In en, this message translates to:
  /// **'Select source warehouse'**
  String get selectSourceWarehouse;

  /// Placeholder for Destination Warehouse
  ///
  /// In en, this message translates to:
  /// **'Select destination warehouse'**
  String get selectDestinationWarehouse;

  /// Suffix shown on source warehouse in destination dropdown
  ///
  /// In en, this message translates to:
  /// **'(Source)'**
  String get sourceTag;

  /// Validation error when source and destination warehouses match
  ///
  /// In en, this message translates to:
  /// **'Source and Destination warehouses must be different.'**
  String get destinationDifferentMsg;

  /// Notes field label on Stock Transfer
  ///
  /// In en, this message translates to:
  /// **'Transfer Notes / Shipment Reference'**
  String get transferNotesLabel;

  /// Notes placeholder on Stock Transfer
  ///
  /// In en, this message translates to:
  /// **'Waybill number, driver details, or internal transfer justification...'**
  String get transferNotesPlaceholder;

  /// Card title for Items to Transfer
  ///
  /// In en, this message translates to:
  /// **'Items to Transfer'**
  String get itemsToTransferTitle;

  /// Button to add a transfer line
  ///
  /// In en, this message translates to:
  /// **'Add Item Line'**
  String get addItemLine;

  /// Source Available column header
  ///
  /// In en, this message translates to:
  /// **'SOURCE AVAILABLE'**
  String get sourceAvailableCol;

  /// Transfer Quantity column header
  ///
  /// In en, this message translates to:
  /// **'TRANSFER QUANTITY'**
  String get transferQuantityCol;

  /// Dropdown prompt for selecting transfer item
  ///
  /// In en, this message translates to:
  /// **'Select item...'**
  String get selectItemPrompt;

  /// Warning when transfer qty exceeds source available
  ///
  /// In en, this message translates to:
  /// **'Exceeds available stock'**
  String get exceedsAvailableStock;

  /// Total Units summary label
  ///
  /// In en, this message translates to:
  /// **'TOTAL UNITS'**
  String get totalUnitsCol;

  /// Info banner at bottom of Stock Transfer summary
  ///
  /// In en, this message translates to:
  /// **'Stock will be credited out of source warehouse upon dispatch (in-transit status) and added to destination warehouse upon confirmation of delivery receipt.'**
  String get stockImpactNote;

  /// Validation error when removing last transfer line
  ///
  /// In en, this message translates to:
  /// **'At least one transfer line is required.'**
  String get atLeastOneTransferLineMsg;

  /// Validation error when a transfer line has no item
  ///
  /// In en, this message translates to:
  /// **'Please select an item for each transfer line.'**
  String get selectItemEachLineMsg;

  /// Validation warning for duplicate items in transfer
  ///
  /// In en, this message translates to:
  /// **'Duplicate items detected in transfer lines. Please consolidate quantities into a single line.'**
  String get duplicateTransferItemMsg;

  /// Validation error when transfer exceeds stock
  ///
  /// In en, this message translates to:
  /// **'One or more items exceed available quantity in the source warehouse.'**
  String get insufficientTransferStockMsg;

  /// Success message after saving draft transfer
  ///
  /// In en, this message translates to:
  /// **'Draft stock transfer created successfully.'**
  String get transferDraftSavedMsg;

  /// Success message after dispatching transfer
  ///
  /// In en, this message translates to:
  /// **'Stock transfer dispatched successfully. Stock moved to in-transit.'**
  String get transferDispatchedMsg;

  /// Page title for Expense Reimbursement Claims
  ///
  /// In en, this message translates to:
  /// **'Expense Reimbursement Claims'**
  String get expenseClaimsTitle;

  /// Subtitle for Expense Reimbursement Claims
  ///
  /// In en, this message translates to:
  /// **'Review, approve, and reimburse employee corporate expenses'**
  String get expenseClaimsSubtitle;

  /// Header button for New Expense Claim
  ///
  /// In en, this message translates to:
  /// **'New Expense Claim'**
  String get newExpenseClaimBtn;

  /// KPI label Posted Spend
  ///
  /// In en, this message translates to:
  /// **'POSTED SPEND'**
  String get postedSpendLabel;

  /// KPI subtext for Posted Spend
  ///
  /// In en, this message translates to:
  /// **'Recognized GL expense'**
  String get recognizedGlExpense;

  /// KPI label Awaiting Approval
  ///
  /// In en, this message translates to:
  /// **'AWAITING APPROVAL'**
  String get awaitingApprovalLabel;

  /// KPI subtext suffix for Awaiting Approval
  ///
  /// In en, this message translates to:
  /// **'claim(s) pending review'**
  String get claimsPendingReviewSuffix;

  /// KPI label Owed to Employees
  ///
  /// In en, this message translates to:
  /// **'OWED TO EMPLOYEES'**
  String get owedToEmployeesLabel;

  /// KPI subtext suffix for Owed to Employees
  ///
  /// In en, this message translates to:
  /// **'approved claim(s)'**
  String get approvedClaimsSuffix;

  /// KPI label Top Expense Category
  ///
  /// In en, this message translates to:
  /// **'TOP EXPENSE CATEGORY'**
  String get topExpenseCategoryLabel;

  /// Search input placeholder on Expenses list
  ///
  /// In en, this message translates to:
  /// **'Search expense #, claimant, payee, description...'**
  String get searchExpenseHint;

  /// All Statuses dropdown option
  ///
  /// In en, this message translates to:
  /// **'All Statuses'**
  String get allStatuses;

  /// Claimant / Payee column header
  ///
  /// In en, this message translates to:
  /// **'Claimant / Payee'**
  String get claimantPayeeCol;

  /// Category / Description column header
  ///
  /// In en, this message translates to:
  /// **'Category / Description'**
  String get categoryDescriptionCol;

  /// Net amount column header
  ///
  /// In en, this message translates to:
  /// **'Net'**
  String get netCol;

  /// Empty state title on Expenses list
  ///
  /// In en, this message translates to:
  /// **'No expenses found'**
  String get noExpensesFoundTitle;

  /// Empty state description on Expenses list
  ///
  /// In en, this message translates to:
  /// **'There are no expense claims matching your selected tab or filter criteria.'**
  String get noExpensesFoundDesc;

  /// Empty state CTA button on Expenses list
  ///
  /// In en, this message translates to:
  /// **'Create New Claim'**
  String get createNewClaimBtn;

  /// Bulk reject button label
  ///
  /// In en, this message translates to:
  /// **'Reject Selected'**
  String get rejectSelectedBtn;

  /// Reimburse modal title
  ///
  /// In en, this message translates to:
  /// **'Reimburse Approved Employee Claims'**
  String get reimburseModalTitle;

  /// Reimburse modal bank account field label
  ///
  /// In en, this message translates to:
  /// **'Payment Bank / Cash Account'**
  String get paymentBankCashAccount;

  /// Reimburse modal confirm button
  ///
  /// In en, this message translates to:
  /// **'Confirm & Reimburse'**
  String get confirmAndReimburse;

  /// Expense detail modal attachments heading
  ///
  /// In en, this message translates to:
  /// **'Attached Receipts & Invoices'**
  String get attachedReceiptsTitle;

  /// Expense detail modal approval history heading
  ///
  /// In en, this message translates to:
  /// **'Approval History'**
  String get approvalHistoryTitle;

  /// Rejection reason field label
  ///
  /// In en, this message translates to:
  /// **'Rejection Reason'**
  String get rejectionReasonLabel;

  /// Back link on New Expense Claim
  ///
  /// In en, this message translates to:
  /// **'Back to Expenses'**
  String get backToExpenses;

  /// Subtitle on New Expense Claim
  ///
  /// In en, this message translates to:
  /// **'Submit expenditures for company reimbursement or record direct company spending'**
  String get claimSubtitle;

  /// Policy alert banner title
  ///
  /// In en, this message translates to:
  /// **'Corporate Expense Policy Notice'**
  String get policyNoticeTitle;

  /// Policy alert prefix for missing receipt
  ///
  /// In en, this message translates to:
  /// **'Missing Receipt Requirement:'**
  String get missingReceiptNotice;

  /// Policy alert prefix for limit exceeded
  ///
  /// In en, this message translates to:
  /// **'Per-Claim Limit Exceeded:'**
  String get perClaimLimitNotice;

  /// Policy alert banner hint
  ///
  /// In en, this message translates to:
  /// **'Please upload receipts in the right panel or adjust item amounts to comply with expense limits.'**
  String get policyAlertHint;

  /// Segmented toggle label
  ///
  /// In en, this message translates to:
  /// **'EXPENSE PAYMENT TYPE:'**
  String get expensePaymentTypeLabel;

  /// Employee-Reimbursable segment title
  ///
  /// In en, this message translates to:
  /// **'Employee-Reimbursable'**
  String get employeeReimbursableTitle;

  /// Employee-Reimbursable segment subtitle
  ///
  /// In en, this message translates to:
  /// **'Claim for out-of-pocket spend to be paid back'**
  String get employeeReimbursableDesc;

  /// Company-Paid segment title
  ///
  /// In en, this message translates to:
  /// **'Company-Paid'**
  String get companyPaidTitle;

  /// Company-Paid segment subtitle
  ///
  /// In en, this message translates to:
  /// **'Paid directly from corporate bank, cash, or card'**
  String get companyPaidDesc;

  /// Employee dropdown label
  ///
  /// In en, this message translates to:
  /// **'Employee (Claimant)'**
  String get employeeClaimantLabel;

  /// Bank account dropdown label
  ///
  /// In en, this message translates to:
  /// **'Paid From (Bank / Cash / Card)'**
  String get paidFromAccountLabel;

  /// Merchant / Payee Name field label
  ///
  /// In en, this message translates to:
  /// **'Merchant / Payee Name'**
  String get merchantPayeeLabel;

  /// Merchant placeholder
  ///
  /// In en, this message translates to:
  /// **'e.g. Emirates Airlines, ADNOC Fuel, Zoom...'**
  String get merchantPlaceholder;

  /// Expense Date field label
  ///
  /// In en, this message translates to:
  /// **'Expense Date'**
  String get expenseDateLabel;

  /// Expense Line Items card title
  ///
  /// In en, this message translates to:
  /// **'Expense Line Items'**
  String get expenseLineItemsTitle;

  /// Expense Line Items card subtitle
  ///
  /// In en, this message translates to:
  /// **'Specify categories, descriptions, amounts, and VAT codes'**
  String get expenseLineItemsSubtitle;

  /// Billable Customer column
  ///
  /// In en, this message translates to:
  /// **'Billable Customer'**
  String get billableCustomerCol;

  /// VAT Code column
  ///
  /// In en, this message translates to:
  /// **'VAT Code'**
  String get vatCodeCol;

  /// Recoverable VAT row
  ///
  /// In en, this message translates to:
  /// **'Recoverable Input VAT'**
  String get recoverableVatLabel;

  /// Receipt Upload card title
  ///
  /// In en, this message translates to:
  /// **'Receipt Upload'**
  String get receiptUploadTitle;

  /// Receipt Upload card subtitle
  ///
  /// In en, this message translates to:
  /// **'Attach receipt photo or PDF invoice for policy validation'**
  String get receiptUploadSubtitle;

  /// Drop zone text
  ///
  /// In en, this message translates to:
  /// **'Drag & drop receipt files here, or'**
  String get dragDropReceiptText;

  /// Browse Files button
  ///
  /// In en, this message translates to:
  /// **'Browse Files'**
  String get browseFilesBtn;

  /// Approval Flow card title
  ///
  /// In en, this message translates to:
  /// **'Approval Flow'**
  String get approvalFlowTitle;

  /// Approval Flow card subtitle
  ///
  /// In en, this message translates to:
  /// **'Configured approval pathway based on spend threshold'**
  String get approvalFlowSubtitle;

  /// Step 1 title
  ///
  /// In en, this message translates to:
  /// **'Line Manager Approval'**
  String get lineManagerApprovalTitle;

  /// Step 1 subtitle
  ///
  /// In en, this message translates to:
  /// **'Departmental verification of expenditure'**
  String get lineManagerApprovalDesc;

  /// Step 2 title
  ///
  /// In en, this message translates to:
  /// **'Finance Review'**
  String get financeReviewTitle;

  /// Step 2 required text
  ///
  /// In en, this message translates to:
  /// **'Required (Claim > AED 2,000)'**
  String get financeRequiredDesc;

  /// Step 2 bypassed text
  ///
  /// In en, this message translates to:
  /// **'Bypassed (Claim ≤ AED 2,000)'**
  String get financeNotRequiredDesc;

  /// Step 3 title
  ///
  /// In en, this message translates to:
  /// **'Posting & Settlement'**
  String get postingSettlementTitle;

  /// Step 3 company paid desc
  ///
  /// In en, this message translates to:
  /// **'Direct General Ledger posting'**
  String get postDirectGlDesc;

  /// Step 3 employee reimbursable desc
  ///
  /// In en, this message translates to:
  /// **'Queued for employee reimbursement'**
  String get batchReimbursementDesc;

  /// Journal preview subtitle
  ///
  /// In en, this message translates to:
  /// **'Simulated General Ledger entries on posting'**
  String get simulatedGlSubtitle;

  /// Empty journal preview message
  ///
  /// In en, this message translates to:
  /// **'Enter expense line amounts to preview journal entries.'**
  String get enterItemsToPreview;

  /// Subtitle on Chart of Accounts screen
  ///
  /// In en, this message translates to:
  /// **'Create and review manual double-entry journal vouchers'**
  String get coaSubtitle;

  /// Classification table column header
  ///
  /// In en, this message translates to:
  /// **'CLASSIFICATION'**
  String get classificationCol;

  /// Classification label for group accounts
  ///
  /// In en, this message translates to:
  /// **'Header Group'**
  String get headerGroupLabel;

  /// Default classification label for leaf accounts
  ///
  /// In en, this message translates to:
  /// **'Transactional'**
  String get transactionalLabel;

  /// Inactive status badge label
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get statusInactive;

  /// Import Accounts button label
  ///
  /// In en, this message translates to:
  /// **'Import Accounts'**
  String get importAccountsBtn;

  /// Subtitle on Journal Entries screen
  ///
  /// In en, this message translates to:
  /// **'Create and review manual double-entry journal vouchers'**
  String get journalsSubtitle;

  /// Source filter label
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get sourceLabel;

  /// Voucher number column header
  ///
  /// In en, this message translates to:
  /// **'Voucher #'**
  String get voucherNumberCol;

  /// Pagination summary
  ///
  /// In en, this message translates to:
  /// **'Showing {count} of {total} entries (Page {page} of {totalPages})'**
  String showingEntriesPage(int count, int total, int page, int totalPages);

  /// Previous page button
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get previousLabel;

  /// Journal Entry detail modal title
  ///
  /// In en, this message translates to:
  /// **'Journal Entry'**
  String get journalEntryTitle;

  /// Exchange rate label
  ///
  /// In en, this message translates to:
  /// **'Rate'**
  String get rateLabel;

  /// Reversal Of label
  ///
  /// In en, this message translates to:
  /// **'Reversal Of'**
  String get reversalOfLabel;

  /// Referenced entry number
  ///
  /// In en, this message translates to:
  /// **'Entry #{id}'**
  String entryNumberLabel(int id);

  /// Journal Lines section heading
  ///
  /// In en, this message translates to:
  /// **'Journal Lines'**
  String get journalLinesTitle;

  /// Post Entry button label
  ///
  /// In en, this message translates to:
  /// **'Post Entry'**
  String get postThisEntryLabel;

  /// Reversal button label
  ///
  /// In en, this message translates to:
  /// **'Reversal'**
  String get reversalLabel;

  /// Reverse Journal modal title
  ///
  /// In en, this message translates to:
  /// **'Reverse Journal'**
  String get reverseJournalTitle;

  /// Warning shown before reversing a journal entry
  ///
  /// In en, this message translates to:
  /// **'This action will mark this entry as VOID and create a linked reversing double-entry transaction.'**
  String get reversalWarningMsg;

  /// Reversal reason input label
  ///
  /// In en, this message translates to:
  /// **'Reason for Reversal (Optional):'**
  String get reversalReasonLabel;

  /// Reversal reason placeholder
  ///
  /// In en, this message translates to:
  /// **'e.g. Invoicing error, customer return'**
  String get reversalReasonPlaceholder;

  /// Confirm Reversal button label
  ///
  /// In en, this message translates to:
  /// **'Confirm Reversal'**
  String get confirmReversalBtn;

  /// Confirmation message before posting draft journal entry
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to post journal entry {entryNo}?'**
  String confirmPostJournalMsg(String entryNo);

  /// Success message after posting journal entry
  ///
  /// In en, this message translates to:
  /// **'Journal entry {entryNo} posted successfully.'**
  String journalEntryPostedMsg(String entryNo);

  /// Success message after reversing journal entry
  ///
  /// In en, this message translates to:
  /// **'Reversal entry {entryNo} created and original entry voided.'**
  String journalEntryReversedMsg(String entryNo);

  /// View lines tooltip
  ///
  /// In en, this message translates to:
  /// **'View lines'**
  String get viewLinesTooltip;

  /// Edit draft entry tooltip
  ///
  /// In en, this message translates to:
  /// **'Edit Draft Entry'**
  String get editDraftEntryTooltip;

  /// Reverse button label
  ///
  /// In en, this message translates to:
  /// **'Reverse'**
  String get reverseBtn;

  /// Post button label
  ///
  /// In en, this message translates to:
  /// **'Post'**
  String get postBtn;

  /// Journal source type MANUAL
  ///
  /// In en, this message translates to:
  /// **'Manual'**
  String get sourceTypeManual;

  /// Journal source type INVOICE
  ///
  /// In en, this message translates to:
  /// **'Sales Invoice'**
  String get sourceTypeInvoice;

  /// Journal source type BILL
  ///
  /// In en, this message translates to:
  /// **'Vendor Bill'**
  String get sourceTypeBill;

  /// Journal source type RECEIPT
  ///
  /// In en, this message translates to:
  /// **'Customer Receipt'**
  String get sourceTypeReceipt;

  /// Journal source type PAYMENT
  ///
  /// In en, this message translates to:
  /// **'Vendor Payment'**
  String get sourceTypePayment;

  /// Journal source type CREDIT_NOTE
  ///
  /// In en, this message translates to:
  /// **'Credit Note'**
  String get sourceTypeCreditNote;

  /// Journal source type EXPENSE
  ///
  /// In en, this message translates to:
  /// **'Expense Claim'**
  String get sourceTypeExpense;

  /// Journal source type REIMBURSEMENT
  ///
  /// In en, this message translates to:
  /// **'Expense Reimbursement'**
  String get sourceTypeReimbursement;

  /// Journal source type STOCK_ADJUSTMENT
  ///
  /// In en, this message translates to:
  /// **'Stock Adjustment'**
  String get sourceTypeStockAdjustment;

  /// Journal source type STOCK_TRANSFER
  ///
  /// In en, this message translates to:
  /// **'Stock Transfer'**
  String get sourceTypeStockTransfer;

  /// Journal source type OPENING
  ///
  /// In en, this message translates to:
  /// **'Opening Balance'**
  String get sourceTypeOpening;

  /// Journal source type CLOSING
  ///
  /// In en, this message translates to:
  /// **'Period Closing'**
  String get sourceTypeClosing;

  /// Voucher Header card title
  ///
  /// In en, this message translates to:
  /// **'Voucher Header'**
  String get voucherHeaderTitle;

  /// Reference input placeholder
  ///
  /// In en, this message translates to:
  /// **'e.g. INV-902, Bank Adv'**
  String get referencePlaceholder;

  /// Add Line button label
  ///
  /// In en, this message translates to:
  /// **'Add Line'**
  String get addEntryLineBtn;

  /// GL Account dropdown placeholder
  ///
  /// In en, this message translates to:
  /// **'-- Select GL Account --'**
  String get selectGlAccountPlaceholder;

  /// Cost Center all option placeholder
  ///
  /// In en, this message translates to:
  /// **'-- All --'**
  String get allOptionPlaceholder;

  /// Balanced journal status badge
  ///
  /// In en, this message translates to:
  /// **'Balanced (Total: {total})'**
  String balancedWithTotalMsg(String total);

  /// Out of balance journal status badge
  ///
  /// In en, this message translates to:
  /// **'Out of balance by {diff}'**
  String outOfBalanceByMsg(String diff);

  /// Empty amounts journal status badge
  ///
  /// In en, this message translates to:
  /// **'Enter debit and credit amounts'**
  String get enterDebitCreditMsg;

  /// Warning when attempting to edit non-draft journal
  ///
  /// In en, this message translates to:
  /// **'Only DRAFT journal entries can be edited. Current status: {status}'**
  String onlyDraftEditableMsg(String status);

  /// Success message after saving/posting journal entry
  ///
  /// In en, this message translates to:
  /// **'Journal entry {entryNo} successfully {action}.'**
  String journalEntrySavedMsg(String entryNo, String action);

  /// Action verb posted
  ///
  /// In en, this message translates to:
  /// **'posted'**
  String get actionPosted;

  /// Action verb updated
  ///
  /// In en, this message translates to:
  /// **'updated'**
  String get actionUpdated;

  /// Action verb saved as draft
  ///
  /// In en, this message translates to:
  /// **'saved as draft'**
  String get actionSavedAsDraft;

  /// Entry Date field label
  ///
  /// In en, this message translates to:
  /// **'Entry Date'**
  String get entryDateLabel;

  /// General Ledger Enquiry page title
  ///
  /// In en, this message translates to:
  /// **'General Ledger Enquiry'**
  String get ledgerEnquiryTitle;

  /// General Ledger Enquiry subtitle
  ///
  /// In en, this message translates to:
  /// **'Detailed transaction ledger with running balance'**
  String get ledgerEnquirySubtitle;

  /// Generate Report button label
  ///
  /// In en, this message translates to:
  /// **'Generate Report'**
  String get generateReportBtn;

  /// Opening balance subtitle
  ///
  /// In en, this message translates to:
  /// **'Before {date}'**
  String beforeDateLabel(String date);

  /// Closing balance subtitle
  ///
  /// In en, this message translates to:
  /// **'As of {date} ({balance})'**
  String closingBalanceAsOfLabel(String date, String balance);

  /// Period debits subtitle
  ///
  /// In en, this message translates to:
  /// **'Sum of debits'**
  String get sumOfDebitsLabel;

  /// Period credits subtitle
  ///
  /// In en, this message translates to:
  /// **'Sum of credits'**
  String get sumOfCreditsLabel;

  /// Ledger table Voucher / Entry No column
  ///
  /// In en, this message translates to:
  /// **'Voucher / Entry No'**
  String get voucherEntryNoCol;

  /// Loading message for ledger report
  ///
  /// In en, this message translates to:
  /// **'Calculating general ledger balances...'**
  String get calculatingLedgerMsg;

  /// Company Profile page title
  ///
  /// In en, this message translates to:
  /// **'Company Identity & Legal Setup'**
  String get companyIdentityTitle;

  /// Company Profile page subtitle
  ///
  /// In en, this message translates to:
  /// **'Configure registered entity details, TRN, and accounting currency'**
  String get companyIdentitySubtitle;

  /// Placeholder text when no company logo is uploaded
  ///
  /// In en, this message translates to:
  /// **'No Logo'**
  String get noLogoLabel;

  /// Company logo upload hint
  ///
  /// In en, this message translates to:
  /// **'Upload PNG or JPEG (max 2 MB)'**
  String get logoHintMsg;

  /// Upload Logo button label
  ///
  /// In en, this message translates to:
  /// **'Upload Logo'**
  String get uploadLogoBtn;

  /// Change Logo button label
  ///
  /// In en, this message translates to:
  /// **'Change Logo'**
  String get changeLogoBtn;

  /// Remove Logo button label
  ///
  /// In en, this message translates to:
  /// **'Remove Logo'**
  String get removeLogoBtn;

  /// Invalid logo file type error
  ///
  /// In en, this message translates to:
  /// **'Only PNG and JPEG images are allowed.'**
  String get logoInvalidTypeMsg;

  /// Logo file too large error
  ///
  /// In en, this message translates to:
  /// **'Logo file size must not exceed 2 MB.'**
  String get logoTooLargeMsg;

  /// TRN / VAT Registration No. label
  ///
  /// In en, this message translates to:
  /// **'TRN / VAT Registration No.'**
  String get trnVatLabel;

  /// Base Accounting Currency field label
  ///
  /// In en, this message translates to:
  /// **'Base Accounting Currency'**
  String get baseAccountingCurrencyLabel;

  /// Corporate Email field label
  ///
  /// In en, this message translates to:
  /// **'Corporate Email'**
  String get corporateEmailLabel;

  /// Registered Office Address field label
  ///
  /// In en, this message translates to:
  /// **'Registered Office Address'**
  String get registeredOfficeAddressLabel;

  /// Allow negative stock checkbox label
  ///
  /// In en, this message translates to:
  /// **'Allow negative stock balances on outbound movements & invoices'**
  String get allowNegativeStockDesc;

  /// Save Company Profile button label
  ///
  /// In en, this message translates to:
  /// **'Save Company Profile'**
  String get saveCompanyProfileBtn;

  /// Saving company profile button label
  ///
  /// In en, this message translates to:
  /// **'Saving...'**
  String get savingCompanyProfileBtn;

  /// Success message after saving company profile
  ///
  /// In en, this message translates to:
  /// **'Company profile and logo saved successfully'**
  String get companyProfileSavedMsg;

  /// Country AE
  ///
  /// In en, this message translates to:
  /// **'United Arab Emirates (AE)'**
  String get countryAE;

  /// Country SA
  ///
  /// In en, this message translates to:
  /// **'Saudi Arabia (SA)'**
  String get countrySA;

  /// Country US
  ///
  /// In en, this message translates to:
  /// **'United States (US)'**
  String get countryUS;

  /// Country GB
  ///
  /// In en, this message translates to:
  /// **'United Kingdom (GB)'**
  String get countryGB;

  /// Currency AED
  ///
  /// In en, this message translates to:
  /// **'AED - UAE Dirham'**
  String get currencyAED;

  /// Currency SAR
  ///
  /// In en, this message translates to:
  /// **'SAR - Saudi Riyal'**
  String get currencySAR;

  /// Currency USD
  ///
  /// In en, this message translates to:
  /// **'USD - US Dollar'**
  String get currencyUSD;

  /// Currency EUR
  ///
  /// In en, this message translates to:
  /// **'EUR - Euro'**
  String get currencyEUR;

  /// Currency GBP
  ///
  /// In en, this message translates to:
  /// **'GBP - British Pound'**
  String get currencyGBP;

  /// January
  ///
  /// In en, this message translates to:
  /// **'January'**
  String get month1;

  /// February
  ///
  /// In en, this message translates to:
  /// **'February'**
  String get month2;

  /// March
  ///
  /// In en, this message translates to:
  /// **'March'**
  String get month3;

  /// April
  ///
  /// In en, this message translates to:
  /// **'April'**
  String get month4;

  /// May
  ///
  /// In en, this message translates to:
  /// **'May'**
  String get month5;

  /// June
  ///
  /// In en, this message translates to:
  /// **'June'**
  String get month6;

  /// July
  ///
  /// In en, this message translates to:
  /// **'July'**
  String get month7;

  /// August
  ///
  /// In en, this message translates to:
  /// **'August'**
  String get month8;

  /// September
  ///
  /// In en, this message translates to:
  /// **'September'**
  String get month9;

  /// October
  ///
  /// In en, this message translates to:
  /// **'October'**
  String get month10;

  /// November
  ///
  /// In en, this message translates to:
  /// **'November'**
  String get month11;

  /// December
  ///
  /// In en, this message translates to:
  /// **'December'**
  String get month12;

  /// Dashboard loading message
  ///
  /// In en, this message translates to:
  /// **'Consolidating enterprise metrics...'**
  String get consolidatingMetricsMsg;

  /// Dashboard error fallback message
  ///
  /// In en, this message translates to:
  /// **'Failed to load dashboard data.'**
  String get failedToLoadDashboardMsg;

  /// Empty state for monthly revenue vs expenses chart
  ///
  /// In en, this message translates to:
  /// **'No monthly financial data available.'**
  String get noMonthlyDataMsg;

  /// P&L period subtitle
  ///
  /// In en, this message translates to:
  /// **'For the period {from} to {to}'**
  String forThePeriodMsg(String from, String to);

  /// Generating report button label
  ///
  /// In en, this message translates to:
  /// **'Generating...'**
  String get generatingBtn;

  /// Report export error message
  ///
  /// In en, this message translates to:
  /// **'Export failed'**
  String get exportFailedMsg;

  /// Report export success message
  ///
  /// In en, this message translates to:
  /// **'Report exported successfully as {format}'**
  String reportExportedMsg(String format);

  /// Report load error fallback
  ///
  /// In en, this message translates to:
  /// **'Failed to load report data.'**
  String get failedToLoadReportMsg;

  /// Empty section message in P&L
  ///
  /// In en, this message translates to:
  /// **'No transactions in this period.'**
  String get noReportLinesMsg;

  /// VAT 201 Box # column header
  ///
  /// In en, this message translates to:
  /// **'Box #'**
  String get vatBoxNoHeader;

  /// VAT 201 Taxable Amount column header
  ///
  /// In en, this message translates to:
  /// **'Taxable Amount ({currency})'**
  String vatTaxableAmountHeader(String currency);

  /// VAT 201 Tax column header
  ///
  /// In en, this message translates to:
  /// **'Tax ({currency})'**
  String vatTaxHeader(String currency);

  /// VAT 201 Sales section header
  ///
  /// In en, this message translates to:
  /// **'VAT ON SALES AND ALL OTHER OUTPUTS'**
  String get vatOnSalesSection;

  /// VAT 201 Box 1a
  ///
  /// In en, this message translates to:
  /// **'Standard Rated Supplies (5%)'**
  String get vatStandardRatedSupplies;

  /// VAT 201 Box 2
  ///
  /// In en, this message translates to:
  /// **'Supplies subject to the reverse charge provisions'**
  String get vatReverseChargeSupplies;

  /// VAT 201 Box 3
  ///
  /// In en, this message translates to:
  /// **'Zero Rated Supplies (0%)'**
  String get vatZeroRatedSupplies;

  /// VAT 201 Box 4
  ///
  /// In en, this message translates to:
  /// **'Exempt Supplies'**
  String get vatExemptSupplies;

  /// VAT 201 Total Output VAT
  ///
  /// In en, this message translates to:
  /// **'Total Output Tax Due'**
  String get vatTotalOutputTaxDue;

  /// VAT 201 Expenses section header
  ///
  /// In en, this message translates to:
  /// **'VAT ON EXPENSES AND ALL OTHER INPUTS'**
  String get vatOnExpensesSection;

  /// VAT 201 Box 1g
  ///
  /// In en, this message translates to:
  /// **'Standard Rated Expenses (5%)'**
  String get vatStandardRatedExpenses;

  /// VAT 201 Total Input VAT
  ///
  /// In en, this message translates to:
  /// **'Total Recoverable Input Tax'**
  String get vatTotalRecoverableInputTax;

  /// VAT 201 Box 13 Net VAT
  ///
  /// In en, this message translates to:
  /// **'BOX 13: NET VAT PAYABLE / (RECOVERABLE)'**
  String get vatBox13NetVat;

  /// Filter period subtitle
  ///
  /// In en, this message translates to:
  /// **'Filter Period: {from} - {to}'**
  String filterPeriodLabel(String from, String to);

  /// Stock Valuation report title
  ///
  /// In en, this message translates to:
  /// **'Inventory Stock Valuation'**
  String get stockValuationTitle;

  /// SKU Code column header
  ///
  /// In en, this message translates to:
  /// **'SKU Code'**
  String get skuCodeCol;

  /// Item Name column header
  ///
  /// In en, this message translates to:
  /// **'Item Name'**
  String get itemNameCol;

  /// Qty On Hand column header
  ///
  /// In en, this message translates to:
  /// **'Qty On Hand'**
  String get qtyOnHandCol;

  /// Avg Cost column header
  ///
  /// In en, this message translates to:
  /// **'Avg Cost'**
  String get avgCostCol;

  /// Total Stock Valuation column header
  ///
  /// In en, this message translates to:
  /// **'Total Stock Valuation ({currency})'**
  String totalValuationCol(String currency);

  /// Grand total inventory valuation row
  ///
  /// In en, this message translates to:
  /// **'GRAND TOTAL INVENTORY VALUATION ({count} items)'**
  String grandTotalValuationLabel(int count);

  /// Stock valuation subtitle
  ///
  /// In en, this message translates to:
  /// **'Warehouse: {warehouse} | As of Date: {date}'**
  String warehouseAsOfSubtitle(String warehouse, String date);

  /// Short quantity label for mobile card
  ///
  /// In en, this message translates to:
  /// **'Qty'**
  String get qtyShortLabel;

  /// Stock Overview loading message
  ///
  /// In en, this message translates to:
  /// **'Loading inventory stock summary...'**
  String get loadingStockSummaryMsg;

  /// Stock Overview error message
  ///
  /// In en, this message translates to:
  /// **'Failed to load stock summary.'**
  String get failedToLoadStockMsg;

  /// Stock Ledger modal error message
  ///
  /// In en, this message translates to:
  /// **'Failed to load stock movements.'**
  String get failedToLoadMovementsMsg;

  /// All account types filter
  ///
  /// In en, this message translates to:
  /// **'All Types'**
  String get allTypes;

  /// Empty state for Chart of Accounts
  ///
  /// In en, this message translates to:
  /// **'No accounts found.'**
  String get noAccountsFound;

  /// Root level parent option in account modal
  ///
  /// In en, this message translates to:
  /// **'-- Root Level (Top-level group) --'**
  String get rootLevelOption;

  /// Saving state button label
  ///
  /// In en, this message translates to:
  /// **'Saving...'**
  String get savingAccount;

  /// Button to pick a CSV file
  ///
  /// In en, this message translates to:
  /// **'Choose CSV File'**
  String get pickCsvFile;

  /// Help text for COA CSV import
  ///
  /// In en, this message translates to:
  /// **'Upload or paste CSV with columns: Code, Name, AccountType, NormalBalance, SubType. Allowed types: ASSET, LIABILITY, EQUITY, INCOME, EXPENSE.'**
  String get importCoaHelpText;

  /// CSV row valid status
  ///
  /// In en, this message translates to:
  /// **'Valid'**
  String get validStatus;

  /// CSV row invalid status
  ///
  /// In en, this message translates to:
  /// **'Invalid'**
  String get invalidStatus;

  /// CSV row imported status
  ///
  /// In en, this message translates to:
  /// **'Imported'**
  String get importedStatus;

  /// CSV row failed status
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get failedStatus;

  /// CSV row ready note
  ///
  /// In en, this message translates to:
  /// **'Ready for import'**
  String get readyForImport;

  /// Asset account type label
  ///
  /// In en, this message translates to:
  /// **'Asset'**
  String get accountTypeAsset;

  /// Liability account type label
  ///
  /// In en, this message translates to:
  /// **'Liability'**
  String get accountTypeLiability;

  /// Equity account type label
  ///
  /// In en, this message translates to:
  /// **'Equity'**
  String get accountTypeEquity;

  /// Income account type label
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get accountTypeIncome;

  /// Expense account type label
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get accountTypeExpense;

  /// Customer street name label
  ///
  /// In en, this message translates to:
  /// **'Street Name'**
  String get streetNameLabel;

  /// Customer building number label
  ///
  /// In en, this message translates to:
  /// **'Building No.'**
  String get buildingNumberLabel;

  /// Customer district label
  ///
  /// In en, this message translates to:
  /// **'District'**
  String get districtLabel;

  /// Customer postal code label
  ///
  /// In en, this message translates to:
  /// **'Postal Code'**
  String get postalCodeLabel;

  /// Submit invoice to ZATCA button label
  ///
  /// In en, this message translates to:
  /// **'Submit to ZATCA'**
  String get submitToZatcaLabel;

  /// Download ZATCA XML button label
  ///
  /// In en, this message translates to:
  /// **'ZATCA XML'**
  String get downloadZatcaXmlLabel;

  /// ZATCA status column/badge label
  ///
  /// In en, this message translates to:
  /// **'ZATCA'**
  String get zatcaStatusLabel;

  /// Saudi National Address section header
  ///
  /// In en, this message translates to:
  /// **'Saudi National Address & CR (ZATCA Phase 2)'**
  String get saudiNationalAddressTitle;

  /// Commercial Registration number label
  ///
  /// In en, this message translates to:
  /// **'CR Number'**
  String get crNumberLabel;

  /// ZATCA Phase 2 card title
  ///
  /// In en, this message translates to:
  /// **'ZATCA E-Invoicing (Fatoora Phase 2)'**
  String get zatcaPhase2Title;

  /// ZATCA portal OTP input label
  ///
  /// In en, this message translates to:
  /// **'ZATCA Portal OTP'**
  String get zatcaPortalOtpLabel;

  /// Onboard with ZATCA button label
  ///
  /// In en, this message translates to:
  /// **'Onboard with ZATCA'**
  String get onboardWithZatcaLabel;

  /// Renew ZATCA Production CSID button label
  ///
  /// In en, this message translates to:
  /// **'Renew Production CSID'**
  String get renewProductionCsidLabel;

  /// ZATCA environment label
  ///
  /// In en, this message translates to:
  /// **'Environment'**
  String get zatcaEnvironmentLabel;

  /// ZATCA ICV counter label
  ///
  /// In en, this message translates to:
  /// **'ICV Counter'**
  String get icvCounterLabel;

  /// Login screen feature highlight 1
  ///
  /// In en, this message translates to:
  /// **'UAE FTA VAT Compliant Tax Invoicing'**
  String get loginFeatureVatInvoicing;

  /// Login screen feature highlight 2
  ///
  /// In en, this message translates to:
  /// **'Automated Multi-Bank Statement Reconciliation'**
  String get loginFeatureBankRecon;

  /// Login screen feature highlight 3
  ///
  /// In en, this message translates to:
  /// **'Real-Time Double-Entry General Ledger & P&L'**
  String get loginFeatureGeneralLedger;

  /// Zero percent tax rate dropdown option
  ///
  /// In en, this message translates to:
  /// **'None / 0%'**
  String get noneZeroPct;

  /// Tax Invoice PDF preview heading
  ///
  /// In en, this message translates to:
  /// **'TAX INVOICE'**
  String get taxInvoiceHeading;

  /// Credit Note PDF preview heading
  ///
  /// In en, this message translates to:
  /// **'CREDIT NOTE'**
  String get creditNoteHeading;

  /// Default invoice footer notes
  ///
  /// In en, this message translates to:
  /// **'Thank you for your business. Payment is due within agreed terms.'**
  String get invoiceDefaultNotes;

  /// Generic address field label
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get addressLabel;

  /// Toast after importing bank statement lines
  ///
  /// In en, this message translates to:
  /// **'Imported {count} bank statement line(s)'**
  String importedStatementLinesMsg(int count);

  /// Bank service charges GL account option
  ///
  /// In en, this message translates to:
  /// **'6150 - Bank Service Charges & Fees'**
  String get bankChargesAccountLabel;

  /// Interest expense GL account option
  ///
  /// In en, this message translates to:
  /// **'6160 - Interest Expense'**
  String get interestExpenseAccountLabel;

  /// Foreign exchange loss GL account option
  ///
  /// In en, this message translates to:
  /// **'6170 - Foreign Exchange Loss'**
  String get fxLossAccountLabel;

  /// General admin expenses GL account option
  ///
  /// In en, this message translates to:
  /// **'5210 - General Admin Expenses'**
  String get adminExpensesAccountLabel;

  /// Opportunity number table column header
  ///
  /// In en, this message translates to:
  /// **'Opp #'**
  String get oppNoCol;

  /// Billing currency label in convert customer dialog
  ///
  /// In en, this message translates to:
  /// **'Billing Currency'**
  String get billingCurrencyLabel;

  /// CSV import imported row count
  ///
  /// In en, this message translates to:
  /// **'{count} imported'**
  String importedCountLabel(int count);

  /// CSV import skipped row count
  ///
  /// In en, this message translates to:
  /// **'{count} skipped'**
  String skippedCountLabel(int count);

  /// Hint text for expense rejection reason
  ///
  /// In en, this message translates to:
  /// **'e.g. Missing valid tax invoice, per diem exceeded, out of policy...'**
  String get rejectionReasonHint;

  /// Expense claim total label
  ///
  /// In en, this message translates to:
  /// **'Claim Total'**
  String get claimTotalLabel;

  /// Approval comment prefix
  ///
  /// In en, this message translates to:
  /// **'Comment'**
  String get commentLabel;

  /// Maximum limit prefix
  ///
  /// In en, this message translates to:
  /// **'Max'**
  String get maxLabel;

  /// Non-billable dropdown option
  ///
  /// In en, this message translates to:
  /// **'Non-billable'**
  String get nonBillableLabel;

  /// Billable checkbox/toggle label
  ///
  /// In en, this message translates to:
  /// **'Billable'**
  String get billableLabel;

  /// No tax dropdown option
  ///
  /// In en, this message translates to:
  /// **'No Tax'**
  String get noTaxLabel;

  /// Line item prefix
  ///
  /// In en, this message translates to:
  /// **'Line'**
  String get lineLabel;

  /// Toast after barcode scan adds item
  ///
  /// In en, this message translates to:
  /// **'Scanned & added: {item}'**
  String scannedAndAddedMsg(String item);

  /// Toast after loading items for physical count
  ///
  /// In en, this message translates to:
  /// **'Loaded all {count} items from {warehouse} for physical count.'**
  String loadedItemsForCountMsg(int count, String warehouse);

  /// Error toast saving stock adjustment
  ///
  /// In en, this message translates to:
  /// **'Error saving adjustment: {error}'**
  String errorSavingAdjustmentMsg(String error);

  /// Error toast saving stock transfer
  ///
  /// In en, this message translates to:
  /// **'Error saving transfer: {error}'**
  String errorSavingTransferMsg(String error);

  /// GL preview account label
  ///
  /// In en, this message translates to:
  /// **'5150 Inventory Adjustments'**
  String get inventoryAdjustmentsAccountLabel;

  /// GL preview account label
  ///
  /// In en, this message translates to:
  /// **'1300 Inventory'**
  String get inventoryAssetAccountLabel;

  /// ZATCA production onboarded badge
  ///
  /// In en, this message translates to:
  /// **'PRODUCTION'**
  String get zatcaProductionBadge;

  /// ZATCA compliance stage badge
  ///
  /// In en, this message translates to:
  /// **'COMPLIANCE'**
  String get zatcaComplianceBadge;

  /// ZATCA onboarding success message
  ///
  /// In en, this message translates to:
  /// **'Successfully onboarded with ZATCA ({env}).'**
  String zatcaOnboardSuccessMsg(String env);

  /// ZATCA onboarding failure fallback message
  ///
  /// In en, this message translates to:
  /// **'ZATCA onboarding failed. Verify OTP and company TRN/address.'**
  String get zatcaOnboardFailedMsg;

  /// ZATCA CSID renewal success message
  ///
  /// In en, this message translates to:
  /// **'Production CSID renewed successfully without resetting ICV/PIH.'**
  String get zatcaRenewSuccessMsg;

  /// ZATCA CSID renewal failure fallback message
  ///
  /// In en, this message translates to:
  /// **'ZATCA CSID renewal failed. Verify OTP.'**
  String get zatcaRenewFailedMsg;

  /// Dialog title for rejecting a quotation
  ///
  /// In en, this message translates to:
  /// **'Reject Quotation'**
  String get rejectQuotationConfirmTitle;

  /// Confirmation message for rejecting quotation
  ///
  /// In en, this message translates to:
  /// **'Reject this quotation? Any reserved stock will be released.'**
  String get rejectQuotationConfirmBody;

  /// Success toast after rejecting quotation
  ///
  /// In en, this message translates to:
  /// **'Quotation rejected and any reserved stock released.'**
  String get quotationRejectedSuccess;

  /// Quick button to copy quotation date
  ///
  /// In en, this message translates to:
  /// **'Use quotation date'**
  String get useQuotationDateLabel;

  /// Quick button to set today's date
  ///
  /// In en, this message translates to:
  /// **'Use today'**
  String get useTodayLabel;

  /// Helper hint for optional due date
  ///
  /// In en, this message translates to:
  /// **'Leave blank to use customer payment terms'**
  String get leaveBlankTermsHint;

  /// Optional invoice notes label
  ///
  /// In en, this message translates to:
  /// **'Notes / Payment Terms (Optional)'**
  String get notesPaymentTermsLabel;

  /// Placeholder for invoice notes
  ///
  /// In en, this message translates to:
  /// **'Add invoice notes or payment terms...'**
  String get addInvoiceNotesHint;

  /// Confirm convert quotation to draft invoice button
  ///
  /// In en, this message translates to:
  /// **'Create Draft Invoice'**
  String get createDraftInvoiceLabel;

  /// Default note prefix when converting quotation
  ///
  /// In en, this message translates to:
  /// **'Converted from Quotation'**
  String get convertedFromQuotationPrefix;

  /// Retry ZATCA submission menu action
  ///
  /// In en, this message translates to:
  /// **'Retry ZATCA'**
  String get retryZatcaLabel;

  /// Delivery Notes page & sidebar title
  ///
  /// In en, this message translates to:
  /// **'Delivery Notes'**
  String get deliveryNotesTitle;

  /// Single Delivery Note title
  ///
  /// In en, this message translates to:
  /// **'Delivery Note'**
  String get deliveryNoteTitle;

  /// Delivery Notes list subtitle
  ///
  /// In en, this message translates to:
  /// **'Track warehouse dispatches created from accepted quotations before invoicing'**
  String get deliveryNotesSubtitle;

  /// Create delivery note from quotation button
  ///
  /// In en, this message translates to:
  /// **'From Quotation'**
  String get fromQuotationBtn;

  /// Search delivery note placeholder
  ///
  /// In en, this message translates to:
  /// **'Search Delivery #...'**
  String get searchDeliveryHint;

  /// Delivery number column header
  ///
  /// In en, this message translates to:
  /// **'Delivery #'**
  String get deliveryNoCol;

  /// Dispatched delivery note status
  ///
  /// In en, this message translates to:
  /// **'DISPATCHED'**
  String get statusDispatched;

  /// Invoiced delivery note status
  ///
  /// In en, this message translates to:
  /// **'INVOICED'**
  String get statusInvoiced;

  /// Stock ready badge on draft delivery note
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get readyBadge;

  /// Stock shortage badge on draft delivery note
  ///
  /// In en, this message translates to:
  /// **'Shortage'**
  String get shortageBadge;

  /// Backorder tag on delivery note
  ///
  /// In en, this message translates to:
  /// **'Backorder'**
  String get backorderBadge;

  /// Empty state for delivery notes list
  ///
  /// In en, this message translates to:
  /// **'No delivery notes found. Accept a quotation and tap Create Delivery Note.'**
  String get noDeliveryNotesMsg;

  /// Back button to all delivery notes
  ///
  /// In en, this message translates to:
  /// **'All Delivery Notes'**
  String get allDeliveryNotesLabel;

  /// Dispatch stock button label
  ///
  /// In en, this message translates to:
  /// **'Dispatch Stock'**
  String get dispatchStockLabel;

  /// Split dispatch and create backorder button
  ///
  /// In en, this message translates to:
  /// **'Dispatch Available & Create Backorder'**
  String get dispatchAvailableBackorderLabel;

  /// Banner shown on a backorder delivery note
  ///
  /// In en, this message translates to:
  /// **'This is a Backorder Delivery Note created for pending items from Delivery Note #{parentId}.'**
  String backorderBannerMsg(int parentId);

  /// Link to original delivery note
  ///
  /// In en, this message translates to:
  /// **'View Original DN'**
  String get viewOriginalDnLabel;

  /// Warning banner title when warehouse stock is low
  ///
  /// In en, this message translates to:
  /// **'Insufficient stock in selected warehouse'**
  String get insufficientStockTitle;

  /// Hint when partial stock can be dispatched
  ///
  /// In en, this message translates to:
  /// **'You can dispatch the available quantities now and automatically create a DRAFT Backorder for the remaining items.'**
  String get insufficientStockSplitHint;

  /// Hint when no stock is available yet
  ///
  /// In en, this message translates to:
  /// **'Keep this Delivery Note in DRAFT until stock arrives (Purchase Bill, Transfer, or Adjustment). It will show Ready once stocked.'**
  String get insufficientStockDraftHint;

  /// Banner shown after delivery note is invoiced
  ///
  /// In en, this message translates to:
  /// **'Converted to Sales Invoice {invoiceNo} (stock & COGS already posted by this Delivery Note).'**
  String convertedToInvoiceBanner(String invoiceNo);

  /// Delivery date input label
  ///
  /// In en, this message translates to:
  /// **'Delivery Date'**
  String get deliveryDateLabel;

  /// Driver name input label
  ///
  /// In en, this message translates to:
  /// **'Driver Name'**
  String get driverNameLabel;

  /// Driver name placeholder
  ///
  /// In en, this message translates to:
  /// **'Driver full name'**
  String get driverNameHint;

  /// Vehicle number input label
  ///
  /// In en, this message translates to:
  /// **'Vehicle #'**
  String get vehicleNoLabel;

  /// Vehicle number placeholder
  ///
  /// In en, this message translates to:
  /// **'Plate / Vehicle #'**
  String get vehicleNoHint;

  /// Shipping address input label
  ///
  /// In en, this message translates to:
  /// **'Shipping Address'**
  String get shippingAddressLabel;

  /// Shipping address placeholder
  ///
  /// In en, this message translates to:
  /// **'Delivery destination'**
  String get shippingAddressHint;

  /// Delivery notes placeholder
  ///
  /// In en, this message translates to:
  /// **'Delivery instructions or remarks'**
  String get deliveryNotesHint;

  /// Dispatched items section title
  ///
  /// In en, this message translates to:
  /// **'Dispatched Items'**
  String get dispatchedItemsTitle;

  /// Warehouse stock column header
  ///
  /// In en, this message translates to:
  /// **'Warehouse Stock'**
  String get warehouseStockCol;

  /// Quoted quantity column header
  ///
  /// In en, this message translates to:
  /// **'Quoted'**
  String get quotedCol;

  /// Shortage amount label
  ///
  /// In en, this message translates to:
  /// **'Short by {qty}'**
  String shortByLabel(String qty);

  /// Confirmation message before dispatching delivery note
  ///
  /// In en, this message translates to:
  /// **'Dispatch this Delivery Note? Stock will be deducted from the selected warehouse and COGS posted.'**
  String get dispatchConfirmBody;

  /// Confirmation message before split dispatch
  ///
  /// In en, this message translates to:
  /// **'Dispatch available stock now and create a DRAFT Backorder Delivery Note for the remaining items?'**
  String get dispatchBackorderConfirmBody;

  /// Confirmation message before voiding delivery note
  ///
  /// In en, this message translates to:
  /// **'Void this Delivery Note?'**
  String get voidDnConfirmBody;

  /// Success toast after saving delivery note
  ///
  /// In en, this message translates to:
  /// **'Delivery note saved'**
  String get dnSavedMsg;

  /// Success toast after dispatching delivery note
  ///
  /// In en, this message translates to:
  /// **'Delivery Note {dnNo} dispatched!'**
  String dnDispatchedMsg(String dnNo);

  /// Success toast after voiding delivery note
  ///
  /// In en, this message translates to:
  /// **'Delivery note voided'**
  String get dnVoidedMsg;

  /// Quick button to use dispatch date
  ///
  /// In en, this message translates to:
  /// **'Use dispatch date'**
  String get useDispatchDateLabel;

  /// Dispatched date prefix
  ///
  /// In en, this message translates to:
  /// **'Dispatched'**
  String get dispatchedPrefix;

  /// Action label to create delivery note from quotation
  ///
  /// In en, this message translates to:
  /// **'Create Delivery Note'**
  String get createDeliveryNoteTitle;

  /// Success toast after creating delivery note from quotation
  ///
  /// In en, this message translates to:
  /// **'Delivery Note {dnNo} ready!'**
  String dnReadyMsg(String dnNo);

  /// Reserved stock quantity column header
  ///
  /// In en, this message translates to:
  /// **'Reserved'**
  String get reservedQtyCol;

  /// Available stock quantity column header
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get availableQtyCol;

  /// Item Categories tab label in Master Setup
  ///
  /// In en, this message translates to:
  /// **'Item Categories'**
  String get tabItemCategoriesLabel;

  /// Item categories section title
  ///
  /// In en, this message translates to:
  /// **'Stock Item Categories'**
  String get stockItemCategoriesTitle;

  /// Add Item Category button and sheet title
  ///
  /// In en, this message translates to:
  /// **'Add Item Category'**
  String get addItemCategoryLabel;

  /// Edit Item Category sheet title
  ///
  /// In en, this message translates to:
  /// **'Edit Item Category'**
  String get editItemCategoryLabel;

  /// Parent category dropdown label
  ///
  /// In en, this message translates to:
  /// **'Parent Category (Optional)'**
  String get parentCategoryLabel;

  /// Top-level category option
  ///
  /// In en, this message translates to:
  /// **'None (Top-level category)'**
  String get noneTopLevelCategory;

  /// Default income GL account dropdown label
  ///
  /// In en, this message translates to:
  /// **'Default Income Account (Optional)'**
  String get incomeGlAccountLabel;

  /// Default inventory GL account dropdown label
  ///
  /// In en, this message translates to:
  /// **'Default Inventory Account (Optional)'**
  String get inventoryGlAccountLabel;

  /// Default COGS GL account dropdown label
  ///
  /// In en, this message translates to:
  /// **'Default COGS Account (Optional)'**
  String get cogsGlAccountLabel;

  /// Empty state for item categories
  ///
  /// In en, this message translates to:
  /// **'No item categories configured yet.'**
  String get noItemCategoriesMsg;

  /// Confirmation message before deleting an item category
  ///
  /// In en, this message translates to:
  /// **'Delete item category \"{name}\"?'**
  String deleteItemCategoryConfirm(String name);

  /// Total audit log entries subtitle
  ///
  /// In en, this message translates to:
  /// **'{count} entries recorded'**
  String auditEntriesRecorded(int count);

  /// All actions filter option in audit log
  ///
  /// In en, this message translates to:
  /// **'All Actions'**
  String get allActionsLabel;

  /// Failed audit action banner title
  ///
  /// In en, this message translates to:
  /// **'Action Blocked • HTTP {status} • {errorCode}'**
  String auditActionBlockedTitle(String status, String errorCode);

  /// Toggle label to show only changed fields in audit diff
  ///
  /// In en, this message translates to:
  /// **'Show changed fields only ({changed} of {total})'**
  String auditShowChangedOnly(int changed, int total);

  /// Field column in audit diff
  ///
  /// In en, this message translates to:
  /// **'Field'**
  String get auditFieldCol;

  /// Previous value column in audit diff
  ///
  /// In en, this message translates to:
  /// **'Previous Value'**
  String get auditPreviousValueCol;

  /// New value column in audit diff
  ///
  /// In en, this message translates to:
  /// **'New Value'**
  String get auditNewValueCol;

  /// Audit summary fallback when no changed fields
  ///
  /// In en, this message translates to:
  /// **'{count} field(s) recorded'**
  String auditFieldsRecorded(int count);

  /// Suffix shown when a field value was removed in audit summary
  ///
  /// In en, this message translates to:
  /// **'(removed)'**
  String get auditRemovedSuffix;

  /// Arabic item name field label
  ///
  /// In en, this message translates to:
  /// **'Arabic Name (الاسم بالعربية)'**
  String get arabicNameLabel;

  /// Arabic item name placeholder
  ///
  /// In en, this message translates to:
  /// **'مثال: لابتوب ديل'**
  String get arabicNameHint;

  /// Validation error when Arabic Name is empty
  ///
  /// In en, this message translates to:
  /// **'Arabic Name is required'**
  String get arabicNameRequiredMsg;

  /// Validation error when Arabic Name is too short
  ///
  /// In en, this message translates to:
  /// **'Arabic Name must be at least 2 characters'**
  String get arabicNameMinLengthMsg;

  /// Refund button label for open credit notes
  ///
  /// In en, this message translates to:
  /// **'Refund'**
  String get refundLabel;

  /// Refund credit note modal title
  ///
  /// In en, this message translates to:
  /// **'Refund Credit Note'**
  String get refundCreditNoteTitle;

  /// Refund date field label
  ///
  /// In en, this message translates to:
  /// **'Refund Date'**
  String get refundDateLabel;

  /// Refund amount field label
  ///
  /// In en, this message translates to:
  /// **'Refund Amount'**
  String get refundAmountLabel;

  /// Success message after recording credit note refund
  ///
  /// In en, this message translates to:
  /// **'Refund of {amount} {currency} recorded for {invoiceNo}.'**
  String refundRecordedMsg(String amount, String currency, String invoiceNo);

  /// Stock transfers history section title
  ///
  /// In en, this message translates to:
  /// **'Stock Transfers (Drafts & History)'**
  String get stockTransfersHistoryTitle;

  /// Transfer number column header
  ///
  /// In en, this message translates to:
  /// **'TRANSFER #'**
  String get transferNoCol;

  /// Dispatch transfer button label
  ///
  /// In en, this message translates to:
  /// **'Dispatch'**
  String get dispatchBtnLabel;

  /// Receive transfer button label
  ///
  /// In en, this message translates to:
  /// **'Receive'**
  String get receiveBtnLabel;

  /// Toast after dispatching existing transfer
  ///
  /// In en, this message translates to:
  /// **'Transfer {transferNo} dispatched (IN_TRANSIT).'**
  String transferDispatchedToast(String transferNo);

  /// Toast after receiving in-transit transfer
  ///
  /// In en, this message translates to:
  /// **'Transfer {transferNo} received at destination.'**
  String transferReceivedToast(String transferNo);

  /// Transfer modal title prefix
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get transferTitlePrefix;

  /// Warning when bulk approving with no submitted items
  ///
  /// In en, this message translates to:
  /// **'No SUBMITTED expenses selected for approval.'**
  String get noSubmittedForApprovalMsg;

  /// Success message after bulk approving expenses
  ///
  /// In en, this message translates to:
  /// **'{count} expense(s) approved.'**
  String expensesApprovedCountMsg(int count);

  /// Prompt in reject expense modal
  ///
  /// In en, this message translates to:
  /// **'Please provide a reason for rejecting {count} expense claim(s). The employee will be notified to revise or cancel the claim.'**
  String rejectClaimsPromptMsg(int count);

  /// Success message after rejecting expenses
  ///
  /// In en, this message translates to:
  /// **'{count} expense(s) rejected.'**
  String expensesRejectedCountMsg(int count);

  /// Warning when reimbursing with no eligible claims
  ///
  /// In en, this message translates to:
  /// **'No approved employee claims selected for reimbursement.'**
  String get noApprovedForReimburseMsg;

  /// Prompt in reimburse expense modal
  ///
  /// In en, this message translates to:
  /// **'You are processing reimbursement for {count} approved claim(s). A payment journal entry will be generated to clear the employee payable balance.'**
  String reimburseClaimsPromptMsg(int count);

  /// Success message after batch reimbursement
  ///
  /// In en, this message translates to:
  /// **'Reimbursed {count} claims (Total: {total})'**
  String reimbursedClaimsTotalMsg(int count, String total);

  /// Error toast when reimbursement fails
  ///
  /// In en, this message translates to:
  /// **'Failed to process reimbursement.'**
  String get failedReimbursementMsg;

  /// Fallback payee label for company expenses
  ///
  /// In en, this message translates to:
  /// **'Company Expense'**
  String get companyExpenseFallback;

  /// Warning when bulk rejecting with no submitted items
  ///
  /// In en, this message translates to:
  /// **'No SUBMITTED expenses selected for rejection.'**
  String get noSubmittedForRejectionMsg;

  /// Prefix before bank account name on expense row
  ///
  /// In en, this message translates to:
  /// **'Paid from'**
  String get paidFromPrefix;

  /// Expense claim detail modal title prefix
  ///
  /// In en, this message translates to:
  /// **'Expense Claim'**
  String get expenseClaimPrefix;

  /// Company paid label in expense detail modal
  ///
  /// In en, this message translates to:
  /// **'🏢 Company Paid'**
  String get companyPaidLabel;

  /// Employee reimbursable label in expense detail modal
  ///
  /// In en, this message translates to:
  /// **'👤 Employee Reimbursable'**
  String get employeeReimbursableLabel;

  /// Payee or account label in expense detail modal
  ///
  /// In en, this message translates to:
  /// **'Payee / Account'**
  String get payeeAccountLabel;

  /// Journal Entry metadata label in expense detail modal
  ///
  /// In en, this message translates to:
  /// **'Journal Entry'**
  String get journalEntryTitleLabel;

  /// Pending approval fallback value
  ///
  /// In en, this message translates to:
  /// **'Pending Approval'**
  String get pendingApprovalLabel;

  /// Policy warning when receipt attachment is missing
  ///
  /// In en, this message translates to:
  /// **'⚠️ Missing Receipt: This claim contains expense categories that require a receipt attachment according to corporate policy.'**
  String get missingReceiptPolicyWarning;

  /// Prefix before rejection reason
  ///
  /// In en, this message translates to:
  /// **'✕ Rejection Reason'**
  String get rejectionReasonPrefix;

  /// Expense items section heading in detail modal
  ///
  /// In en, this message translates to:
  /// **'Expense Items'**
  String get expenseItemsTitle;

  /// Billable line tag in expense detail modal
  ///
  /// In en, this message translates to:
  /// **'Billable'**
  String get billableTag;

  /// Net + VAT breakdown under line total
  ///
  /// In en, this message translates to:
  /// **'Net {net} + VAT {vat}'**
  String netVatBreakdown(String net, String vat);

  /// Empty state when no receipts are attached
  ///
  /// In en, this message translates to:
  /// **'No receipts attached to this claim.'**
  String get noReceiptsAttachedMsg;

  /// Company Arabic legal name field label
  ///
  /// In en, this message translates to:
  /// **'Legal Name (Arabic)'**
  String get legalNameArLabel;

  /// Company Arabic legal name placeholder
  ///
  /// In en, this message translates to:
  /// **'الاسم القانوني للشركة'**
  String get legalNameArHint;

  /// Company Arabic registered address field label
  ///
  /// In en, this message translates to:
  /// **'Registered Address (Arabic)'**
  String get registeredAddressArLabel;

  /// Company Arabic registered address placeholder
  ///
  /// In en, this message translates to:
  /// **'الرياض، حي العليا، طريق الملك فهد'**
  String get registeredAddressArHint;

  /// Profit & Loss report title
  ///
  /// In en, this message translates to:
  /// **'Statement of Profit or Loss'**
  String get statementOfProfitOrLossTitle;

  /// Operating revenue section header in P&L
  ///
  /// In en, this message translates to:
  /// **'OPERATING REVENUE'**
  String get operatingRevenueSection;

  /// Total Revenue row in P&L
  ///
  /// In en, this message translates to:
  /// **'Total Revenue'**
  String get totalRevenueRow;

  /// Cost of goods sold section header in P&L
  ///
  /// In en, this message translates to:
  /// **'COST OF GOODS SOLD'**
  String get cogsSection;

  /// Total COGS row in P&L
  ///
  /// In en, this message translates to:
  /// **'Total Cost of Goods Sold'**
  String get totalCogsRow;

  /// Gross Profit row in P&L
  ///
  /// In en, this message translates to:
  /// **'Gross Profit'**
  String get grossProfitRow;

  /// Operating expenses section header in P&L
  ///
  /// In en, this message translates to:
  /// **'OPERATING EXPENSES'**
  String get operatingExpensesSection;

  /// Total Operating Expenses row in P&L
  ///
  /// In en, this message translates to:
  /// **'Total Operating Expenses'**
  String get totalOperatingExpensesRow;

  /// Net Profit / (Loss) row in P&L
  ///
  /// In en, this message translates to:
  /// **'Net Profit / (Loss)'**
  String get netProfitLossRow;

  /// Current period column header in financial statements
  ///
  /// In en, this message translates to:
  /// **'Current Period ({currency})'**
  String currentPeriodCol(String currency);

  /// Prior period column header in financial statements
  ///
  /// In en, this message translates to:
  /// **'Prior Period ({currency})'**
  String priorPeriodCol(String currency);

  /// Percentage variance column header in comparative reports
  ///
  /// In en, this message translates to:
  /// **'Change %'**
  String get changePctCol;

  /// Balance Sheet report title
  ///
  /// In en, this message translates to:
  /// **'Statement of Financial Position (Balance Sheet)'**
  String get balanceSheetTitle;

  /// Balance Sheet subtitle showing as-of date and currency
  ///
  /// In en, this message translates to:
  /// **'As of Date: {date} ({currency})'**
  String asOfDateCurrencySubtitle(String date, String currency);

  /// Account column header in Balance Sheet
  ///
  /// In en, this message translates to:
  /// **'Classification & Account'**
  String get classificationAccountCol;

  /// Balance column header in Balance Sheet
  ///
  /// In en, this message translates to:
  /// **'Balance ({currency})'**
  String balanceCurrencyCol(String currency);

  /// Balanced status banner in Balance Sheet
  ///
  /// In en, this message translates to:
  /// **'✓ Statement of Financial Position is balanced (Assets = Liabilities + Equity)'**
  String get bsBalancedBanner;

  /// Out-of-balance warning banner in Balance Sheet
  ///
  /// In en, this message translates to:
  /// **'⚠ Imbalance detected in Balance Sheet'**
  String get bsImbalancedBanner;

  /// Current Assets section in Balance Sheet
  ///
  /// In en, this message translates to:
  /// **'Current Assets'**
  String get currentAssetsSection;

  /// Total Current Assets row in Balance Sheet
  ///
  /// In en, this message translates to:
  /// **'Total Current Assets'**
  String get totalCurrentAssetsRow;

  /// Non-Current Assets section in Balance Sheet
  ///
  /// In en, this message translates to:
  /// **'Non-Current Assets'**
  String get nonCurrentAssetsSection;

  /// Total Non-Current Assets row in Balance Sheet
  ///
  /// In en, this message translates to:
  /// **'Total Non-Current Assets'**
  String get totalNonCurrentAssetsRow;

  /// Total Assets row in Balance Sheet
  ///
  /// In en, this message translates to:
  /// **'Total Assets'**
  String get totalAssetsRow;

  /// Current Liabilities section in Balance Sheet
  ///
  /// In en, this message translates to:
  /// **'Current Liabilities'**
  String get currentLiabilitiesSection;

  /// Total Current Liabilities row in Balance Sheet
  ///
  /// In en, this message translates to:
  /// **'Total Current Liabilities'**
  String get totalCurrentLiabilitiesRow;

  /// Non-Current Liabilities section in Balance Sheet
  ///
  /// In en, this message translates to:
  /// **'Non-Current Liabilities'**
  String get nonCurrentLiabilitiesSection;

  /// Total Non-Current Liabilities row in Balance Sheet
  ///
  /// In en, this message translates to:
  /// **'Total Non-Current Liabilities'**
  String get totalNonCurrentLiabilitiesRow;

  /// Equity & Reserves section in Balance Sheet
  ///
  /// In en, this message translates to:
  /// **'EQUITY & RESERVES'**
  String get equityReservesSection;

  /// Retained Earnings row in Balance Sheet
  ///
  /// In en, this message translates to:
  /// **'Retained Earnings'**
  String get retainedEarningsRow;

  /// Net Income Year-To-Date row in Balance Sheet
  ///
  /// In en, this message translates to:
  /// **'Net Income Year-To-Date'**
  String get netIncomeYtdRow;

  /// Total Equity row in Balance Sheet
  ///
  /// In en, this message translates to:
  /// **'Total Equity'**
  String get totalEquityRow;

  /// Total Liabilities & Equity row in Balance Sheet
  ///
  /// In en, this message translates to:
  /// **'Total Liabilities & Equity'**
  String get totalLiabilitiesEquityRow;

  /// Box prefix before VAT 201 box code (e.g. Box 1a)
  ///
  /// In en, this message translates to:
  /// **'Box'**
  String get vatBoxPrefix;

  /// Issue Debit Note / Purchase Return button on Vendor Bill
  ///
  /// In en, this message translates to:
  /// **'Return / DN'**
  String get returnDnBtn;

  /// Draft Bills KPI subtext
  ///
  /// In en, this message translates to:
  /// **'Awaiting approval'**
  String get awaitingApprovalSub;

  /// Unpaid Payables KPI subtext
  ///
  /// In en, this message translates to:
  /// **'Open vendor balances'**
  String get openVendorBalancesSub;

  /// Overdue Bills KPI subtext
  ///
  /// In en, this message translates to:
  /// **'Past due payment terms'**
  String get pastDueTermsSub;

  /// Paid This Month KPI subtext
  ///
  /// In en, this message translates to:
  /// **'Monthly disbursements'**
  String get monthlyDisbursementsSub;

  /// Refund Debit Note modal title
  ///
  /// In en, this message translates to:
  /// **'Refund Debit Note'**
  String get refundDebitNoteTitle;

  /// Status message shown while invoice PDF is downloading
  ///
  /// In en, this message translates to:
  /// **'Downloading PDF...'**
  String get downloadingPdfStatus;

  /// In-modal banner message after PDF download completes
  ///
  /// In en, this message translates to:
  /// **'Downloaded {fileName}'**
  String pdfSavedBanner(String fileName);

  /// Button label to open a downloaded file
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get openFileBtn;

  /// Error message shown inside modal when PDF download fails
  ///
  /// In en, this message translates to:
  /// **'Failed to download PDF: {error}'**
  String pdfDownloadFailedMsg(String error);

  /// Document type INVOICE badge label
  ///
  /// In en, this message translates to:
  /// **'Invoice'**
  String get invoiceTypeLabel;

  /// Document type DEBIT_NOTE badge label
  ///
  /// In en, this message translates to:
  /// **'Debit Note'**
  String get debitNoteTypeLabel;

  /// ZATCA status NOT_SUBMITTED
  ///
  /// In en, this message translates to:
  /// **'Not Submitted'**
  String get zatcaStatusNotSubmitted;

  /// ZATCA status CLEARED
  ///
  /// In en, this message translates to:
  /// **'Cleared'**
  String get zatcaStatusCleared;

  /// ZATCA status REPORTED
  ///
  /// In en, this message translates to:
  /// **'Reported'**
  String get zatcaStatusReported;

  /// ZATCA status WARNING
  ///
  /// In en, this message translates to:
  /// **'Warning'**
  String get zatcaStatusWarning;

  /// ZATCA status detail dialog fallback
  ///
  /// In en, this message translates to:
  /// **'ZATCA status: {status}'**
  String zatcaStatusDetail(String status);

  /// SnackBar message when ZATCA rejects an invoice
  ///
  /// In en, this message translates to:
  /// **'ZATCA rejected {invoiceNo}.'**
  String zatcaRejectedMsg(String invoiceNo);

  /// SnackBar message after ZATCA submission
  ///
  /// In en, this message translates to:
  /// **'ZATCA {status}: {invoiceNo}'**
  String zatcaSubmittedMsg(String status, String invoiceNo);

  /// ZATCA standard B2B invoice type chip
  ///
  /// In en, this message translates to:
  /// **'B2B'**
  String get zatcaB2bLabel;

  /// ZATCA simplified B2C invoice type chip
  ///
  /// In en, this message translates to:
  /// **'B2C'**
  String get zatcaB2cLabel;

  /// Date filter input placeholder
  ///
  /// In en, this message translates to:
  /// **'dd-mm-yyyy'**
  String get dateFilterPlaceholder;

  /// ZATCA invoice type dropdown label
  ///
  /// In en, this message translates to:
  /// **'Invoice Type (ZATCA)'**
  String get zatcaInvoiceTypeLabel;

  /// ZATCA Standard B2B option
  ///
  /// In en, this message translates to:
  /// **'Standard (B2B — Clearance)'**
  String get standardB2bClearance;

  /// ZATCA Simplified B2C option
  ///
  /// In en, this message translates to:
  /// **'Simplified (B2C — Reporting)'**
  String get simplifiedB2cReporting;

  /// Helper hint under ZATCA Standard option
  ///
  /// In en, this message translates to:
  /// **'B2B Standard (0100000): cleared via ZATCA; requires buyer TRN.'**
  String get standardB2bHint;

  /// Helper hint under ZATCA Simplified option
  ///
  /// In en, this message translates to:
  /// **'B2C Simplified (0200000): reported to ZATCA; buyer TRN optional.'**
  String get simplifiedB2cHint;

  /// Validation error when Standard B2B invoice has customer without TRN
  ///
  /// In en, this message translates to:
  /// **'Standard (B2B) tax invoice requires a customer TRN / Tax ID. Add a TRN on the customer or select Simplified (B2C).'**
  String get missingTrnStandardError;

  /// Action button to create a new customer from selector
  ///
  /// In en, this message translates to:
  /// **'+ New Customer'**
  String get newCustomerAction;

  /// Submit button in quick customer modal
  ///
  /// In en, this message translates to:
  /// **'Save & Select Customer'**
  String get saveSelectCustomer;

  /// Notes textarea hint on invoice form
  ///
  /// In en, this message translates to:
  /// **'Specify bank details, wire instructions, or client PO reference...'**
  String get narrationNotesHint;

  /// Credit note return reason label
  ///
  /// In en, this message translates to:
  /// **'Return Reason'**
  String get returnReasonLabel;

  /// Credit note return reason hint
  ///
  /// In en, this message translates to:
  /// **'e.g. Damaged goods, wrong item delivered...'**
  String get returnReasonHint;

  /// Credit note restock checkbox label
  ///
  /// In en, this message translates to:
  /// **'Restock returned items to inventory'**
  String get restockInventoryLabel;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en', 'hi'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
    case 'hi':
      return AppLocalizationsHi();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
