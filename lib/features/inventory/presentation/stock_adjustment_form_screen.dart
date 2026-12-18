import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../data/models/inventory_models.dart';
import '../data/services/inventory_service.dart';

class _AdjustmentLineModel {
  final int itemId;
  final String sku;
  final String name;
  double systemQty;
  double unitCost;
  final TextEditingController countedQtyController;

  _AdjustmentLineModel({
    required this.itemId,
    required this.sku,
    required this.name,
    required this.systemQty,
    required double countedQty,
    required this.unitCost,
  }) : countedQtyController = TextEditingController(
          text: countedQty == countedQty.roundToDouble()
              ? countedQty.toStringAsFixed(0)
              : countedQty.toStringAsFixed(2),
        );

  double get countedQty => double.tryParse(countedQtyController.text.trim()) ?? 0.0;
  double get differenceQty => countedQty - systemQty;
  double get valueImpact => differenceQty * unitCost;

  void dispose() {
    countedQtyController.dispose();
  }
}

class _JournalPreviewRow {
  final String accountName;
  final double debit;
  final double credit;

  const _JournalPreviewRow({
    required this.accountName,
    required this.debit,
    required this.credit,
  });
}

class StockAdjustmentFormScreen extends StatefulWidget {
  final InventoryService? inventoryService;

  const StockAdjustmentFormScreen({super.key, this.inventoryService});

  @override
  State<StockAdjustmentFormScreen> createState() => _StockAdjustmentFormScreenState();
}

class _StockAdjustmentFormScreenState extends State<StockAdjustmentFormScreen> {
  late final InventoryService _inventoryService;

  DateTime _adjustmentDate = DateTime.now();
  int? _warehouseId;
  String _reason = 'STOCK_COUNT';
  int? _adjustmentAccountId;

  final TextEditingController _notesController = TextEditingController();
  final TextEditingController _barcodeController = TextEditingController();
  int? _selectedCatalogItemId;

  List<Warehouse> _warehouses = [];
  List<InventorySimpleOption> _expenseAccounts = [];
  List<InventoryItemDetail> _catalogItems = [];
  final List<_AdjustmentLineModel> _lines = [];

  bool _loading = true;
  bool _saving = false;
  bool _posting = false;
  bool _loadingWarehouseStock = false;

  final DateFormat _displayDateFormat = DateFormat('dd - MM - yyyy');
  final DateFormat _apiDateFormat = DateFormat('yyyy-MM-dd');
  final NumberFormat _currency2Format = NumberFormat('#,##0.00', 'en_US');
  final NumberFormat _currency4Format = NumberFormat('#,##0.00##', 'en_US');
  final NumberFormat _qtyFormat = NumberFormat('#,##0.##', 'en_US');

  @override
  void initState() {
    super.initState();
    _inventoryService = widget.inventoryService ?? InventoryService();
    _loadDependencies();
  }

  @override
  void dispose() {
    _notesController.dispose();
    _barcodeController.dispose();
    for (final line in _lines) {
      line.dispose();
    }
    super.dispose();
  }

  Future<void> _loadDependencies() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        _inventoryService.getWarehouses(),
        _inventoryService.getCatalogAccounts(),
        _inventoryService.getCatalogInventoryItems(),
      ]);

      if (!mounted) return;
      final whs = results[0] as List<Warehouse>;
      final allAccounts = results[1] as List<InventorySimpleOption>;
      final expenseAccs = allAccounts
          .where((a) => a.type == 'EXPENSE' || a.code == '5150' || a.code == '5200')
          .toList();
      final items = results[2] as List<InventoryItemDetail>;

      final defaultWh = whs.where((w) => w.isDefault).firstOrNull ?? (whs.isNotEmpty ? whs.first : null);
      final defaultAdjAcc = expenseAccs
              .where((a) => a.code == '5150' || a.name.contains('Adjustment'))
              .firstOrNull ??
          (expenseAccs.isNotEmpty ? expenseAccs.first : null);

      setState(() {
        _warehouses = whs;
        _expenseAccounts = expenseAccs;
        _catalogItems = items;
        _warehouseId = defaultWh?.id;
        _adjustmentAccountId = defaultAdjAcc?.id;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _onWarehouseChanged(int? newWhId) async {
    setState(() => _warehouseId = newWhId);
    if (newWhId == null || _lines.isEmpty) return;

    try {
      final balances = await _inventoryService.getStockBalancesByWarehouse(newWhId);
      if (!mounted) return;
      final balMap = {for (final b in balances) b.itemId: b};
      setState(() {
        for (final line in _lines) {
          final bal = balMap[line.itemId];
          final item = _findCatalogItem(line.itemId);
          line.systemQty = bal?.qtyOnHand ?? 0.0;
          line.unitCost = (bal != null && bal.avgCost > 0)
              ? bal.avgCost
              : (item?.purchasePrice ?? 0.0);
        }
      });
    } catch (_) {
      // Keep existing line values if lookup fails
    }
  }

  Future<void> _loadEntireWarehouse() async {
    final whId = _warehouseId;
    if (whId == null) {
      _showSnack(context.l10n.selectWarehousePlaceholder, isError: true);
      return;
    }

    setState(() => _loadingWarehouseStock = true);
    try {
      final balances = await _inventoryService.getStockBalancesByWarehouse(whId);
      if (!mounted) return;

      for (final l in _lines) {
        l.dispose();
      }
      _lines.clear();

      for (final bal in balances) {
        final item = _findCatalogItem(bal.itemId);
        _lines.add(
          _AdjustmentLineModel(
            itemId: bal.itemId,
            sku: bal.itemSku.isNotEmpty ? bal.itemSku : (item?.sku ?? ''),
            name: bal.itemName.isNotEmpty ? bal.itemName : (item?.name ?? ''),
            systemQty: bal.qtyOnHand,
            countedQty: bal.qtyOnHand,
            unitCost: bal.avgCost > 0 ? bal.avgCost : (item?.purchasePrice ?? 0.0),
          ),
        );
      }

      setState(() => _loadingWarehouseStock = false);
      _showSnack('Loaded ${balances.length} items from selected warehouse.', isError: false);
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingWarehouseStock = false);
      _showSnack(context.l10n.error, isError: true);
    }
  }

  void _scanBarcode() {
    final raw = _barcodeController.text.trim();
    if (raw.isEmpty) return;
    final code = raw.toUpperCase();

    final item = _catalogItems.where((i) {
      final b = i.barcode?.toUpperCase();
      return (b != null && b == code) || i.sku.toUpperCase() == code;
    }).firstOrNull;

    if (item != null) {
      _addItemById(item.id);
      _barcodeController.clear();
    } else {
      _showSnack('Item with barcode/SKU "$code" not found.', isError: true);
    }
  }

  void _addItemFromSelect() {
    final id = _selectedCatalogItemId;
    if (id == null) return;
    _addItemById(id);
    setState(() => _selectedCatalogItemId = null);
  }

  Future<void> _addItemById(int itemId) async {
    if (_lines.any((l) => l.itemId == itemId)) {
      _showSnack('Item is already in the adjustment lines.', isError: false);
      return;
    }

    final item = _findCatalogItem(itemId);
    if (item == null) return;

    double sysQty = 0.0;
    double unitCost = item.purchasePrice;

    final whId = _warehouseId;
    if (whId != null) {
      try {
        final bal = await _inventoryService.getStockBalance(itemId, whId);
        if (bal != null) {
          sysQty = bal.qtyOnHand;
          if (bal.avgCost > 0) unitCost = bal.avgCost;
        }
      } catch (_) {
        // Default 0 qty if no stock balance record exists
      }
    }

    if (!mounted) return;
    setState(() {
      _lines.add(
        _AdjustmentLineModel(
          itemId: item.id,
          sku: item.sku,
          name: item.name,
          systemQty: sysQty,
          countedQty: sysQty,
          unitCost: unitCost,
        ),
      );
    });
  }

  void _removeLine(int index) {
    setState(() {
      final removed = _lines.removeAt(index);
      removed.dispose();
    });
  }

  InventoryItemDetail? _findCatalogItem(int itemId) {
    return _catalogItems.where((i) => i.id == itemId).firstOrNull;
  }

  double get _totalShortageValue {
    double sum = 0.0;
    for (final line in _lines) {
      if (line.differenceQty < 0) {
        sum += line.valueImpact.abs();
      }
    }
    return sum;
  }

  double get _totalSurplusValue {
    double sum = 0.0;
    for (final line in _lines) {
      if (line.differenceQty > 0) {
        sum += line.valueImpact;
      }
    }
    return sum;
  }

  double get _netValueImpact => _totalSurplusValue - _totalShortageValue;

  List<_JournalPreviewRow> get _journalPreview {
    final rows = <_JournalPreviewRow>[];
    final shortage = _totalShortageValue;
    final surplus = _totalSurplusValue;
    final acc = _expenseAccounts.where((a) => a.id == _adjustmentAccountId).firstOrNull;
    final accName = acc != null ? '${acc.code} - ${acc.name}' : 'Inventory Adjustments';

    if (shortage > 0) {
      rows.add(_JournalPreviewRow(accountName: '$accName (Shortage/Loss)', debit: shortage, credit: 0));
      rows.add(_JournalPreviewRow(accountName: '1300 - Merchandise Inventory', debit: 0, credit: shortage));
    }
    if (surplus > 0) {
      rows.add(_JournalPreviewRow(accountName: '1300 - Merchandise Inventory', debit: surplus, credit: 0));
      rows.add(_JournalPreviewRow(accountName: '$accName (Surplus Offset)', debit: 0, credit: surplus));
    }
    return rows;
  }

  bool _validateForm() {
    if (_warehouseId == null || _adjustmentAccountId == null || _lines.isEmpty) {
      _showSnack(context.l10n.completeRequiredAdjustmentMsg, isError: true);
      return false;
    }
    for (final line in _lines) {
      if (line.countedQty < 0) {
        _showSnack(context.l10n.completeRequiredAdjustmentMsg, isError: true);
        return false;
      }
    }
    return true;
  }

  Map<String, dynamic> _buildPayload() {
    return {
      'adjustmentDate': _apiDateFormat.format(_adjustmentDate),
      'warehouseId': _warehouseId,
      'reason': _reason,
      'adjustmentAccountId': _adjustmentAccountId,
      'notes': _notesController.text.trim(),
      'lines': _lines
          .map(
            (l) => {
              'itemId': l.itemId,
              'countedQty': l.countedQty,
              'unitCost': l.unitCost,
            },
          )
          .toList(),
    };
  }

  Future<void> _saveDraft() async {
    if (!_validateForm()) return;
    setState(() => _saving = true);
    try {
      await _inventoryService.createAdjustmentRequest(_buildPayload());
      if (!mounted) return;
      setState(() => _saving = false);
      _showSnack(context.l10n.adjustmentSavedMsg, isError: false);
      _navigateBack();
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      _showSnack(context.l10n.error, isError: true);
    }
  }

  Future<void> _saveAndPost() async {
    if (!_validateForm()) return;
    setState(() => _posting = true);
    try {
      final draft = await _inventoryService.createAdjustmentRequest(_buildPayload());
      await _inventoryService.postAdjustment(draft.id);
      if (!mounted) return;
      setState(() => _posting = false);
      _showSnack(context.l10n.adjustmentPostedMsg, isError: false);
      _navigateBack();
    } catch (_) {
      if (!mounted) return;
      setState(() => _posting = false);
      _showSnack(context.l10n.error, isError: true);
    }
  }

  void _navigateBack() {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.go(AppRoutes.inventoryItems);
    } else {
      Navigator.of(context).maybePop(true);
    }
  }

  void _showSnack(String msg, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? const Color(0xFFDC2626) : const Color(0xFF16A34A),
      ),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _adjustmentDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      setState(() => _adjustmentDate = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 768;

    return Scaffold(
      backgroundColor: AppColors.contentBackground,
      bottomNavigationBar: isMobile ? _buildMobileBottomBar() : null,
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  isMobile ? 12 : 24,
                  isMobile ? 12 : 24,
                  isMobile ? 12 : 24,
                  isMobile ? 24 : 32,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildPageHeader(isMobile),
                    const SizedBox(height: 24),
                    _buildAdjustmentDetailsCard(),
                    const SizedBox(height: 20),
                    _buildActionBarCard(isMobile),
                    const SizedBox(height: 20),
                    _buildLinesCard(isMobile),
                    if (_lines.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      _buildPreviewSection(isMobile),
                    ],
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildPageHeader(bool isMobile) {
    final l = context.l10n;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l.newStockAdjustment,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1E293B),
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                l.adjustmentsSubtitle,
                style: const TextStyle(fontSize: 13.5, color: Color(0xFF64748B)),
              ),
            ],
          ),
        ),
        if (!isMobile) ...[
          const SizedBox(width: 16),
          _buildHeaderActionsRow(isMobile: false),
        ],
      ],
    );
  }

  Widget _buildHeaderActionsRow({required bool isMobile}) {
    final l = context.l10n;
    final busy = _saving || _posting;

    final cancelBtn = OutlinedButton(
      onPressed: busy ? null : _navigateBack,
      style: OutlinedButton.styleFrom(
        backgroundColor: Colors.white,
        side: const BorderSide(color: Color(0xFFCBD5E1)),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
      child: Text(
        l.cancel,
        style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500, color: Color(0xFF334155)),
      ),
    );

    final saveBtn = OutlinedButton(
      onPressed: busy ? null : _saveDraft,
      style: OutlinedButton.styleFrom(
        backgroundColor: Colors.white,
        side: const BorderSide(color: Color(0xFFCBD5E1)),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
      child: Text(
        _saving ? l.loading : l.save,
        style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500, color: Color(0xFF334155)),
      ),
    );

    final postBtn = ElevatedButton(
      onPressed: busy ? null : _saveAndPost,
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF2563EB),
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
      child: Text(
        _posting ? l.loading : l.postJournal,
        style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500, color: Colors.white),
      ),
    );

    if (isMobile) {
      return Row(
        children: [
          Expanded(child: cancelBtn),
          const SizedBox(width: 8),
          Expanded(child: saveBtn),
          const SizedBox(width: 8),
          Expanded(child: postBtn),
        ],
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        cancelBtn,
        const SizedBox(width: 10),
        saveBtn,
        const SizedBox(width: 10),
        postBtn,
      ],
    );
  }

  Widget _buildMobileBottomBar() {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
        boxShadow: [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 12,
            offset: Offset(0, -4),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: SafeArea(
        top: false,
        child: _buildHeaderActionsRow(isMobile: true),
      ),
    );
  }

  Widget _buildAdjustmentDetailsCard() {
    final l = context.l10n;
    final reasonItems = [
      ('STOCK_COUNT', l.reasonStockCount),
      ('DAMAGED', l.reasonDamaged),
      ('EXPIRED', l.reasonExpired),
      ('THEFT', l.reasonTheft),
      ('OPENING', l.reasonOpening),
      ('OTHER', l.reasonOther),
    ];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l.adjustmentDetails,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: Color(0xFF0F172A)),
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final w = constraints.maxWidth;
              final cols = w >= 920 ? 4 : (w >= 540 ? 2 : 1);
              const gap = 16.0;
              final fieldW = (w - gap * (cols - 1)) / cols;

              return Wrap(
                spacing: gap,
                runSpacing: 14,
                children: [
                  // Adjustment Date
                  SizedBox(
                    width: fieldW,
                    child: _buildFieldWrapper(
                      label: l.adjustmentDateLabel,
                      required: true,
                      child: InkWell(
                        onTap: _pickDate,
                        borderRadius: BorderRadius.circular(6),
                        child: Container(
                          height: 40,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: _inputBoxDecoration,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _displayDateFormat.format(_adjustmentDate),
                                style: const TextStyle(fontSize: 13.5, color: Color(0xFF1E293B)),
                              ),
                              const Icon(Icons.calendar_today_outlined, size: 16, color: Color(0xFF475569)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Warehouse
                  SizedBox(
                    width: fieldW,
                    child: _buildFieldWrapper(
                      label: l.warehouse,
                      required: true,
                      child: Container(
                        height: 40,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: _inputBoxDecoration,
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<int?>(
                            isExpanded: true,
                            value: _warehouses.any((wh) => wh.id == _warehouseId) ? _warehouseId : null,
                            hint: Text(
                              l.selectWarehousePlaceholder,
                              style: const TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
                            ),
                            icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: Color(0xFF475569)),
                            style: const TextStyle(fontSize: 13.5, color: Color(0xFF1E293B)),
                            items: _warehouses
                                .map(
                                  (wh) => DropdownMenuItem<int?>(
                                    value: wh.id,
                                    child: Text(
                                      '${wh.code} - ${wh.name}',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: _onWarehouseChanged,
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Reason Code
                  SizedBox(
                    width: fieldW,
                    child: _buildFieldWrapper(
                      label: l.reasonCodeLabel,
                      required: true,
                      child: Container(
                        height: 40,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: _inputBoxDecoration,
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            isExpanded: true,
                            value: _reason,
                            icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: Color(0xFF475569)),
                            style: const TextStyle(fontSize: 13.5, color: Color(0xFF1E293B)),
                            items: reasonItems
                                .map(
                                  (r) => DropdownMenuItem<String>(
                                    value: r.$1,
                                    child: Text(r.$2, overflow: TextOverflow.ellipsis),
                                  ),
                                )
                                .toList(),
                            onChanged: (val) {
                              if (val != null) setState(() => _reason = val);
                            },
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Adjustment GL Account
                  SizedBox(
                    width: fieldW,
                    child: _buildFieldWrapper(
                      label: l.adjustmentGlAccountLabel,
                      required: true,
                      child: Container(
                        height: 40,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: _inputBoxDecoration,
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<int?>(
                            isExpanded: true,
                            value: _expenseAccounts.any((a) => a.id == _adjustmentAccountId)
                                ? _adjustmentAccountId
                                : null,
                            hint: Text(
                              l.selectAdjustmentAccountPlaceholder,
                              style: const TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
                            ),
                            icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: Color(0xFF475569)),
                            style: const TextStyle(fontSize: 13.5, color: Color(0xFF1E293B)),
                            items: _expenseAccounts
                                .map(
                                  (acc) => DropdownMenuItem<int?>(
                                    value: acc.id,
                                    child: Text(
                                      '${acc.code} - ${acc.name}',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (val) => setState(() => _adjustmentAccountId = val),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 14),
          _buildFieldWrapper(
            label: l.notes,
            required: false,
            child: TextField(
              controller: _notesController,
              maxLines: 2,
              style: const TextStyle(fontSize: 13.5, color: Color(0xFF1E293B)),
              decoration: InputDecoration(
                hintText: l.adjustmentNotesPlaceholder,
                hintStyle: const TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(6),
                  borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(6),
                  borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(6),
                  borderSide: const BorderSide(color: Color(0xFF3B82F6)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionBarCard(bool isMobile) {
    final l = context.l10n;

    final barcodeGroup = SizedBox(
      width: isMobile ? double.infinity : 300,
      child: Row(
        children: [
          Expanded(
            child: SizedBox(
              height: 40,
              child: TextField(
                controller: _barcodeController,
                onSubmitted: (_) => _scanBarcode(),
                style: const TextStyle(fontSize: 13.5, color: Color(0xFF1E293B)),
                decoration: InputDecoration(
                  hintText: l.scanBarcodeExactHint,
                  hintStyle: const TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
                  prefixIcon: const Padding(
                    padding: EdgeInsetsDirectional.only(start: 10, end: 6),
                    child: Text('🏷️', style: TextStyle(fontSize: 15)),
                  ),
                  prefixIconConstraints: const BoxConstraints(minWidth: 34, minHeight: 24),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                    borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                    borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                    borderSide: const BorderSide(color: Color(0xFF3B82F6)),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            onPressed: _scanBarcode,
            style: OutlinedButton.styleFrom(
              backgroundColor: Colors.white,
              side: const BorderSide(color: Color(0xFFCBD5E1)),
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
            ),
            child: Text(
              l.scanBtn,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Color(0xFF334155)),
            ),
          ),
        ],
      ),
    );

    final catalogGroup = SizedBox(
      width: isMobile ? double.infinity : 360,
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: _inputBoxDecoration,
              child: DropdownButtonHideUnderline(
                child: DropdownButton<int?>(
                  isExpanded: true,
                  value: _catalogItems.any((i) => i.id == _selectedCatalogItemId)
                      ? _selectedCatalogItemId
                      : null,
                  hint: Text(
                    l.selectItemToAddPlaceholder,
                    style: const TextStyle(fontSize: 13, color: Color(0xFF475569)),
                    overflow: TextOverflow.ellipsis,
                  ),
                  icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: Color(0xFF475569)),
                  style: const TextStyle(fontSize: 13.5, color: Color(0xFF1E293B)),
                  items: [
                    DropdownMenuItem<int?>(
                      value: null,
                      child: Text(l.selectItemToAddPlaceholder, overflow: TextOverflow.ellipsis),
                    ),
                    ..._catalogItems.map(
                      (item) => DropdownMenuItem<int?>(
                        value: item.id,
                        child: Text(
                          '${item.sku} - ${item.name}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                  onChanged: (val) => setState(() => _selectedCatalogItemId = val),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            onPressed: _selectedCatalogItemId == null ? null : _addItemFromSelect,
            style: OutlinedButton.styleFrom(
              backgroundColor: Colors.white,
              side: const BorderSide(color: Color(0xFFCBD5E1)),
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
            ),
            child: Text(
              l.addLineBtn,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: _selectedCatalogItemId == null ? const Color(0xFF94A3B8) : const Color(0xFF334155),
              ),
            ),
          ),
        ],
      ),
    );

    final loadAllBtn = OutlinedButton(
      onPressed: _loadingWarehouseStock ? null : _loadEntireWarehouse,
      style: OutlinedButton.styleFrom(
        backgroundColor: Colors.white,
        side: const BorderSide(color: Color(0xFF2563EB)),
        minimumSize: Size(isMobile ? double.infinity : 0, 40),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
      child: Text(
        _loadingWarehouseStock ? l.loading : '📋 ${l.loadEntireWarehouseBtn}',
        style: const TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
          color: Color(0xFF2563EB),
        ),
      ),
    );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration,
      child: Wrap(
        spacing: 14,
        runSpacing: 12,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          barcodeGroup,
          catalogGroup,
          loadAllBtn,
        ],
      ),
    );
  }

  Widget _buildLinesCard(bool isMobile) {
    final l = context.l10n;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  l.countedItemsTitle,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: Color(0xFF0F172A)),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${_lines.length} ${l.recordsSuffix}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF475569),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (_lines.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 16),
              child: Column(
                children: [
                  const Text('📝', style: TextStyle(fontSize: 32)),
                  const SizedBox(height: 10),
                  Text(
                    l.noAdjustmentItemsMsg,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 13.5, color: Color(0xFF64748B)),
                  ),
                ],
              ),
            )
          else if (isMobile)
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _lines.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) => _buildMobileLineCard(index),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                const minW = 820.0;
                final tableW = constraints.maxWidth < minW ? minW : constraints.maxWidth;
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: tableW,
                    child: Column(
                      children: [
                        Container(
                          color: const Color(0xFFF8FAFC),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          child: Row(
                            children: [
                              Expanded(flex: 5, child: Text(l.colItem.toUpperCase(), style: _thStyle)),
                              Expanded(flex: 2, child: Text(l.systemQty.toUpperCase(), textAlign: TextAlign.end, style: _thStyle)),
                              Expanded(
                                flex: 3,
                                child: Text.rich(
                                  TextSpan(
                                    text: '${l.countedQty.toUpperCase()} ',
                                    children: const [TextSpan(text: '*', style: TextStyle(color: Color(0xFFEF4444)))],
                                  ),
                                  textAlign: TextAlign.end,
                                  style: _thStyle,
                                ),
                              ),
                              Expanded(flex: 2, child: Text(l.differenceCol.toUpperCase(), textAlign: TextAlign.end, style: _thStyle)),
                              Expanded(flex: 3, child: Text(l.unitPriceCol.toUpperCase(), textAlign: TextAlign.end, style: _thStyle)),
                              Expanded(flex: 3, child: Text(l.valueImpactCol.toUpperCase(), textAlign: TextAlign.end, style: _thStyle)),
                              const SizedBox(width: 40),
                            ],
                          ),
                        ),
                        const Divider(height: 1, color: Color(0xFFE2E8F0)),
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _lines.length,
                          separatorBuilder: (_, _) => const Divider(height: 1, color: Color(0xFFF1F5F9)),
                          itemBuilder: (context, index) => _buildDesktopLineRow(index),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildDesktopLineRow(int index) {
    final line = _lines[index];
    final diff = line.differenceQty;
    final impact = line.valueImpact;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          // Item (SKU + Name)
          Expanded(
            flex: 5,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  line.sku,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF2563EB),
                  ),
                ),
                Text(
                  line.name,
                  style: const TextStyle(fontSize: 13.5, color: Color(0xFF0F172A)),
                ),
              ],
            ),
          ),
          // System Qty
          Expanded(
            flex: 2,
            child: Text(
              _qtyFormat.format(line.systemQty),
              textAlign: TextAlign.end,
              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500, color: Color(0xFF64748B)),
            ),
          ),
          // Counted Qty Input
          Expanded(
            flex: 3,
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: SizedBox(
                width: 110,
                height: 36,
                child: TextField(
                  controller: line.countedQtyController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  textAlign: TextAlign.end,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: Color(0xFF1E293B)),
                  decoration: InputDecoration(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(6),
                      borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(6),
                      borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                    ),
                  ),
                ),
              ),
            ),
          ),
          // Difference Badge
          Expanded(
            flex: 2,
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: _DiffBadge(diff: diff, qtyFormat: _qtyFormat),
            ),
          ),
          // Unit Price
          Expanded(
            flex: 3,
            child: Text(
              'AED ${_currency4Format.format(line.unitCost)}',
              textAlign: TextAlign.end,
              style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
            ),
          ),
          // Value Impact
          Expanded(
            flex: 3,
            child: Text(
              'AED ${_currency2Format.format(impact)}',
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: impact < 0
                    ? const Color(0xFFDC2626)
                    : (impact > 0 ? const Color(0xFF16A34A) : const Color(0xFF334155)),
              ),
            ),
          ),
          // Remove button
          SizedBox(
            width: 40,
            child: IconButton(
              onPressed: () => _removeLine(index),
              icon: const Icon(Icons.close, size: 18, color: Color(0xFF94A3B8)),
              tooltip: context.l10n.delete,
              visualDensity: VisualDensity.compact,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileLineCard(int index) {
    final l = context.l10n;
    final line = _lines[index];
    final diff = line.differenceQty;
    final impact = line.valueImpact;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      line.sku,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF2563EB),
                      ),
                    ),
                    Text(
                      line.name,
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF0F172A)),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => _removeLine(index),
                icon: const Icon(Icons.close, size: 18, color: Color(0xFF94A3B8)),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.systemQty, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                    const SizedBox(height: 4),
                    Text(
                      _qtyFormat.format(line.systemQty),
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF475569)),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${l.countedQty} *', style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                    const SizedBox(height: 4),
                    SizedBox(
                      height: 36,
                      child: TextField(
                        controller: line.countedQtyController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        textAlign: TextAlign.end,
                        onChanged: (_) => setState(() {}),
                        style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: Colors.white,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(6),
                            borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(6),
                            borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(l.differenceCol, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                  const SizedBox(height: 4),
                  _DiffBadge(diff: diff, qtyFormat: _qtyFormat),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${l.unitPriceCol}: AED ${_currency4Format.format(line.unitCost)}',
                style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
              ),
              Text(
                '${l.valueImpactCol}: AED ${_currency2Format.format(impact)}',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: impact < 0
                      ? const Color(0xFFDC2626)
                      : (impact > 0 ? const Color(0xFF16A34A) : const Color(0xFF334155)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPreviewSection(bool isMobile) {
    final l = context.l10n;
    final netImpact = _netValueImpact;
    final journalRows = _journalPreview;

    final stockEffectCard = Container(
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '📊 ${l.stockEffectSummary}',
            style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: Color(0xFF0F172A)),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: Text('${l.totalShortage}:', style: const TextStyle(fontSize: 13.5, color: Color(0xFF475569)))),
              const SizedBox(width: 12),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerEnd,
                  child: Text(
                    '- AED ${_currency2Format.format(_totalShortageValue)}',
                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: Color(0xFFDC2626)),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: Text('${l.totalSurplus}:', style: const TextStyle(fontSize: 13.5, color: Color(0xFF475569)))),
              const SizedBox(width: 12),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerEnd,
                  child: Text(
                    '+ AED ${_currency2Format.format(_totalSurplusValue)}',
                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: Color(0xFF16A34A)),
                  ),
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, color: Color(0xFFCBD5E1)),
          ),
          Row(
            children: [
              Expanded(child: Text('${l.netImpact}:', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF0F172A)))),
              const SizedBox(width: 12),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerEnd,
                  child: Text(
                    'AED ${_currency2Format.format(netImpact)}',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: netImpact < 0
                          ? const Color(0xFFDC2626)
                          : (netImpact > 0 ? const Color(0xFF16A34A) : const Color(0xFF0F172A)),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    final journalCard = Container(
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '📖 ${l.journalEntryPreview}',
            style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: Color(0xFF0F172A)),
          ),
          const SizedBox(height: 12),
          if (journalRows.isEmpty)
            Text(
              l.countedMatchSystemMsg,
              style: const TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
            )
          else
            Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: const BoxDecoration(
                    border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
                  ),
                  child: Row(
                    children: [
                      Expanded(flex: 4, child: Text(l.colAccount, style: _jThStyle)),
                      Expanded(flex: 2, child: Text('${l.debit} (AED)', textAlign: TextAlign.end, style: _jThStyle)),
                      Expanded(flex: 2, child: Text('${l.credit} (AED)', textAlign: TextAlign.end, style: _jThStyle)),
                    ],
                  ),
                ),
                ...journalRows.map(
                  (j) => Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: const BoxDecoration(
                      border: Border(bottom: BorderSide(color: Color(0xFFF1F5F9))),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 4,
                          child: Text(
                            j.accountName,
                            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: Color(0xFF1E293B)),
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            j.debit > 0 ? _currency2Format.format(j.debit) : '-',
                            textAlign: TextAlign.end,
                            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500),
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            j.credit > 0 ? _currency2Format.format(j.credit) : '-',
                            textAlign: TextAlign.end,
                            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );

    if (isMobile) {
      return Column(
        children: [
          stockEffectCard,
          const SizedBox(height: 16),
          journalCard,
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 2, child: stockEffectCard),
        const SizedBox(width: 20),
        Expanded(flex: 3, child: journalCard),
      ],
    );
  }

  Widget _buildFieldWrapper({
    required String label,
    required bool required,
    required Widget child,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            text: label,
            children: required
                ? const [TextSpan(text: ' *', style: TextStyle(color: Color(0xFFEF4444)))]
                : const [],
          ),
          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF334155)),
        ),
        const SizedBox(height: 6),
        child,
      ],
    );
  }

  static final BoxDecoration _cardDecoration = BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(12),
    border: Border.all(color: const Color(0xFFE2E8F0)),
    boxShadow: const [
      BoxShadow(color: Color(0x0D000000), blurRadius: 3, offset: Offset(0, 1)),
    ],
  );

  static final BoxDecoration _inputBoxDecoration = BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(6),
    border: Border.all(color: const Color(0xFFCBD5E1)),
  );

  static const TextStyle _thStyle = TextStyle(
    fontSize: 11.5,
    fontWeight: FontWeight.w600,
    color: Color(0xFF64748B),
  );

  static const TextStyle _jThStyle = TextStyle(
    fontSize: 11.5,
    fontWeight: FontWeight.w600,
    color: Color(0xFF64748B),
  );
}

class _DiffBadge extends StatelessWidget {
  final double diff;
  final NumberFormat qtyFormat;

  const _DiffBadge({required this.diff, required this.qtyFormat});

  @override
  Widget build(BuildContext context) {
    final Color bg;
    final Color fg;
    if (diff < 0) {
      bg = const Color(0xFFFEE2E2);
      fg = const Color(0xFF991B1B);
    } else if (diff > 0) {
      bg = const Color(0xFFDCFCE7);
      fg = const Color(0xFF166534);
    } else {
      bg = const Color(0xFFF1F5F9);
      fg = const Color(0xFF64748B);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        '${diff > 0 ? '+' : ''}${qtyFormat.format(diff)}',
        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }
}
