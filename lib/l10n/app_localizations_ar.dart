// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'فين ليدجر';

  @override
  String get tagline => 'نظام المحاسبة مزدوجة القيد وتخطيط الموارد';

  @override
  String get save => 'حفظ';

  @override
  String get saveChanges => 'حفظ التغييرات';

  @override
  String get cancel => 'إلغاء';

  @override
  String get delete => 'حذف';

  @override
  String get edit => 'تعديل';

  @override
  String get create => 'إنشاء';

  @override
  String get apply => 'تطبيق';

  @override
  String get filter => 'تصفية';

  @override
  String get search => 'بحث';

  @override
  String get searchPlaceholder => 'البحث بالرمز، العميل، المرجع...';

  @override
  String get status => 'الحالة';

  @override
  String get action => 'الإجراء';

  @override
  String get actions => 'الإجراءات';

  @override
  String get export => 'تصدير';

  @override
  String get exportPdf => 'تصدير PDF';

  @override
  String get exportCsv => 'تصدير CSV';

  @override
  String get print => 'طباعة';

  @override
  String get loading => 'جارٍ التحميل...';

  @override
  String get noData => 'لا توجد سجلات';

  @override
  String get success => 'نجاح';

  @override
  String get error => 'خطأ';

  @override
  String get refresh => 'تحديث';

  @override
  String get close => 'إغلاق';

  @override
  String get back => 'رجوع';

  @override
  String get next => 'التالي';

  @override
  String get confirm => 'تأكيد';

  @override
  String get view => 'عرض';

  @override
  String get all => 'الكل';

  @override
  String get total => 'الإجمالي';

  @override
  String get date => 'التاريخ';

  @override
  String get notes => 'الملاحظات';

  @override
  String get amount => 'المبلغ';

  @override
  String get currencyAed => 'د.إ';

  @override
  String get dashboard => 'لوحة القيادة';

  @override
  String get crm => 'إدارة علاقات العملاء';

  @override
  String get leads => 'العملاء المحتملون';

  @override
  String get pipeline => 'المسار البيعي';

  @override
  String get quotations => 'عروض الأسعار';

  @override
  String get sales => 'المبيعات';

  @override
  String get customers => 'العملاء';

  @override
  String get invoices => 'الفواتير الضريبية';

  @override
  String get receipts => 'الإيصالات';

  @override
  String get purchases => 'المشتريات';

  @override
  String get vendors => 'الموردون';

  @override
  String get bills => 'فواتير الموردين';

  @override
  String get payments => 'المدفوعات';

  @override
  String get inventory => 'المخزون';

  @override
  String get itemsAndStock => 'الأصناف والمخزون';

  @override
  String get adjustments => 'تسويات المخزون';

  @override
  String get transfers => 'المناقلات';

  @override
  String get expenses => 'المصروفات';

  @override
  String get expensesSection => 'المصروفات';

  @override
  String get approvals => 'الموافقات';

  @override
  String get accounting => 'المحاسبة';

  @override
  String get chartOfAccounts => 'شجرة الحسابات (دليل الحسابات)';

  @override
  String get journalEntries => 'قيود اليومية';

  @override
  String get banking => 'الخدمات المصرفية';

  @override
  String get bankAccounts => 'الحسابات البنكية';

  @override
  String get reconciliation => 'التسوية البنكية';

  @override
  String get reports => 'التقارير المالية';

  @override
  String get settings => 'الإعدادات';

  @override
  String get companySettings => 'إعدادات الشركة';

  @override
  String get logout => 'تسجيل الخروج';

  @override
  String get welcomeBack => 'مرحبًا بعودتك';

  @override
  String get loginSubtitle =>
      'أدخل بيانات الاعتماد للمؤسسة لتسجيل الدخول إلى فين ليدجر';

  @override
  String get email => 'البريد الإلكتروني';

  @override
  String get emailHint => 'admin@finledger.com';

  @override
  String get emailRequired => 'البريد الإلكتروني مطلوب';

  @override
  String get invalidEmail => 'يرجى إدخال بريد إلكتروني صحيح';

  @override
  String get password => 'كلمة المرور';

  @override
  String get passwordRequired => 'كلمة المرور مطلوبة';

  @override
  String get rememberMe => 'تذكرني';

  @override
  String get forgotPassword => 'هل نسيت كلمة المرور؟';

  @override
  String get signIn => 'تسجيل الدخول';

  @override
  String get securedWithJwt => 'محمي بمصادقة JWT الآمنة';

  @override
  String get accountLocked => 'تم قفل الحساب مؤقتًا بعد 5 محاولات فاشلة.';

  @override
  String get invalidCredentials =>
      'البريد الإلكتروني أو كلمة المرور غير صحيحة.';

  @override
  String get connectionError => 'تعذر الاتصال بالخادم. تحقق من اتصال الشبكة.';

  @override
  String get financialOverview => 'نظرة عامة مالية';

  @override
  String get operationalKpis => 'مؤشرات الأداء التشغيلية';

  @override
  String get totalRevenue => 'إجمالي الإيرادات';

  @override
  String get ytdExpenses => 'المصروفات التراكمية';

  @override
  String get receivables => 'الذمم المدينة (العملاء)';

  @override
  String get cashAndBank => 'النقد والبنوك';

  @override
  String get openInvoices => 'فواتير غير مسددة';

  @override
  String get bankAccountsCount => 'حسابات بنكية';

  @override
  String get openPipelineCrm => 'المسار البيعي المفتوح';

  @override
  String get opportunities => 'فرص بيعية';

  @override
  String get weightedProbability => 'الاحتمالية المرجحة';

  @override
  String get inventoryValue => 'قيمة المخزون';

  @override
  String get lowStockAlert => 'تنبيهات انخفاض المخزون';

  @override
  String get expensesAwaitingApproval => 'مصروفات بانتظار الاعتماد';

  @override
  String get pendingClaims => 'مطالبات معلقة';

  @override
  String get accountsPayable => 'الذمم الدائنة (الموردون)';

  @override
  String get openBills => 'فواتير موردين غير مسددة';

  @override
  String get revenueVsExpenses => 'الإيرادات مقابل المصروفات (6 أشهر)';

  @override
  String get quickActions => 'إجراءات سريعة';

  @override
  String get newInvoice => 'فاتورة جديدة';

  @override
  String get recordReceipt => 'سند قبض';

  @override
  String get enterBill => 'تسجيل فاتورة مورد';

  @override
  String get newExpense => 'مصروف جديد';

  @override
  String get recentActivity => 'النشاط المالي الأخير';

  @override
  String get crmPipeline => 'مسار الفرص البيعية';

  @override
  String get newDeal => 'صفقة جديدة';

  @override
  String get wonThisQuarter => 'تم الفوز بها هذا الربع';

  @override
  String get winRate => 'معدل الفوز (90 يوماً)';

  @override
  String get stageLead => 'محتمل';

  @override
  String get stageQualified => 'مؤهل';

  @override
  String get stageProposal => 'تقديم عرض';

  @override
  String get stageNegotiation => 'تفاوض';

  @override
  String get stageWon => 'ناجحة';

  @override
  String get stageLost => 'خاسرة';

  @override
  String get convertCustomer => 'تحويل إلى حساب عميل';

  @override
  String get markWon => 'تحديد كناجحة';

  @override
  String get markLost => 'تحديد كمفقود';

  @override
  String get opportunityDetails => 'تفاصيل الفرصة';

  @override
  String get expectedClose => 'الإغلاق المتوقع';

  @override
  String get probability => 'الاحتمالية';

  @override
  String get dealValue => 'قيمة الصفقة';

  @override
  String get contactPerson => 'الشخص المسؤول';

  @override
  String get phone => 'الهاتف';

  @override
  String get taxInvoices => 'الفواتير الضريبية';

  @override
  String get createInvoice => 'إنشاء فاتورة';

  @override
  String get newTaxInvoice => 'فاتورة ضريبية جديدة';

  @override
  String get customerReceipts => 'إيصالات قبض العملاء';

  @override
  String get recordCustomerReceipt => 'تسجيل سند قبض عميل';

  @override
  String get invoiceNumber => 'رقم الفاتورة';

  @override
  String get customer => 'العميل';

  @override
  String get dueDate => 'تاريخ الاستحقاق';

  @override
  String get issueDate => 'تاريخ الإصدار';

  @override
  String get subtotal => 'المجموع الفرعي';

  @override
  String get vat => 'ضريبة القيمة المضافة';

  @override
  String get totalAmount => 'المبلغ الإجمالي';

  @override
  String get paidAmount => 'المبلغ المدفوع';

  @override
  String get balanceDue => 'الرصيد المتبقي';

  @override
  String get statusDraft => 'مسودة';

  @override
  String get statusSent => 'مرسلة';

  @override
  String get statusPaid => 'مدفوعة';

  @override
  String get statusPartiallyPaid => 'مدفوعة جزئيًا';

  @override
  String get statusOverdue => 'متأخرة';

  @override
  String get statusVoid => 'ملغاة';

  @override
  String get paymentMethod => 'طريقة الدفع';

  @override
  String get reference => 'المرجع';

  @override
  String get lineItems => 'بنود الفاتورة';

  @override
  String get addItem => 'إضافة بند';

  @override
  String get unitPrice => 'سعر الوحدة';

  @override
  String get quantity => 'الكمية';

  @override
  String get vendorBills => 'فواتير الموردين';

  @override
  String get enterVendorBill => 'إدخال فاتورة مورد';

  @override
  String get vendor => 'المورد';

  @override
  String get billNumber => 'رقم الفاتورة';

  @override
  String get vendorPayments => 'مدفوعات الموردين';

  @override
  String get recordPayment => 'تسجيل الدفعة';

  @override
  String get itemsStock => 'الأصناف والمخزون';

  @override
  String get newItem => 'صنف جديد';

  @override
  String get sku => 'رمز الصنف (SKU)';

  @override
  String get itemName => 'اسم الصنف';

  @override
  String get category => 'الفئة';

  @override
  String get unitCost => 'تكلفة الوحدة';

  @override
  String get sellingPrice => 'سعر البيع';

  @override
  String get onHand => 'المتوفر';

  @override
  String get reorderPoint => 'نقطة إعادة الطلب';

  @override
  String get warehouse => 'المستودع';

  @override
  String get stockAdjustment => 'تسوية كميات المخزون';

  @override
  String get stockTransfer => 'مناقلة مخزنية';

  @override
  String get reason => 'السبب';

  @override
  String get expenseClaims => 'مطالبات المصروفات';

  @override
  String get newExpenseClaim => 'مطالبة مصروفات جديدة';

  @override
  String get expenseApprovals => 'اعتمادات المصروفات';

  @override
  String get claimNumber => 'رقم المطالبة';

  @override
  String get claimant => 'مقدم الطلب';

  @override
  String get approve => 'اعتماد';

  @override
  String get reject => 'رفض';

  @override
  String get reimburse => 'صرف التعويض';

  @override
  String get coa => 'دليل الحسابات (شجرة الحسابات)';

  @override
  String get newAccount => 'حساب جديد';

  @override
  String get accountCode => 'رمز الحساب';

  @override
  String get accountName => 'اسم الحساب';

  @override
  String get accountType => 'نوع الحساب';

  @override
  String get normalBalance => 'طبيعة الرصيد';

  @override
  String get debit => 'مدين';

  @override
  String get credit => 'دائن';

  @override
  String get balanced => 'متزن';

  @override
  String get unbalanced => 'غير متزن';

  @override
  String get postJournal => 'ترحيل القيد';

  @override
  String get saveDraft => 'حفظ كمسودة';

  @override
  String get journalNo => 'رقم القيد';

  @override
  String get description => 'البيان / الوصف';

  @override
  String get bankingOverview => 'العمليات المصرفية والحسابات';

  @override
  String get bankReconciliation => 'التسوية والمطابقة البنكية';

  @override
  String get statementBalance => 'رصيد نهاية كشف الحساب';

  @override
  String get bookBalance => 'رصيد الدفاتر المحاسبية';

  @override
  String get difference => 'فرق التسوية';

  @override
  String get reconciled => 'مطابق';

  @override
  String get unreconciled => 'غير مطابق';

  @override
  String get match => 'مطابقة';

  @override
  String get importCsv => 'استيراد كشف حساب (CSV)';

  @override
  String get finishReconciliation => 'إنهاء التسوية';

  @override
  String get financialReports => 'التقارير المالية';

  @override
  String get profitLoss => 'قائمة الأرباح والخسائر (الدخل)';

  @override
  String get balanceSheet => 'الميزانية العمومية (المركز المالي)';

  @override
  String get trialBalance => 'ميزان المراجعة';

  @override
  String get generalLedger => 'دفتر الأستاذ العام';

  @override
  String get vatReturn => 'إقرار ضريبة القيمة المضافة 201';

  @override
  String get arAgeing => 'أعمار الديون (العملاء)';

  @override
  String get apAgeing => 'أعمار الذمم (الموردون)';

  @override
  String get systemSettings => 'إعدادات الشركة والنظام';

  @override
  String get home => 'الرئيسية';

  @override
  String get switchCompany => 'تبديل الشركة';

  @override
  String get switchLanguage => 'تبديل اللغة';

  @override
  String get signOut => 'تسجيل الخروج';

  @override
  String get languageSelection => 'اختيار اللغة';

  @override
  String get englishLang => 'English';

  @override
  String get hindiLang => 'हिन्दी (Hindi)';

  @override
  String get arabicRtl => 'العربية (Arabic - RTL)';

  @override
  String get language => 'اللغة';

  @override
  String get selectLanguage => 'اختيار اللغة';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageHindi => 'हिन्दी (Hindi)';

  @override
  String get languageArabic => 'العربية (Arabic - RTL)';

  @override
  String get companyProfile => 'ملف الشركة';

  @override
  String get fiscalYears => 'السنوات المالية';

  @override
  String get taxRates => 'النسب الضريبية';

  @override
  String get currencies => 'العملات';

  @override
  String get numberSeries => 'سلاسل الترقيم';

  @override
  String get usersRoles => 'المستخدمون والأدوار';

  @override
  String get auditLog => 'سجل التدقيق والمراجعة';

  @override
  String get languageChanged => 'تم تحديث لغة التطبيق بنجاح';

  @override
  String get salesPipelineCrm => 'مسار المبيعات وإدارة علاقات العملاء';

  @override
  String get crmSubtitle =>
      'مراحل تقدم الصفقات: المراحل، وقيم الصفقات، والتوقعات المرجحة';

  @override
  String get importLeads => 'استيراد العملاء المحتملين';

  @override
  String get importLeadsAndDeals => 'استيراد العملاء والصفقات';

  @override
  String get leadsImportSuccess =>
      'اكتمل استيراد العملاء المحتملين. تمت إضافة 6 فرص جديدة.';

  @override
  String get newOpportunity => 'فرصة جديدة';

  @override
  String get createDeal => 'إنشاء صفقة';

  @override
  String get createOpportunity => 'إنشاء فرصة جديدة';

  @override
  String get openPipeline => 'المسار المفتوح';

  @override
  String get weightedForecast => 'التوقعات الموزونة';

  @override
  String get boardView => 'لوحة';

  @override
  String get listView => 'قائمة';

  @override
  String get dealTitle => 'عنوان الصفقة / الفرصة';

  @override
  String get prospectCustomerName => 'اسم العميل المتوقع / العميل';

  @override
  String get salesOwner => 'مسؤول المبيعات';

  @override
  String get expectedValueAed => 'القيمة المتوقعة (درهم)';

  @override
  String get winProbability => 'احتمالية النجاح';

  @override
  String get initialStage => 'المرحلة الأولية';

  @override
  String get dealCannotBeWonWithoutCustomer =>
      'لا يمكن تحديد الصفقة كرابحة بدون ربط عميل.';

  @override
  String get dealCannotBeLostWithoutReason =>
      'لا يمكن تحديد الصفقة كخاسرة بدون سبب إلزامي.';

  @override
  String get primaryReason => 'السبب الرئيسي';

  @override
  String get additionalNotes => 'ملاحظات إضافية (اختياري)';

  @override
  String get confirmMarkLost => 'تأكيد وتحديد كخاسرة';

  @override
  String get companyOrgName => 'اسم الشركة / المؤسسة';

  @override
  String get billingEmail => 'البريد الإلكتروني للفوترة';

  @override
  String get trnTaxNumber => 'الرقم الضريبي / TRN';

  @override
  String get backToPipeline => 'العودة إلى مسار الصفقات';

  @override
  String get dealDetails => 'تفاصيل الصفقة';

  @override
  String get activities => 'الأنشطة';

  @override
  String get quotationsList => 'عروض الأسعار';

  @override
  String get generateQuotation => 'إنشاء عرض أسعار';

  @override
  String get activeDealsCount => 'صفقات نشطة';

  @override
  String get closedDealsCount => 'صفقات مغلقة';

  @override
  String get markOpportunityLost => 'تحديد الفرصة كخاسرة';

  @override
  String get lostReasonPrompt => 'يرجى تحديد سبب خسارة هذه الصفقة.';

  @override
  String get lostReasonHint =>
      'أدخل تفاصيل عن المنافس أو الفارق السعري أو ملاحظات العميل...';

  @override
  String get filterByOwner => 'المسؤول';

  @override
  String get filterByPeriod => 'فترة الإغلاق';

  @override
  String get closeAll => 'الإغلاق: الكل';

  @override
  String get closeThisMonth => 'الإغلاق: هذا الشهر';

  @override
  String get closeThisQuarter => 'الإغلاق: هذا الربع';

  @override
  String get closeNextQuarter => 'الإغلاق: الربع القادم';

  @override
  String get salesInvoicesTitle => 'فواتير المبيعات';

  @override
  String get salesInvoicesSubtitle =>
      'إدارة الفواتिर الضريبية المعتمدة لضريبة القيمة المضافة في الإمارات';

  @override
  String get createTaxInvoice => 'إنشاء فاتورة ضريبية';

  @override
  String get downloadTaxPdf => 'تنزيل الفاتورة الضريبية PDF';

  @override
  String get sendToCustomer => 'إرسال إلى العميل';

  @override
  String get invoiceExportSuccess => 'تم تصدير الفواتير إلى CSV بنجاح.';

  @override
  String get paymentTerms => 'شروط الدفع';

  @override
  String get dueOnReceipt => 'مستحق عند الاستلام';

  @override
  String get net15 => 'صافي 15 يوماً';

  @override
  String get net30 => 'صافي 30 يوماً';

  @override
  String get net60 => 'صافي 60 يوماً';

  @override
  String get itemDescription => 'الصنف / الوصف';

  @override
  String get taxRate => 'نسبة الضريبة';

  @override
  String get discount => 'الخصم';

  @override
  String get discountPct => 'نسبة الخصم %';

  @override
  String get deleteLine => 'حذف البند';

  @override
  String get saveAndApprove => 'حفظ واعتماد';

  @override
  String get billTo => 'فاتورة إلى:';

  @override
  String get closePreview => 'إغلاق المعاينة';

  @override
  String get downloadPrintPdf => 'تنزيل / طباعة PDF';

  @override
  String get bankTransfer => 'تحويل بنكي';

  @override
  String get cash => 'نقداً';

  @override
  String get cheque => 'شيك';

  @override
  String get creditCard => 'بطاقة ائتمان';

  @override
  String get depositToAccount => 'الإيداع في الحساب';

  @override
  String get applyToOutstanding => 'تطبيق على الفواتير المستحقة';

  @override
  String get customerReceiptRecorded =>
      'تم تسجيل إيصال العميل وترحيله إلى دفتر الأستاذ!';

  @override
  String get amountGreaterThanZero =>
      'يجب أن يكون المبلغ المستلم أكبر من الصفر';

  @override
  String get autoJournal => 'قيد يومية تلقائي:';

  @override
  String get purchasesTitle => 'المشتريات والحسابات الدائنة';

  @override
  String get purchasesSubtitle =>
      'تتبع مستحقات الموردين وضريبة المدخلات ومواعيد السداد';

  @override
  String get openPayables => 'الذمم الدائنة القائمة';

  @override
  String get activeVendors => 'الموردون المعتمدون';

  @override
  String get billDate => 'تاريخ الفاتورة';

  @override
  String get againstBill => 'مقابل الفاتورة';

  @override
  String get disbursementMethod => 'طريقة الصرف';

  @override
  String get vendorBillRecorded => 'تم حفظ فاتورة المورد بنजاح';

  @override
  String get inventoryTitle => 'المخزون وتقييم البضاعة';

  @override
  String get inventorySubtitle =>
      'التكلفة المرجحة المستمرة، وحركات المخزون، وتنبيهات نقص المخزون';

  @override
  String get activeWarehouses => 'المستودعات النشطة';

  @override
  String get lowStockAlerts => 'تنبيهات نقص المخزون';

  @override
  String get stockMovementLog => 'سجل حركات المخزون';

  @override
  String get barcodeScanner => 'ماسح الباركود';

  @override
  String get stockLedger => 'دفتر الأستاذ للمخزون';

  @override
  String get sourceWarehouse => 'المستودع المصدر';

  @override
  String get destinationWarehouse => 'المستودع الوجهة';

  @override
  String get adjustmentType => 'نوع التسوية';

  @override
  String get increaseStock => 'زيادة المخزون (فائض)';

  @override
  String get decreaseStock => 'نقص المخزون (تالف/مفقود)';

  @override
  String get initialStock => 'جرد المخزون الأولي';

  @override
  String get postAdjustment => 'ترحيل التسوية';

  @override
  String get postTransfer => 'ترحيل التحويل';

  @override
  String get expensesTitle => 'إدارة النفقات والمطالبات';

  @override
  String get expensesSubtitle =>
      'مطالبات نفقات الموظفين، والامتثال، والموافقات، والتعويضات';

  @override
  String get claimsAwaitingApproval => 'بانتظار الموافقة';

  @override
  String get reimbursedYtd => 'المصروفات المستردة منذ بداية العام';

  @override
  String get expenseCategory => 'فئة النفقة';

  @override
  String get merchant => 'التاجر / المستفيد';

  @override
  String get receiptAttached => 'الإيصال مرفق';

  @override
  String get scanReceipt => 'مسح الإيصال';

  @override
  String get takePhoto => 'التقاط صورة';

  @override
  String get uploadReceipt => 'رفع الإيصال';

  @override
  String get approveClaim => 'اعتماد المطالبة';

  @override
  String get rejectClaim => 'رفض المطالبة';

  @override
  String get approvalStepManager => 'مراجعة المدير المباشر';

  @override
  String get approvalStepFinance => 'تدقيق المالية';

  @override
  String get approvalStepPayment => 'صرف المستحقات';

  @override
  String get accountingTitle => 'دفتر الأستاذ العام والمحاسبة';

  @override
  String get accountingSubtitle =>
      'دليل الحسابات، قيود اليومية اليدوية، وسجل التدقيق';

  @override
  String get newJournalEntry => 'قيد يومية جديد';

  @override
  String get newGlAccount => 'حساب جديد في دفتر الأستاذ';

  @override
  String get parentAccount => 'الحساب الرئيسي';

  @override
  String get isGroupAccount => 'حساب رئيسي / تجميعي';

  @override
  String get groupAccountNote =>
      'حساب تجميعي للعرض فقط؛ لا يمكن الترحيل إليه مباشرة.';

  @override
  String get costCenter => 'مركز التكلفة';

  @override
  String get narration => 'البيان / الشرح';

  @override
  String get entryNumber => 'رقم القيد';

  @override
  String get minTwoLinesRequired =>
      'يتطلب قيد اليومية المزدوج سطرين على الأقل.';

  @override
  String get debitsMustEqualCredits =>
      'يجب أن يتساوى إجمالي المدين مع إجمالي الدائن.';

  @override
  String get postingAccount => 'حساب الترحيل';

  @override
  String get bankingTitle => 'الخدمات المصرفية والخزينة';

  @override
  String get bankingSubtitle => 'مطابقة كشوف الحسابات البنكية والتسوية الآلية';

  @override
  String get bankStatementLines => 'بنود كشف الحساب البنكي';

  @override
  String get bookTransactions => 'معاملات الدفاتر (غير المسواة)';

  @override
  String get createBankEntry => 'إنشاء قيد مصرفي';

  @override
  String get importBankStatement => 'استيراد كشف حساب (CSV)';

  @override
  String get autoMatch => 'مطابقة تلقائية';

  @override
  String get matched => 'تمت المطابقة';

  @override
  String get clearTransaction => 'تسوية';

  @override
  String get reconciliationDifferenceError =>
      'يجب أن يكون الفارق 0.00 درهم لإنهاء التسوية المصرفية.';

  @override
  String get reportsTitle => 'التقارير المالية وإقرار ضريبة القيمة المضافة';

  @override
  String get reportsSubtitle =>
      'تقارير مالية معتمدة وإقرارات ضريبية متوافقة مع الهيئة الاتحادية للضرائب';

  @override
  String get glDrilldownTitle => 'تفاصيل دفتر الأستاذ العام';

  @override
  String get exportBoardPackPdf => 'تصدير تقرير مجلس الإدارة PDF';

  @override
  String get comparePeriod => 'مقارنة: الفترة السابقة';

  @override
  String get compareYear => 'مقارنة: العام السابق';

  @override
  String get allCostCenters => 'جميع مراكز التكلفة';

  @override
  String get companyProfileTitle => 'الملف التعريفي للشركة والكيان القانوني';

  @override
  String get companyProfileSubtitle =>
      'معلومات الكيان التجاري الرئيسي لترويسات الفواتير الرسمية والإيصالات والتقارير الضريبية الإماراتية';

  @override
  String get trnNumberLabel => 'رقم التسجيل الضريبي (TRN)';

  @override
  String get lockBooksPriorTo => 'إقفال الدفاتر قبل تاريخ:';

  @override
  String get saveSettingsSuccess => 'تم حفظ الإعدادات بنجاح';

  @override
  String get runReport => 'عرض التقرير';

  @override
  String get batchApprove => 'اعتماد جماعي';

  @override
  String get saveBill => 'حفظ الفاتورة';

  @override
  String get saveAccount => 'حفظ الحساب';

  @override
  String get optimalStock => 'مثالي';

  @override
  String get lowStock => 'منخفض';

  @override
  String get generalLedgerTrail => 'مسار دفتر الأستاذ العام';

  @override
  String get selectCsvFile => 'اختيار ملف CSV';

  @override
  String get uploadReceiptPrompt =>
      'قم برفع ملف CSV يحتوي على بيانات العملاء وقيم الصفقات المتوقعة ليتم استيرادها تلقائيًا.';

  @override
  String get inStock => 'متوفر بالمخزون';

  @override
  String get outOfStock => 'نفد المخزون';

  @override
  String get statusSubmitted => 'تم التقديم';

  @override
  String get statusReimbursed => 'تم التعويض';

  @override
  String get statusPosted => 'تم الترحيل';

  @override
  String get salesPipeline => 'مسار المبيعات';

  @override
  String get searchOpportunity => 'البحث عن فرصة...';

  @override
  String get totalStockValue => 'إجمالي قيمة المخزون';

  @override
  String get statusApproved => 'معتمد';

  @override
  String get statusRejected => 'مرفوض';

  @override
  String get invoicePdfPreview => 'معاينة الفاتورة الضريبية PDF';

  @override
  String get statusUnpaid => 'غير مدفوع';

  @override
  String get paidThisMonth => 'المدفوع هذا الشهر';

  @override
  String get activeSkus => 'الوحدات النشطة (SKUs)';

  @override
  String get belowReorderLevel => 'أقل من مستوى إعادة الطلب';

  @override
  String get weightedAverageCost => 'متوسط التكلفة المرجح';

  @override
  String get suggestedPoValue => 'قيمة أمر الشراء المقترحة';

  @override
  String get withOpenQuotations => 'مع عروض أسعار مفتوحة';

  @override
  String get warehouses => 'مستودعات';

  @override
  String get statusPartial => 'جزئي';

  @override
  String get statusLow => 'منخفض';

  @override
  String get allExpenses => 'جميع المصروفات';

  @override
  String get myExpenses => 'مصروفاتي';

  @override
  String get awaitingMyApproval => 'في انتظار موافقتي';

  @override
  String get toReimburse => 'للتعويض';

  @override
  String get topCategory => 'الفئة الأعلى';

  @override
  String get thisMonth => 'هذا الشهر';

  @override
  String get approveSelected => 'الموافقة على المحدد';

  @override
  String get reimburseSelected => 'تعويض المحدد';

  @override
  String get newStockAdjustment => 'تعديل مخزون جديد';

  @override
  String get newStockTransfer => 'تحويل مخزون جديد';

  @override
  String get scanItemBarcode => 'مسح باركود العنصر';

  @override
  String get mobileReceiptCamera => 'كاميرا إيصالات الهاتف';

  @override
  String get vsLastYear => 'مقارنة بالعام الماضي';

  @override
  String get revenueVsExpenses6Months =>
      'الإيرادات مقابل المصروفات (آخر 6 أشهر)';

  @override
  String get revenue => 'الإيرادات';

  @override
  String get receivablesAgeing => 'تقادم الذمم المدينة';

  @override
  String get ageingCurrent => 'الحالي';

  @override
  String get ageing1to30Days => '1-30 يوم';

  @override
  String get ageing31to60Days => '31-60 يوم';

  @override
  String get ageing61to90Days => '61-90 يوم';

  @override
  String get ageing90PlusDays => '+90 يوم';

  @override
  String get typeInvoice => 'فاتورة';

  @override
  String get typeReceipt => 'إيصال';

  @override
  String get typeBill => 'فاتورة شراء';

  @override
  String get statusPending => 'معلق';

  @override
  String get statusActive => 'نشط';

  @override
  String get statusMatched => 'مطابق';

  @override
  String get statusUnreconciled => 'غير مسوّى';

  @override
  String get statusInStock => 'متوفر بالمخزون';

  @override
  String get statusOutOfStock => 'نفذ من المخزون';

  @override
  String get statusOpen => 'مفتوح';

  @override
  String get statusClosed => 'مغلق';

  @override
  String get colCode => 'الرمز';

  @override
  String get colVendorName => 'اسم المورد';

  @override
  String get colTrn => 'الرقم الضريبي';

  @override
  String get colPaymentTerms => 'شروط الدفع';

  @override
  String get colOpenPayables => 'المستحقات المفتوحة';

  @override
  String get colActions => 'الإجراءات';

  @override
  String get colBillNo => 'رقم الفاتورة';

  @override
  String get colBillDate => 'تاريخ الفاتورة';

  @override
  String get colDueDate => 'تاريخ الاستحقاق';

  @override
  String get colPaymentNo => 'رقم الدفعة';

  @override
  String get colMethod => 'الطريقة';

  @override
  String get colClaimNo => 'رقم المطالبة';

  @override
  String get colCategory => 'الفئة';

  @override
  String get colReceipt => 'الإيصال';

  @override
  String get colItem => 'الصنف';

  @override
  String get colOnHand => 'في اليد';

  @override
  String get colReorderLevel => 'حد إعادة الطلب';

  @override
  String get colAccountName => 'اسم الحساب';

  @override
  String get colParent => 'الحساب الرئيسي';

  @override
  String get colBalanceAed => 'الرصيد (درهم)';

  @override
  String get searchAccount => 'البحث عن حساب...';

  @override
  String get termsDueOnReceipt => 'مستحق عند الاستلام';

  @override
  String get termsNet15 => 'صافي 15';

  @override
  String get termsNet30 => 'صافي 30';

  @override
  String get termsNet60 => 'صافي 60';

  @override
  String get previewPdf => 'معاينة PDF';

  @override
  String get saveAndSend => 'حفظ وإرسال';

  @override
  String get importAndAutoMatch => 'استيراد ومطابقة تلقائية';

  @override
  String get loadSampleCsv => 'تحميل نموذج CSV';

  @override
  String get quickQuotation => 'عرض أسعار سريع';

  @override
  String get menuTooltip => 'القائمة';

  @override
  String get exportCoaXlsxPrompt =>
      'جارٍ تصدير شجرة الحسابات إلى Excel (.xlsx)';

  @override
  String get importCoaXlsxPrompt =>
      'جارٍ استيراد شجرة الحسابات من قالب Excel (.xlsx)';

  @override
  String get importAction => 'استيراد';

  @override
  String get colEmployee => 'الموظف';

  @override
  String get whDubai => 'مستودع دبي';

  @override
  String get whRiyadh => 'مستودع الرياض';

  @override
  String get colAvgCost => 'متوسط التكلفة';

  @override
  String get colValueAed => 'القيمة (درهم)';

  @override
  String get newInventorySku => 'رمز صنف مخزون جديد';

  @override
  String get saveSku => 'حفظ رمز الصنف';

  @override
  String get collapseSidebar => 'طي الشريط الجانبي';

  @override
  String get expandSidebar => 'توسيع الشريط الجانبي';

  @override
  String get languageAndRegion => 'اللغة والمنطقة';

  @override
  String get usersAndRoles => 'المستخدمون والأدوار';

  @override
  String get companyAndSystemSettings => 'إعدادات الشركة والنظام';

  @override
  String get companyProfileUpdated => 'تم تحديث ملف تعريف الشركة بنجاح';

  @override
  String get companyLogoUploaded => 'تم تحميل شعار الشركة بنجاح';

  @override
  String get companyLogoRemoved => 'تمت إزالة شعار الشركة';

  @override
  String get uploadNewLogo => 'تحميل شعار جديد';

  @override
  String get removeLogo => 'إزالة الشعار';

  @override
  String get reset => 'إعادة ضبط';

  @override
  String get validationRequired => 'مطلوب';

  @override
  String get validationTrn15Digits =>
      'يجب أن يتكون الرقم الضريبي الإماراتي من 15 رقماً';

  @override
  String get emirateDubai => 'دبي';

  @override
  String get emirateAbuDhabi => 'أبو ظبي';

  @override
  String get emirateSharjah => 'الشارقة';

  @override
  String get emirateAjman => 'عجمان';

  @override
  String get emirateRasAlKhaimah => 'رأس الخيمة';

  @override
  String get emirateFujairah => 'الفجيرة';

  @override
  String get emirateUmmAlQuwain => 'أم القيوين';

  @override
  String get currencyAedFull => 'درهم - درهم الإمارات العربية المتحدة';

  @override
  String get currencyUsdFull => 'دولار - دولار أمريكي';

  @override
  String get currencyAedParen => 'درهم (درهم إماراتي)';

  @override
  String get currencySarParen => 'ريال (ريال سعودي)';

  @override
  String get currencyUsdParen => 'دولار (دولار أمريكي)';

  @override
  String get fiscalYearsAndLocking => 'السنوات المالية وإغلاق الفترات';

  @override
  String get fiscalYearsSubtitle =>
      'تهيئة الفترات المالية المحاسبية ومواعيد إقفال الدفاتر';

  @override
  String get fiscalYear => 'السنة المالية';

  @override
  String get startDate => 'تاريخ البدء';

  @override
  String get endDate => 'تاريخ الانتهاء';

  @override
  String get uaeVatRatesRegs =>
      'نسب ولوائح ضريبة القيمة المضافة للهيئة الاتحادية للضرائب';

  @override
  String get uaeVatSubtitle =>
      'النسب القانونية للهيئة الاتحادية للضرائب لتقديم إقرار ضريبة القيمة المضافة 201';

  @override
  String get currenciesAndRates => 'العملات وأسعار الصرف';

  @override
  String get currenciesSubtitle =>
      'أسعار تحويل العملات المتعددة مع الدرهم كعملة أساسية';

  @override
  String get updateRates => 'تحديث الأسعار';

  @override
  String get ratesSynced => 'تمت مزامنة أسعار صرف مصرف الإمارات المركزي';

  @override
  String get rateToAed => 'السعر (مقابل 1.00 درهم)';

  @override
  String get docNumberSeries => 'سلاسل أرقام المستندات';

  @override
  String get docNumberSeriesSubtitle =>
      'أنماط الترقيم التسلسلي والبادئات عبر جميع الوحدات';

  @override
  String get docType => 'نوع المستند';

  @override
  String get prefix => 'البادئة';

  @override
  String get nextSequential => 'التسلسل التالي';

  @override
  String get sampleDocNumber => 'رقم مستند تجريبي';

  @override
  String get usersAndPermissions => 'المستخدمون والأذونات المستندة إلى الأدوار';

  @override
  String get usersAndPermissionsSubtitle =>
      'إدارة المستخدمين المصرح لهم، الفصل بين المهام، وحقوق الوحدات';

  @override
  String get inviteUserBtn => '+ دعوة مستخدم';

  @override
  String get inviteTeamMember => 'دعوة عضو فريق';

  @override
  String get fullName => 'الاسم الكامل';

  @override
  String get emailAddress => 'عنوان البريد الإلكتروني';

  @override
  String get roleDirective => 'توجيه الدور';

  @override
  String get roleAccountant => 'محاسب';

  @override
  String get roleSalesRepresentative => 'مندوب مبيعات';

  @override
  String get roleWarehouseManager => 'مدير مستودع';

  @override
  String get roleController => 'المراقب المالي';

  @override
  String get sendInvite => 'إرسال الدعوة';

  @override
  String get securityAuditTrail => 'سجل التدقيق والأمان';

  @override
  String get securityAuditSubtitle =>
      'تتبع زمني غير قابل للتعديل لعمليات المستخدم وترحيل النظام';

  @override
  String get colTimestamp => 'الطابع الزمني';

  @override
  String get colUser => 'المستخدم';

  @override
  String get colAction => 'الإجراء';

  @override
  String get colDetails => 'التفاصيل';

  @override
  String get colIpAddress => 'عنوان IP';

  @override
  String get adjustmentNo => 'رقم التسوية';

  @override
  String get reasonLabel => 'السبب';

  @override
  String get reasonStockCount => 'فرق جرد المخزون';

  @override
  String get reasonDamagedGoods => 'بضائع تالفة';

  @override
  String get reasonSurplus => 'فائض';

  @override
  String get reasonWriteOff => 'شطب';

  @override
  String get reasonInternalConsumption => 'استهلاك داخلي';

  @override
  String get reasonTheftLoss => 'سرقة / خسارة';

  @override
  String get physicalInventoryCount => 'جرد المخزون الفعلي (تحميل الكل)';

  @override
  String get pleaseAddLineItem => 'يرجى إضافة بند واحد على الأقل.';

  @override
  String get warehousesCannotBeIdentical =>
      'لا يمكن أن يكون مستودع المصدر ومستودع الوجهة متطابقين.';

  @override
  String get fromWarehouse => 'من مستودع';

  @override
  String get toWarehouse => 'إلى مستودع';

  @override
  String get transferNo => 'رقم التحويل';

  @override
  String get dispatchTransfer => 'إرسال التحويل';

  @override
  String get saveProgress => 'حفظ التقدم';

  @override
  String get scanBarcode => 'مسح الباركود';

  @override
  String get addLineItem => 'إضافة بند';

  @override
  String get systemQty => 'الكمية بالدفاتر';

  @override
  String get countedQty => 'الكمية الفعلية';

  @override
  String get totalTransferValue => 'إجمالي قيمة التحويل';

  @override
  String get netValueImpact => 'أثر القيمة الصافي';

  @override
  String get searchSkuBarcode => 'البحث عن الرمز / الاسم / الباركود...';

  @override
  String get allWarehouses => 'جميع المستودعات';

  @override
  String get allCategories => 'جميع الفئات';

  @override
  String get allStatus => 'جميع الحالات';

  @override
  String get quickTestBarcodes => 'باركود للاختبار السريع:';

  @override
  String get enterBarcodeSku => 'أدخل الباركود أو الرمز (مثال 629104800130)';

  @override
  String get scanBtn => 'مسح';

  @override
  String get noInventoryItemsFound => 'لم يتم العثور على أصناف تطابق الفلاتر.';

  @override
  String get noStockMovementsRecorded => 'لم تسجل حركات مخزون لهذا الفلتر.';

  @override
  String get exportStockSummaryExcel =>
      'جارٍ تصدير ملخص المخزون إلى Excel/CSV...';

  @override
  String get adjustmentAccount => 'حساب التسوية';

  @override
  String get balanceQty => 'كمية الرصيد';

  @override
  String get transferQty => 'كمية التحويل';

  @override
  String get claimApproved => 'تمت الموافقة على مطالبة المصروفات.';

  @override
  String get claimReimbursedPayroll =>
      'تم صرف المصروف عبر مسير الرواتب / التحويل البنكي.';

  @override
  String get rejectExpenseClaim => 'رفض مطالبة المصروفات';

  @override
  String get enterRejectionReason => 'أدخل سبب الرفض للموظف:';

  @override
  String get postToGl => 'ترحيل إلى دفتر الأستاذ العام';

  @override
  String get selectReceiptDocument => 'حدد وثيقة الإيصال:';

  @override
  String get tapToCaptureAttach => 'انقر للالتقاط والإرفاق';

  @override
  String get noExpensesFoundTab => 'لا توجد مصروفات في هذا التبويب.';

  @override
  String get exportingExpensesExcel => 'جارٍ تصدير المصروفات إلى Excel...';

  @override
  String get employeePayee => 'الموظف / المستفيد';

  @override
  String get paidBy => 'مدفوع من قبل';

  @override
  String get purpose => 'الغرض';

  @override
  String get receiptDate => 'تاريخ الإيصال';

  @override
  String get submitForApproval => 'إرسال للاعتماد';

  @override
  String get expenseAccount => 'حساب المصروفات';

  @override
  String get expenseNo => 'رقم المصروف';

  @override
  String get pleaseSelectCustomer => 'يرجى تحديد عميل';

  @override
  String get exportingInvoicesCsv => 'جارٍ تصدير الفواتير إلى CSV...';

  @override
  String get noInvoicesFound => 'لم يتم العثور على فواتير تطابق المعايير';

  @override
  String get noOpenInvoicesCustomer => 'لا توجد فواتير مفتوحة لهذا العميل.';

  @override
  String get searchInvoiceCustomer => 'البحث عن فاتورة / عميل...';

  @override
  String get amountReceivedGreaterZero =>
      'يجب أن يكون المبلغ المستلم أكبر من الصفر';

  @override
  String get appliedExceedsReceived =>
      'إجمالي المبلغ المطبق يتجاوز المبلغ المستلم.';

  @override
  String get depositTo => 'إيداع في';

  @override
  String get amountReceived => 'المبلغ المستلم';

  @override
  String get referenceChequeNo => 'رقم المرجع / الشيك';

  @override
  String get invoiceDate => 'تاريخ الفاتورة';

  @override
  String get notesToCustomer => 'ملاحظات للعميل';

  @override
  String get discPct => 'خصم %';

  @override
  String get vatRate => 'ض.ق.م %';

  @override
  String get lineTotal => 'الإجمالي';

  @override
  String get taxInvoiceTitle => 'فاتورة ضريبية';

  @override
  String get invoiceTo => 'فاتورة إلى:';

  @override
  String get notesAndBankDetails => 'الملاحظات وتفاصيل الحساب البنكي:';

  @override
  String get paymentTermsHeader => 'شروط الدفع:';

  @override
  String get stageChangedTo => 'تم تغيير المرحلة إلى';

  @override
  String get oppMarkedLost => 'تم تحديد الفرصة كخاسرة';

  @override
  String get logCallMeetingNote => 'تسجيل مكالمة، اجتماع أو ملاحظة...';

  @override
  String get noQuotationsGenerated => 'لم يتم إنشاء أي عروض أسعار بعد.';

  @override
  String get noPrimaryContactLinked => 'لا يوجد جهة اتصال رئيسية مرتبطة.';

  @override
  String get createQuotation => '+ عرض أسعار';

  @override
  String get winProbabilityLabel => 'احتمالية الفوز';

  @override
  String get journalReference => 'مرجع اليومية';

  @override
  String get noJournalTransactionsFound =>
      'لم يتم العثور على حركات يومية لهذا الحساب.';

  @override
  String get reconciliationComplete => 'اكتملت التسوية البنكية';

  @override
  String get reconciliationProgressSaved => 'تم حفظ تقدم التسوية بنجاح';

  @override
  String get postAndClearEntry => 'ترحيل وتصفية القيد';

  @override
  String get card => 'بطاقة';

  @override
  String get topLevelGroup => '— لا يوجد (مجموعة رئيسية) —';

  @override
  String get accountTypeLabel => 'نوع الحساب';

  @override
  String get selectPeriod => 'تحديد الفترة';

  @override
  String get periodYtd =>
      'من بداية العام حتى تاريخه (01-يناير إلى 31-أكتوبر 2026)';

  @override
  String get periodThisMonth => 'هذا الشهر (أكتوبر 2026)';

  @override
  String get periodQ3 => 'الربع الثالث 2026 (01-يوليو إلى 30-سبتمبر 2026)';

  @override
  String get comparePriorYear => 'مقارنة: العام السابق';

  @override
  String get comparePriorPeriod => 'مقارنة: الفترة السابقة';

  @override
  String get compareBudget => 'مقارنة: الميزانية';

  @override
  String get compareNone => 'مقارنة: لا شيء';

  @override
  String get costCenterSales => 'المبيعات';

  @override
  String get costCenterOperations => 'العمليات';

  @override
  String get costCenterAdmin => 'الإدارة';

  @override
  String get run => 'تشغيل';

  @override
  String get colAccount => 'الحساب';

  @override
  String get colChangePct => 'نسبة التغير %';

  @override
  String get entryNo => 'رقم القيد';

  @override
  String get boardPackSuccess =>
      'تم إنشاء وتحميل ملف PDF لحزمة مجلس الإدارة بنجاح.';

  @override
  String get financialStatements => 'القوائم المالية';

  @override
  String get taxCompliance => 'الضرائب والامتثال';

  @override
  String get pnlDesc =>
      'إيرادات التداول، تكلفة البضائع المباعة (COGS)، المصروفات التشغيلية، وهامش صافي الربح';

  @override
  String get balanceSheetDesc =>
      'الأصول والخصوم وملخص حقوق الملكية للأرباح المحتجزة';

  @override
  String get trialBalanceDesc =>
      'قائمة كاملة بجميع أرصدة الحسابات المدينة والدائنة للتحقق من توازن دفتر الأستاذ';

  @override
  String get vatReturnDesc =>
      'تفصيل خانة بخانة للمبيعات بنسبة 5% القياسية، التوريدات الصفرية، وضريبة القيمة المضافة القابلة للاسترداد';

  @override
  String get bankStatementImportedSuccess =>
      'تم استيراد كشف الحساب البنكي بنجاح.';

  @override
  String get companyLegalName => 'الاسم القانوني للشركة *';

  @override
  String get taxRegistrationNumberTrn => 'رقم التسجيل الضريبي (TRN) *';

  @override
  String get tradeLicenseCommercialReg => 'الرخصة التجارية / السجل التجاري *';

  @override
  String get corporateTaxTrn => 'الرقم الضريبي لضريبة الشركات';

  @override
  String get registeredAddress => 'العنوان المسجل *';

  @override
  String get emirateLabel => 'الإمارة *';

  @override
  String get primaryEmailLabel => 'البريد الإلكتروني الرئيسي *';

  @override
  String get validEmailRequired => 'مطلوب بريد إلكتروني صالح';

  @override
  String get phoneNumberLabel => 'رقم الهاتف *';

  @override
  String get websiteLabel => 'الموقع الإلكتروني';

  @override
  String get functionalBaseCurrency => 'العملة الوظيفية الأساسية *';

  @override
  String get companyLogo => 'شعار الشركة';

  @override
  String get companyLogoHint =>
      'يُعرض على الفواتير الضريبية المطبوعة وعروض الأسعار وإيصالات العملاء والتقارير المالية. الحجم الموصى به: 300×100 بكسل. تنسيق PNG أو JPG أو SVG.';

  @override
  String get ftaActive => 'نشط في الهيئة الاتحادية للضرائب';

  @override
  String get booksLockedPriorTo => 'الدفاتر مقفلة قبل: 31-ديسمبر-2025';

  @override
  String get booksLockedDesc =>
      'لا يمكن تعديل أو حذف سندات قيد دفتر الأستاذ العام والفواتير المؤرخة في هذا التاريخ أو قبله دون إذن المراقب المالي.';

  @override
  String get openCurrentStatus => 'مفتوح (الحالي)';

  @override
  String get activeRate => 'سعر نشط';

  @override
  String get baseCurrency => 'العملة الأساسية';

  @override
  String get colRateAed => 'السعر (إلى 1.00 درهم)';

  @override
  String get invitationSent => 'تم إرسال الدعوة إلى';

  @override
  String get asRole => 'بصفة';

  @override
  String get immutableAuditTrace =>
      'تتبع زمني غير قابل للتغيير لعمليات المستخدم ونظام القيود';

  @override
  String get currency => 'العملة';

  @override
  String get currencyName => 'الاسم';

  @override
  String get colCurrency => 'العملة';

  @override
  String get colCurrencyName => 'الاسم';

  @override
  String get reasonExpired => 'منتهي الصلاحية';

  @override
  String get reasonOpeningBalance => 'الرصيد الافتتاحي';

  @override
  String get reasonOther => 'أخرى';

  @override
  String get valueImpactAed => 'تأثير القيمة (درهم)';

  @override
  String get removeLineTooltip => 'حذف البند';

  @override
  String get deleteLineTooltip => 'حذف البند';

  @override
  String get journalPreviewOnPost => 'معاينة القيد (عند الترحيل)';

  @override
  String get stockEffect => 'تأثير المخزون';

  @override
  String get availableQty => 'الكمية المتاحة';

  @override
  String get transferValueAed => 'قيمة التحويل (درهم)';

  @override
  String get stockTransferImpact => 'تأثير تحويل المخزون';

  @override
  String get billableTo => 'قابل للفوترة إلى';

  @override
  String get totalAed => 'الإجمالي (درهم)';

  @override
  String get receipt => 'الإيصال';

  @override
  String get expenseNumber => 'رقم المصروف #';

  @override
  String get net => 'الصافي';

  @override
  String get amountAed => 'المبلغ (درهم)';

  @override
  String get vat5Pct => 'ضريبة 5%';

  @override
  String get vat0Pct => 'ضريبة 0%';

  @override
  String get outstanding => 'المتبقي';

  @override
  String get payment => 'الدفعة';

  @override
  String get convertToCustomer => 'تحويل إلى عميل';

  @override
  String get allTasksCompleted => 'تم إكمال جميع المهام! عمل رائع.';

  @override
  String get standardAvgCostAed => 'التكلفة القياسية / المتوسطة (درهم) *';

  @override
  String get reorderLevelLabel => 'مستوى إعادة الطلب *';

  @override
  String get subTypeOptional => 'النوع الفرعي (اختياري)';

  @override
  String get operations => 'العمليات';

  @override
  String get admin => 'الإدارة';

  @override
  String get invoiceNo => 'رقم الفاتورة';

  @override
  String get tax => 'الضريبة';

  @override
  String get statementDate => 'تاريخ الكشف';

  @override
  String get statementEndingBalance => 'الرصيد الختامي للكشف';

  @override
  String get importStatementCsv => 'استيراد كشف الحساب (CSV)';

  @override
  String get bankAccount => 'حساب بنكي';

  @override
  String get balanceAed => 'الرصيد (درهم)';

  @override
  String get qtyInOut => 'الكمية وارد/صادر';

  @override
  String get totalCostAed => 'التكلفة الإجمالية (درهم)';

  @override
  String get balance => 'الرصيد';

  @override
  String get reorderLevel => 'مستوى إعادة الطلب';

  @override
  String get weightedAvgCost => 'متوسط التكلفة المرجح';

  @override
  String get type => 'النوع';

  @override
  String get stockStatus => 'حالة المخزون';

  @override
  String get globalSearchPlaceholder =>
      'ابحث عن الفواتير، العملاء، الأصناف، العملاء المحتملين...';

  @override
  String get globalSearchTitle => 'بحث شامل';

  @override
  String get searchMinCharsHint => 'اكتب حرفين على الأقل للبحث في وحدات النظام';

  @override
  String searchNoResultsFor(String query) {
    return 'لم يتم العثور على نتائج مطابقة لـ \"$query\"';
  }

  @override
  String get clearSearchTooltip => 'مسح البحث';

  @override
  String get customerInvoice => 'فاتورة عميل';

  @override
  String get leadLabel => 'عميل محتمل';

  @override
  String get skuPrefix => 'رمز الصنف';

  @override
  String get onHandLabel => 'المتوفر';

  @override
  String get languageLabel => 'اللغة';

  @override
  String get allModules => 'جميع الوحدات';

  @override
  String get finLedgerVersion => 'FinLedger ERP v2.0';

  @override
  String get changePassword => 'تغيير كلمة المرور';

  @override
  String get currentPassword => 'كلمة المرور الحالية';

  @override
  String get newPassword => 'كلمة المرور الجديدة';

  @override
  String get confirmPassword => 'تأكيد كلمة المرور الجديدة';

  @override
  String get currentPasswordRequired => 'كلمة المرور الحالية مطلوبة';

  @override
  String get newPasswordMinChars =>
      'يجب أن تتكون كلمة المرور الجديدة من 8 أحرف على الأقل';

  @override
  String get passwordsDoNotMatch => 'كلمات المرور الجديدة غير متطابقة';

  @override
  String get passwordUpdatedSuccess => 'تم تحديث كلمة المرور بنجاح';

  @override
  String get accessRestricted => 'الوصول مقيد';

  @override
  String get accessRestrictedDesc =>
      'لا يتضمن دور المستخدم الحالي الخاص بك الأذونات المطلوبة لفتح هذه الصفحة. يرجى الاتصال بمسؤول FinLedger إذا كنت بحاجة إلى الوصول.';

  @override
  String get returnToDashboard => 'العودة إلى لوحة القيادة';

  @override
  String get switchAccount => 'تبديل الحساب';

  @override
  String get passwordResetNotice =>
      'تم إرسال تعليمات إعادة تعيين كلمة المرور إلى المسؤول المسجل.';

  @override
  String get enterpriseErpBadge => 'نظام تخطيط موارد المؤسسات والدفتر المالي';

  @override
  String get accountingMadeSimple => 'المحاسبة أصبحت أسهل.';

  @override
  String get loginHeroDesc =>
      'مسك الدفاتر بالقيد المزدوج، فواتير ضريبة القيمة المضافة، مطابقة الحسابات البنكية والتقارير المالية الفورية في مكان واحد.';

  @override
  String get vendorsTitle => 'الموردون والمزودون';

  @override
  String get vendorsSubtitle =>
      'إدارة ملفات الموردين والرقم الضريبي والآيبان وحسابات الذمم الدائنة';

  @override
  String get newVendor => 'مورد جديد';

  @override
  String get editVendor => 'تعديل المورد';

  @override
  String get vendorCode => 'رمز المورد';

  @override
  String get vendorNameLabel => 'الاسم القانوني / التجاري للمورد';

  @override
  String get trnLabel => 'الرقم الضريبي';

  @override
  String get bankIbanLabel => 'رقم الآيبان البنكي';

  @override
  String get apAccountLabel => 'حساب الذمم الدائنة';

  @override
  String get paymentTermsDays => 'شروط الدفع (أيام)';

  @override
  String get daysSuffix => 'يوم';

  @override
  String get nonRegistered => 'غير مسجل';

  @override
  String get searchVendorsHint =>
      'ابحث بالرمز أو اسم المورد أو الرقم الضريبي أو الآيبان...';

  @override
  String get noVendorsFound => 'لم يتم العثور على موردين';

  @override
  String get vendorSavedSuccess => 'تم حفظ المورد بنجاح';

  @override
  String get viewOpenBills => 'الفواتير المفتوحة';

  @override
  String get noOpenBillsForVendor =>
      'لا توجد فواتير مفتوحة لهذا المورد. جميع الفواتير مسددة!';

  @override
  String get activeVendorSwitch => 'المورد نشط ومتاح للمشتريات';

  @override
  String get draftBills => 'فواتير مسودة';

  @override
  String get unpaidPayables => 'ذمم دائنة غير مدفوعة';

  @override
  String get overdueBills => 'فواتير متأخرة';

  @override
  String get newBillTitle => 'فاتورة مورد جديدة';

  @override
  String get vendorInvNoLabel => 'رقم فاتورة المورد';

  @override
  String get debitNoteLabel => 'إشعار مدين';

  @override
  String get postAndApproveBill => 'ترحيل واعتماد الفاتورة';

  @override
  String get voidBillLabel => 'إلغاء الفاتورة';

  @override
  String get voidReasonHint => 'سبب الإلغاء (مثل: فاتورة مكررة)...';

  @override
  String get billApprovedMsg => 'تم اعتماد الفاتورة وترحيلها إلى دفتر الأستاذ';

  @override
  String get billVoidedMsg => 'تم إلغاء الفاتورة وإنشاء قيد عكسي';

  @override
  String get selectVendorLabel => 'اختر المورد';

  @override
  String get selectExpenseAccount => 'اختر حساب المصروف';

  @override
  String get expenseAccountsFilter => 'حسابات المصروفات';

  @override
  String get allLeafAccountsFilter => 'جميع حسابات الترحيل';

  @override
  String get selectCatalogItem => 'اختر صنفاً من الدليل (اختياري)';

  @override
  String get outOfScopeTax => 'خارج نطاق الضريبة (0%)';

  @override
  String get payableSummary => 'ملخص المستحقات';

  @override
  String get openBillsAllocation => 'توزيع الفواتير المفتوحة';

  @override
  String get autoAllocateOldest => 'توزيع تلقائي';

  @override
  String get clearAllocations => 'مسح';

  @override
  String get applyFull => 'تطبيق الكل';

  @override
  String get allocatedLabel => 'مخصص';

  @override
  String get unappliedAmountLabel => 'دفعة مقدمة غير مخصصة';

  @override
  String get totalDisbursedLabel => 'إجمالي المصروف';

  @override
  String get appliedToBillsLabel => 'المطبق على الفواتير';

  @override
  String get overAllocatedMsg => 'إجمالي المبلغ المخصص يتجاوز مبلغ الدفعة';

  @override
  String get journalPreviewTitle => 'معاينة القيد التلقائي';

  @override
  String get paymentPostedSuccess => 'تم ترحيل دفعة المورد بنجاح';

  @override
  String get paymentVoidedMsg => 'تم إلغاء سند الصرف';

  @override
  String get noBillsFound => 'لم يتم العثور على فواتير موردين';

  @override
  String get noPaymentsFound => 'لم يتم العثور على مدفوعات موردين';

  @override
  String get retryLabel => 'إعادة المحاولة';

  @override
  String get customersTitle => 'العملاء والذمم المدينة';

  @override
  String get customersSubtitle =>
      'إدارة ملفات العملاء، التسجيل الضريبي، حدود الائتمان وحسابات الذمم المدينة';

  @override
  String get newCustomer => 'عميل جديد';

  @override
  String get editCustomer => 'تعديل العميل';

  @override
  String get customerCode => 'رمز العميل';

  @override
  String get customerNameLabel => 'الاسم القانوني / التجاري للعميل';

  @override
  String get billingAddressLabel => 'عنوان الفوترة';

  @override
  String get countryLabel => 'الدولة';

  @override
  String get creditLimitLabel => 'الحد الائتماني';

  @override
  String get arAccountLabel => 'حساب الذمم المدينة (GL)';

  @override
  String get searchCustomersHint =>
      'ابحث بالرمز أو اسم العميل أو الرقم الضريبي...';

  @override
  String get noCustomersFound => 'لم يتم العثور على عملاء';

  @override
  String get customerSavedSuccess => 'تم حفظ العميل بنجاح';

  @override
  String get activeCustomerSwitch => 'العميل نشط ومتاح للفوترة';

  @override
  String get viewOpenInvoices => 'الفواتير المفتوحة';

  @override
  String get noOpenInvoicesForCustomer =>
      'لا توجد فواتير غير مدفوعة لهذا العميل. تمت تسوية جميع الفواتير!';

  @override
  String get creditNoteLabel => 'إشعار دائن';

  @override
  String get incomeAccountsFilter => 'حسابات الإيرادات';

  @override
  String get selectRevenueAccount => 'اختر حساب الإيرادات';

  @override
  String get billableExpensesTitle => 'مصروفات قابلة للفوترة';

  @override
  String get addAllLabel => 'إضافة الكل';

  @override
  String get invoiceSentMsg =>
      'تم ترحيل الفاتورة إلى الأستاذ العام وتحديدها كمرسلة';

  @override
  String get invoiceVoidedMsg => 'تم إلغاء الفاتورة وإنشاء قيد عكسي';

  @override
  String get voidInvoiceLabel => 'إلغاء الفاتورة';

  @override
  String get draftInvoices => 'فواتير مسودة';

  @override
  String get unpaidReceivables => 'ذمم غير محصلة';

  @override
  String get overdueInvoices => 'فواتير متأخرة';

  @override
  String get collectedThisMonth => 'المحصّل هذا الشهر';

  @override
  String get receiptVoidedMsg => 'تم إلغاء إيصال العميل';

  @override
  String get noReceiptsFound => 'لم يتم العثور على إيصالات عملاء';

  @override
  String get totalReceivedLabel => 'إجمالي المستلم';

  @override
  String get appliedToInvoicesLabel => 'المخصص للفواتير';

  @override
  String get overAppliedMsg => 'إجمالي المبلغ المخصص يتجاوز المبلغ المستلم';

  @override
  String get insufficientStockWarn => 'مخزون المستودع غير كافٍ';

  @override
  String get ledgerTitle => 'الأستاذ العام';

  @override
  String get ledgerSubtitle => 'كشف المعاملات لكل حساب مع الأرصدة التراكمية';

  @override
  String get selectGlAccountLabel => 'اختر حساب الأستاذ العام';

  @override
  String get openingBalanceLabel => 'الرصيد الافتتاحي';

  @override
  String get openingBalanceBfLabel => 'الرصيد الافتتاحي المرحل';

  @override
  String get periodDebitsLabel => 'مدين الفترة';

  @override
  String get periodCreditsLabel => 'دائن الفترة';

  @override
  String get closingBalanceLabel => 'الرصيد الختامي';

  @override
  String get runningBalanceLabel => 'الرصيد التراكمي';

  @override
  String get periodTotalsClosingLabel => 'إجماليات الفترة والرصيد الختامي';

  @override
  String get noTransactionsPeriod =>
      'لا توجد معاملات مرحلة لهذا الحساب في النطاق الزمني المحدد.';

  @override
  String get editJournalEntry => 'تعديل القيد اليومي';

  @override
  String get invalidLineAmountsMsg =>
      'يجب أن يحتوي كل سطر على مدين موجب أو دائن موجب (وليس كلاهما معاً أو صفراً لكليهما).';

  @override
  String get negativeAmountsMsg =>
      'لا يمكن أن تكون مبالغ المدين والدائن سالبة.';

  @override
  String get journalPostedSuccess => 'تم ترحيل القيد اليومي إلى الأستاذ العام';

  @override
  String get journalDraftSaved => 'تم حفظ القيد اليومي كمسودة';

  @override
  String get journalReversedMsg => 'تم إنشاء قيد عكسي وإلغاء القيد الأصلي';

  @override
  String get reverseEntryLabel => 'عكس القيد';

  @override
  String get reversalReasonHint => 'سبب العكس (اختياري)...';

  @override
  String get sourceTypeLabel => 'نوع المصدر';

  @override
  String get allSourcesLabel => 'جميع المصادر';

  @override
  String get noJournalsFound => 'لم يتم العثور على قيود يومية';

  @override
  String get noCostCenterLabel => 'بدون مركز تكلفة';

  @override
  String get exchangeRateLabel => 'سعر الصرف';

  @override
  String get totalDebitLabel => 'إجمالي المدين';

  @override
  String get totalCreditLabel => 'إجمالي الدائن';

  @override
  String get leadDirectorySubtitle =>
      'تسجيل العملاء المحتملين وتأهيلهم وتحويلهم إلى عملاء فعليين';

  @override
  String get newLead => 'عميل محتمل جديد';

  @override
  String get editLead => 'تعديل العميل المحتمل';

  @override
  String get contactNameLabel => 'اسم جهة الاتصال';

  @override
  String get leadCompanyName => 'اسم الشركة';

  @override
  String get leadSourceLabel => 'مصدر العميل المحتمل';

  @override
  String get industryLabel => 'القطاع';

  @override
  String get cityLabel => 'المدينة';

  @override
  String get qualifyLeadLabel => 'تأهيل إلى فرصة';

  @override
  String get viewDealLabel => 'فتح الفرصة';

  @override
  String get leadStatusNew => 'جديد';

  @override
  String get leadStatusContacted => 'تم التواصل';

  @override
  String get leadStatusQualified => 'مؤهل';

  @override
  String get leadStatusDisqualified => 'مستبعد';

  @override
  String get leadStatusConverted => 'محول';

  @override
  String get leadSourceWebsite => 'الموقع الإلكتروني';

  @override
  String get leadSourceReferral => 'توصية';

  @override
  String get leadSourceExhibition => 'معرض';

  @override
  String get leadSourceSocial => 'التواصل الاجتماعي';

  @override
  String get leadSourceColdCall => 'اتصال مباشر';

  @override
  String get leadSourceImport => 'استيراد CSV';

  @override
  String get leadSourceOther => 'أخرى';

  @override
  String get searchLeadsHint => 'ابحث باسم جهة الاتصال أو الشركة أو البريد...';

  @override
  String get noLeadsFound => 'لم يتم العثور على عملاء محتملين';

  @override
  String get leadSavedSuccess => 'تم حفظ العميل المحتمل بنجاح';

  @override
  String get leadQualifiedSuccess => 'تم تأهيل العميل المحتمل وإنشاء الفرصة';

  @override
  String get leadConvertedSuccess => 'تم تحويل العميل المحتمل إلى عميل';

  @override
  String get updateLeadStatusLabel => 'تحديث الحالة';

  @override
  String get importLeadsCsvLabel => 'استيراد CSV';

  @override
  String get importCsvHint =>
      'اختر ملف .csv يحتوي على أعمدة company و contactName و email و phone';

  @override
  String get quotationFormTitle => 'عرض سعر مبيعات';

  @override
  String get editQuotationTitle => 'تعديل عرض السعر';

  @override
  String get newQuotationLabel => 'عرض سعر جديد';

  @override
  String get quoteDateLabel => 'تاريخ العرض';

  @override
  String get validUntilLabel => 'صالح حتى';

  @override
  String get recentQuotationsLabel => 'عروض الأسعار الأخيرة';

  @override
  String get noQuotationsFound => 'لم يتم العثور على عروض أسعار';

  @override
  String get quotationSavedSuccess => 'تم حفظ عرض السعر بنجاح';

  @override
  String get quotationSentSuccess => 'تم تحديد عرض السعر كمرسل';

  @override
  String get quotationAcceptedSuccess => 'تم قبول عرض السعر';

  @override
  String get quotationConvertedSuccess =>
      'تم تحويل عرض السعر إلى فاتورة مبيعات';

  @override
  String get sendQuotationLabel => 'إرسال العرض';

  @override
  String get acceptQuotationLabel => 'قبول';

  @override
  String get convertToInvoiceLabel => 'تحويل إلى فاتورة';

  @override
  String get downloadPdfLabel => 'تنزيل PDF';

  @override
  String get addQuotationLineLabel => 'إضافة بند';

  @override
  String get selectItemOptionalLabel => 'صنف الكتالوج (اختياري)';

  @override
  String get taxRateLabel => 'معدل الضريبة';

  @override
  String get taxTotalLabel => 'إجمالي الضريبة';

  @override
  String get grandTotalLabel => 'الإجمالي الكلي';

  @override
  String get moveStageLabel => 'نقل المرحلة';

  @override
  String get confirmWonTitle => 'تأكيد الفوز بالصفقة';

  @override
  String get confirmWonMessage => 'هل تريد تأكيد تحديد هذه الفرصة كفائزة؟';

  @override
  String get dealMovedSuccess => 'تم نقل الفرصة إلى المرحلة الجديدة';

  @override
  String get pipelineEmptyStage => 'لا توجد فرص في هذه المرحلة';

  @override
  String get noActivitiesYet => 'لا توجد أنشطة مسجلة بعد';

  @override
  String get completeTaskLabel => 'تحديد كمكتمل';

  @override
  String get subjectLabel => 'الموضوع';

  @override
  String get dueDateOptionalLabel => 'تاريخ الاستحقاق (اختياري)';

  @override
  String get logCallLabel => 'تسجيل مكالمة';

  @override
  String get logMeetingLabel => 'اجتماع';

  @override
  String get logEmailLabel => 'بريد إلكتروني';

  @override
  String get logWhatsappLabel => 'واتساب';

  @override
  String get logNoteLabel => 'إضافة ملاحظة';

  @override
  String get logTaskLabel => 'مهمة جديدة';

  @override
  String get failedToLoadCrm =>
      'تعذر تحميل بيانات إدارة العملاء. تحقق من الاتصال وأعد المحاولة.';

  @override
  String get openTasksLabel => 'المهام المفتوحة';

  @override
  String get noneLabel => 'لا يوجد';

  @override
  String get companyCurrentTitle => 'ملف الشركة والبيانات القانونية';

  @override
  String get companyCurrentSubtitle =>
      'إدارة بيانات الكيان القانوني والتسجيل الضريبي والعملة الأساسية وقواعد المخزون';

  @override
  String get fiscalYearStartMonthLabel => 'شهر بداية السنة المالية';

  @override
  String get allowNegativeStockLabel =>
      'السماح بالكميات السالبة للمخزون عند البيع والتحويل';

  @override
  String get companySavedSuccess => 'تم حفظ ملف الشركة بنجاح';

  @override
  String get fiscalPeriodLabel => 'الفترة';

  @override
  String get newFiscalYearLabel => 'سنة مالية جديدة';

  @override
  String get autoGeneratePeriodsLabel => 'إنشاء 12 فترة شهرية تلقائياً';

  @override
  String get closePeriodLabel => 'إغلاق الفترة';

  @override
  String get lockPeriodLabel => 'قفل الفترة';

  @override
  String get closePeriodConfirmMsg =>
      'هل تريد إغلاق هذه الفترة المالية؟ لن يُسمح بأي قيود جديدة ضمن هذا النطاق.';

  @override
  String get fiscalYearCreatedSuccess => 'تم إنشاء السنة المالية بنجاح';

  @override
  String get periodClosedSuccess => 'تم إغلاق الفترة المالية';

  @override
  String get masterSetupTitle => 'البيانات الأساسية وإعدادات النظام';

  @override
  String get masterSetupSubtitle =>
      'إعداد الحسابات البنكية ومعدلات الضريبة والعملات والفئات والمستودعات ومراحل CRM وسلاسل الأرقام وسجل التدقيق';

  @override
  String get tabBanksLabel => 'البنوك';

  @override
  String get tabTaxesLabel => 'معدلات الضريبة';

  @override
  String get tabCurrenciesLabel => 'العملات والصرف';

  @override
  String get tabCategoriesLabel => 'فئات المصروفات';

  @override
  String get tabWarehousesLabel => 'المستودعات';

  @override
  String get tabStagesLabel => 'مراحل CRM';

  @override
  String get tabSeriesLabel => 'تسلسل الأرقام';

  @override
  String get tabAuditLabel => 'سجل التدقيق';

  @override
  String get addBankAccountLabel => 'إضافة حساب بنكي';

  @override
  String get linkedGlAccountLabel => 'حساب الأستاذ المرتبط';

  @override
  String get accountKindLabel => 'نوع الحساب البنكي';

  @override
  String get addTaxRateLabel => 'إضافة معدل ضريبة';

  @override
  String get taxTypeLabel => 'نوع الضريبة';

  @override
  String get taxRatePctLabel => 'النسبة (%)';

  @override
  String get recordExchangeRateLabel => 'تسجيل سعر صرف';

  @override
  String get fromCurrencyLabel => 'من عملة';

  @override
  String get toCurrencyLabel => 'إلى عملة';

  @override
  String get effectiveDateLabel => 'تاريخ السريان';

  @override
  String get noCustomRatesMsg => 'لا توجد أسعار صرف مخصصة مسجلة بعد.';

  @override
  String get addExpenseCategoryLabel => 'إضافة فئة مصروفات';

  @override
  String get expenseGlAccountLabel => 'حساب مصروفات الأستاذ';

  @override
  String get perClaimLimitLabel => 'الحد لكل مطالبة (اختياري)';

  @override
  String get requireReceiptLabel => 'إلزام إرفاق الإيصال';

  @override
  String get policyNoLimitLabel => 'بدون حد';

  @override
  String get addWarehouseLabel => 'إضافة مستودع';

  @override
  String get warehouseCodeLabel => 'رمز المستودع';

  @override
  String get warehouseNameLabel => 'اسم المستودع';

  @override
  String get defaultWarehouseLabel => 'المستودع الافتراضي';

  @override
  String get addPipelineStageLabel => 'إضافة مرحلة مبيعات';

  @override
  String get sortOrderLabel => 'ترتيب الفرز';

  @override
  String get stageTypeLabel => 'نوع المرحلة';

  @override
  String get updateSeriesLabel => 'تحديث التسلسل';

  @override
  String get nextSequenceLabel => 'الرقم التالي';

  @override
  String get zeroPaddingLabel => 'طول الأصفار';

  @override
  String get auditFilterEntityHint => 'تصفية حسب الكيان (مثل INVOICE, USER)...';

  @override
  String get noAuditEntriesMsg => 'لم يتم العثور على سجلات تدقيق.';

  @override
  String get rolesTitle => 'مصفوفة الأدوار والصلاحيات';

  @override
  String get rolesSubtitle => 'تحديد أدوار الوصول والتحكم بصلاحيات الوحدات';

  @override
  String get newRoleLabel => 'دور جديد';

  @override
  String get editRoleLabel => 'إعداد الدور';

  @override
  String get permissionsByModuleLabel => 'الصلاحيات حسب الوحدة';

  @override
  String get saveRolePermissionsLabel => 'حفظ الدور والصلاحيات';

  @override
  String get usersTitle => 'إدارة المستخدمين';

  @override
  String get usersSubtitle =>
      'إنشاء المستخدمين وتعيين الأدوار وفتح أو تعطيل الحسابات';

  @override
  String get newUserLabel => 'مستخدم جديد';

  @override
  String get editUserLabel => 'تعديل المستخدم';

  @override
  String get tempPasswordLabel => 'كلمة مرور مؤقتة (8 أحرف على الأقل)';

  @override
  String get assignedRolesLabel => 'الأدوار المعينة';

  @override
  String get unlockUserLabel => 'إلغاء القفل';

  @override
  String get userStatusLocked => 'مقفل';

  @override
  String get userStatusDisabled => 'معطل';

  @override
  String get editAccountTitle => 'تعديل الحساب';

  @override
  String get importAccountsCsvLabel => 'استيراد CSV';

  @override
  String get exportCoaCsvLabel => 'تصدير CSV';

  @override
  String get coaExportedMsg => 'تم إنشاء ملف CSV لدليل الحسابات';

  @override
  String get coaImportedMsg => 'تم استيراد الحسابات إلى دليل الحسابات';

  @override
  String get viewLedgerLabel => 'الأستاذ العام';

  @override
  String get normalBalanceLabel => 'الرصيد الطبيعي';

  @override
  String get parentGroupLabel => 'حساب المجموعة الرئيسي';

  @override
  String get isGroupLabel => 'حساب رئيسي / مجموعة (لا يقبل ترحيل مباشر)';

  @override
  String get failedToLoadSettings =>
      'تعذر تحميل بيانات الإعدادات. تحقق من الاتصال وأعد المحاولة.';

  @override
  String get settingsSavedSuccess => 'تم حفظ الإعدادات بنجاح';

  @override
  String get editItemTitle => 'تعديل الصنف';

  @override
  String get skuCodeLabel => 'رمز SKU';

  @override
  String get barcodeLabel => 'الباركود';

  @override
  String get itemTypeLabel => 'نوع الصنف';

  @override
  String get unitOfMeasureLabel => 'الوحدة';

  @override
  String get costingMethodLabel => 'طريقة التكلفة';

  @override
  String get salesPriceLabel => 'سعر البيع';

  @override
  String get purchasePriceLabel => 'سعر الشراء';

  @override
  String get reorderQtyLabel => 'كمية إعادة الطلب';

  @override
  String get incomeAccountLabel => 'حساب الإيرادات';

  @override
  String get cogsAccountLabel => 'حساب تكلفة المبيعات';

  @override
  String get inventoryAccountLabel => 'حساب أصل المخزون';

  @override
  String get itemSavedSuccess => 'تم حفظ الصنف بنجاح';

  @override
  String get asOfDateLabel => 'حتى تاريخ';

  @override
  String get selectItemFilterLabel => 'الصنف';

  @override
  String get selectWarehouseFilterLabel => 'المستودع';

  @override
  String get allWarehousesLabel => 'جميع المستودعات';

  @override
  String get groupByFilterLabel => 'تجميع حسب';

  @override
  String get groupByCategory => 'الفئة';

  @override
  String get groupByEmployee => 'الموظف';

  @override
  String get groupByCostCenter => 'مركز التكلفة';

  @override
  String get allOwnersLabel => 'جميع المسؤولين';

  @override
  String get openGlReportLabel => 'فتح الأستاذ العام';

  @override
  String get quickActionsLabel => 'إجراءات سريعة';

  @override
  String get searchActivityHint => 'ابحث بالمرجع أو الوصف...';

  @override
  String get searchExpensesHint => 'ابحث برقم المطالبة أو الموظف أو الفئة...';

  @override
  String get approveClaimLabel => 'اعتماد';

  @override
  String get rejectClaimLabel => 'رفض';

  @override
  String get executiveDashboardTitle => 'لوحة التحكم المالية التنفيذية';

  @override
  String get executiveDashboardSubtitle =>
      'نظرة فورية على المؤشرات المالية والتشغيلية الرئيسية';

  @override
  String get viewAllLabel => 'عرض الكل';

  @override
  String get financialPerformanceYtd => 'الأداء المالي (منذ بداية العام)';

  @override
  String get operationalEfficiencyPipeline => 'الكفاءة التشغيلية وفرص المبيعات';

  @override
  String get operatingExpensesLabel => 'المصروفات التشغيلية';

  @override
  String get operatingRevenueLabel => 'الإيرادات التشغيلية';

  @override
  String get cashAtBankLabel => 'النقد في البنك';

  @override
  String get openCrmPipelineLabel => 'مبيعات CRM المفتوحة';

  @override
  String get activeOpportunitiesCount => 'فرص نشطة';

  @override
  String get inventoryValuationLabel => 'تقييم المخزون';

  @override
  String get stockHealthyLabel => 'مستويات المخزون سليمة';

  @override
  String get itemsBelowReorderLabel => 'أصناف دون حد إعادة الطلب';

  @override
  String get overdueTasksLabel => 'مهام متأخرة';

  @override
  String get requireFollowUpLabel => 'تتطلب متابعة';

  @override
  String get monthlyRevenueVsExpenses => 'الإيرادات مقابل المصروفات الشهرية';

  @override
  String get last6MonthsLabel => 'آخر 6 أشهر';

  @override
  String get receivablesAgeingBuckets => 'أعمار الذمم المدينة';

  @override
  String get viewReportLabel => 'عرض التقرير';

  @override
  String get totalOutstandingArLabel => 'إجمالي الذمم المدينة المستحقة';

  @override
  String get currentNotOverdueLabel => 'حالي (غير مستحق)';

  @override
  String get days1To30OverdueLabel => 'متأخر 1 — 30 يوماً';

  @override
  String get days31To60OverdueLabel => 'متأخر 31 — 60 يوماً';

  @override
  String get days61To90OverdueLabel => 'متأخر 61 — 90 يوماً';

  @override
  String get over90DaysLabel => 'أكثر من 90 يوماً';

  @override
  String get recentTransactionsLabel => 'أحدث المعاملات';

  @override
  String get noRecentTransactionsLabel => 'لا توجد معاملات حديثة مسجلة';

  @override
  String get erpVersionTag => 'ERP v2.0';

  @override
  String get navOverviewLabel => 'نظرة عامة';

  @override
  String get navExecutiveDashboardLabel => 'لوحة التحكم التنفيذية';

  @override
  String get navBankingTreasuryLabel => 'البنوك والخزينة';

  @override
  String get navFinancialReportsLabel => 'التقارير المالية';

  @override
  String get navCrmPipelineLabel => 'المبيعات والفرص';

  @override
  String get navSalesPipelineLabel => 'مسار المبيعات';

  @override
  String get navLeadsManagementLabel => 'إدارة العملاء المحتملين';

  @override
  String get navSalesArLabel => 'المبيعات والذمم المدينة';

  @override
  String get navCustomerAccountsLabel => 'حسابات العملاء';

  @override
  String get navPurchasesApLabel => 'المشتريات والذمم الدائنة';

  @override
  String get navNewVendorBillLabel => 'فاتورة مورد جديدة';

  @override
  String get navVendorAccountsLabel => 'حسابات الموردين';

  @override
  String get navInventoryStockLabel => 'المخزون والمستودعات';

  @override
  String get navStockOverviewLabel => 'ملخص المخزون';

  @override
  String get navExpensesApprovalsLabel => 'المصروفات والموافقات';

  @override
  String get navApprovalQueueLabel => 'قائمة الموافقات';

  @override
  String get navGeneralLedgerLabel => 'الأستاذ العام';

  @override
  String get navLedgerEnquiryLabel => 'استعلام الأستاذ العام';

  @override
  String get navAdministrationLabel => 'الإدارة';

  @override
  String get navUsersAccessLabel => 'المستخدمون والصلاحيات';

  @override
  String get navRolesPermissionsLabel => 'الأدوار والأذونات';

  @override
  String get navFiscalYearsPeriodsLabel => 'السنوات والفترات المالية';

  @override
  String get navMasterSetupLabel => 'البنوك والضرائب والإعدادات';

  @override
  String get reconSubtitle =>
      'مطابقة بنود كشف الحساب البنكي مع قيود الأستاذ العام لضمان عدم وجود فروقات';

  @override
  String get autoMatchTransactionsLabel => 'مطابقة تلقائية للمعاملات';

  @override
  String get finalizeLockReconLabel => 'اعتماد وقفل التسوية';

  @override
  String get bankAccountLabel => 'الحساب البنكي';

  @override
  String get statementCutOffDateLabel => 'تاريخ إغلاق الكشف';

  @override
  String get endingStatementBalanceLabel => 'الرصيد الختامي للكشف';

  @override
  String get refreshReconciliationLabel => 'تحديث التسوية';

  @override
  String get startReconciliationLabel => 'بدء التسوية';

  @override
  String get statementBalanceLabel => 'رصيد كشف البنك';

  @override
  String get perImportedStatementLabel => 'حسب كشف الحساب المستورد';

  @override
  String get clearedBookBalanceLabel => 'الرصيد الدفتري المطابق';

  @override
  String get clearedLedgerBalanceLabel => 'رصيد الأستاذ المطابق';

  @override
  String get reconciliationDifferenceLabel => 'فرق التسوية';

  @override
  String get strictlyBalancedLabel => 'متوازن تماماً (0.00)';

  @override
  String get unreconciledDifferenceLabel => 'فرق غير مطابق';

  @override
  String get reconciliationStatusLabel => 'حالة التسوية';

  @override
  String get statementTransactionsLabel => 'معاملات كشف البنك';

  @override
  String get bookTransactionsLabel => 'المعاملات الدفترية';

  @override
  String get recordsCountLabel => 'سجلات';

  @override
  String get confirmMatchLabel => 'تأكيد المطابقة';

  @override
  String get clearMatchLabel => 'إلغاء المطابقة';

  @override
  String get bankFeeLabel => 'رسوم بنكية';

  @override
  String get quickBankFeeTitle => 'قيد رسوم بنكية سريع';

  @override
  String get createEntryAndMatchLabel => 'إنشاء قيد ومطابقة';

  @override
  String get voucherEntryNoRefLabel => 'رقم القيد / السند / المرجع';

  @override
  String get navStockValuationLabel => 'تقييم المخزون';

  @override
  String get navProfitLossLabel => 'الأرباح والخسائر';

  @override
  String get navVatReturnLabel => 'إقرار ضريبة القيمة المضافة 201';

  @override
  String get exportExcel => 'تصدير Excel';

  @override
  String get comparePeriodFieldLabel => 'فترة المقارنة';

  @override
  String get fromDateLabel => 'من تاريخ';

  @override
  String get toDateLabel => 'إلى تاريخ';

  @override
  String get pipelineTitleLabel => 'مسار فرص المبيعات';

  @override
  String get pipelineSubtitleLabel =>
      'تتبع الصفقات عبر مراحل التقدم من التأهيل إلى الإغلاق';

  @override
  String get kanbanLabel => 'كانبان';

  @override
  String get newProspectLeadLabel => 'عميل محتمل جديد';

  @override
  String get activeDealsInNegotiationHint => 'صفقات نشطة قيد التفاوض';

  @override
  String get probabilityAdjustedRevenueHint =>
      'الإيرادات المعدلة حسب الاحتمالية';

  @override
  String get closedRevenueBookedHint => 'الإيرادات المغلقة المسجلة';

  @override
  String get winRateLabel => 'معدل الفوز';

  @override
  String get wonVsClosedRatioHint => 'نسبة الصفقات الرابحة إلى المغلقة';

  @override
  String get dragDealsHereLabel => 'اسحب الصفقات هنا';

  @override
  String get dealSingularLabel => 'صفقة';

  @override
  String get dealsPluralLabel => 'صفقات';

  @override
  String get searchDealsHint => 'ابحث عن الصفقات أو رقم الفرصة أو العميل...';

  @override
  String get allStagesLabel => 'جميع المراحل';

  @override
  String get noOpportunitiesMatchingFilters =>
      'لم يتم العثور على فرص مبيعات مطابقة للمرشحات الحالية.';

  @override
  String get viewDetailLabel => 'عرض التفاصيل';

  @override
  String get confirmDealWonTitle => 'تأكيد الفوز بالصفقة';

  @override
  String confirmDealWonPrompt(String title) {
    return 'هل أنت متأكد أنك تريد تحديد \"$title\" كصفقة رابحة؟';
  }

  @override
  String get yesMarkAsWonLabel => 'نعم، تحديد كرابحة';

  @override
  String get markDealLostTitle => 'تحديد الصفقة كخاسرة';

  @override
  String movingToLostPrompt(String title) {
    return 'أنت تنقل \"$title\" إلى مرحلة الخسارة.';
  }

  @override
  String get reasonForLostDealLabel => 'سبب خسارة الصفقة';

  @override
  String get lostReasonInputHint =>
      'مثال: سعر أقل من المنافس، إلغاء المشروع، تقليص الميزانية...';

  @override
  String get confirmLostLabel => 'تأكيد الخسارة';

  @override
  String get importLeadsFromCsvTitle => 'استيراد العملاء المحتملين من CSV';

  @override
  String get importLeadsModalDesc =>
      'قم برفع ملف CSV يحتوي على العملاء المحتملين. سيتم إنشاء جهات الاتصال ووضعها في قائمة الانتظار الجديدة.';

  @override
  String get downloadSampleCsvTemplateLabel => 'تنزيل نموذج CSV';

  @override
  String get uploadAndImportLabel => 'رفع واستيراد';

  @override
  String get importingLabel => 'جاري الاستيراد...';

  @override
  String get importSummaryLabel => 'ملخص الاستيراد';

  @override
  String get viewLeadsQueueLabel => 'عرض قائمة العملاء المحتملين';

  @override
  String get saveDealLabel => 'حفظ الصفقة';

  @override
  String get titleRequiredError => 'العنوان مطلوب';

  @override
  String get selectCustomerOptional => '-- اختر العميل (اختياري) --';

  @override
  String get valueLabel => 'القيمة';

  @override
  String get invalidAmount => 'مبلغ غير صالح';

  @override
  String get expectedCloseDateLabel => 'تاريخ الإغلاق المتوقع';

  @override
  String get titleLabel => 'العنوان';

  @override
  String get stageLabel => 'المرحلة';

  @override
  String get closeDateLabel => 'تاريخ الإغلاق';

  @override
  String get unassignedLabel => 'غير معيّن';

  @override
  String get leadQueueTitle => 'قائمة إدارة العملاء المحتملين';

  @override
  String get leadQueueSubtitle => 'التقاط وتأهيل وتحويل فرص المبيعات المحتملة';

  @override
  String get allStatusesLabel => 'جميع الحالات';

  @override
  String get filterActionLabel => 'تصفية';

  @override
  String get contactPersonLabel => 'جهة الاتصال';

  @override
  String get companyLabel => 'الشركة';

  @override
  String get createdLabel => 'تاريخ الإنشاء';

  @override
  String get inspectLabel => 'معاينة';

  @override
  String get countryCodeLabel => 'رمز الدولة';

  @override
  String get saveLeadLabel => 'حفظ العميل المحتمل';

  @override
  String get quotesSubtitle =>
      'إنشاء وإرسال وتحويل عروض الأسعار التجارية الرسمية';

  @override
  String get salesQuotationsTitle => 'عروض أسعار المبيعات';

  @override
  String get quoteDetailsTitle => 'تفاصيل عرض السعر';

  @override
  String get selectCustomerPlaceholder => '-- اختر العميل --';

  @override
  String get linkedOpportunityLabel => 'فرصة المبيعات المرتبطة';

  @override
  String get noOpportunityLinked => '-- لا توجد فرصة مرتبطة --';

  @override
  String get expiryDateLabel => 'تاريخ الانتهاء';

  @override
  String get lineItemsTitle => 'بنود عرض السعر';

  @override
  String get customNonInventoryLabel => 'مخصص / غير مخزني';

  @override
  String get lineItemDescriptionHint => 'وصف البند...';

  @override
  String get standard5VatLabel => 'ضريبة القيمة المضافة القياسية 5%';

  @override
  String get subtotalNetLabel => 'المجموع الفرعي (الصافي)';

  @override
  String get vatTax5Label => 'ضريبة القيمة المضافة (5%):';

  @override
  String get grandTotalColonLabel => 'الإجمالي الكلي:';

  @override
  String get commercialQuotationsDirectory => 'دليل عروض الأسعار التجارية';

  @override
  String get newQuoteShortLabel => 'عرض سعر جديد';

  @override
  String get viewInSalesLabel => 'عرض في المبيعات';

  @override
  String get minOneLineWarning =>
      'يجب أن يحتوي عرض السعر على بند واحد على الأقل';

  @override
  String get pendingDispatchPostingHint => 'بانتظار الإرسال والترحيل';

  @override
  String get openCustomerBalancesHint => 'أرصدة العملاء المفتوحة';

  @override
  String get overdueBalanceTitle => 'الرصيد المتأخر';

  @override
  String get pastDuePaymentTermsHint => 'تجاوز شروط الدفع';

  @override
  String get paidThisMonthTitle => 'المدفوع هذا الشهر';

  @override
  String get currentMonthCollectionsHint => 'تحصيلات الشهر الحالي';

  @override
  String get invoiceNumberCol => 'رقم الفاتورة';

  @override
  String get typeCol => 'النوع';

  @override
  String get amountPaidCol => 'المبلغ المدفوع';

  @override
  String get actionsCol => 'الإجراءات';

  @override
  String get pdfShortLabel => 'ملف PDF';

  @override
  String get voidShortLabel => 'إلغاء';

  @override
  String get sendShortLabel => 'إرسال';

  @override
  String get noInvoicesHint => 'أنشئ أول فاتورة ضريبية أو عدّل مرشحات البحث.';

  @override
  String get createInvoiceBtn => 'إنشاء فاتورة';

  @override
  String get voidWarningText =>
      'تحذير: سيؤدي إلغاء هذه الفاتورة إلى إنشاء قيد عكسي تلقائي في دفتر الأستاذ العام وإبطال أي رصيد مستحق.';

  @override
  String get reasonForVoidingLabel => 'سبب الإلغاء';

  @override
  String get confirmVoidBtn => 'تأكيد الإلغاء';

  @override
  String get issueWarehouseLabel => 'مستودع الصرف';

  @override
  String get narrationNotesLabel => 'البيان / شروط الدفع / الملاحظات';

  @override
  String get saveInvoiceBtn => 'حفظ الفاتورة';

  @override
  String get downloadTaxInvoicePdfBtn => 'تنزيل PDF الفاتورة الضريبية';

  @override
  String get postToGeneralLedgerBtn => 'ترحيل إلى دفتر الأستاذ العام';

  @override
  String get minOneInvoiceLineWarning =>
      'يجب أن تحتوي الفاتورة على بند واحد على الأقل.';

  @override
  String get newCustomerReceiptTitle => 'سند قبض عميل جديد';

  @override
  String get receiptsSubtitle =>
      'تسجيل التحصيلات والإيداعات البنكية وتسويات الفواتير';

  @override
  String get receiptHeaderTitle => 'رأس سند القبض';

  @override
  String get openInvoicesAllocationTitle => 'الفواتير المفتوحة وتوزيع التسوية';

  @override
  String get openInvoicesAllocationSubtitle =>
      'التخصيص التلقائي للأقدم أولاً مفعّل. يمكنك تعديل مبالغ التخصيص يدوياً لكل فاتورة.';

  @override
  String get selectCustomerPrompt =>
      'يرجى اختيار عميل أعلاه لعرض فواتيره المفتوحة.';

  @override
  String get glPostingBadge => 'ترحيل الأستاذ العام';

  @override
  String get unappliedCreditNoteHint =>
      'سيتم تسجيل المبلغ غير المخصص كدفعة مقدمة / رصيد للعميل.';

  @override
  String get referenceChequeLabel => 'المرجع / رقم الشيك';

  @override
  String get billSupplierDetailsTitle => 'تفاصيل الفاتورة والمورد';

  @override
  String get selectVendorPlaceholder => '-- اختر المورد --';

  @override
  String get destinationWarehouseLabel => 'المستودع الوجهة';

  @override
  String get expenseAllocationLineItemsTitle =>
      'توزيع المصروفات وبنود الفاتورة';

  @override
  String get billNotesRemarksTitle => 'ملاحظات وتفاصيل الفاتورة';

  @override
  String get saveVendorBillBtn => 'حفظ فاتورة المورد';

  @override
  String get minOneBillLineWarning =>
      'يجب أن تحتوي الفاتورة على بند واحد على الأقل.';

  @override
  String get newVendorPaymentTitle => 'دفعة مورد جديدة';

  @override
  String get paymentsSubtitle =>
      'معالجة سندات الصرف وتسوية فواتير الموردين المستحقة';

  @override
  String get paymentHeaderTitle => 'رأس الدفعة';

  @override
  String get paymentAccountLabel => 'حساب الدفع (بنك / نقد)';

  @override
  String get payAmountLabel => 'مبلغ الدفع';

  @override
  String get openBillsAllocationTitle =>
      'فواتير الموردين المفتوحة وتوزيع التسوية';

  @override
  String get openBillsAllocationSubtitle =>
      'التخصيص التلقائي للأقدم أولاً مفعّل. يمكنك تعديل مبالغ التخصيص يدوياً لكل فاتورة.';

  @override
  String get selectVendorPrompt =>
      'يرجى اختيار مورد أعلاه لتحميل الفواتير والمستحقات المفتوحة.';

  @override
  String get unappliedAdvanceNoteHint =>
      'سيتم ترحيل المبلغ غير المخصص كدفعة مقدمة / رصيد للمورد.';

  @override
  String get paymentDateLabel => 'تاريخ الدفع';

  @override
  String get stockOverviewTitle => 'نظرة عامة على المخزون';

  @override
  String get stockOverviewSubtitle =>
      'مراقبة مستويات المخزون وتنبيهات إعادة الطلب وتوزيع المستودعات';

  @override
  String get newCatalogItem => 'صنف كتالوج جديد';

  @override
  String get acrossAllWarehouses => 'عبر جميع المستودعات';

  @override
  String get catalogInventoryItems => 'أصناف مخزون الكتالوج';

  @override
  String get needsReplenishment => 'يحتاج إلى إعادة تزويد';

  @override
  String get zeroAvailableQuantity => 'كمية متاحة صفرية';

  @override
  String get searchBySkuBarcodeName =>
      'ابحث بواسطة SKU أو الباركود أو اسم الصنف...';

  @override
  String get allStock => 'كل المخزون';

  @override
  String get skuCode => 'رمز SKU';

  @override
  String get warehousesCol => 'المستودعات';

  @override
  String get standardCost => 'التكلفة القياسية';

  @override
  String get stockValueCol => 'قيمة المخزون';

  @override
  String get generalLedgerEnquiry => 'استعلام دفتر الأستاذ العام';

  @override
  String get uncategorized => 'غير مصنف';

  @override
  String get noInventoryItemsMatching =>
      'لم يتم العثور على أصناف مخزون مطابقة لمعاييرك.';

  @override
  String get stockMovementLedger => 'دفتر حركات المخزون';

  @override
  String get allLocations => 'جميع المواقع';

  @override
  String get currentOnHand => 'المتاح حالياً';

  @override
  String get totalValue => 'القيمة الإجمالية';

  @override
  String get noStockMovementsPeriod =>
      'لا توجد حركات مخزون مسجلة لهذا الصنف في الفترة المحددة.';

  @override
  String get runningBalance => 'الرصيد التراكمي';

  @override
  String get unitCostCol => 'تكلفة الوحدة';

  @override
  String get totalCostCol => 'التكلفة الإجمالية';

  @override
  String get nameCol => 'الاسم';

  @override
  String get fromLabel => 'من';

  @override
  String get toLabel => 'إلى';

  @override
  String get qtyCol => 'الكمية';

  @override
  String get adjustmentsSubtitle =>
      'تسجيل تسويات الجرد الفعلي والشطب والتلفيات';

  @override
  String get adjustmentDetails => 'تفاصيل التسوية';

  @override
  String get adjustmentDateLabel => 'تاريخ التسوية';

  @override
  String get selectWarehousePlaceholder => '-- اختر المستودع --';

  @override
  String get reasonCodeLabel => 'رمز السبب';

  @override
  String get reasonDamaged => 'تالف / فاسد';

  @override
  String get reasonTheft => 'سرقة / نقص';

  @override
  String get reasonOpening => 'رصيد افتتاحي';

  @override
  String get adjustmentGlAccountLabel => 'حساب الأستاذ للتسوية';

  @override
  String get selectAdjustmentAccountPlaceholder => '-- اختر حساب التسوية --';

  @override
  String get adjustmentNotesPlaceholder =>
      'سبب التسوية أو ملاحظات الجرد الفعلي أو نتائج الفروقات...';

  @override
  String get scanBarcodeExactHint => 'امسح الباركود أو اكتب رمز SKU...';

  @override
  String get selectItemToAddPlaceholder => '-- اختر صنفاً للإضافة... --';

  @override
  String get loadEntireWarehouseBtn => 'تحميل المستودع بالكامل للجرد';

  @override
  String get countedItemsTitle => 'الأصناف المعدودة والفروقات';

  @override
  String get recordsSuffix => 'سجلات';

  @override
  String get differenceCol => 'الفرق';

  @override
  String get unitPriceCol => 'سعر الوحدة';

  @override
  String get valueImpactCol => 'أثر القيمة';

  @override
  String get noAdjustmentItemsMsg =>
      'لا توجد أصناف في هذه التسوية بعد. امسح باركود أو ابحث عن صنف أو حمّل المستودع بالكامل.';

  @override
  String get stockEffectSummary => 'ملخص أثر المخزون';

  @override
  String get totalShortage => 'إجمالي العجز';

  @override
  String get totalSurplus => 'إجمالي الفائض';

  @override
  String get netImpact => 'الأثر الصافي';

  @override
  String get journalEntryPreview => 'معاينة القيد المحاسبي';

  @override
  String get countedMatchSystemMsg =>
      'الكميات المعدودة تطابق كميات النظام — لا يلزم ترحيل محاسبي.';

  @override
  String get completeRequiredAdjustmentMsg =>
      'يرجى إكمال جميع الحقول المطلوبة وإضافة سطر واحد على الأقل.';

  @override
  String get adjustmentSavedMsg => 'تم حفظ مسودة تسوية المخزون بنجاح.';

  @override
  String get adjustmentPostedMsg =>
      'تم ترحيل تسوية المخزون إلى دفتر الأستاذ العام بنجاح.';

  @override
  String get addLineBtn => 'إضافة سطر';

  @override
  String get transfersSubtitle => 'نقل دفعات المخزون بين المستودعات الداخلية';

  @override
  String get savingDraft => 'جارٍ الحفظ...';

  @override
  String get saveAndDispatch => 'حفظ وإرسال';

  @override
  String get dispatching => 'جارٍ الإرسال...';

  @override
  String get transferLocations => 'مواقع النقل';

  @override
  String get transferDateLabel => 'تاريخ النقل';

  @override
  String get sourceWarehouseLabel => 'المستودع المصدر';

  @override
  String get selectSourceWarehouse => 'اختر المستودع المصدر';

  @override
  String get selectDestinationWarehouse => 'اختر المستودع الوجهة';

  @override
  String get sourceTag => '(المصدر)';

  @override
  String get destinationDifferentMsg =>
      'يجب أن يكون المستودع المصدر والمستودع الوجهة مختلفين.';

  @override
  String get transferNotesLabel => 'ملاحظات النقل / مرجع الشحنة';

  @override
  String get transferNotesPlaceholder =>
      'رقم بوليصة الشحن أو تفاصيل السائق أو مبرر النقل الداخلي...';

  @override
  String get itemsToTransferTitle => 'الأصناف المراد نقلها';

  @override
  String get addItemLine => 'إضافة سطر صنف';

  @override
  String get sourceAvailableCol => 'المتاح بالمصدر';

  @override
  String get transferQuantityCol => 'كمية النقل';

  @override
  String get selectItemPrompt => 'اختر صنفاً...';

  @override
  String get exceedsAvailableStock => 'يتجاوز المخزون المتاح';

  @override
  String get totalUnitsCol => 'إجمالي الوحدات';

  @override
  String get stockImpactNote =>
      'سيتم خصم المخزون من المستودع المصدر عند الإرسال (حالة قيد النقل) وإضافته إلى المستودع الوجهة عند تأكيد استلام التسليم.';

  @override
  String get atLeastOneTransferLineMsg => 'مطلوب سطر نقل واحد على الأقل.';

  @override
  String get selectItemEachLineMsg => 'يرجى اختيار صنف لكل سطر نقل.';

  @override
  String get duplicateTransferItemMsg =>
      'تم اكتشاف أصناف مكررة في أسطر النقل. يرجى دمج الكميات في سطر واحد.';

  @override
  String get insufficientTransferStockMsg =>
      'صنف واحد أو أكثر يتجاوز الكمية المتاحة في المستودع المصدر.';

  @override
  String get transferDraftSavedMsg => 'تم إنشاء مسودة نقل المخزون بنجاح.';

  @override
  String get transferDispatchedMsg =>
      'تم إرسال نقل المخزون بنجاح. تم تحويل المخزون إلى قيد النقل.';

  @override
  String get expenseClaimsTitle => 'مطالبات تعويض المصروفات';

  @override
  String get expenseClaimsSubtitle => 'مراجعة واعتماد وتعويض مصروفات الموظفين';

  @override
  String get newExpenseClaimBtn => 'مطالبة مصروف جديدة';

  @override
  String get postedSpendLabel => 'الإنفاق المرحّل';

  @override
  String get recognizedGlExpense => 'مصروف دفتر الأستاذ المعترف به';

  @override
  String get awaitingApprovalLabel => 'بانتظار الاعتماد';

  @override
  String get claimsPendingReviewSuffix => 'مطالبة قيد المراجعة';

  @override
  String get owedToEmployeesLabel => 'المستحق للموظفين';

  @override
  String get approvedClaimsSuffix => 'مطالبة معتمدة';

  @override
  String get topExpenseCategoryLabel => 'أعلى فئة مصروفات';

  @override
  String get searchExpenseHint =>
      'ابحث برقم المصروف، الموظف، المستفيد، الوصف...';

  @override
  String get allStatuses => 'جميع الحالات';

  @override
  String get claimantPayeeCol => 'الموظف / المستفيد';

  @override
  String get categoryDescriptionCol => 'الفئة / الوصف';

  @override
  String get netCol => 'الصافي';

  @override
  String get noExpensesFoundTitle => 'لم يتم العثور على مصروفات';

  @override
  String get noExpensesFoundDesc =>
      'لا توجد مطالبات مصروفات مطابقة للتبويب أو معايير التصفية المحددة.';

  @override
  String get createNewClaimBtn => 'إنشاء مطالبة جديدة';

  @override
  String get rejectSelectedBtn => 'رفض المحدد';

  @override
  String get reimburseModalTitle => 'تعويض مطالبات الموظفين المعتمدة';

  @override
  String get paymentBankCashAccount => 'حساب البنك / النقد للدفع';

  @override
  String get confirmAndReimburse => 'تأكيد وتعويض';

  @override
  String get attachedReceiptsTitle => 'الإيصالات والفواتير المرفقة';

  @override
  String get approvalHistoryTitle => 'سجل الاعتمادات';

  @override
  String get rejectionReasonLabel => 'سبب الرفض';

  @override
  String get backToExpenses => 'العودة إلى المصروفات';

  @override
  String get claimSubtitle =>
      'تقديم المصروفات للتعويض أو تسجيل الإنفاق المباشر للشركة';

  @override
  String get policyNoticeTitle => 'إشعار سياسة مصروفات الشركة';

  @override
  String get missingReceiptNotice => 'متطلب إيصال مفقود:';

  @override
  String get perClaimLimitNotice => 'تجاوز حد المطالبة:';

  @override
  String get policyAlertHint =>
      'يرجى رفع الإيصالات في اللوحة اليمنى أو تعديل المبالغ للالتزام بحدود المصروفات.';

  @override
  String get expensePaymentTypeLabel => 'نوع دفع المصروف:';

  @override
  String get employeeReimbursableTitle => 'قابل للتعويض للموظف';

  @override
  String get employeeReimbursableDesc => 'مطالبة بالإنفاق الشخصي لاسترداده';

  @override
  String get companyPaidTitle => 'مدفوع من الشركة';

  @override
  String get companyPaidDesc =>
      'مدفوع مباشرة من بنك الشركة أو النقد أو البطاقة';

  @override
  String get employeeClaimantLabel => 'الموظف (صاحب المطالبة)';

  @override
  String get paidFromAccountLabel => 'المدفوع من (بنك / نقد / بطاقة)';

  @override
  String get merchantPayeeLabel => 'اسم التاجر / المستفيد';

  @override
  String get merchantPlaceholder => 'مثال: طيران الإمارات، أدنوك، زووم...';

  @override
  String get expenseDateLabel => 'تاريخ المصروف';

  @override
  String get expenseLineItemsTitle => 'بنود المصروف';

  @override
  String get expenseLineItemsSubtitle =>
      'حدد الفئات والأوصاف والمبالغ ورموز ضريبة القيمة المضافة';

  @override
  String get billableCustomerCol => 'عميل قابل للفوترة';

  @override
  String get vatCodeCol => 'رمز الضريبة';

  @override
  String get recoverableVatLabel => 'ضريبة المدخلات القابلة للاسترداد';

  @override
  String get receiptUploadTitle => 'رفع الإيصال';

  @override
  String get receiptUploadSubtitle =>
      'أرفق صورة الإيصال أو فاتورة PDF للتحقق من السياسة';

  @override
  String get dragDropReceiptText => 'اسحب وأفلت ملفات الإيصال هنا، أو';

  @override
  String get browseFilesBtn => 'تصفح الملفات';

  @override
  String get approvalFlowTitle => 'مسار الاعتماد';

  @override
  String get approvalFlowSubtitle =>
      'مسار الاعتماد المحدد بناءً على حد الإنفاق';

  @override
  String get lineManagerApprovalTitle => 'اعتماد المدير المباشر';

  @override
  String get lineManagerApprovalDesc => 'التحقق الإداري من المصروف';

  @override
  String get financeReviewTitle => 'مراجعة المالية';

  @override
  String get financeRequiredDesc => 'مطلوب (المطالبة > AED 2,000)';

  @override
  String get financeNotRequiredDesc => 'متجاوز (المطالبة ≤ AED 2,000)';

  @override
  String get postingSettlementTitle => 'الترحيل والتسوية';

  @override
  String get postDirectGlDesc => 'ترحيل مباشر إلى دفتر الأستاذ العام';

  @override
  String get batchReimbursementDesc => 'في قائمة انتظار تعويض الموظف';

  @override
  String get simulatedGlSubtitle =>
      'قيود دفتر الأستاذ العام المحاكاة عند الترحيل';

  @override
  String get enterItemsToPreview =>
      'أدخل مبالغ بنود المصروف لمعاينة القيود المحاسبية.';

  @override
  String get coaSubtitle => 'إنشاء ومراجعة قيود اليومية اليدوية مزدوجة القيد';

  @override
  String get classificationCol => 'التصنيف';

  @override
  String get headerGroupLabel => 'مجموعة رئيسية';

  @override
  String get transactionalLabel => 'حساب معاملات';

  @override
  String get statusInactive => 'غير نشط';

  @override
  String get importAccountsBtn => 'استيراد الحسابات';

  @override
  String get journalsSubtitle =>
      'إنشاء ومراجعة سندات القيود المحاسبية المزدوجة اليدوية';

  @override
  String get sourceLabel => 'المصدر';

  @override
  String get voucherNumberCol => 'رقم السند';

  @override
  String showingEntriesPage(int count, int total, int page, int totalPages) {
    return 'عرض $count من $total قيد (صفحة $page من $totalPages)';
  }

  @override
  String get previousLabel => 'السابق';

  @override
  String get journalEntryTitle => 'قيد اليومية';

  @override
  String get rateLabel => 'سعر الصرف';

  @override
  String get reversalOfLabel => 'عكس القيد رقم';

  @override
  String entryNumberLabel(int id) {
    return 'قيد #$id';
  }

  @override
  String get journalLinesTitle => 'بنود القيد';

  @override
  String get postThisEntryLabel => 'ترحيل القيد';

  @override
  String get reversalLabel => 'قيد عكسي';

  @override
  String get reverseJournalTitle => 'عكس قيد اليومية';

  @override
  String get reversalWarningMsg =>
      'سيؤدي هذا الإجراء إلى إلغاء القيد وإنشاء قيد عكسي مرتبط ومزدوج بالدفتر العام.';

  @override
  String get reversalReasonLabel => 'سبب عكس القيد (اختياري):';

  @override
  String get reversalReasonPlaceholder => 'مثال: خطأ في الفوترة، مرتجع عميل';

  @override
  String get confirmReversalBtn => 'تأكيد القيد العكسي';

  @override
  String confirmPostJournalMsg(String entryNo) {
    return 'هل أنت متأكد من رغبتك في ترحيل قيد اليومية $entryNo؟';
  }

  @override
  String journalEntryPostedMsg(String entryNo) {
    return 'تم ترحيل قيد اليومية $entryNo بنجاح.';
  }

  @override
  String journalEntryReversedMsg(String entryNo) {
    return 'تم إنشاء القيد العكسي $entryNo وإلغاء القيد الأصلي.';
  }

  @override
  String get viewLinesTooltip => 'عرض البنود';

  @override
  String get editDraftEntryTooltip => 'تعديل مسودة القيد';

  @override
  String get reverseBtn => 'عكس';

  @override
  String get postBtn => 'ترحيل';

  @override
  String get sourceTypeManual => 'يدوي';

  @override
  String get sourceTypeInvoice => 'فاتورة مبيعات';

  @override
  String get sourceTypeBill => 'فاتورة مورد';

  @override
  String get sourceTypeReceipt => 'سند قبض';

  @override
  String get sourceTypePayment => 'سند صرف';

  @override
  String get sourceTypeCreditNote => 'إشعار دائن';

  @override
  String get sourceTypeExpense => 'طلب مصروفات';

  @override
  String get sourceTypeReimbursement => 'صرف مستحقات';

  @override
  String get sourceTypeStockAdjustment => 'تسوية مخزون';

  @override
  String get sourceTypeStockTransfer => 'مناقلة مخزنية';

  @override
  String get sourceTypeOpening => 'رصيد افتتاحي';

  @override
  String get sourceTypeClosing => 'إقفال دوري';

  @override
  String get voucherHeaderTitle => 'بيانات السند';

  @override
  String get referencePlaceholder => 'مثال: INV-902، إشعار بنكي';

  @override
  String get addEntryLineBtn => 'إضافة سطر محاسبي';

  @override
  String get selectGlAccountPlaceholder => '-- اختر الحساب المالي --';

  @override
  String get allOptionPlaceholder => '-- الكل --';

  @override
  String balancedWithTotalMsg(String total) {
    return 'متزن (الإجمالي: $total)';
  }

  @override
  String outOfBalanceByMsg(String diff) {
    return 'غير متزن بفارق $diff';
  }

  @override
  String get enterDebitCreditMsg => 'أدخل مبالغ المدين والدائن';

  @override
  String onlyDraftEditableMsg(String status) {
    return 'يمكن تعديل قيود المسودة فقط. الحالة الحالية: $status';
  }

  @override
  String journalEntrySavedMsg(String entryNo, String action) {
    return 'تم $action قيد اليومية $entryNo بنجاح.';
  }

  @override
  String get actionPosted => 'ترحيل';

  @override
  String get actionUpdated => 'تحديث';

  @override
  String get actionSavedAsDraft => 'حفظ كمسودة';

  @override
  String get entryDateLabel => 'تاريخ القيد';

  @override
  String get ledgerEnquiryTitle => 'استعلام دفتر الأستاذ العام';

  @override
  String get ledgerEnquirySubtitle =>
      'كشف تفصيلي لحركات الحسابات مع الرصيد التراكمي المتحرك';

  @override
  String get generateReportBtn => 'إنشاء التقرير';

  @override
  String beforeDateLabel(String date) {
    return 'قبل تاريخ $date';
  }

  @override
  String closingBalanceAsOfLabel(String date, String balance) {
    return 'حتى تاريخ $date ($balance)';
  }

  @override
  String get sumOfDebitsLabel => 'مجموع الحركات المدينة';

  @override
  String get sumOfCreditsLabel => 'مجموع الحركات الدائنة';

  @override
  String get voucherEntryNoCol => 'رقم السند / القيد';

  @override
  String get calculatingLedgerMsg => 'جاري احتساب أرصدة دفتر الأستاذ العام...';

  @override
  String get companyIdentityTitle => 'الملف القانوني وإعدادات الشركة';

  @override
  String get companyIdentitySubtitle =>
      'تهيئة بيانات الكيان المسجل والرقم الضريبي وعملة الحسابات الأساسية';

  @override
  String get noLogoLabel => 'لا يوجد شعار';

  @override
  String get logoHintMsg => 'تحميل ملف PNG أو JPEG (الحد الأقصى 2 ميجابايت)';

  @override
  String get uploadLogoBtn => 'تحميل الشعار';

  @override
  String get changeLogoBtn => 'تغيير الشعار';

  @override
  String get removeLogoBtn => 'إزالة الشعار';

  @override
  String get logoInvalidTypeMsg => 'يُسمح فقط بصور PNG و JPEG.';

  @override
  String get logoTooLargeMsg => 'يجب ألا يتجاوز حجم ملف الشعار 2 ميجابايت.';

  @override
  String get trnVatLabel => 'الرقم الضريبي / رقم تسجيل ضريبة القيمة المضافة';

  @override
  String get baseAccountingCurrencyLabel => 'عملة المحاسبة الأساسية';

  @override
  String get corporateEmailLabel => 'البريد الإلكتروني للشركة';

  @override
  String get registeredOfficeAddressLabel => 'عنوان المقر المسجل';

  @override
  String get allowNegativeStockDesc =>
      'السماح بالأرصدة السالبة للمخزون في حركات الصرف وفواتير المبيعات';

  @override
  String get saveCompanyProfileBtn => 'حفظ بيانات الشركة';

  @override
  String get savingCompanyProfileBtn => 'جاري الحفظ...';

  @override
  String get companyProfileSavedMsg => 'تم حفظ بيانات الشركة والشعار بنجاح';

  @override
  String get countryAE => 'الإمارات العربية المتحدة (AE)';

  @override
  String get countrySA => 'المملكة العربية السعودية (SA)';

  @override
  String get countryUS => 'الولايات المتحدة (US)';

  @override
  String get countryGB => 'المملكة المتحدة (GB)';

  @override
  String get currencyAED => 'AED - درهم إماراتي';

  @override
  String get currencySAR => 'SAR - ريال سعودي';

  @override
  String get currencyUSD => 'USD - دولار أمريكي';

  @override
  String get currencyEUR => 'EUR - يورو';

  @override
  String get currencyGBP => 'GBP - جنيه إسترليني';

  @override
  String get month1 => 'يناير';

  @override
  String get month2 => 'فبراير';

  @override
  String get month3 => 'مارس';

  @override
  String get month4 => 'أبريل';

  @override
  String get month5 => 'مايو';

  @override
  String get month6 => 'يونيو';

  @override
  String get month7 => 'يوليو';

  @override
  String get month8 => 'أغسطس';

  @override
  String get month9 => 'سبتمبر';

  @override
  String get month10 => 'أكتوبر';

  @override
  String get month11 => 'نوفمبر';

  @override
  String get month12 => 'ديسمبر';

  @override
  String get consolidatingMetricsMsg =>
      'جاري تجميع المؤشرات المالية والتشغيلية...';

  @override
  String get failedToLoadDashboardMsg => 'تعذر تحميل بيانات لوحة المعلومات.';

  @override
  String get noMonthlyDataMsg => 'لا توجد بيانات مالية شهرية متاحة.';

  @override
  String forThePeriodMsg(String from, String to) {
    return 'عن الفترة من $from إلى $to';
  }

  @override
  String get generatingBtn => 'جاري الإنشاء...';

  @override
  String get exportFailedMsg => 'فشل التصدير';

  @override
  String reportExportedMsg(String format) {
    return 'تم تصدير التقرير بنجاح بصيغة $format';
  }

  @override
  String get failedToLoadReportMsg => 'تعذر تحميل بيانات التقرير.';

  @override
  String get noReportLinesMsg => 'لا توجد حركات في هذه الفترة.';

  @override
  String get vatBoxNoHeader => 'رقم الصندوق';

  @override
  String vatTaxableAmountHeader(String currency) {
    return 'المبلغ الخاضع للضريبة ($currency)';
  }

  @override
  String vatTaxHeader(String currency) {
    return 'الضريبة ($currency)';
  }

  @override
  String get vatOnSalesSection =>
      'ضريبة القيمة المضافة على المبيعات وكافة المخرجات';

  @override
  String get vatStandardRatedSupplies =>
      'التوريدات الخاضعة للنسبة الأساسية (5%)';

  @override
  String get vatReverseChargeSupplies =>
      'التوريدات الخاضعة لآلية الاحتساب العكسي';

  @override
  String get vatZeroRatedSupplies => 'التوريدات الخاضعة للنسبة الصفرية (0%)';

  @override
  String get vatExemptSupplies => 'التوريدات المعفاة';

  @override
  String get vatTotalOutputTaxDue => 'إجمالي ضريبة المخرجات المستحقة';

  @override
  String get vatOnExpensesSection =>
      'ضريبة القيمة المضافة على المصروفات وكافة المدخلات';

  @override
  String get vatStandardRatedExpenses =>
      'المصروفات الخاضعة للنسبة الأساسية (5%)';

  @override
  String get vatTotalRecoverableInputTax =>
      'إجمالي ضريبة المدخلات القابلة للاسترداد';

  @override
  String get vatBox13NetVat =>
      'الصندوق 13: صافي ضريبة القيمة المضافة المستحقة للسداد / (للاسترداد)';

  @override
  String filterPeriodLabel(String from, String to) {
    return 'فترة التقرير: $from - $to';
  }

  @override
  String get stockValuationTitle => 'تقرير تقييم المخزون';

  @override
  String get skuCodeCol => 'رمز الصنف (SKU)';

  @override
  String get itemNameCol => 'اسم الصنف';

  @override
  String get qtyOnHandCol => 'الكمية المتوفرة';

  @override
  String get avgCostCol => 'متوسط التكلفة';

  @override
  String totalValuationCol(String currency) {
    return 'إجمالي تقييم المخزون ($currency)';
  }

  @override
  String grandTotalValuationLabel(int count) {
    return 'إجمالي تقييم المخزون العام ($count صنف)';
  }

  @override
  String warehouseAsOfSubtitle(String warehouse, String date) {
    return 'المستودع: $warehouse | حتى تاريخ: $date';
  }

  @override
  String get qtyShortLabel => 'الكمية';

  @override
  String get loadingStockSummaryMsg => 'جاري تحميل ملخص المخزون...';

  @override
  String get failedToLoadStockMsg => 'تعذر تحميل ملخص المخزون.';

  @override
  String get failedToLoadMovementsMsg => 'تعذر تحميل حركات المخزون.';

  @override
  String get allTypes => 'جميع الأنواع';

  @override
  String get noAccountsFound => 'لم يتم العثور على حسابات.';

  @override
  String get rootLevelOption => '-- المستوى الجذري (مجموعة رئيسية) --';

  @override
  String get savingAccount => 'جارٍ الحفظ...';

  @override
  String get pickCsvFile => 'اختر ملف CSV';

  @override
  String get importCoaHelpText =>
      'قم برفع أو لصق ملف CSV بالأعمدة: Code, Name, AccountType, NormalBalance, SubType. الأنواع المسموحة: ASSET, LIABILITY, EQUITY, INCOME, EXPENSE.';

  @override
  String get validStatus => 'صالح';

  @override
  String get invalidStatus => 'غير صالح';

  @override
  String get importedStatus => 'تم الاستيراد';

  @override
  String get failedStatus => 'فشل';

  @override
  String get readyForImport => 'جاهز للاستيراد';

  @override
  String get accountTypeAsset => 'الأصول (Asset)';

  @override
  String get accountTypeLiability => 'الالتزامات (Liability)';

  @override
  String get accountTypeEquity => 'حقوق الملكية (Equity)';

  @override
  String get accountTypeIncome => 'الإيرادات (Income)';

  @override
  String get accountTypeExpense => 'المصروفات (Expense)';

  @override
  String get streetNameLabel => 'اسم الشارع';

  @override
  String get buildingNumberLabel => 'رقم المبنى';

  @override
  String get districtLabel => 'الحي';

  @override
  String get postalCodeLabel => 'الرمز البريدي';

  @override
  String get submitToZatcaLabel => 'إرسال إلى زاتكا';

  @override
  String get downloadZatcaXmlLabel => 'ملف ZATCA XML';

  @override
  String get zatcaStatusLabel => 'زاتكا';

  @override
  String get saudiNationalAddressTitle =>
      'العنوان الوطني السعودي والسجل التجاري (المرحلة الثانية من زاتكا)';

  @override
  String get crNumberLabel => 'رقم السجل التجاري';

  @override
  String get zatcaPhase2Title =>
      'الفوترة الإلكترونية - زاتكا (المرحلة الثانية)';

  @override
  String get zatcaPortalOtpLabel => 'رمز OTP لبوابة زاتكا';

  @override
  String get onboardWithZatcaLabel => 'الربط مع زاتكا';

  @override
  String get renewProductionCsidLabel => 'تجديد شهادة الإنتاج CSID';

  @override
  String get zatcaEnvironmentLabel => 'البيئة';

  @override
  String get icvCounterLabel => 'عداد ICV';

  @override
  String get loginFeatureVatInvoicing =>
      'فوترة ضريبية متوافقة مع ضريبة القيمة المضافة للهيئة الاتحادية للضرائب';

  @override
  String get loginFeatureBankRecon =>
      'تسوية آلية لكشوفات الحسابات المصرفية المتعددة';

  @override
  String get loginFeatureGeneralLedger =>
      'دفتر الأستاذ العام بالقيد المزدوج والأرباح والخسائر في الوقت الفعلي';

  @override
  String get noneZeroPct => 'بدون / 0%';

  @override
  String get taxInvoiceHeading => 'فاتورة ضريبية';

  @override
  String get creditNoteHeading => 'إشعار دائن';

  @override
  String get invoiceDefaultNotes =>
      'شكراً لتعاملكم معنا. يستحق السداد وفق الشروط المتفق عليها.';

  @override
  String get addressLabel => 'العنوان';

  @override
  String importedStatementLinesMsg(int count) {
    return 'تم استيراد $count سطر(أسطر) من كشف الحساب المصرفي';
  }

  @override
  String get bankChargesAccountLabel => '6150 - رسوم وعمولات الخدمات المصرفية';

  @override
  String get interestExpenseAccountLabel => '6160 - مصروفات الفوائد';

  @override
  String get fxLossAccountLabel => '6170 - خسائر فروق العملة';

  @override
  String get adminExpensesAccountLabel => '5210 - المصروفات الإدارية والعمومية';

  @override
  String get oppNoCol => 'رقم الفرصة';

  @override
  String get billingCurrencyLabel => 'عملة الفوترة';

  @override
  String importedCountLabel(int count) {
    return 'تم استيراد $count';
  }

  @override
  String skippedCountLabel(int count) {
    return 'تم تخطي $count';
  }

  @override
  String get rejectionReasonHint =>
      'مثال: فاتورة ضريبية صالحة مفقودة، تجاوز البدل اليومي، خارج السياسة...';

  @override
  String get claimTotalLabel => 'إجمالي المطالبة';

  @override
  String get commentLabel => 'تعليق';

  @override
  String get maxLabel => 'الحد الأقصى';

  @override
  String get nonBillableLabel => 'غير قابل للفوترة';

  @override
  String get billableLabel => 'قابل للفوترة';

  @override
  String get noTaxLabel => 'بدون ضريبة';

  @override
  String get lineLabel => 'بند';

  @override
  String scannedAndAddedMsg(String item) {
    return 'تم المسح والإضافة: $item';
  }

  @override
  String loadedItemsForCountMsg(int count, String warehouse) {
    return 'تم تحميل جميع الأصناف ($count) من $warehouse للجرد الفعلي.';
  }

  @override
  String errorSavingAdjustmentMsg(String error) {
    return 'خطأ في حفظ التسوية: $error';
  }

  @override
  String errorSavingTransferMsg(String error) {
    return 'خطأ في حفظ التحويل: $error';
  }

  @override
  String get inventoryAdjustmentsAccountLabel => '5150 تسويات المخزون';

  @override
  String get inventoryAssetAccountLabel => '1300 المخزون';

  @override
  String get zatcaProductionBadge => 'الإنتاج';

  @override
  String get zatcaComplianceBadge => 'الامتثال';

  @override
  String zatcaOnboardSuccessMsg(String env) {
    return 'تم الربط بنجاح مع زاتكا ($env).';
  }

  @override
  String get zatcaOnboardFailedMsg =>
      'فشل الربط مع زاتكا. يرجى التحقق من رمز OTP والرقم الضريبي وعنوان الشركة.';

  @override
  String get zatcaRenewSuccessMsg =>
      'تم تجديد شهادة الإنتاج CSID بنجاح دون إعادة تعيين عداد ICV/PIH.';

  @override
  String get zatcaRenewFailedMsg =>
      'فشل تجديد شهادة زاتكا CSID. يرجى التحقق من رمز OTP.';

  @override
  String get rejectQuotationConfirmTitle => 'رفض عرض السعر';

  @override
  String get rejectQuotationConfirmBody =>
      'هل تريد رفض عرض السعر هذا؟ سيتم تحرير أي مخزون محجوز.';

  @override
  String get quotationRejectedSuccess =>
      'تم رفض عرض السعر وتحرير أي مخزون محجوز.';

  @override
  String get useQuotationDateLabel => 'استخدام تاريخ العرض';

  @override
  String get useTodayLabel => 'استخدام تاريخ اليوم';

  @override
  String get leaveBlankTermsHint =>
      'اتركه فارغاً لاستخدام شروط الدفع الخاصة بالعميل';

  @override
  String get notesPaymentTermsLabel => 'الملاحظات / شروط الدفع (اختياري)';

  @override
  String get addInvoiceNotesHint => 'أضف ملاحظات الفاتورة أو شروط الدفع...';

  @override
  String get createDraftInvoiceLabel => 'إنشاء مسودة فاتورة';

  @override
  String get convertedFromQuotationPrefix => 'محوّلة من عرض السعر';

  @override
  String get retryZatcaLabel => 'إعادة المحاولة في زاتكا';

  @override
  String get deliveryNotesTitle => 'إشعارات التسليم';

  @override
  String get deliveryNoteTitle => 'إشعار تسليم';

  @override
  String get deliveryNotesSubtitle =>
      'تتبع عمليات الصرف من المستودع المنشأة من عروض الأسعار المقبولة قبل الفوترة';

  @override
  String get fromQuotationBtn => 'من عرض سعر';

  @override
  String get searchDeliveryHint => 'ابحث برقم التسليم...';

  @override
  String get deliveryNoCol => 'رقم التسليم';

  @override
  String get statusDispatched => 'تم الصرف';

  @override
  String get statusInvoiced => 'مفوتر';

  @override
  String get readyBadge => 'جاهز';

  @override
  String get shortageBadge => 'نقص';

  @override
  String get backorderBadge => 'طلب متأخر';

  @override
  String get noDeliveryNotesMsg =>
      'لا توجد إشعارات تسليم. اقبل عرض سعر ثم اضغط إنشاء إشعار تسليم.';

  @override
  String get allDeliveryNotesLabel => 'جميع إشعارات التسليم';

  @override
  String get dispatchStockLabel => 'صرف المخزون';

  @override
  String get dispatchAvailableBackorderLabel => 'صرف المتاح وإنشاء طلب متأخر';

  @override
  String backorderBannerMsg(int parentId) {
    return 'هذا إشعار تسليم طلب متأخر للبنود المعلقة من إشعار التسليم رقم #$parentId.';
  }

  @override
  String get viewOriginalDnLabel => 'عرض الإشعار الأصلي';

  @override
  String get insufficientStockTitle => 'المخزون غير كافٍ في المستودع المحدد';

  @override
  String get insufficientStockSplitHint =>
      'يمكنك صرف الكميات المتاحة الآن وإنشاء مسودة طلب متأخر تلقائياً للبنود المتبقية.';

  @override
  String get insufficientStockDraftHint =>
      'أبقِ إشعار التسليم هذا كمسودة حتى وصول المخزون (فاتورة شراء أو تحويل أو تسوية). سيظهر جاهزاً عند توفر المخزون.';

  @override
  String convertedToInvoiceBanner(String invoiceNo) {
    return 'تم التحويل إلى فاتورة المبيعات $invoiceNo (تم ترحيل المخزون وتكلفة المبيعات مسبقاً عبر هذا الإشعار).';
  }

  @override
  String get deliveryDateLabel => 'تاريخ التسليم';

  @override
  String get driverNameLabel => 'اسم السائق';

  @override
  String get driverNameHint => 'الاسم الكامل للسائق';

  @override
  String get vehicleNoLabel => 'رقم المركبة';

  @override
  String get vehicleNoHint => 'اللوحة / رقم المركبة';

  @override
  String get shippingAddressLabel => 'عنوان الشحن';

  @override
  String get shippingAddressHint => 'وجهة التسليم';

  @override
  String get deliveryNotesHint => 'تعليمات التسليم أو ملاحظات';

  @override
  String get dispatchedItemsTitle => 'الأصناف المصروفة';

  @override
  String get warehouseStockCol => 'مخزون المستودع';

  @override
  String get quotedCol => 'المطلوب بالعرض';

  @override
  String shortByLabel(String qty) {
    return 'نقص بمقدار $qty';
  }

  @override
  String get dispatchConfirmBody =>
      'هل تريد صرف إشعار التسليم هذا؟ سيتم خصم المخزون من المستودع المحدد وترحيل تكلفة البضاعة المباعة.';

  @override
  String get dispatchBackorderConfirmBody =>
      'هل تريد صرف المخزون المتاح الآن وإنشاء مسودة إشعار تسليم متأخر للبنود المتبقية؟';

  @override
  String get voidDnConfirmBody => 'هل تريد إلغاء إشعار التسليم هذا؟';

  @override
  String get dnSavedMsg => 'تم حفظ إشعار التسليم';

  @override
  String dnDispatchedMsg(String dnNo) {
    return 'تم صرف إشعار التسليم $dnNo!';
  }

  @override
  String get dnVoidedMsg => 'تم إلغاء إشعار التسليم';

  @override
  String get useDispatchDateLabel => 'استخدام تاريخ الصرف';

  @override
  String get dispatchedPrefix => 'تم الصرف';

  @override
  String get createDeliveryNoteTitle => 'إنشاء إشعار تسليم';

  @override
  String dnReadyMsg(String dnNo) {
    return 'إشعار التسليم $dnNo جاهز!';
  }

  @override
  String get reservedQtyCol => 'محجوز';

  @override
  String get availableQtyCol => 'متاح';

  @override
  String get tabItemCategoriesLabel => 'فئات الأصناف';

  @override
  String get stockItemCategoriesTitle => 'فئات أصناف المخزون';

  @override
  String get addItemCategoryLabel => 'إضافة فئة صنف';

  @override
  String get editItemCategoryLabel => 'تعديل فئة الصنف';

  @override
  String get parentCategoryLabel => 'الفئة الأب (اختياري)';

  @override
  String get noneTopLevelCategory => 'بدون (فئة رئيسية)';

  @override
  String get incomeGlAccountLabel => 'حساب الإيرادات الافتراضي (اختياري)';

  @override
  String get inventoryGlAccountLabel => 'حساب المخزون الافتراضي (اختياري)';

  @override
  String get cogsGlAccountLabel => 'حساب تكلفة المبيعات الافتراضي (اختياري)';

  @override
  String get noItemCategoriesMsg => 'لم يتم تكوين أي فئات أصناف بعد.';

  @override
  String deleteItemCategoryConfirm(String name) {
    return 'هل تريد حذف فئة الصنف \"$name\"؟';
  }

  @override
  String auditEntriesRecorded(int count) {
    return '$count سجل مسجل';
  }

  @override
  String get allActionsLabel => 'جميع الإجراءات';

  @override
  String auditActionBlockedTitle(String status, String errorCode) {
    return 'تم حظر الإجراء • HTTP $status • $errorCode';
  }

  @override
  String auditShowChangedOnly(int changed, int total) {
    return 'عرض الحقول المتغيرة فقط ($changed من $total)';
  }

  @override
  String get auditFieldCol => 'الحقل';

  @override
  String get auditPreviousValueCol => 'القيمة السابقة';

  @override
  String get auditNewValueCol => 'القيمة الجديدة';

  @override
  String auditFieldsRecorded(int count) {
    return 'تم تسجيل $count حقل/حقول';
  }

  @override
  String get auditRemovedSuffix => '(تمت الإزالة)';

  @override
  String get arabicNameLabel => 'الاسم بالعربية';

  @override
  String get arabicNameHint => 'مثال: لابتوب ديل';

  @override
  String get arabicNameRequiredMsg => 'الاسم بالعربية مطلوب';

  @override
  String get arabicNameMinLengthMsg =>
      'يجب أن يكون الاسم بالعربية حرفين على الأقل';

  @override
  String get refundLabel => 'استرداد';

  @override
  String get refundCreditNoteTitle => 'استرداد إشعار دائن';

  @override
  String get refundDateLabel => 'تاريخ الاسترداد';

  @override
  String get refundAmountLabel => 'مبلغ الاسترداد';

  @override
  String refundRecordedMsg(String amount, String currency, String invoiceNo) {
    return 'تم تسجيل استرداد بمبلغ $amount $currency لـ $invoiceNo.';
  }

  @override
  String get stockTransfersHistoryTitle => 'تحويلات المخزون (المسودات والسجل)';

  @override
  String get transferNoCol => 'رقم التحويل #';

  @override
  String get dispatchBtnLabel => 'صرف';

  @override
  String get receiveBtnLabel => 'استلام';

  @override
  String transferDispatchedToast(String transferNo) {
    return 'تم صرف التحويل $transferNo (قيد النقل).';
  }

  @override
  String transferReceivedToast(String transferNo) {
    return 'تم استلام التحويل $transferNo في الوجهة.';
  }

  @override
  String get transferTitlePrefix => 'تحويل';

  @override
  String get noSubmittedForApprovalMsg =>
      'لم يتم تحديد أي مصروفات مقدمة للموافقة.';

  @override
  String expensesApprovedCountMsg(int count) {
    return 'تمت الموافقة على $count مصروف(ات).';
  }

  @override
  String rejectClaimsPromptMsg(int count) {
    return 'يرجى تقديم سبب لرفض $count مطالبة(مطالبات) مصروفات. سيتم إخطار الموظف للمراجعة أو الإلغاء.';
  }

  @override
  String expensesRejectedCountMsg(int count) {
    return 'تم رفض $count مصروف(ات).';
  }

  @override
  String get noApprovedForReimburseMsg =>
      'لم يتم تحديد أي مطالبات موظفين معتمدة للتعويض.';

  @override
  String reimburseClaimsPromptMsg(int count) {
    return 'أنت بصدد معالجة تعويض لـ $count مطالبة(مطالبات) معتمدة. سيتم إنشاء قيد يومية دفع لتسوية رصيد الموظف المستحق.';
  }

  @override
  String reimbursedClaimsTotalMsg(int count, String total) {
    return 'تم تعويض $count مطالبات (الإجمالي: $total)';
  }

  @override
  String get failedReimbursementMsg => 'فشل في معالجة التعويض.';

  @override
  String get companyExpenseFallback => 'مصروف شركة';

  @override
  String get noSubmittedForRejectionMsg =>
      'لم يتم تحديد أي مصروفات مقدمة للرفض.';

  @override
  String get paidFromPrefix => 'مدفوع من';

  @override
  String get expenseClaimPrefix => 'مطالبة مصروف';

  @override
  String get companyPaidLabel => '🏢 مدفوع من الشركة';

  @override
  String get employeeReimbursableLabel => '👤 قابل للاسترداد للموظف';

  @override
  String get payeeAccountLabel => 'المستفيد / الحساب';

  @override
  String get journalEntryTitleLabel => 'قيد اليومية';

  @override
  String get pendingApprovalLabel => 'بانتظار الموافقة';

  @override
  String get missingReceiptPolicyWarning =>
      '⚠️ إيصال مفقود: تحتوي هذه المطالبة على فئات مصروفات تتطلب إرفاق إيصال وفقًا لسياسة الشركة.';

  @override
  String get rejectionReasonPrefix => '✕ سبب الرفض';

  @override
  String get expenseItemsTitle => 'بنود المصروفات';

  @override
  String get billableTag => 'قابل للفوترة';

  @override
  String netVatBreakdown(String net, String vat) {
    return 'الصافي $net + الضريبة $vat';
  }

  @override
  String get noReceiptsAttachedMsg => 'لا توجد إيصالات مرفقة بهذه المطالبة.';

  @override
  String get legalNameArLabel => 'الاسم القانوني (بالعربية)';

  @override
  String get legalNameArHint => 'الاسم القانوني للشركة';

  @override
  String get registeredAddressArLabel => 'العنوان المسجل (بالعربية)';

  @override
  String get registeredAddressArHint => 'الرياض، حي العليا، طريق الملك فهد';

  @override
  String get statementOfProfitOrLossTitle => 'قائمة الربح أو الخسارة';

  @override
  String get operatingRevenueSection => 'الإيرادات التشغيلية';

  @override
  String get totalRevenueRow => 'إجمالي الإيرادات';

  @override
  String get cogsSection => 'تكلفة البضاعة المباعة';

  @override
  String get totalCogsRow => 'إجمالي تكلفة البضاعة المباعة';

  @override
  String get grossProfitRow => 'إجمالي الربح';

  @override
  String get operatingExpensesSection => 'المصروفات التشغيلية';

  @override
  String get totalOperatingExpensesRow => 'إجمالي المصروفات التشغيلية';

  @override
  String get netProfitLossRow => 'صافي الربح / (الخسارة)';

  @override
  String currentPeriodCol(String currency) {
    return 'الفترة الحالية ($currency)';
  }

  @override
  String priorPeriodCol(String currency) {
    return 'الفترة السابقة ($currency)';
  }

  @override
  String get changePctCol => 'نسبة التغير %';

  @override
  String get balanceSheetTitle => 'قائمة المركز المالي (الميزانية العمومية)';

  @override
  String asOfDateCurrencySubtitle(String date, String currency) {
    return 'كما في تاريخ: $date ($currency)';
  }

  @override
  String get classificationAccountCol => 'التصنيف والحساب';

  @override
  String balanceCurrencyCol(String currency) {
    return 'الرصيد ($currency)';
  }

  @override
  String get bsBalancedBanner =>
      '✓ قائمة المركز المالي متوازنة (الأصول = الالتزامات + حقوق الملكية)';

  @override
  String get bsImbalancedBanner =>
      '⚠ تم اكتشاف عدم توازن في الميزانية العمومية';

  @override
  String get currentAssetsSection => 'الأصول المتداولة';

  @override
  String get totalCurrentAssetsRow => 'إجمالي الأصول المتداولة';

  @override
  String get nonCurrentAssetsSection => 'الأصول غير المتداولة';

  @override
  String get totalNonCurrentAssetsRow => 'إجمالي الأصول غير المتداولة';

  @override
  String get totalAssetsRow => 'إجمالي الأصول';

  @override
  String get currentLiabilitiesSection => 'الالتزامات المتداولة';

  @override
  String get totalCurrentLiabilitiesRow => 'إجمالي الالتزامات المتداولة';

  @override
  String get nonCurrentLiabilitiesSection => 'الالتزامات غير المتداولة';

  @override
  String get totalNonCurrentLiabilitiesRow => 'إجمالي الالتزامات غير المتداولة';

  @override
  String get equityReservesSection => 'حقوق الملكية والاحتياطيات';

  @override
  String get retainedEarningsRow => 'الأرباح المحتجزة';

  @override
  String get netIncomeYtdRow => 'صافي الدخل منذ بداية السنة';

  @override
  String get totalEquityRow => 'إجمالي حقوق الملكية';

  @override
  String get totalLiabilitiesEquityRow => 'إجمالي الالتزامات وحقوق الملكية';

  @override
  String get vatBoxPrefix => 'صندوق';

  @override
  String get returnDnBtn => 'مرتجع / إشعار مدين';

  @override
  String get awaitingApprovalSub => 'بانتظار الموافقة';

  @override
  String get openVendorBalancesSub => 'أرصدة الموردين المفتوحة';

  @override
  String get pastDueTermsSub => 'تجاوز شروط الاستحقاق';

  @override
  String get monthlyDisbursementsSub => 'المدفوعات الشهرية';

  @override
  String get refundDebitNoteTitle => 'استرداد إشعار مدين';

  @override
  String get downloadingPdfStatus => 'جاري تنزيل ملف PDF...';

  @override
  String pdfSavedBanner(String fileName) {
    return 'تم تنزيل $fileName';
  }

  @override
  String get openFileBtn => 'فتح';

  @override
  String pdfDownloadFailedMsg(String error) {
    return 'فشل تنزيل ملف PDF: $error';
  }

  @override
  String get invoiceTypeLabel => 'فاتورة';

  @override
  String get debitNoteTypeLabel => 'إشعار مدين';

  @override
  String get zatcaStatusNotSubmitted => 'غير مرسل';

  @override
  String get zatcaStatusCleared => 'معتمد';

  @override
  String get zatcaStatusReported => 'مُبلّغ';

  @override
  String get zatcaStatusWarning => 'تحذير';

  @override
  String zatcaStatusDetail(String status) {
    return 'حالة زاتكا: $status';
  }

  @override
  String zatcaRejectedMsg(String invoiceNo) {
    return 'رفضت زاتكا الفاتورة $invoiceNo.';
  }

  @override
  String zatcaSubmittedMsg(String status, String invoiceNo) {
    return 'زاتكا $status: $invoiceNo';
  }

  @override
  String get zatcaB2bLabel => 'B2B (شركات)';

  @override
  String get zatcaB2cLabel => 'B2C (أفراد)';

  @override
  String get dateFilterPlaceholder => 'يوم-شهر-سنة';

  @override
  String get zatcaInvoiceTypeLabel => 'نوع الفاتورة (زاتكا)';

  @override
  String get standardB2bClearance => 'قياسية (B2B — اعتماد)';

  @override
  String get simplifiedB2cReporting => 'مبسطة (B2C — إبلاغ)';

  @override
  String get standardB2bHint =>
      'فاتورة منشآت قياسية (0100000): تُعتمد عبر زاتكا وتتطلب الرقم الضريبي للمشتري.';

  @override
  String get simplifiedB2cHint =>
      'فاتورة أفراد مبسطة (0200000): تُبلغ لزاتكا والرقم الضريبي للمشتري اختياري.';

  @override
  String get missingTrnStandardError =>
      'تتطلب الفاتورة الضريبية القياسية (B2B) الرقم الضريبي للعميل. أضف الرقم الضريبي أو اختر مبسطة (B2C).';

  @override
  String get newCustomerAction => '+ عميل جديد';

  @override
  String get saveSelectCustomer => 'حفظ واختيار العميل';

  @override
  String get narrationNotesHint =>
      'حدد تفاصيل البنك أو تعليمات التحويل أو مرجع أمر الشراء...';

  @override
  String get returnReasonLabel => 'سبب الإرجاع';

  @override
  String get returnReasonHint => 'مثال: بضاعة تالفة، صنف خاطئ...';

  @override
  String get restockInventoryLabel => 'إعادة الأصناف المرتجعة إلى المخزون';
}
