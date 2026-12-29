import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/api/dio_client.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/presentation/providers/auth_provider.dart';
import '../data/models/inventory_models.dart';
import '../data/services/inventory_service.dart';

class _TransferLineModel {
  int? itemId;
  double availableQty = 0.0;
  double unitCost = 0.0;
  final TextEditingController qtyController;

  _TransferLineModel() : qtyController = TextEditingController(text: '1');

  double get quantity => double.tryParse(qtyController.text.trim()) ?? 0.0;
  double get totalCost => quantity * unitCost;

  void dispose() {
    qtyController.dispose();
  }
}

class StockTransferFormScreen extends StatefulWidget {
  final InventoryService? inventoryService;

  const StockTransferFormScreen({super.key, this.inventoryService});

  @override
  State<StockTransferFormScreen> createState() => _StockTransferFormScreenState();
}

class _StockTransferFormScreenState extends State<StockTransferFormScreen> {
  late InventoryService _inventoryService;
  bool _serviceInitialized = false;

  DateTime _transferDate = DateTime.now();
  int? _fromWarehouseId;
  int? _toWarehouseId;
  final TextEditingController _notesController = TextEditingController();

  List<Warehouse> _warehouses = [];
  List<InventoryItemDetail> _catalogItems = [];
  Map<int, StockBalanceRecord> _sourceBalances = {};
  final List<_TransferLineModel> _lines = [];
  List<StockTransfer> _transfers = [];
  int? _actionTransferId;

  bool _loading = true;
  bool _saving = false;
  bool _dispatching = false;
  bool _touched = false;

  final DateFormat _displayDateFormat = DateFormat('dd - MM - yyyy');
  final DateFormat _apiDateFormat = DateFormat('yyyy-MM-dd');
  final NumberFormat _currency2Format = NumberFormat('#,##0.00', 'en_US');
  final NumberFormat _currency4Format = NumberFormat('#,##0.00##', 'en_US');
  final NumberFormat _qtyFormat = NumberFormat('#,##0.##', 'en_US');

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_serviceInitialized) {
      _serviceInitialized = true;
      DioClient? dioClient;
      try {
        dioClient = ProviderScope.containerOf(context, listen: false)
            .read(dioClientProvider);
      } catch (_) {}
      _inventoryService =
          widget.inventoryService ?? InventoryService(dioClient: dioClient);
      _loadDependencies();
      _loadTransfers();
    }
  }

  @override
  void dispose() {
    _notesController.dispose();
    for (final l in _lines) {
      l.dispose();
    }
    super.dispose();
  }

  Future<void> _loadDependencies() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        _inventoryService.getWarehouses(),
        _inventoryService.getCatalogInventoryItems(),
      ]);

      if (!mounted) return;
      final activeWhs = (results[0] as List<Warehouse>).where((w) => w.isActive).toList();
      final items = results[1] as List<InventoryItemDetail>;

      int? defaultFrom;
      int? defaultTo;
      if (activeWhs.length >= 2) {
        defaultFrom = activeWhs[0].id;
        defaultTo = activeWhs[1].id;
      } else if (activeWhs.isNotEmpty) {
        defaultFrom = activeWhs[0].id;
      }

      setState(() {
        _warehouses = activeWhs;
        _catalogItems = items;
        _fromWarehouseId = defaultFrom;
        _toWarehouseId = defaultTo;
        if (_lines.isEmpty) {
          _lines.add(_TransferLineModel());
        }
        _loading = false;
      });

      if (defaultFrom != null) {
        await _onSourceWarehouseChanged(defaultFrom);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        if (_lines.isEmpty) _lines.add(_TransferLineModel());
        _loading = false;
      });
    }
  }

  Future<void> _onSourceWarehouseChanged(int? whId) async {
    setState(() => _fromWarehouseId = whId);
    if (whId == null) {
      setState(() {
        _sourceBalances = {};
        _updateLineSourceQuantities();
      });
      return;
    }

    try {
      final bals = await _inventoryService.getStockBalancesByWarehouse(whId);
      if (!mounted) return;
      setState(() {
        _sourceBalances = {for (final b in bals) b.itemId: b};
        _updateLineSourceQuantities();
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _sourceBalances = {};
        _updateLineSourceQuantities();
      });
    }
  }

  void _updateLineSourceQuantities() {
    for (final line in _lines) {
      final itemId = line.itemId;
      if (itemId != null) {
        final bal = _sourceBalances[itemId];
        final item = _findCatalogItem(itemId);
        line.availableQty = bal?.qtyOnHand ?? 0.0;
        line.unitCost = (bal != null && bal.avgCost > 0)
            ? bal.avgCost
            : (item?.purchasePrice ?? 0.0);
      } else {
        line.availableQty = 0.0;
        line.unitCost = 0.0;
      }
    }
  }

  void _addLine() {
    setState(() => _lines.add(_TransferLineModel()));
  }

  void _removeLine(int index) {
    if (_lines.length > 1) {
      setState(() {
        final removed = _lines.removeAt(index);
        removed.dispose();
      });
    } else {
      _showSnack(context.l10n.atLeastOneTransferLineMsg, isError: true);
    }
  }

  void _onItemSelected(int index, int? itemId) {
    setState(() {
      final line = _lines[index];
      line.itemId = itemId;
      if (itemId != null) {
        final bal = _sourceBalances[itemId];
        final item = _findCatalogItem(itemId);
        line.availableQty = bal?.qtyOnHand ?? 0.0;
        line.unitCost = (bal != null && bal.avgCost > 0)
            ? bal.avgCost
            : (item?.purchasePrice ?? 0.0);
      } else {
        line.availableQty = 0.0;
        line.unitCost = 0.0;
      }
    });
  }

  InventoryItemDetail? _findCatalogItem(int? itemId) {
    if (itemId == null) return null;
    return _catalogItems.where((i) => i.id == itemId).firstOrNull;
  }

  bool _isLineOverAvailable(int index) {
    final line = _lines[index];
    final itemId = line.itemId;
    if (itemId == null) return false;
    double totalForItem = 0.0;
    for (final l in _lines) {
      if (l.itemId == itemId && l.quantity > 0) {
        totalForItem += l.quantity;
      }
    }
    return line.quantity > line.availableQty || totalForItem > line.availableQty;
  }

  bool get _hasInsufficientStock {
    for (int i = 0; i < _lines.length; i++) {
      if (_isLineOverAvailable(i)) return true;
    }
    return false;
  }

  double get _totalUnits =>
      _lines.fold(0.0, (sum, l) => sum + l.quantity);

  double get _totalTransferValue =>
      _lines.fold(0.0, (sum, l) => sum + l.totalCost);

  bool _validateTransfer() {
    setState(() => _touched = true);
    final l = context.l10n;

    if (_fromWarehouseId == null || _toWarehouseId == null) {
      _showSnack(l.completeRequiredAdjustmentMsg, isError: true);
      return false;
    }
    if (_fromWarehouseId == _toWarehouseId) {
      _showSnack(l.destinationDifferentMsg, isError: true);
      return false;
    }
    if (_lines.isEmpty) {
      _showSnack(l.atLeastOneTransferLineMsg, isError: true);
      return false;
    }
    if (_lines.any((line) => line.itemId == null || line.quantity <= 0)) {
      _showSnack(l.selectItemEachLineMsg, isError: true);
      return false;
    }

    final itemIds = _lines.map((line) => line.itemId!).toList();
    if (itemIds.length != itemIds.toSet().length) {
      _showSnack(l.duplicateTransferItemMsg, isError: true);
      return false;
    }

    if (_hasInsufficientStock) {
      _showSnack(l.insufficientTransferStockMsg, isError: true);
      return false;
    }

    return true;
  }

  Map<String, dynamic> _buildPayload() {
    final notes = _notesController.text.trim();
    return {
      'transferDate': _apiDateFormat.format(_transferDate),
      'fromWarehouseId': _fromWarehouseId,
      'toWarehouseId': _toWarehouseId,
      if (notes.isNotEmpty) 'notes': notes,
      'lines': _lines
          .map(
            (l) => {
              'itemId': l.itemId,
              'quantity': l.quantity,
            },
          )
          .toList(),
    };
  }

  Future<void> _saveDraft() async {
    if (!_validateTransfer()) return;
    setState(() => _saving = true);
    try {
      await _inventoryService.createTransferRequest(_buildPayload());
      if (!mounted) return;
      setState(() => _saving = false);
      _showSnack(context.l10n.transferDraftSavedMsg, isError: false);
      _navigateBack();
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      _showSnack(context.l10n.error, isError: true);
    }
  }

  Future<void> _saveAndDispatch() async {
    if (!_validateTransfer()) return;
    setState(() => _dispatching = true);
    try {
      final draft = await _inventoryService.createTransferRequest(_buildPayload());
      try {
        await _inventoryService.dispatchTransferById(draft.id);
        if (!mounted) return;
        setState(() => _dispatching = false);
        _showSnack(context.l10n.transferDispatchedMsg, isError: false);
        _navigateBack();
      } catch (_) {
        if (!mounted) return;
        setState(() => _dispatching = false);
        _showSnack(context.l10n.transferDraftSavedMsg, isError: false);
        _navigateBack();
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _dispatching = false);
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
      initialDate: _transferDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      setState(() => _transferDate = picked);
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
                    _buildLocationsCard(),
                    const SizedBox(height: 20),
                    _buildItemsCard(isMobile),
                    if (_lines.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      _buildSummaryCard(isMobile),
                    ],
                    if (_transfers.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      _buildTransfersHistoryCard(isMobile),
                    ],
                  ],
                ),
              ),
      ),
    );
  }

  Future<void> _loadTransfers() async {
    try {
      final list = await _inventoryService.getTransfers(page: 0, size: 20);
      if (mounted) {
        setState(() => _transfers = list);
      }
    } catch (_) {}
  }

  Future<void> _dispatchExistingTransfer(StockTransfer t) async {
    final l = context.l10n;
    setState(() => _actionTransferId = t.id);
    try {
      await _inventoryService.dispatchTransferById(t.id);
      if (!mounted) return;
      setState(() => _actionTransferId = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l.transferDispatchedToast(t.transferNo)),
          backgroundColor: const Color(0xFF16A34A),
        ),
      );
      await _loadTransfers();
    } catch (e) {
      if (!mounted) return;
      setState(() => _actionTransferId = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _receiveExistingTransfer(StockTransfer t) async {
    final l = context.l10n;
    setState(() => _actionTransferId = t.id);
    try {
      await _inventoryService.receiveTransferById(t.id);
      if (!mounted) return;
      setState(() => _actionTransferId = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l.transferReceivedToast(t.transferNo)),
          backgroundColor: const Color(0xFF16A34A),
        ),
      );
      await _loadTransfers();
    } catch (e) {
      if (!mounted) return;
      setState(() => _actionTransferId = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _openInspectModal(StockTransfer initial) async {
    final l = context.l10n;
    var current = initial;
    var loadingDetails = true;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) {
        var requested = false;
        return StatefulBuilder(
          builder: (c, setSt) {
            if (!requested) {
              requested = true;
              _inventoryService.getTransferById(initial.id).then((full) {
                if (ctx.mounted) {
                  setSt(() {
                    current = full;
                    loadingDetails = false;
                  });
                }
              }).catchError((_) {
                if (ctx.mounted) {
                  setSt(() => loadingDetails = false);
                }
              });
            }

            return DraggableScrollableSheet(
              initialChildSize: 0.7,
              minChildSize: 0.45,
              maxChildSize: 0.92,
              expand: false,
              builder: (_, scrollCtrl) => Column(
                children: [
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 8, 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${l.transferTitlePrefix} ${current.transferNo}',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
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
                        Wrap(
                          spacing: 16,
                          runSpacing: 10,
                          children: [
                            _inspectMeta(l.date, current.transferDate),
                            _inspectMeta(l.status, current.status),
                            _inspectMeta(
                              l.fromWarehouse,
                              current.fromWarehouseName ??
                                  '${current.fromWarehouseId}',
                            ),
                            _inspectMeta(
                              l.toWarehouse,
                              current.toWarehouseName ??
                                  '${current.toWarehouseId}',
                            ),
                          ],
                        ),
                        if ((current.notes ?? '').isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Text(
                            '${l.notes}: ${current.notes}',
                            style: const TextStyle(
                              fontSize: 13,
                              color: Color(0xFF334155),
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        if (loadingDetails && current.lines.isEmpty)
                          const Padding(
                            padding: EdgeInsets.all(24),
                            child: Center(child: CircularProgressIndicator()),
                          )
                        else
                          ...current.lines.map(
                            (line) => Card(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        line.itemName?.isNotEmpty == true
                                            ? line.itemName!
                                            : (line.itemSku?.isNotEmpty == true
                                                ? line.itemSku!
                                                : (line.description.isNotEmpty
                                                    ? line.description
                                                    : '#${line.itemId}')),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13.5,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          '${l.transferQty}: ${_currency4Format.format(line.effectiveQty)}',
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        Text(
                                          '${l.unitCost}: ${_currency4Format.format(line.unitCost)}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: Color(0xFF64748B),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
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
        );
      },
    );
  }

  Widget _inspectMeta(String label, String value) {
    return SizedBox(
      width: 160,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Color(0xFF0F172A),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransfersHistoryCard(bool isMobile) {
    final l = context.l10n;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l.stockTransfersHistoryTitle,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 14),
          if (isMobile)
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _transfers.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final t = _transfers[i];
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
                            child: Text(
                              t.transferNo,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE2E8F0),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              t.status,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        t.transferDate,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF64748B),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${t.fromWarehouseName ?? t.fromWarehouseId} → ${t.toWarehouseName ?? t.toWarehouseId}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: Color(0xFF334155),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          OutlinedButton(
                            onPressed: () => _openInspectModal(t),
                            child: Text(l.inspectLabel),
                          ),
                          if (t.status == 'DRAFT')
                            FilledButton(
                              onPressed: _actionTransferId == t.id
                                  ? null
                                  : () => _dispatchExistingTransfer(t),
                              child: Text(l.dispatchBtnLabel),
                            ),
                          if (t.status == 'IN_TRANSIT')
                            FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFF16A34A),
                              ),
                              onPressed: _actionTransferId == t.id
                                  ? null
                                  : () => _receiveExistingTransfer(t),
                              child: Text(l.receiveBtnLabel),
                            ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowColor:
                    WidgetStateProperty.all(const Color(0xFFF8FAFC)),
                columns: [
                  DataColumn(label: Text(l.transferNoCol)),
                  DataColumn(label: Text(l.date.toUpperCase())),
                  DataColumn(label: Text(l.fromWarehouse.toUpperCase())),
                  DataColumn(label: Text(l.toWarehouse.toUpperCase())),
                  DataColumn(label: Text(l.status.toUpperCase())),
                  DataColumn(label: Text(l.actions.toUpperCase())),
                ],
                rows: _transfers.map((t) {
                  return DataRow(
                    cells: [
                      DataCell(
                        Text(
                          t.transferNo,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      DataCell(Text(t.transferDate)),
                      DataCell(
                        Text(t.fromWarehouseName ?? '${t.fromWarehouseId}'),
                      ),
                      DataCell(
                        Text(t.toWarehouseName ?? '${t.toWarehouseId}'),
                      ),
                      DataCell(
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            t.status,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      DataCell(
                        Wrap(
                          spacing: 6,
                          children: [
                            OutlinedButton(
                              onPressed: () => _openInspectModal(t),
                              child: Text(l.inspectLabel),
                            ),
                            if (t.status == 'DRAFT')
                              FilledButton(
                                onPressed: _actionTransferId == t.id
                                    ? null
                                    : () => _dispatchExistingTransfer(t),
                                child: Text(l.dispatchBtnLabel),
                              ),
                            if (t.status == 'IN_TRANSIT')
                              FilledButton(
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFF16A34A),
                                ),
                                onPressed: _actionTransferId == t.id
                                    ? null
                                    : () => _receiveExistingTransfer(t),
                                child: Text(l.receiveBtnLabel),
                              ),
                          ],
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
        ],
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
                l.newStockTransfer,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1E293B),
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                l.transfersSubtitle,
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
    final busy = _loading || _saving || _dispatching;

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
        _saving ? l.savingDraft : l.saveDraft,
        style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500, color: Color(0xFF334155)),
      ),
    );

    final dispatchBtn = ElevatedButton(
      onPressed: busy ? null : _saveAndDispatch,
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF2563EB),
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
      child: Text(
        _dispatching ? l.dispatching : l.saveAndDispatch,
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
          Expanded(child: dispatchBtn),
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
        dispatchBtn,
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

  Widget _buildLocationsCard() {
    final l = context.l10n;
    final sameWarehouse =
        _fromWarehouseId != null && _toWarehouseId != null && _fromWarehouseId == _toWarehouseId;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l.transferLocations,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: Color(0xFF0F172A)),
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final w = constraints.maxWidth;
              final cols = w >= 780 ? 3 : 1;
              const gap = 16.0;
              final fieldW = (w - gap * (cols - 1)) / cols;

              return Wrap(
                spacing: gap,
                runSpacing: 14,
                children: [
                  // Transfer Date
                  SizedBox(
                    width: fieldW,
                    child: _buildFieldWrapper(
                      label: l.transferDateLabel,
                      required: true,
                      child: InkWell(
                        onTap: _pickDate,
                        borderRadius: BorderRadius.circular(6),
                        child: Container(
                          height: 40,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: _inputBoxDecoration(),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _displayDateFormat.format(_transferDate),
                                style: const TextStyle(fontSize: 13.5, color: Color(0xFF1E293B)),
                              ),
                              const Icon(Icons.calendar_today_outlined, size: 16, color: Color(0xFF475569)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Source Warehouse
                  SizedBox(
                    width: fieldW,
                    child: _buildFieldWrapper(
                      label: l.sourceWarehouseLabel,
                      required: true,
                      child: Container(
                        height: 40,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: _inputBoxDecoration(isError: _touched && _fromWarehouseId == null),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<int?>(
                            isExpanded: true,
                            value: _warehouses.any((wh) => wh.id == _fromWarehouseId)
                                ? _fromWarehouseId
                                : null,
                            hint: Text(
                              l.selectSourceWarehouse,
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
                            onChanged: _onSourceWarehouseChanged,
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Destination Warehouse
                  SizedBox(
                    width: fieldW,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildFieldWrapper(
                          label: l.destinationWarehouseLabel,
                          required: true,
                          child: Container(
                            height: 40,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: _inputBoxDecoration(
                              isError: (_touched && _toWarehouseId == null) || sameWarehouse,
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<int?>(
                                isExpanded: true,
                                value: _warehouses.any((wh) => wh.id == _toWarehouseId)
                                    ? _toWarehouseId
                                    : null,
                                hint: Text(
                                  l.selectDestinationWarehouse,
                                  style: const TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
                                ),
                                icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: Color(0xFF475569)),
                                style: const TextStyle(fontSize: 13.5, color: Color(0xFF1E293B)),
                                items: _warehouses.map((wh) {
                                  final isSource = wh.id == _fromWarehouseId;
                                  return DropdownMenuItem<int?>(
                                    value: wh.id,
                                    enabled: !isSource,
                                    child: Text(
                                      '${wh.code} - ${wh.name}${isSource ? ' ${l.sourceTag}' : ''}',
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: isSource ? const Color(0xFF94A3B8) : const Color(0xFF1E293B),
                                      ),
                                    ),
                                  );
                                }).toList(),
                                onChanged: (val) => setState(() => _toWarehouseId = val),
                              ),
                            ),
                          ),
                        ),
                        if (sameWarehouse) ...[
                          const SizedBox(height: 4),
                          Text(
                            l.destinationDifferentMsg,
                            style: const TextStyle(fontSize: 12, color: Color(0xFFDC2626), fontWeight: FontWeight.w500),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 14),
          _buildFieldWrapper(
            label: l.transferNotesLabel,
            required: false,
            child: TextField(
              controller: _notesController,
              maxLines: 2,
              style: const TextStyle(fontSize: 13.5, color: Color(0xFF1E293B)),
              decoration: InputDecoration(
                hintText: l.transferNotesPlaceholder,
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

  Widget _buildItemsCard(bool isMobile) {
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
                  l.itemsToTransferTitle,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: Color(0xFF0F172A)),
                ),
              ),
              OutlinedButton(
                onPressed: _addLine,
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: Color(0xFFCBD5E1)),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                ),
                child: Text(
                  '+ ${l.addItemLine}',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Color(0xFF334155)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (isMobile)
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _lines.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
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
                              Expanded(
                                flex: 5,
                                child: Text.rich(
                                  TextSpan(
                                    text: '${l.colItem.toUpperCase()} ',
                                    children: const [TextSpan(text: '*', style: TextStyle(color: Color(0xFFEF4444)))],
                                  ),
                                  style: _thStyle,
                                ),
                              ),
                              Expanded(flex: 2, child: Text(l.sourceAvailableCol, textAlign: TextAlign.end, style: _thStyle)),
                              Expanded(
                                flex: 3,
                                child: Text.rich(
                                  TextSpan(
                                    text: '${l.transferQuantityCol} ',
                                    children: const [TextSpan(text: '*', style: TextStyle(color: Color(0xFFEF4444)))],
                                  ),
                                  textAlign: TextAlign.end,
                                  style: _thStyle,
                                ),
                              ),
                              Expanded(flex: 2, child: Text('${l.unitCost.toUpperCase()} (AED)', textAlign: TextAlign.end, style: _thStyle)),
                              Expanded(flex: 2, child: Text('${l.totalValue.toUpperCase()} (AED)', textAlign: TextAlign.end, style: _thStyle)),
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
    final l = context.l10n;
    final line = _lines[index];
    final item = _findCatalogItem(line.itemId);
    final unit = item?.unit ?? '';
    final isOver = _isLineOverAvailable(index);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Item Dropdown
          Expanded(
            flex: 5,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(end: 12),
              child: Container(
                height: 40,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: _inputBoxDecoration(isError: _touched && line.itemId == null),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int?>(
                    isExpanded: true,
                    value: _catalogItems.any((i) => i.id == line.itemId) ? line.itemId : null,
                    hint: Text(
                      l.selectItemPrompt,
                      style: const TextStyle(fontSize: 13.5, color: Color(0xFF1E293B)),
                    ),
                    icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: Color(0xFF475569)),
                    style: const TextStyle(fontSize: 13.5, color: Color(0xFF1E293B)),
                    items: _catalogItems
                        .map(
                          (it) => DropdownMenuItem<int?>(
                            value: it.id,
                            child: Text(
                              '${it.sku} - ${it.name} (${it.unit})',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (val) => _onItemSelected(index, val),
                  ),
                ),
              ),
            ),
          ),
          // Source Available
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                '${_qtyFormat.format(line.availableQty)}${unit.isNotEmpty ? ' $unit' : ''}',
                textAlign: TextAlign.end,
                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500, color: Color(0xFF64748B)),
              ),
            ),
          ),
          // Transfer Quantity
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                SizedBox(
                  width: 115,
                  height: 38,
                  child: TextField(
                    controller: line.qtyController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    textAlign: TextAlign.end,
                    onChanged: (_) => setState(() {}),
                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: Color(0xFF1E293B)),
                    decoration: InputDecoration(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(6),
                        borderSide: BorderSide(color: isOver ? const Color(0xFFEF4444) : const Color(0xFFCBD5E1)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(6),
                        borderSide: BorderSide(color: isOver ? const Color(0xFFEF4444) : const Color(0xFFCBD5E1)),
                      ),
                    ),
                  ),
                ),
                if (isOver) ...[
                  const SizedBox(height: 4),
                  Text(
                    '⚠️ ${l.exceedsAvailableStock} (${_qtyFormat.format(line.availableQty)} $unit)',
                    textAlign: TextAlign.end,
                    style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Color(0xFFDC2626)),
                  ),
                ],
              ],
            ),
          ),
          // Unit Cost
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                _currency4Format.format(line.unitCost),
                textAlign: TextAlign.end,
                style: const TextStyle(fontSize: 13.5, color: Color(0xFF64748B)),
              ),
            ),
          ),
          // Total Value
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                _currency2Format.format(line.totalCost),
                textAlign: TextAlign.end,
                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: Color(0xFF0F172A)),
              ),
            ),
          ),
          // Remove button
          SizedBox(
            width: 40,
            child: IconButton(
              onPressed: () => _removeLine(index),
              icon: const Icon(Icons.close, size: 18, color: Color(0xFF94A3B8)),
              tooltip: l.delete,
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
    final item = _findCatalogItem(line.itemId);
    final unit = item?.unit ?? '';
    final isOver = _isLineOverAvailable(index);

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
                child: Container(
                  height: 40,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: _inputBoxDecoration(isError: _touched && line.itemId == null),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<int?>(
                      isExpanded: true,
                      value: _catalogItems.any((i) => i.id == line.itemId) ? line.itemId : null,
                      hint: Text(l.selectItemPrompt, style: const TextStyle(fontSize: 13)),
                      icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: Color(0xFF475569)),
                      style: const TextStyle(fontSize: 13, color: Color(0xFF1E293B)),
                      items: _catalogItems
                          .map(
                            (it) => DropdownMenuItem<int?>(
                              value: it.id,
                              child: Text('${it.sku} - ${it.name} (${it.unit})', overflow: TextOverflow.ellipsis),
                            ),
                          )
                          .toList(),
                      onChanged: (val) => _onItemSelected(index, val),
                    ),
                  ),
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
                    Text(l.sourceAvailableCol, style: const TextStyle(fontSize: 10.5, color: Color(0xFF64748B))),
                    const SizedBox(height: 4),
                    Text(
                      '${_qtyFormat.format(line.availableQty)}${unit.isNotEmpty ? ' $unit' : ''}',
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: Color(0xFF475569)),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${l.transferQuantityCol} *', style: const TextStyle(fontSize: 10.5, color: Color(0xFF64748B))),
                    const SizedBox(height: 4),
                    SizedBox(
                      height: 36,
                      child: TextField(
                        controller: line.qtyController,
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
                            borderSide: BorderSide(color: isOver ? const Color(0xFFEF4444) : const Color(0xFFCBD5E1)),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(6),
                            borderSide: BorderSide(color: isOver ? const Color(0xFFEF4444) : const Color(0xFFCBD5E1)),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (isOver) ...[
            const SizedBox(height: 6),
            Text(
              '⚠️ ${l.exceedsAvailableStock} (${_qtyFormat.format(line.availableQty)} $unit)',
              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Color(0xFFDC2626)),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${l.unitCost}: AED ${_currency4Format.format(line.unitCost)}',
                style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
              ),
              Text(
                '${l.totalValue}: AED ${_currency2Format.format(line.totalCost)}',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF0F172A)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(bool isMobile) {
    final l = context.l10n;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(color: Color(0x0D000000), blurRadius: 3, offset: Offset(0, 1)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isMobile)
            Wrap(
              spacing: 16,
              runSpacing: 12,
              alignment: WrapAlignment.spaceAround,
              children: [
                _SummaryMetric(label: l.activeSkus.toUpperCase(), value: '${_lines.length}'),
                _SummaryMetric(label: l.totalUnitsCol, value: _qtyFormat.format(_totalUnits)),
                _SummaryMetric(
                  label: l.totalTransferValue.toUpperCase(),
                  value: '${_currency2Format.format(_totalTransferValue)} AED',
                  valueColor: const Color(0xFF2563EB),
                ),
              ],
            )
          else
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _SummaryMetric(label: l.activeSkus.toUpperCase(), value: '${_lines.length}'),
                _SummaryMetric(label: l.totalUnitsCol, value: _qtyFormat.format(_totalUnits)),
                _SummaryMetric(
                  label: l.totalTransferValue.toUpperCase(),
                  value: '${_currency2Format.format(_totalTransferValue)} AED',
                  valueColor: const Color(0xFF2563EB),
                ),
              ],
            ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Text(
              'ℹ️ ${l.stockImpactNote}',
              style: const TextStyle(fontSize: 12.5, color: Color(0xFF475569)),
            ),
          ),
        ],
      ),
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

  static BoxDecoration _inputBoxDecoration({bool isError = false}) => BoxDecoration(
        color: isError ? const Color(0xFFFFF5F5) : Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: isError ? const Color(0xFFEF4444) : const Color(0xFFCBD5E1)),
      );

  static const TextStyle _thStyle = TextStyle(
    fontSize: 11.5,
    fontWeight: FontWeight.w600,
    color: Color(0xFF64748B),
  );
}

class _SummaryMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;

  const _SummaryMetric({
    required this.label,
    required this.value,
    this.valueColor = const Color(0xFF0F172A),
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: Color(0xFF64748B),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}
