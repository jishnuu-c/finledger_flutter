import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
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
  List<SettingsItemCategory> _itemCategories = [];
  List<SettingsWarehouse> _warehouses = [];
  List<SettingsCrmStage> _stages = [];
  List<NumberSeriesItem> _series = [];
  List<AuditLogItem> _auditLogs = [];
  final TextEditingController _auditEntityCtrl = TextEditingController();
  String _auditActionFilter = '';
  String _auditFromDate = '';
  String _auditToDate = '';
  int _auditPage = 0;
  int _auditTotalPages = 1;
  int _auditTotalElements = 0;
  bool _auditLoading = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 9,
      vsync: this,
      initialIndex: widget.initialTabIndex.clamp(0, 8),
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
        _service.getItemCategories().catchError((_) => <SettingsItemCategory>[]),
        _service.getWarehouses(),
        _service.getCrmStages(),
        _service.getNumberSeries(),
        _service.getAuditLogs(page: 0, size: 25),
      ]);
      if (mounted) {
        final auditPage = results[10] as SettingsPage<AuditLogItem>;
        setState(() {
          _accounts = results[0] as List<Account>;
          _banks = results[1] as List<SettingsBankAccount>;
          _taxRates = results[2] as List<TaxRateConfig>;
          _currencies = results[3] as List<CurrencyItem>;
          _exchangeRates = results[4] as List<ExchangeRateItem>;
          _categories = results[5] as List<SettingsExpenseCategory>;
          _itemCategories = results[6] as List<SettingsItemCategory>;
          _warehouses = results[7] as List<SettingsWarehouse>;
          _stages = results[8] as List<SettingsCrmStage>;
          _series = results[9] as List<NumberSeriesItem>;
          _auditLogs = auditPage.content;
          _auditPage = auditPage.number;
          _auditTotalPages = auditPage.totalPages < 1 ? 1 : auditPage.totalPages;
          _auditTotalElements = auditPage.totalElements;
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

  Future<void> _loadAuditLogs({int page = 0}) async {
    if (mounted) setState(() => _auditLoading = true);
    try {
      final result = await _service.getAuditLogs(
        entity: _auditEntityCtrl.text.trim(),
        action: _auditActionFilter.isEmpty ? null : _auditActionFilter,
        from: _auditFromDate.isEmpty ? null : _auditFromDate,
        to: _auditToDate.isEmpty ? null : _auditToDate,
        page: page,
        size: 25,
      );
      if (mounted) {
        setState(() {
          _auditLogs = result.content;
          _auditPage = result.number;
          _auditTotalPages = result.totalPages < 1 ? 1 : result.totalPages;
          _auditTotalElements = result.totalElements;
          _auditLoading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _auditLoading = false);
      _showSnackBar(
        extractSettingsErrorMessage(e, context.l10n.failedToLoadSettings),
        isError: true,
      );
    }
  }

  void _resetAuditFilters() {
    _auditEntityCtrl.clear();
    setState(() {
      _auditActionFilter = '';
      _auditFromDate = '';
      _auditToDate = '';
    });
    _loadAuditLogs(page: 0);
  }

  Future<void> _openItemCategorySheet({SettingsItemCategory? editing}) async {
    final l10n = context.l10n;
    final incomeAccounts = _accounts
        .where((a) => !a.isGroup && a.accountType == AccountType.income)
        .toList();
    final assetAccounts = _accounts
        .where((a) => !a.isGroup && a.accountType == AccountType.asset)
        .toList();
    final expenseAccounts = _accounts
        .where((a) => !a.isGroup && a.accountType == AccountType.expense)
        .toList();
    final parentOptions = _itemCategories
        .where((c) => editing == null || c.id != editing.id)
        .toList();

    final nameCtrl = TextEditingController(text: editing?.name ?? '');
    int? parentId = editing?.parentId;
    int? incomeAccountId = editing?.incomeAccountId;
    int? inventoryAccountId = editing?.inventoryAccountId;
    int? cogsAccountId = editing?.cogsAccountId;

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
                  editing == null
                      ? l10n.addItemCategoryLabel
                      : l10n.editItemCategoryLabel,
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
                const SizedBox(height: 10),
                DropdownButtonFormField<int?>(
                  initialValue:
                      parentOptions.any((p) => p.id == parentId) ? parentId : null,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: l10n.parentCategoryLabel,
                    border: const OutlineInputBorder(),
                  ),
                  items: [
                    DropdownMenuItem<int?>(
                      value: null,
                      child: Text(l10n.noneTopLevelCategory),
                    ),
                    ...parentOptions.map(
                      (p) => DropdownMenuItem<int?>(
                        value: p.id,
                        child: Text(p.name, overflow: TextOverflow.ellipsis),
                      ),
                    ),
                  ],
                  onChanged: (v) => setSt(() => parentId = v),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<int?>(
                  initialValue: incomeAccounts.any((a) => a.id == incomeAccountId)
                      ? incomeAccountId
                      : null,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: l10n.incomeGlAccountLabel,
                    border: const OutlineInputBorder(),
                  ),
                  items: [
                    DropdownMenuItem<int?>(value: null, child: Text(l10n.noneLabel)),
                    ...incomeAccounts.map(
                      (a) => DropdownMenuItem<int?>(
                        value: a.id,
                        child: Text('${a.code} - ${a.name}', overflow: TextOverflow.ellipsis),
                      ),
                    ),
                  ],
                  onChanged: (v) => setSt(() => incomeAccountId = v),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<int?>(
                  initialValue: assetAccounts.any((a) => a.id == inventoryAccountId)
                      ? inventoryAccountId
                      : null,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: l10n.inventoryGlAccountLabel,
                    border: const OutlineInputBorder(),
                  ),
                  items: [
                    DropdownMenuItem<int?>(value: null, child: Text(l10n.noneLabel)),
                    ...assetAccounts.map(
                      (a) => DropdownMenuItem<int?>(
                        value: a.id,
                        child: Text('${a.code} - ${a.name}', overflow: TextOverflow.ellipsis),
                      ),
                    ),
                  ],
                  onChanged: (v) => setSt(() => inventoryAccountId = v),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<int?>(
                  initialValue: expenseAccounts.any((a) => a.id == cogsAccountId)
                      ? cogsAccountId
                      : null,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: l10n.cogsGlAccountLabel,
                    border: const OutlineInputBorder(),
                  ),
                  items: [
                    DropdownMenuItem<int?>(value: null, child: Text(l10n.noneLabel)),
                    ...expenseAccounts.map(
                      (a) => DropdownMenuItem<int?>(
                        value: a.id,
                        child: Text('${a.code} - ${a.name}', overflow: TextOverflow.ellipsis),
                      ),
                    ),
                  ],
                  onChanged: (v) => setSt(() => cogsAccountId = v),
                ),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: () async {
                    if (nameCtrl.text.trim().isEmpty) return;
                    try {
                      if (editing == null) {
                        await _service.createItemCategory(
                          name: nameCtrl.text.trim(),
                          parentId: parentId,
                          incomeAccountId: incomeAccountId,
                          inventoryAccountId: inventoryAccountId,
                          cogsAccountId: cogsAccountId,
                        );
                      } else {
                        await _service.updateItemCategory(
                          editing.id,
                          name: nameCtrl.text.trim(),
                          parentId: parentId,
                          incomeAccountId: incomeAccountId,
                          inventoryAccountId: inventoryAccountId,
                          cogsAccountId: cogsAccountId,
                        );
                      }
                      if (ctx.mounted) Navigator.of(ctx).pop();
                      await _loadAll();
                    } catch (e) {
                      _showSnackBar(
                        extractSettingsErrorMessage(e, l10n.failedToLoadSettings),
                        isError: true,
                      );
                    }
                  },
                  child: Text(editing == null ? l10n.addItemCategoryLabel : l10n.save),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _deleteItemCategory(SettingsItemCategory cat) async {
    final l10n = context.l10n;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.delete),
        content: Text(l10n.deleteItemCategoryConfirm(cat.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFDC2626)),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await _service.deleteItemCategory(cat.id);
      await _loadAll();
    } catch (e) {
      _showSnackBar(
        extractSettingsErrorMessage(e, l10n.failedToLoadSettings),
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
              Tab(text: l10n.tabItemCategoriesLabel),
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
                        // 5. Item Categories
                        _buildListWithAdd(
                          onAdd: () => _openItemCategorySheet(),
                          addLabel: l10n.addItemCategoryLabel,
                          list: _itemCategories.isEmpty
                              ? Center(child: Text(l10n.noItemCategoriesMsg))
                              : ListView.builder(
                                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 84),
                                  itemCount: _itemCategories.length,
                                  itemBuilder: (_, i) {
                                    final ic = _itemCategories[i];
                                    return Card(
                                      margin: const EdgeInsets.only(bottom: 10),
                                      child: Padding(
                                        padding: const EdgeInsets.all(12),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    ic.name,
                                                    style: const TextStyle(
                                                      fontWeight: FontWeight.w700,
                                                      fontSize: 14.5,
                                                    ),
                                                  ),
                                                ),
                                                HasPermission(
                                                  permission: 'SETTINGS_EDIT',
                                                  child: Row(
                                                    mainAxisSize: MainAxisSize.min,
                                                    children: [
                                                      IconButton(
                                                        icon: const Icon(Icons.edit_outlined, size: 19),
                                                        onPressed: () => _openItemCategorySheet(editing: ic),
                                                        visualDensity: VisualDensity.compact,
                                                      ),
                                                      IconButton(
                                                        icon: const Icon(Icons.delete_outline, size: 19, color: Color(0xFFDC2626)),
                                                        onPressed: () => _deleteItemCategory(ic),
                                                        visualDensity: VisualDensity.compact,
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                            if ((ic.parentName ?? '').isNotEmpty)
                                              Text(
                                                '${l10n.parentCategoryLabel}: ${ic.parentName}',
                                                style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                                              ),
                                            const SizedBox(height: 6),
                                            Wrap(
                                              spacing: 6,
                                              runSpacing: 4,
                                              children: [
                                                if (ic.incomeAccountId != null)
                                                  _glChip('Income: ${_accountLabel(ic.incomeAccountId!)}'),
                                                if (ic.inventoryAccountId != null)
                                                  _glChip('Inventory: ${_accountLabel(ic.inventoryAccountId!)}'),
                                                if (ic.cogsAccountId != null)
                                                  _glChip('COGS: ${_accountLabel(ic.cogsAccountId!)}'),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                        ),
                        // 6. Warehouses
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
                        // 9. Audit Logs
                        _buildAuditTab(),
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

  Widget _glChip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        text,
        style: const TextStyle(fontSize: 11.5, color: Color(0xFF475569)),
      ),
    );
  }

  static const _ignoredAuditFields = {
    'id',
    'version',
    'createdat',
    'updatedat',
    'createdby',
    'updatedby',
    'companyid',
    'zatcasignedxml',
    'zatcaqrcode',
  };

  static const _recordRefKeys = [
    'invoiceNo',
    'deliveryNo',
    'entryNo',
    'billNo',
    'quotationNo',
    'receiptNo',
    'paymentNo',
    'voucherNo',
    'creditNoteNo',
    'debitNoteNo',
    'transferNo',
    'adjustmentNo',
    'legalName',
    'code',
    'name',
    'title',
  ];

  Map<String, dynamic> _safeParseObject(String? raw) {
    if (raw == null || raw.trim().isEmpty) return const {};
    try {
      final parsed = jsonDecode(raw);
      if (parsed is Map) {
        return Map<String, dynamic>.from(parsed);
      }
    } catch (_) {}
    return const {};
  }

  String _formatAuditValue(dynamic val) {
    if (val == null || val.toString().isEmpty) return '—';
    if (val is Map || val is List) return jsonEncode(val);
    return val.toString();
  }

  String _formatAuditFieldLabel(String field) {
    if (field.isEmpty) return '';
    var s = field.replaceAll(RegExp(r'zatca', caseSensitive: false), 'ZATCA ');
    s = s.replaceAllMapped(
      RegExp(r'([a-z0-9])([A-Z])'),
      (m) => '${m.group(1)} ${m.group(2)}',
    );
    return (s[0].toUpperCase() + s.substring(1)).trim();
  }

  String _getAuditRecordRef(AuditLogItem log) {
    final newObj = _safeParseObject(log.newValues);
    final oldObj = _safeParseObject(log.oldValues);
    for (final key in _recordRefKeys) {
      final val = newObj[key] ?? oldObj[key];
      if (val != null && val.toString().trim().isNotEmpty) {
        return val.toString().trim();
      }
    }
    return '#${log.entityId}';
  }

  ({Color bg, Color fg}) _getAuditActionColors(String action) {
    final a = action.toUpperCase();
    if (a == 'FAILED') {
      return (bg: const Color(0xFFFEE2E2), fg: const Color(0xFFB91C1C));
    }
    if (a == 'POST' || a == 'APPROVE' || a.contains('CREATE') || a.contains('INSERT') || a.contains('ADD')) {
      return (bg: const Color(0xFFDCFCE7), fg: const Color(0xFF15803D));
    }
    if (a == 'VOID' || a == 'REJECT' || a.contains('DELETE') || a.contains('REMOVE')) {
      return (bg: const Color(0xFFFEF2F2), fg: const Color(0xFFDC2626));
    }
    if (a == 'CONVERT') {
      return (bg: const Color(0xFFF3E8FF), fg: const Color(0xFF7E22CE));
    }
    if (a.contains('UPDATE') || a.contains('EDIT') || a.contains('REVERSE')) {
      return (bg: const Color(0xFFDBEAFE), fg: const Color(0xFF1D4ED8));
    }
    return (bg: const Color(0xFFF1F5F9), fg: const Color(0xFF475569));
  }

  List<({String field, String oldVal, String newVal, bool changed})> _buildDiffRows(
    AuditLogItem log,
  ) {
    final oldObj = _safeParseObject(log.oldValues);
    final newObj = _safeParseObject(log.newValues);
    final keys = <String>{...oldObj.keys, ...newObj.keys}
        .where((k) => !_ignoredAuditFields.contains(k.toLowerCase()))
        .toList();
    if (keys.isEmpty) {
      if ((log.oldValues ?? '').isNotEmpty || (log.newValues ?? '').isNotEmpty) {
        return [
          (
            field: 'payload',
            oldVal: log.oldValues?.isNotEmpty == true ? log.oldValues! : '—',
            newVal: log.newValues?.isNotEmpty == true ? log.newValues! : '—',
            changed: log.oldValues != log.newValues,
          ),
        ];
      }
      return const [];
    }
    final rows = keys.map((key) {
      final hasOld = oldObj.containsKey(key);
      final hasNew = newObj.containsKey(key);
      final oldVal = hasOld ? _formatAuditValue(oldObj[key]) : '—';
      final newVal = hasNew ? _formatAuditValue(newObj[key]) : '—';
      return (field: key, oldVal: oldVal, newVal: newVal, changed: oldVal != newVal);
    }).toList();
    rows.sort((a, b) => (b.changed ? 1 : 0).compareTo(a.changed ? 1 : 0));
    return rows;
  }

  ({String method, String endpoint, String status, String errorCode, String reason})?
      _getFailedAuditDetail(AuditLogItem log) {
    if (log.action.toUpperCase() != 'FAILED') return null;
    final obj = _safeParseObject(log.newValues);
    return (
      method: (obj['method'] ?? 'POST').toString(),
      endpoint: (obj['endpoint'] ?? '').toString(),
      status: (obj['status'] ?? 'ERROR').toString(),
      errorCode: (obj['errorCode'] ?? 'FAILED').toString(),
      reason: (obj['reason'] ?? 'Action failed').toString(),
    );
  }

  String _getAuditSummary(AuditLogItem log) {
    final l10n = context.l10n;
    if (log.action.toUpperCase() == 'FAILED') {
      final errObj = _safeParseObject(log.newValues);
      final code = errObj['errorCode'] != null ? '[${errObj['errorCode']}] ' : '';
      final reason = (errObj['reason'] ?? 'Action failed').toString();
      final method = errObj['method'] != null ? '${errObj['method']} ' : '';
      final endpoint = errObj['endpoint'] != null ? ' ($method${errObj['endpoint']})' : '';
      return '$code$reason$endpoint';
    }
    final rows = _buildDiffRows(log);
    final changed = rows.where((r) => r.changed).toList();
    if (changed.isEmpty) {
      return rows.isNotEmpty ? l10n.auditFieldsRecorded(rows.length) : '-';
    }
    const noisy = {
      'zatcaHash',
      'zatcaUuid',
      'zatcaQrCode',
      'zatcaIcv',
      'zatcaPrevHash',
      'zatcaSignedXml',
    };
    final meaningful = changed.where((r) => !noisy.contains(r.field)).toList();
    final pool = meaningful.isNotEmpty ? meaningful : changed;
    const priorityOrder = ['status', 'zatcaStatus', 'zatcaError'];
    final ordered = [...pool]..sort((a, b) {
        final ia = priorityOrder.indexOf(a.field);
        final ib = priorityOrder.indexOf(b.field);
        if (ia != -1 && ib != -1) return ia.compareTo(ib);
        if (ia != -1) return -1;
        if (ib != -1) return 1;
        return 0;
      });
    final preview = ordered.take(2).map((r) {
      final label = _formatAuditFieldLabel(r.field);
      if (r.oldVal == '—') return '$label: ${r.newVal}';
      if (r.newVal == '—') return '$label: ${r.oldVal} ${l10n.auditRemovedSuffix}';
      return '$label: ${r.oldVal} → ${r.newVal}';
    }).toList();
    final suffix = ordered.length > 2 ? ' (+${ordered.length - 2})' : '';
    return '${preview.join(', ')}$suffix';
  }

  String _formatAuditDateTime(String raw) {
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) return raw;
    return DateFormat('dd MMM y, HH:mm:ss').format(parsed.toLocal());
  }

  Future<void> _pickAuditDate({required bool isFrom}) async {
    final currentStr = isFrom ? _auditFromDate : _auditToDate;
    final initial = DateTime.tryParse(currentStr) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    final formatted = DateFormat('yyyy-MM-dd').format(picked);
    setState(() {
      if (isFrom) {
        _auditFromDate = formatted;
      } else {
        _auditToDate = formatted;
      }
    });
  }

  Future<void> _openAuditDetailModal(AuditLogItem log) async {
    final l10n = context.l10n;
    final colors = _getAuditActionColors(log.action);
    final rows = _buildDiffRows(log);
    final changedCount = rows.where((r) => r.changed).length;
    final failDetail = _getFailedAuditDetail(log);
    var showAllFields = changedCount == 0 || log.action.toUpperCase() == 'CREATE';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (c, setSt) {
          final visibleRows = (showAllFields || changedCount == 0)
              ? rows
              : rows.where((r) => r.changed).toList();
          return DraggableScrollableSheet(
            initialChildSize: 0.78,
            minChildSize: 0.45,
            maxChildSize: 0.95,
            expand: false,
            builder: (_, scrollCtrl) => Column(
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 8, 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: colors.bg,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    log.action,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: colors.fg,
                                    ),
                                  ),
                                ),
                                Text(
                                  log.entityName,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  _getAuditRecordRef(log),
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontFamily: 'monospace',
                                    color: Color(0xFF475569),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${_formatAuditDateTime(log.createdAt)} • ${log.userName.isNotEmpty ? log.userName : 'System'}'
                              '${(log.ipAddress ?? '').isNotEmpty ? ' • IP: ${log.ipAddress}' : ''}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView(
                    controller: scrollCtrl,
                    padding: const EdgeInsets.all(16),
                    children: [
                      if (failDetail != null) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF2F2),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFFFECACA)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.auditActionBlockedTitle(
                                  failDetail.status,
                                  failDetail.errorCode,
                                ),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFFB91C1C),
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                failDetail.reason,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFF7F1D1D),
                                ),
                              ),
                              if (failDetail.endpoint.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  '${failDetail.method} ${failDetail.endpoint}',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontFamily: 'monospace',
                                    color: Color(0xFF991B1B),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (log.action.toUpperCase() != 'FAILED' &&
                          rows.isNotEmpty &&
                          changedCount > 0) ...[
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          controlAffinity: ListTileControlAffinity.leading,
                          value: !showAllFields,
                          onChanged: (v) => setSt(() => showAllFields = !(v ?? true)),
                          title: Text(
                            l10n.auditShowChangedOnly(changedCount, rows.length),
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                        const SizedBox(height: 6),
                      ],
                      if (log.action.toUpperCase() != 'FAILED')
                        ...visibleRows.map(
                          (row) => Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: row.changed
                                  ? const Color(0xFFF8FAFC)
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: row.changed
                                    ? const Color(0xFFCBD5E1)
                                    : const Color(0xFFE2E8F0),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _formatAuditFieldLabel(row.field),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12.5,
                                    color: Color(0xFF1E293B),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            l10n.auditPreviousValueCol,
                                            style: const TextStyle(
                                              fontSize: 10.5,
                                              color: Color(0xFF94A3B8),
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            row.oldVal,
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: row.changed
                                                  ? const Color(0xFFB91C1C)
                                                  : const Color(0xFF475569),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            l10n.auditNewValueCol,
                                            style: const TextStyle(
                                              fontSize: 10.5,
                                              color: Color(0xFF94A3B8),
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            row.newVal,
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: row.changed
                                                  ? FontWeight.w600
                                                  : FontWeight.w400,
                                              color: row.changed
                                                  ? const Color(0xFF15803D)
                                                  : const Color(0xFF475569),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildAuditTab() {
    final l10n = context.l10n;
    const actionOptions = [
      '',
      'FAILED',
      'CREATE',
      'UPDATE',
      'POST',
      'APPROVE',
      'CONVERT',
      'VOID',
      'REJECT',
      'DELETE',
    ];

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.tabAuditLabel,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (_auditTotalElements > 0)
                        Text(
                          l10n.auditEntriesRecorded(_auditTotalElements),
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF64748B),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      SizedBox(
                        width: 200,
                        child: TextField(
                          controller: _auditEntityCtrl,
                          onSubmitted: (_) => _loadAuditLogs(page: 0),
                          decoration: InputDecoration(
                            hintText: l10n.auditFilterEntityHint,
                            isDense: true,
                            border: const OutlineInputBorder(),
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 150,
                        child: DropdownButtonFormField<String>(
                          initialValue: _auditActionFilter,
                          isDense: true,
                          decoration: const InputDecoration(
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                          items: actionOptions
                              .map(
                                (a) => DropdownMenuItem(
                                  value: a,
                                  child: Text(
                                    a.isEmpty ? l10n.allActionsLabel : a,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            setState(() => _auditActionFilter = v ?? '');
                            _loadAuditLogs(page: 0);
                          },
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => _pickAuditDate(isFrom: true),
                        icon: const Icon(Icons.calendar_today, size: 15),
                        label: Text(
                          _auditFromDate.isEmpty ? l10n.fromDateLabel : _auditFromDate,
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => _pickAuditDate(isFrom: false),
                        icon: const Icon(Icons.calendar_today, size: 15),
                        label: Text(
                          _auditToDate.isEmpty ? l10n.toDateLabel : _auditToDate,
                        ),
                      ),
                      FilledButton(
                        onPressed: () => _loadAuditLogs(page: 0),
                        child: Text(l10n.filter),
                      ),
                      OutlinedButton(
                        onPressed: _resetAuditFilters,
                        child: Text(l10n.reset),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: _auditLoading
              ? const Center(child: CircularProgressIndicator())
              : _auditLogs.isEmpty
                  ? Center(child: Text(l10n.noAuditEntriesMsg))
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                      itemCount: _auditLogs.length,
                      itemBuilder: (_, i) {
                        final log = _auditLogs[i];
                        final colors = _getAuditActionColors(log.action);
                        final isFailed = log.action.toUpperCase() == 'FAILED';
                        return Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          color: isFailed ? const Color(0xFFFEF2F2) : null,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => _openAuditDetailModal(log),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: colors.bg,
                                          borderRadius: BorderRadius.circular(999),
                                        ),
                                        child: Text(
                                          log.action,
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: colors.fg,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 7,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFF1F5F9),
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                        child: Text(
                                          log.entityName,
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w600,
                                            color: Color(0xFF334155),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          _getAuditRecordRef(log),
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            fontFamily: 'monospace',
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        l10n.view,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    _getAuditSummary(log),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: Color(0xFF334155),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    '${_formatAuditDateTime(log.createdAt)} • ${log.userName.isNotEmpty ? log.userName : 'System'}',
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: Color(0xFF64748B),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
        ),
        if (_auditTotalPages > 1)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                OutlinedButton(
                  onPressed: _auditPage > 0
                      ? () => _loadAuditLogs(page: _auditPage - 1)
                      : null,
                  child: Text(l10n.previousLabel),
                ),
                const SizedBox(width: 12),
                Text('${_auditPage + 1} / $_auditTotalPages'),
                const SizedBox(width: 12),
                OutlinedButton(
                  onPressed: _auditPage + 1 < _auditTotalPages
                      ? () => _loadAuditLogs(page: _auditPage + 1)
                      : null,
                  child: Text(l10n.next),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
