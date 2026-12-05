import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/has_permission.dart';
import '../../accounting/data/models/account_model.dart';
import '../data/models/settings_models.dart';
import '../data/services/settings_api_error.dart';
import '../data/services/settings_service.dart';
import '../data/services/settings_service_resolver.dart';

class MasterSetupScreen extends StatefulWidget {
  final SettingsService? settingsService;
  final int initialTabIndex;
  final bool embedded;

  const MasterSetupScreen({
    super.key,
    this.settingsService,
    this.initialTabIndex = 0,
    this.embedded = false,
  });

  @override
  State<MasterSetupScreen> createState() => _MasterSetupScreenState();
}

class _MasterSetupScreenState extends State<MasterSetupScreen>
    with SingleTickerProviderStateMixin {
  late SettingsService _service;
  bool _serviceInitialized = false;
  late final TabController _tabController;

  bool _isLoading = true;
  String? _errorMessage;

  List<Account> _accounts = [];
  List<SettingsBankAccount> _banks = [];
  List<TaxRateConfig> _taxRates = [];
  List<CurrencyItem> _currencies = [];
  List<ExchangeRateItem> _exchangeRates = [];
  List<SettingsExpenseCategory> _categories = [];
  List<SettingsWarehouse> _warehouses = [];
  List<SettingsCrmStage> _stages = [];
  List<NumberSeriesItem> _series = [];
  List<AuditLogItem> _auditLogs = [];
  final TextEditingController _auditEntityCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 8,
      vsync: this,
      initialIndex: widget.initialTabIndex.clamp(0, 7),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_serviceInitialized) {
      _service = resolveSettingsService(
        context,
        override: widget.settingsService,
      );
      _serviceInitialized = true;
      _loadAll();
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _auditEntityCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final results = await Future.wait<dynamic>([
        _service.getAccounts().catchError((_) => <Account>[]),
        _service.getBankAccounts(),
        _service.getTaxRates(),
        _service.getCurrencies(),
        _service.getExchangeRates(),
        _service.getExpenseCategories(),
        _service.getWarehouses(),
        _service.getCrmStages(),
        _service.getNumberSeries(),
        _service.getAuditLogs(page: 0, size: 25),
      ]);
      if (mounted) {
        setState(() {
          _accounts = results[0] as List<Account>;
          _banks = results[1] as List<SettingsBankAccount>;
          _taxRates = results[2] as List<TaxRateConfig>;
          _currencies = results[3] as List<CurrencyItem>;
          _exchangeRates = results[4] as List<ExchangeRateItem>;
          _categories = results[5] as List<SettingsExpenseCategory>;
          _warehouses = results[6] as List<SettingsWarehouse>;
          _stages = results[7] as List<SettingsCrmStage>;
          _series = results[8] as List<NumberSeriesItem>;
          _auditLogs = (results[9] as SettingsPage<AuditLogItem>).content;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = extractSettingsErrorMessage(
            e,
            context.l10n.failedToLoadSettings,
          );
        });
      }
    }
  }

  Future<void> _loadAuditLogs() async {
    try {
      final page = await _service.getAuditLogs(
        entity: _auditEntityCtrl.text.trim(),
        page: 0,
        size: 25,
      );
      if (mounted) {
        setState(() => _auditLogs = page.content);
      }
    } catch (e) {
      if (!mounted) return;
      _showSnackBar(
        extractSettingsErrorMessage(e, context.l10n.failedToLoadSettings),
        isError: true,
      );
    }
  }

  void _showSnackBar(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? AppColors.error : AppColors.success,
      ),
    );
  }

  String _accountLabel(int id) {
    for (final a in _accounts) {
      if (a.id == id) return '${a.code} - ${a.name}';
    }
    return '#$id';
  }

  Future<void> _openAddBankSheet() async {
    final l10n = context.l10n;
    final assetAccounts = _accounts
        .where((a) => !a.isGroup && a.accountType == AccountType.asset)
        .toList();
    final nameCtrl = TextEditingController();
    final bankNameCtrl = TextEditingController();
    final ibanCtrl = TextEditingController();
    var currency = 'AED';
    var kind = 'BANK';
    int? glAccountId = assetAccounts.isNotEmpty ? assetAccounts.first.id : null;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (c, setSt) => Padding(
          padding: EdgeInsetsDirectional.only(
            start: 16,
            end: 16,
            top: 16,
            bottom: MediaQuery.of(c).viewInsets.bottom + 16,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.addBankAccountLabel,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nameCtrl,
                  decoration: InputDecoration(
                    labelText: '${l10n.accountName} *',
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: bankNameCtrl,
                  decoration: InputDecoration(
                    labelText: l10n.bankAccount,
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: ibanCtrl,
                  decoration: InputDecoration(
                    labelText: l10n.bankIbanLabel,
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: currency,
                        decoration: InputDecoration(
                          labelText: l10n.currency,
                          border: const OutlineInputBorder(),
                        ),
                        items: const ['AED', 'SAR', 'USD', 'EUR', 'GBP']
                            .map(
                              (e) => DropdownMenuItem(value: e, child: Text(e)),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setSt(() => currency = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: kind,
                        decoration: InputDecoration(
                          labelText: l10n.accountKindLabel,
                          border: const OutlineInputBorder(),
                        ),
                        items: const ['BANK', 'CASH', 'CARD']
                            .map(
                              (e) => DropdownMenuItem(value: e, child: Text(e)),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setSt(() => kind = v);
                        },
                      ),
                    ),
                  ],
                ),
                if (assetAccounts.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  DropdownButtonFormField<int?>(
                    initialValue: glAccountId,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: '${l10n.linkedGlAccountLabel} *',
                      border: const OutlineInputBorder(),
                    ),
                    items: assetAccounts
                        .map(
                          (a) => DropdownMenuItem<int?>(
                            value: a.id,
                            child: Text('${a.code} - ${a.name}'),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setSt(() => glAccountId = v),
                  ),
                ],
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: () async {
                    if (nameCtrl.text.trim().isEmpty || glAccountId == null) {
                      return;
                    }
                    try {
                      await _service.createBankAccount(
                        name: nameCtrl.text,
                        bankName: bankNameCtrl.text,
                        iban: ibanCtrl.text,
                        currencyCode: currency,
                        accountKind: kind,
                        glAccountId: glAccountId!,
                      );
                      if (c.mounted) Navigator.of(c).pop();
                      _showSnackBar(l10n.settingsSavedSuccess);
                      await _loadAll();
                    } catch (e) {
                      _showSnackBar(
                        extractSettingsErrorMessage(
                          e,
                          l10n.failedToLoadSettings,
                        ),
                        isError: true,
                      );
                    }
                  },
                  child: Text(l10n.addBankAccountLabel),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openAddTaxRateSheet() async {
    final l10n = context.l10n;
    final codeCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    final rateCtrl = TextEditingController(text: '5');
    var taxType = 'STANDARD';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (c, setSt) => Padding(
          padding: EdgeInsetsDirectional.only(
            start: 16,
            end: 16,
            top: 16,
            bottom: MediaQuery.of(c).viewInsets.bottom + 16,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.addTaxRateLabel,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: codeCtrl,
                  decoration: InputDecoration(
                    labelText: '${l10n.colCode} *',
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: nameCtrl,
                  decoration: InputDecoration(
                    labelText: '${l10n.currencyName} *',
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: taxType,
                        decoration: InputDecoration(
                          labelText: l10n.taxTypeLabel,
                          border: const OutlineInputBorder(),
                        ),
                        items: const [
                          'STANDARD',
                          'ZERO',
                          'EXEMPT',
                          'OUT_OF_SCOPE',
                        ]
                            .map(
                              (e) => DropdownMenuItem(value: e, child: Text(e)),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setSt(() => taxType = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: rateCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: l10n.taxRatePctLabel,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: () async {
                    if (codeCtrl.text.trim().isEmpty ||
                        nameCtrl.text.trim().isEmpty) {
                      return;
                    }
                    try {
                      await _service.createTaxRate(
                        TaxRateRequest(
                          code: codeCtrl.text,
                          name: nameCtrl.text,
                          taxType: taxType,
                          rate: double.tryParse(rateCtrl.text) ?? 0.0,
                        ),
                      );
                      if (c.mounted) Navigator.of(c).pop();
                      _showSnackBar(l10n.settingsSavedSuccess);
                      await _loadAll();
                    } catch (e) {
                      _showSnackBar(
                        extractSettingsErrorMessage(
                          e,
                          l10n.failedToLoadSettings,
                        ),
                        isError: true,
                      );
                    }
                  },
                  child: Text(l10n.save),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openAddFxSheet() async {
    final l10n = context.l10n;
    final codes = _currencies.map((e) => e.code).toList();
    var fromCurr = codes.contains('USD')
        ? 'USD'
        : (codes.isNotEmpty ? codes.first : 'USD');
    var toCurr = codes.contains('AED')
        ? 'AED'
        : (codes.isNotEmpty ? codes.first : 'AED');
    var rateDate = DateTime.now().toIso8601String().split('T').first;
    final rateCtrl = TextEditingController(text: '3.6725');

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (c, setSt) => Padding(
          padding: EdgeInsetsDirectional.only(
            start: 16,
            end: 16,
            top: 16,
            bottom: MediaQuery.of(c).viewInsets.bottom + 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.recordExchangeRateLabel,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: fromCurr,
                      decoration: InputDecoration(
                        labelText: l10n.fromCurrencyLabel,
                        border: const OutlineInputBorder(),
                      ),
                      items: (codes.isEmpty
                              ? ['AED', 'USD', 'EUR', 'GBP', 'SAR']
                              : codes)
                          .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setSt(() => fromCurr = v);
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: toCurr,
                      decoration: InputDecoration(
                        labelText: l10n.toCurrencyLabel,
                        border: const OutlineInputBorder(),
                      ),
                      items: (codes.isEmpty
                              ? ['AED', 'USD', 'EUR', 'GBP', 'SAR']
                              : codes)
                          .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setSt(() => toCurr = v);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: rateCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: '${l10n.exchangeRateLabel} *',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: c,
                    initialDate: DateTime.tryParse(rateDate) ?? DateTime.now(),
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2035),
                  );
                  if (picked != null) {
                    setSt(
                      () =>
                          rateDate = picked.toIso8601String().split('T').first,
                    );
                  }
                },
                icon: const Icon(Icons.calendar_today, size: 16),
                label: Text('${l10n.effectiveDateLabel}: $rateDate'),
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: () async {
                  final rate = double.tryParse(rateCtrl.text);
                  if (rate == null || rate <= 0) return;
                  try {
                    await _service.setExchangeRate(
                      ExchangeRateRequest(
                        fromCurrency: fromCurr,
                        toCurrency: toCurr,
                        rateDate: rateDate,
                        rate: rate,
                      ),
                    );
                    if (c.mounted) Navigator.of(c).pop();
                    _showSnackBar(l10n.settingsSavedSuccess);
                    await _loadAll();
                  } catch (e) {
                    _showSnackBar(
                      extractSettingsErrorMessage(e, l10n.failedToLoadSettings),
                      isError: true,
                    );
                  }
                },
                child: Text(l10n.save),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openAddCategorySheet() async {
    final l10n = context.l10n;
    final expAccounts = _accounts
        .where((a) => !a.isGroup && a.accountType == AccountType.expense)
        .toList();
    final nameCtrl = TextEditingController();
    final limitCtrl = TextEditingController();
    int? accountId = expAccounts.isNotEmpty ? expAccounts.first.id : null;
    var receiptReq = true;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (c, setSt) => Padding(
          padding: EdgeInsetsDirectional.only(
            start: 16,
            end: 16,
            top: 16,
            bottom: MediaQuery.of(c).viewInsets.bottom + 16,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.addExpenseCategoryLabel,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nameCtrl,
                  decoration: InputDecoration(
                    labelText: '${l10n.category} *',
                    border: const OutlineInputBorder(),
                  ),
                ),
                if (expAccounts.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  DropdownButtonFormField<int?>(
                    initialValue: accountId,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: '${l10n.expenseGlAccountLabel} *',
                      border: const OutlineInputBorder(),
                    ),
                    items: expAccounts
                        .map(
                          (a) => DropdownMenuItem<int?>(
                            value: a.id,
                            child: Text('${a.code} - ${a.name}'),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setSt(() => accountId = v),
                  ),
                ],
                const SizedBox(height: 10),
                TextField(
                  controller: limitCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: l10n.perClaimLimitLabel,
                    border: const OutlineInputBorder(),
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.requireReceiptLabel),
                  value: receiptReq,
                  onChanged: (v) => setSt(() => receiptReq = v),
                ),
                FilledButton(
                  onPressed: () async {
                    if (nameCtrl.text.trim().isEmpty || accountId == null) {
                      return;
                    }
                    try {
                      await _service.createExpenseCategory(
                        name: nameCtrl.text,
                        accountId: accountId!,
                        limitPerClaim: double.tryParse(limitCtrl.text),
                        receiptRequired: receiptReq,
                      );
                      if (c.mounted) Navigator.of(c).pop();
                      _showSnackBar(l10n.settingsSavedSuccess);
                      await _loadAll();
                    } catch (e) {
                      _showSnackBar(
                        extractSettingsErrorMessage(
                          e,
                          l10n.failedToLoadSettings,
                        ),
                        isError: true,
                      );
                    }
                  },
                  child: Text(l10n.save),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openAddWarehouseSheet() async {
    final l10n = context.l10n;
    final codeCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    final addressCtrl = TextEditingController();
    var isDefault = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (c, setSt) => Padding(
          padding: EdgeInsetsDirectional.only(
            start: 16,
            end: 16,
            top: 16,
            bottom: MediaQuery.of(c).viewInsets.bottom + 16,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.addWarehouseLabel,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: codeCtrl,
                  decoration: InputDecoration(
                    labelText: '${l10n.warehouseCodeLabel} *',
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: nameCtrl,
                  decoration: InputDecoration(
                    labelText: '${l10n.warehouseNameLabel} *',
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: addressCtrl,
                  decoration: InputDecoration(
                    labelText: l10n.registeredAddress,
                    border: const OutlineInputBorder(),
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.defaultWarehouseLabel),
                  value: isDefault,
                  onChanged: (v) => setSt(() => isDefault = v),
                ),
                FilledButton(
                  onPressed: () async {
                    if (codeCtrl.text.trim().isEmpty ||
                        nameCtrl.text.trim().isEmpty) {
                      return;
                    }
                    try {
                      await _service.createWarehouse(
                        code: codeCtrl.text,
                        name: nameCtrl.text,
                        address: addressCtrl.text,
                        isDefault: isDefault,
                      );
                      if (c.mounted) Navigator.of(c).pop();
                      _showSnackBar(l10n.settingsSavedSuccess);
                      await _loadAll();
                    } catch (e) {
                      _showSnackBar(
                        extractSettingsErrorMessage(
                          e,
                          l10n.failedToLoadSettings,
                        ),
                        isError: true,
                      );
                    }
                  },
                  child: Text(l10n.save),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openAddStageSheet() async {
    final l10n = context.l10n;
    final nameCtrl = TextEditingController();
    final orderCtrl = TextEditingController(text: '${_stages.length + 1}');
    final probCtrl = TextEditingController(text: '25');
    var stageType = 'OPEN';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (c, setSt) => Padding(
          padding: EdgeInsetsDirectional.only(
            start: 16,
            end: 16,
            top: 16,
            bottom: MediaQuery.of(c).viewInsets.bottom + 16,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.addPipelineStageLabel,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nameCtrl,
                  decoration: InputDecoration(
                    labelText: '${l10n.initialStage} *',
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: orderCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: l10n.sortOrderLabel,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: probCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: l10n.winProbability,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: stageType,
                  decoration: InputDecoration(
                    labelText: l10n.stageTypeLabel,
                    border: const OutlineInputBorder(),
                  ),
                  items: const ['OPEN', 'WON', 'LOST']
                      .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setSt(() => stageType = v);
                  },
                ),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: () async {
                    if (nameCtrl.text.trim().isEmpty) return;
                    try {
                      await _service.createCrmStage(
                        name: nameCtrl.text,
                        sortOrder: int.tryParse(orderCtrl.text) ?? 1,
                        probabilityPct: int.tryParse(probCtrl.text) ?? 20,
                        stageType: stageType,
                      );
                      if (c.mounted) Navigator.of(c).pop();
                      _showSnackBar(l10n.settingsSavedSuccess);
                      await _loadAll();
                    } catch (e) {
                      _showSnackBar(
                        extractSettingsErrorMessage(
                          e,
                          l10n.failedToLoadSettings,
                        ),
                        isError: true,
                      );
                    }
                  },
                  child: Text(l10n.save),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openEditSeriesDialog(NumberSeriesItem item) async {
    final l10n = context.l10n;
    final prefixCtrl = TextEditingController(text: item.prefix);
    final nextCtrl = TextEditingController(text: '${item.nextNumber}');
    final padCtrl = TextEditingController(text: '${item.padding}');

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${l10n.updateSeriesLabel}: ${item.docType}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: prefixCtrl,
              decoration: InputDecoration(
                labelText: l10n.numberSeries,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: nextCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: l10n.nextSequenceLabel,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: padCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: l10n.zeroPaddingLabel,
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () async {
              try {
                await _service.updateNumberSeries(
                  item.id,
                  prefix: prefixCtrl.text,
                  nextNumber: int.tryParse(nextCtrl.text) ?? 1,
                  padding: int.tryParse(padCtrl.text) ?? 4,
                );
                if (ctx.mounted) Navigator.of(ctx).pop();
                _showSnackBar(l10n.settingsSavedSuccess);
                await _loadAll();
              } catch (e) {
                _showSnackBar(
                  extractSettingsErrorMessage(e, l10n.failedToLoadSettings),
                  isError: true,
                );
              }
            },
            child: Text(l10n.save),
          ),
        ],
      ),
    );
  }

  Widget _buildListWithAdd({
    required Widget list,
    VoidCallback? onAdd,
    String? addLabel,
  }) {
    return Stack(
      children: [
        RefreshIndicator(onRefresh: _loadAll, child: list),
        if (onAdd != null && addLabel != null)
          PositionedDirectional(
            end: 16,
            bottom: 16,
            child: HasPermission(
              permission: 'SETTINGS_EDIT',
              child: FloatingActionButton.extended(
                onPressed: onAdd,
                icon: const Icon(Icons.add),
                label: Text(addLabel),
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final canPop = GoRouter.maybeOf(context)?.canPop() ??
        Navigator.of(context).canPop();

    final body = Column(
      children: [
        if (!widget.embedded) ...[
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(12, 12, 16, 8),
            child: Row(
              children: [
                if (canPop)
                  IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () {
                      final r = GoRouter.maybeOf(context);
                      if (r != null && r.canPop()) {
                        r.pop();
                      } else {
                        Navigator.of(context).maybePop();
                      }
                    },
                  ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.masterSetupTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l10n.masterSetupSubtitle,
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
              ],
            ),
          ),
        ],
        Material(
          color: Colors.white,
          child: TabBar(
            controller: _tabController,
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.textSecondary,
            tabs: [
              Tab(text: l10n.tabBanksLabel),
              Tab(text: l10n.tabTaxesLabel),
              Tab(text: l10n.tabCurrenciesLabel),
              Tab(text: l10n.tabCategoriesLabel),
              Tab(text: l10n.tabWarehousesLabel),
              Tab(text: l10n.tabStagesLabel),
              Tab(text: l10n.tabSeriesLabel),
              Tab(text: l10n.tabAuditLabel),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _errorMessage != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.cloud_off_outlined,
                              size: 40,
                              color: AppColors.textMuted,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              _errorMessage!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                              onPressed: _loadAll,
                              icon: const Icon(Icons.refresh),
                              label: Text(l10n.retryLabel),
                            ),
                          ],
                        ),
                      ),
                    )
                  : TabBarView(
                      controller: _tabController,
                      children: [
                        // 1. Banks
                        _buildListWithAdd(
                          onAdd: _openAddBankSheet,
                          addLabel: l10n.addBankAccountLabel,
                          list: ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 84),
                            itemCount: _banks.length,
                            itemBuilder: (_, i) {
                              final b = _banks[i];
                              return Card(
                                margin: const EdgeInsets.only(bottom: 10),
                                child: ListTile(
                                  title: Text(b.name),
                                  subtitle: Text(
                                    '${b.bankName ?? ''} • ${b.accountKind} • ${_accountLabel(b.glAccountId)}',
                                  ),
                                  trailing: Text(
                                    b.currencyCode,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        // 2. Tax Rates
                        _buildListWithAdd(
                          onAdd: _openAddTaxRateSheet,
                          addLabel: l10n.addTaxRateLabel,
                          list: ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 84),
                            itemCount: _taxRates.length,
                            itemBuilder: (_, i) {
                              final t = _taxRates[i];
                              return Card(
                                margin: const EdgeInsets.only(bottom: 10),
                                child: ListTile(
                                  title: Text('${t.code} - ${t.name}'),
                                  subtitle: Text(t.taxType),
                                  trailing: Text(
                                    '${t.rate}%',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        // 3. Currencies & FX
                        _buildListWithAdd(
                          onAdd: _openAddFxSheet,
                          addLabel: l10n.recordExchangeRateLabel,
                          list: ListView(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 84),
                            children: [
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: _currencies
                                    .map(
                                      (c) => Chip(
                                        label: Text('${c.code} (${c.symbol})'),
                                      ),
                                    )
                                    .toList(),
                              ),
                              const SizedBox(height: 12),
                              if (_exchangeRates.isEmpty)
                                Center(
                                  child: Padding(
                                    padding: const EdgeInsets.all(24),
                                    child: Text(l10n.noCustomRatesMsg),
                                  ),
                                )
                              else
                                ..._exchangeRates.map(
                                  (fx) => Card(
                                    margin: const EdgeInsets.only(bottom: 10),
                                    child: ListTile(
                                      title: Text(
                                        '${fx.fromCurrency} → ${fx.toCurrency}',
                                      ),
                                      subtitle: Text(fx.rateDate),
                                      trailing: Text(
                                        fx.rate.toStringAsFixed(4),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        // 4. Expense Categories
                        _buildListWithAdd(
                          onAdd: _openAddCategorySheet,
                          addLabel: l10n.addExpenseCategoryLabel,
                          list: ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 84),
                            itemCount: _categories.length,
                            itemBuilder: (_, i) {
                              final c = _categories[i];
                              return Card(
                                margin: const EdgeInsets.only(bottom: 10),
                                child: ListTile(
                                  title: Text(c.name),
                                  subtitle: Text(_accountLabel(c.accountId)),
                                  trailing: Text(
                                    c.limitPerClaim != null
                                        ? c.limitPerClaim!.toStringAsFixed(2)
                                        : l10n.policyNoLimitLabel,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        // 5. Warehouses
                        _buildListWithAdd(
                          onAdd: _openAddWarehouseSheet,
                          addLabel: l10n.addWarehouseLabel,
                          list: ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 84),
                            itemCount: _warehouses.length,
                            itemBuilder: (_, i) {
                              final w = _warehouses[i];
                              return Card(
                                margin: const EdgeInsets.only(bottom: 10),
                                child: ListTile(
                                  title: Text('${w.code} - ${w.name}'),
                                  subtitle: Text(w.address ?? ''),
                                  trailing: w.isDefault
                                      ? const Icon(
                                          Icons.star,
                                          color: AppColors.warning,
                                        )
                                      : null,
                                ),
                              );
                            },
                          ),
                        ),
                        // 6. CRM Stages
                        _buildListWithAdd(
                          onAdd: _openAddStageSheet,
                          addLabel: l10n.addPipelineStageLabel,
                          list: ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 84),
                            itemCount: _stages.length,
                            itemBuilder: (_, i) {
                              final s = _stages[i];
                              return Card(
                                margin: const EdgeInsets.only(bottom: 10),
                                child: ListTile(
                                  leading: CircleAvatar(
                                    radius: 14,
                                    child: Text('${s.sortOrder}'),
                                  ),
                                  title: Text(s.name),
                                  subtitle: Text(s.stageType),
                                  trailing: Text('${s.probabilityPct}%'),
                                ),
                              );
                            },
                          ),
                        ),
                        // 7. Number Series
                        ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _series.length,
                          itemBuilder: (_, i) {
                            final ns = _series[i];
                            return Card(
                              margin: const EdgeInsets.only(bottom: 10),
                              child: ListTile(
                                title: Text(ns.docType),
                                subtitle: Text(ns.sample),
                                trailing: HasPermission(
                                  permission: 'SETTINGS_EDIT',
                                  child: IconButton(
                                    icon: const Icon(Icons.edit_outlined),
                                    onPressed: () => _openEditSeriesDialog(ns),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                        // 8. Audit Logs
                        Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: _auditEntityCtrl,
                                      onSubmitted: (_) => _loadAuditLogs(),
                                      decoration: InputDecoration(
                                        hintText: l10n.auditFilterEntityHint,
                                        isDense: true,
                                        border: const OutlineInputBorder(),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  FilledButton(
                                    onPressed: _loadAuditLogs,
                                    child: Text(l10n.search),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              child: _auditLogs.isEmpty
                                  ? Center(child: Text(l10n.noAuditEntriesMsg))
                                  : ListView.builder(
                                      padding: const EdgeInsets.all(16),
                                      itemCount: _auditLogs.length,
                                      itemBuilder: (_, i) {
                                        final log = _auditLogs[i];
                                        return Card(
                                          margin: const EdgeInsets.only(
                                            bottom: 10,
                                          ),
                                          child: ListTile(
                                            title: Text(
                                              '${log.action} • ${log.entityName} #${log.entityId}',
                                            ),
                                            subtitle: Text(
                                              '${log.userName} • ${log.createdAt.split('T').first}',
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                            ),
                          ],
                        ),
                      ],
                    ),
        ),
      ],
    );

    if (widget.embedded) return body;

    return Scaffold(
      backgroundColor: AppColors.contentBackground,
      body: SafeArea(child: body),
    );
  }
}
