import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' hide TextDirection;
import '../../../core/api/dio_client.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/presentation/providers/auth_provider.dart';
import '../data/models/inventory_models.dart';
import '../data/services/inventory_service.dart';

class ItemFormScreen extends StatefulWidget {
  final int? itemId;
  final InventoryService? inventoryService;

  const ItemFormScreen({
    super.key,
    this.itemId,
    this.inventoryService,
  });

  @override
  State<ItemFormScreen> createState() => _ItemFormScreenState();
}

class _ItemFormScreenState extends State<ItemFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _skuController = TextEditingController();
  final _barcodeController = TextEditingController();
  final _nameController = TextEditingController();
  final _nameArController = TextEditingController();
  final _salesPriceController = TextEditingController(text: '0.00');
  final _purchasePriceController = TextEditingController(text: '0.00');
  final _reorderLevelController = TextEditingController(text: '10');
  final _reorderQtyController = TextEditingController(text: '25');

  late InventoryService _service;
  bool _serviceInitialized = false;
  final NumberFormat _currencyFormat = NumberFormat('#,##0.00', 'en_US');

  bool _loading = true;
  bool _saving = false;
  bool _isActive = true;

  String _itemType = 'INVENTORY';
  String _unit = 'PCS';
  String _costingMethod = 'WEIGHTED_AVERAGE';
  int? _categoryId;
  int? _incomeAccountId;
  int? _cogsAccountId;
  int? _inventoryAccountId;
  int? _taxRateId;

  List<ItemCategory> _categories = [];
  List<InventorySimpleOption> _accounts = [];
  List<InventorySimpleOption> _taxRates = [];
  List<StockMovement> _movements = [];

  bool get _isEditMode => widget.itemId != null && widget.itemId! > 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_serviceInitialized) {
      DioClient? dioClient;
      try {
        dioClient = ProviderScope.containerOf(context, listen: false).read(dioClientProvider);
      } catch (_) {}
      _service = widget.inventoryService ?? InventoryService(dioClient: dioClient);
      _serviceInitialized = true;
      _loadData();
    }
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        _service.getCategories(),
        _service.getCatalogAccounts(),
        _service.getTaxRates(),
      ]);

      final cats = results[0] as List<ItemCategory>;
      final accts = results[1] as List<InventorySimpleOption>;
      final taxes = results[2] as List<InventorySimpleOption>;

      InventoryItemDetail? existing;
      List<StockMovement> movements = [];
      if (_isEditMode) {
        existing = await _service.getItemById(widget.itemId!);
        movements = await _service.getItemMovements(widget.itemId!);
      }

      if (!mounted) return;
      setState(() {
        _categories = cats;
        _accounts = accts;
        _taxRates = taxes;
        _movements = movements;

        if (existing != null) {
          _skuController.text = existing.sku;
          _barcodeController.text = existing.barcode ?? '';
          _nameController.text = existing.name;
          _nameArController.text = existing.nameAr;
          _salesPriceController.text = existing.salesPrice.toStringAsFixed(2);
          _purchasePriceController.text = existing.purchasePrice.toStringAsFixed(2);
          _reorderLevelController.text = existing.reorderLevel.toString();
          _reorderQtyController.text = existing.reorderQty.toString();
          _categoryId = existing.categoryId ?? cats.firstOrNull?.id;
          _itemType = existing.itemType;
          _unit = existing.unit;
          _costingMethod = existing.costingMethod;
          _incomeAccountId = existing.incomeAccountId ?? _pickDefaultAccount(accts, 'REVENUE');
          _cogsAccountId = existing.cogsAccountId ?? _pickDefaultAccount(accts, 'EXPENSE');
          _inventoryAccountId = existing.inventoryAccountId ?? _pickDefaultAccount(accts, 'ASSET');
          _taxRateId = existing.taxRateId ?? taxes.firstOrNull?.id;
          _isActive = existing.isActive;
        } else {
          _categoryId = cats.firstOrNull?.id;
          _incomeAccountId = _pickDefaultAccount(accts, 'REVENUE');
          _cogsAccountId = _pickDefaultAccount(accts, 'EXPENSE');
          _inventoryAccountId = _pickDefaultAccount(accts, 'ASSET');
          _taxRateId = taxes.firstOrNull?.id;
        }
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  int? _pickDefaultAccount(List<InventorySimpleOption> accts, String type) {
    final match = accts.where((a) => a.type.toUpperCase() == type).firstOrNull;
    return match?.id ?? accts.firstOrNull?.id;
  }

  @override
  void dispose() {
    _skuController.dispose();
    _barcodeController.dispose();
    _nameController.dispose();
    _nameArController.dispose();
    _salesPriceController.dispose();
    _purchasePriceController.dispose();
    _reorderLevelController.dispose();
    _reorderQtyController.dispose();
    super.dispose();
  }

  Future<void> _onSubmit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _saving = true);
    try {
      final req = InventoryItemDetail(
        id: widget.itemId ?? 0,
        sku: _skuController.text.trim().toUpperCase(),
        barcode: _barcodeController.text.trim(),
        name: _nameController.text.trim(),
        nameAr: _nameArController.text.trim(),
        categoryId: _categoryId,
        itemType: _itemType,
        unit: _unit,
        costingMethod: _costingMethod,
        salesPrice: double.tryParse(_salesPriceController.text.trim()) ?? 0.0,
        purchasePrice: double.tryParse(_purchasePriceController.text.trim()) ?? 0.0,
        reorderLevel: int.tryParse(_reorderLevelController.text.trim()) ?? 0,
        reorderQty: int.tryParse(_reorderQtyController.text.trim()) ?? 0,
        incomeAccountId: _incomeAccountId,
        cogsAccountId: _cogsAccountId,
        inventoryAccountId: _inventoryAccountId,
        taxRateId: _taxRateId,
        isActive: _isActive,
      );

      if (_isEditMode) {
        await _service.updateItem(widget.itemId!, req);
      } else {
        await _service.createItem(req);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.l10n.itemSavedSuccess),
          backgroundColor: AppColors.success,
        ),
      );
      final router = GoRouter.maybeOf(context);
      if (router != null && router.canPop()) {
        router.pop(true);
      } else if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: AppColors.error),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final title = _isEditMode ? l10n.editItemTitle : l10n.newInventorySku;

    return Scaffold(
      backgroundColor: AppColors.contentBackground,
      appBar: AppBar(
        title: Text(title),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 24),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 760),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _buildSectionCard(
                                  title: l10n.colDetails,
                                  children: [
                                    TextFormField(
                                      controller: _skuController,
                                      textCapitalization: TextCapitalization.characters,
                                      decoration: _inputDecoration('${l10n.skuCodeLabel} *'),
                                      validator: (v) => (v == null || v.trim().isEmpty)
                                          ? '${l10n.skuCodeLabel} *'
                                          : null,
                                    ),
                                    const SizedBox(height: 12),
                                    TextFormField(
                                      controller: _nameController,
                                      decoration: _inputDecoration('${l10n.itemName} *'),
                                      validator: (v) => (v == null || v.trim().isEmpty)
                                          ? '${l10n.itemName} *'
                                          : null,
                                    ),
                                    const SizedBox(height: 12),
                                    Directionality(
                                      textDirection: TextDirection.rtl,
                                      child: TextFormField(
                                        controller: _nameArController,
                                        textDirection: TextDirection.rtl,
                                        maxLength: 150,
                                        decoration: _inputDecoration(
                                          '${l10n.arabicNameLabel} *',
                                        ).copyWith(
                                          hintText: l10n.arabicNameHint,
                                          counterText: '',
                                        ),
                                        validator: (v) {
                                          final val = v?.trim() ?? '';
                                          if (val.isEmpty) {
                                            return l10n.arabicNameRequiredMsg;
                                          }
                                          if (val.length < 2) {
                                            return l10n.arabicNameMinLengthMsg;
                                          }
                                          return null;
                                        },
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    TextFormField(
                                      controller: _barcodeController,
                                      decoration: _inputDecoration(l10n.barcodeLabel),
                                    ),
                                    const SizedBox(height: 12),
                                    DropdownButtonFormField<int?>(
                                      initialValue: _categoryId,
                                      isExpanded: true,
                                      decoration: _inputDecoration(l10n.category),
                                      items: _categories
                                          .map((c) => DropdownMenuItem<int?>(
                                                value: c.id,
                                                child: Text(c.name, overflow: TextOverflow.ellipsis),
                                              ))
                                          .toList(),
                                      onChanged: (v) => setState(() => _categoryId = v),
                                    ),
                                    const SizedBox(height: 12),
                                    DropdownButtonFormField<String>(
                                      initialValue: _itemType,
                                      isExpanded: true,
                                      decoration: _inputDecoration(l10n.itemTypeLabel),
                                      items: const [
                                        DropdownMenuItem(value: 'INVENTORY', child: Text('INVENTORY')),
                                        DropdownMenuItem(value: 'NON_INVENTORY', child: Text('NON_INVENTORY')),
                                        DropdownMenuItem(value: 'SERVICE', child: Text('SERVICE')),
                                      ],
                                      onChanged: (v) {
                                        if (v != null) setState(() => _itemType = v);
                                      },
                                    ),
                                    const SizedBox(height: 12),
                                    DropdownButtonFormField<String>(
                                      initialValue: _unit,
                                      isExpanded: true,
                                      decoration: _inputDecoration(l10n.unitOfMeasureLabel),
                                      items: const ['PCS', 'KG', 'BOX', 'MTR', 'LTR', 'SET', 'HR']
                                          .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                                          .toList(),
                                      onChanged: (v) {
                                        if (v != null) setState(() => _unit = v);
                                      },
                                    ),
                                    const SizedBox(height: 12),
                                    DropdownButtonFormField<String>(
                                      initialValue: _costingMethod,
                                      isExpanded: true,
                                      decoration: _inputDecoration(l10n.costingMethodLabel),
                                      items: const [
                                        DropdownMenuItem(
                                          value: 'WEIGHTED_AVERAGE',
                                          child: Text('WEIGHTED_AVERAGE', overflow: TextOverflow.ellipsis),
                                        ),
                                        DropdownMenuItem(value: 'FIFO', child: Text('FIFO')),
                                      ],
                                      onChanged: (v) {
                                        if (v != null) setState(() => _costingMethod = v);
                                      },
                                    ),
                                    const SizedBox(height: 8),
                                    SwitchListTile.adaptive(
                                      contentPadding: EdgeInsets.zero,
                                      title: Text(l10n.statusActive),
                                      value: _isActive,
                                      onChanged: (v) => setState(() => _isActive = v),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                _buildSectionCard(
                                  title: l10n.unitPrice,
                                  children: [
                                    TextFormField(
                                      controller: _salesPriceController,
                                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                      decoration: _inputDecoration(l10n.salesPriceLabel),
                                    ),
                                    const SizedBox(height: 12),
                                    TextFormField(
                                      controller: _purchasePriceController,
                                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                      decoration: _inputDecoration(l10n.purchasePriceLabel),
                                    ),
                                    const SizedBox(height: 12),
                                    TextFormField(
                                      controller: _reorderLevelController,
                                      keyboardType: TextInputType.number,
                                      decoration: _inputDecoration(l10n.reorderLevel),
                                    ),
                                    const SizedBox(height: 12),
                                    TextFormField(
                                      controller: _reorderQtyController,
                                      keyboardType: TextInputType.number,
                                      decoration: _inputDecoration(l10n.reorderQtyLabel),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                _buildSectionCard(
                                  title: l10n.accounting,
                                  children: [
                                    DropdownButtonFormField<int?>(
                                      initialValue: _incomeAccountId,
                                      isExpanded: true,
                                      decoration: _inputDecoration(l10n.incomeAccountLabel),
                                      items: _accounts
                                          .map((a) => DropdownMenuItem<int?>(
                                                value: a.id,
                                                child: Text(
                                                  '${a.code} — ${a.name}',
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ))
                                          .toList(),
                                      onChanged: (v) => setState(() => _incomeAccountId = v),
                                    ),
                                    const SizedBox(height: 12),
                                    DropdownButtonFormField<int?>(
                                      initialValue: _cogsAccountId,
                                      isExpanded: true,
                                      decoration: _inputDecoration(l10n.cogsAccountLabel),
                                      items: _accounts
                                          .map((a) => DropdownMenuItem<int?>(
                                                value: a.id,
                                                child: Text(
                                                  '${a.code} — ${a.name}',
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ))
                                          .toList(),
                                      onChanged: (v) => setState(() => _cogsAccountId = v),
                                    ),
                                    const SizedBox(height: 12),
                                    DropdownButtonFormField<int?>(
                                      initialValue: _inventoryAccountId,
                                      isExpanded: true,
                                      decoration: _inputDecoration(l10n.inventoryAccountLabel),
                                      items: _accounts
                                          .map((a) => DropdownMenuItem<int?>(
                                                value: a.id,
                                                child: Text(
                                                  '${a.code} — ${a.name}',
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ))
                                          .toList(),
                                      onChanged: (v) => setState(() => _inventoryAccountId = v),
                                    ),
                                    const SizedBox(height: 12),
                                    DropdownButtonFormField<int?>(
                                      initialValue: _taxRateId,
                                      isExpanded: true,
                                      decoration: _inputDecoration(l10n.taxRateLabel),
                                      items: _taxRates
                                          .map((t) => DropdownMenuItem<int?>(
                                                value: t.id,
                                                child: Text(
                                                  '${t.name} (${t.code})',
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ))
                                          .toList(),
                                      onChanged: (v) => setState(() => _taxRateId = v),
                                    ),
                                  ],
                                ),
                                if (_isEditMode) ...[
                                  const SizedBox(height: 16),
                                  _buildSectionCard(
                                    title: l10n.stockLedger,
                                    children: _movements.isEmpty
                                        ? [
                                            Padding(
                                              padding: const EdgeInsets.symmetric(vertical: 8),
                                              child: Text(
                                                l10n.noInventoryItemsFound,
                                                style: const TextStyle(
                                                  fontSize: 13,
                                                  color: AppColors.textMuted,
                                                ),
                                              ),
                                            ),
                                          ]
                                        : _movements.map((m) {
                                            final isPositive = m.quantity >= 0;
                                            return Card(
                                              margin: const EdgeInsets.only(bottom: 8),
                                              elevation: 0,
                                              color: const Color(0xFFF8FAFC),
                                              shape: RoundedRectangleBorder(
                                                borderRadius: BorderRadius.circular(8),
                                                side: const BorderSide(color: AppColors.borderSubtle),
                                              ),
                                              child: Padding(
                                                padding: const EdgeInsets.all(12),
                                                child: Row(
                                                  children: [
                                                    Expanded(
                                                      child: Column(
                                                        crossAxisAlignment: CrossAxisAlignment.start,
                                                        children: [
                                                          Text(
                                                            '${m.movementType} · ${m.sourceRef}',
                                                            style: const TextStyle(
                                                              fontWeight: FontWeight.w600,
                                                              fontSize: 13,
                                                            ),
                                                          ),
                                                          const SizedBox(height: 2),
                                                          Text(
                                                            '${m.movementDate} · ${m.warehouseCode}',
                                                            style: const TextStyle(
                                                              fontSize: 12,
                                                              color: AppColors.textSecondary,
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                    Column(
                                                      crossAxisAlignment: CrossAxisAlignment.end,
                                                      children: [
                                                        Text(
                                                          '${isPositive ? '+' : ''}${m.quantity.toStringAsFixed(0)}',
                                                          style: TextStyle(
                                                            fontWeight: FontWeight.bold,
                                                            color: isPositive
                                                                ? AppColors.success
                                                                : AppColors.error,
                                                          ),
                                                        ),
                                                        Text(
                                                          _currencyFormat.format(m.totalCost),
                                                          style: const TextStyle(
                                                            fontSize: 11.5,
                                                            color: AppColors.textSecondary,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            );
                                          }).toList(),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 12),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      border: Border(top: BorderSide(color: AppColors.border)),
                    ),
                    child: SafeArea(
                      top: false,
                      child: Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _saving ? null : () => Navigator.of(context).maybePop(),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 46),
                              ),
                              child: Text(l10n.cancel, maxLines: 1, overflow: TextOverflow.ellipsis),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: FilledButton(
                              onPressed: _saving ? null : _onSubmit,
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFF2563EB),
                                minimumSize: const Size(0, 46),
                              ),
                              child: _saving
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Text(l10n.saveChanges, maxLines: 1, overflow: TextOverflow.ellipsis),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required List<Widget> children,
  }) {
    return Card(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 14),
            ...children,
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      isDense: true,
    );
  }
}
