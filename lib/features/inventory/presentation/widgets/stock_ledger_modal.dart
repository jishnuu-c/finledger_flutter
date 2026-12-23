import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/localization/locale_provider.dart';
import '../../data/models/inventory_models.dart';
import '../../data/services/inventory_service.dart';

class StockLedgerModal extends StatefulWidget {
  final StockSummaryItem item;
  final InventoryService inventoryService;
  final List<Warehouse>? warehouses;
  final String baseCurrency;
  final int? initialWarehouseId;

  const StockLedgerModal({
    super.key,
    required this.item,
    required this.inventoryService,
    this.warehouses,
    this.baseCurrency = 'AED',
    this.initialWarehouseId,
  });

  static Future<void> show(
    BuildContext context, {
    required StockSummaryItem item,
    required InventoryService inventoryService,
    List<Warehouse>? warehouses,
    String baseCurrency = 'AED',
    int? initialWarehouseId,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (context) => StockLedgerModal(
        item: item,
        inventoryService: inventoryService,
        warehouses: warehouses,
        baseCurrency: baseCurrency,
        initialWarehouseId: initialWarehouseId,
      ),
    );
  }

  @override
  State<StockLedgerModal> createState() => _StockLedgerModalState();
}

class _StockLedgerModalState extends State<StockLedgerModal> {
  late Future<List<StockMovement>> _movementsFuture;
  List<Warehouse> _warehouses = [];
  int? _selectedWarehouseId;
  DateTime? _fromDate;
  DateTime? _toDate;

  final NumberFormat _currency2Format = NumberFormat('#,##0.00', 'en_US');
  final NumberFormat _currency4Format = NumberFormat('#,##0.00##', 'en_US');
  final NumberFormat _qtyFormat = NumberFormat('#,##0.##', 'en_US');
  final DateFormat _apiDateFormat = DateFormat('yyyy-MM-dd');
  final DateFormat _displayDateTimeFormat = DateFormat('dd MMM yyyy, HH:mm');

  @override
  void initState() {
    super.initState();
    _selectedWarehouseId = widget.initialWarehouseId;
    _warehouses = widget.warehouses ?? [];
    if (_warehouses.isEmpty) {
      widget.inventoryService.getWarehouses().then((list) {
        if (mounted) {
          setState(() => _warehouses = list);
        }
      });
    }
    _loadMovements();
  }

  void _loadMovements() {
    setState(() {
      _movementsFuture = widget.inventoryService.getItemMovements(
        widget.item.id,
        warehouseId: _selectedWarehouseId,
        fromDate: _fromDate != null ? _apiDateFormat.format(_fromDate!) : null,
        toDate: _toDate != null ? _apiDateFormat.format(_toDate!) : null,
      );
    });
  }

  Future<void> _pickDate({required bool isFrom}) async {
    final initial = isFrom
        ? (_fromDate ?? DateTime.now().subtract(const Duration(days: 30)))
        : (_toDate ?? DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      setState(() {
        if (isFrom) {
          _fromDate = picked;
        } else {
          _toDate = picked;
        }
      });
      _loadMovements();
    }
  }

  String _formatDate(String raw) {
    final dt = DateTime.tryParse(raw);
    if (dt == null) return raw;
    return _displayDateTimeFormat.format(dt.toLocal());
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final isMobile = screenWidth < 768;

    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: EdgeInsets.symmetric(
        horizontal: isMobile ? 12 : 32,
        vertical: isMobile ? 16 : 24,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: isMobile ? screenWidth - 24 : 950,
          maxHeight: screenHeight * 0.85,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Modal Header
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 16, 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.stockMovementLedger,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${widget.item.sku} \u2014 ${widget.item.name}',
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, color: Color(0xFF94A3B8), size: 22),
                    tooltip: l.close,
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: Color(0xFFE2E8F0)),

            // Modal Filters Bar
            Container(
              color: const Color(0xFFF8FAFC),
              padding: EdgeInsets.symmetric(horizontal: isMobile ? 16 : 24, vertical: 14),
              child: Wrap(
                spacing: 12,
                runSpacing: 10,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      // Warehouse Dropdown
                      Container(
                        height: 36,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFCBD5E1)),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<int?>(
                            value: _selectedWarehouseId,
                            icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: Color(0xFF64748B)),
                            style: const TextStyle(fontSize: 13, color: Color(0xFF334155)),
                            items: [
                              DropdownMenuItem<int?>(
                                value: null,
                                child: Text(l.allLocations),
                              ),
                              ..._warehouses.map(
                                (w) => DropdownMenuItem<int?>(
                                  value: w.id,
                                  child: Text(w.name),
                                ),
                              ),
                            ],
                            onChanged: (val) {
                              setState(() => _selectedWarehouseId = val);
                              _loadMovements();
                            },
                          ),
                        ),
                      ),

                      // From Date
                      _DateFilterChip(
                        label: '${l.fromLabel}:',
                        date: _fromDate,
                        format: _apiDateFormat,
                        onTap: () => _pickDate(isFrom: true),
                        onClear: _fromDate != null
                            ? () {
                                setState(() => _fromDate = null);
                                _loadMovements();
                              }
                            : null,
                      ),

                      // To Date
                      _DateFilterChip(
                        label: '${l.toLabel}:',
                        date: _toDate,
                        format: _apiDateFormat,
                        onTap: () => _pickDate(isFrom: false),
                        onClear: _toDate != null
                            ? () {
                                setState(() => _toDate = null);
                                _loadMovements();
                              }
                            : null,
                      ),
                    ],
                  ),

                  // Balance Summary
                  Wrap(
                    spacing: 16,
                    runSpacing: 6,
                    children: [
                      RichText(
                        text: TextSpan(
                          style: const TextStyle(fontSize: 13, color: Color(0xFF334155)),
                          children: [
                            TextSpan(text: '${l.currentOnHand}: '),
                            TextSpan(
                              text: '${_qtyFormat.format(widget.item.onHand)} ${widget.item.unit}',
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
                      RichText(
                        text: TextSpan(
                          style: const TextStyle(fontSize: 13, color: Color(0xFF334155)),
                          children: [
                            TextSpan(text: '${l.avgCostCol}: '),
                            TextSpan(
                              text: '${widget.baseCurrency} ${_currency4Format.format(widget.item.avgCost)}',
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: Color(0xFFE2E8F0)),

            // Modal Body
            Flexible(
              child: FutureBuilder<List<StockMovement>>(
                future: _movementsFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.all(40),
                      child: Center(child: CircularProgressIndicator(color: Color(0xFF2563EB))),
                    );
                  }

                  if (snapshot.hasError) {
                    final err = snapshot.error;
                    final msg = (err is DioException &&
                            err.response?.data is Map &&
                            (err.response!.data as Map)['message'] != null)
                        ? (err.response!.data as Map)['message'].toString()
                        : l.failedToLoadMovementsMsg;
                    return Padding(
                      padding: const EdgeInsets.all(32),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.error_outline, size: 32, color: Color(0xFFDC2626)),
                            const SizedBox(height: 8),
                            Text(
                              msg,
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 13, color: Color(0xFF475569)),
                            ),
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                              onPressed: _loadMovements,
                              icon: const Icon(Icons.refresh, size: 16),
                              label: Text(l.retryLabel),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  final movements = snapshot.data ?? [];
                  if (movements.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.all(40),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('📜', style: TextStyle(fontSize: 32)),
                            const SizedBox(height: 8),
                            Text(
                              l.noStockMovementsPeriod,
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 13.5, color: Color(0xFF64748B)),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  if (isMobile) {
                    return ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: movements.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final m = movements[index];
                        final isIn = m.quantity > 0;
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
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      _formatDate(m.movementDate),
                                      style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                                    ),
                                  ),
                                  _MovementTypeBadge(type: m.movementType, isIn: isIn),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  _WarehouseTag(label: m.warehouseName.isNotEmpty ? m.warehouseName : m.warehouseCode),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      '${m.sourceType} ${m.sourceRef}'.trim(),
                                      style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          l.qtyCol,
                                          style: const TextStyle(fontSize: 10.5, color: Color(0xFF64748B)),
                                        ),
                                        const SizedBox(height: 2),
                                        FittedBox(
                                          fit: BoxFit.scaleDown,
                                          alignment: AlignmentDirectional.centerStart,
                                          child: Text(
                                            '${isIn ? '+' : ''}${_qtyFormat.format(m.quantity)} ${widget.item.unit}',
                                            style: TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w700,
                                              color: isIn ? const Color(0xFF16A34A) : const Color(0xFFDC2626),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          l.runningBalance,
                                          style: const TextStyle(fontSize: 10.5, color: Color(0xFF64748B)),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 2),
                                        FittedBox(
                                          fit: BoxFit.scaleDown,
                                          alignment: AlignmentDirectional.centerEnd,
                                          child: Text(
                                            _qtyFormat.format(m.balanceQty),
                                            style: const TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w700,
                                              color: Color(0xFF0F172A),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  }

                  return SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: LayoutBuilder(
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
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                  child: Row(
                                    children: [
                                      Expanded(flex: 3, child: Text(l.date, style: _thStyle)),
                                      Expanded(flex: 2, child: Text(l.warehouse, style: _thStyle)),
                                      Expanded(flex: 2, child: Text(l.type, style: _thStyle)),
                                      Expanded(flex: 2, child: Text(l.reference, style: _thStyle)),
                                      Expanded(flex: 2, child: Text(l.qtyCol, textAlign: TextAlign.end, style: _thStyle)),
                                      Expanded(flex: 2, child: Text(l.unitCostCol, textAlign: TextAlign.end, style: _thStyle)),
                                      Expanded(flex: 2, child: Text(l.totalCostCol, textAlign: TextAlign.end, style: _thStyle)),
                                      Expanded(flex: 2, child: Text(l.runningBalance, textAlign: TextAlign.end, style: _thStyle)),
                                    ],
                                  ),
                                ),
                                const Divider(height: 1, color: Color(0xFFE2E8F0)),
                                ListView.separated(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: movements.length,
                                  separatorBuilder: (_, _) => const Divider(height: 1, color: Color(0xFFF1F5F9)),
                                  itemBuilder: (context, index) {
                                    final m = movements[index];
                                    final isIn = m.quantity > 0;
                                    return Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            flex: 3,
                                            child: Text(
                                              _formatDate(m.movementDate),
                                              style: const TextStyle(fontSize: 12, color: Color(0xFF475569)),
                                            ),
                                          ),
                                          Expanded(
                                            flex: 2,
                                            child: Align(
                                              alignment: AlignmentDirectional.centerStart,
                                              child: _WarehouseTag(
                                                label: m.warehouseName.isNotEmpty ? m.warehouseName : m.warehouseCode,
                                              ),
                                            ),
                                          ),
                                          Expanded(
                                            flex: 2,
                                            child: Align(
                                              alignment: AlignmentDirectional.centerStart,
                                              child: _MovementTypeBadge(type: m.movementType, isIn: isIn),
                                            ),
                                          ),
                                          Expanded(
                                            flex: 2,
                                            child: Text(
                                              '${m.sourceType} ${m.sourceRef}'.trim(),
                                              style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          Expanded(
                                            flex: 2,
                                            child: Text(
                                              '${isIn ? '+' : ''}${_qtyFormat.format(m.quantity)}',
                                              textAlign: TextAlign.end,
                                              style: TextStyle(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w600,
                                                color: isIn ? const Color(0xFF16A34A) : const Color(0xFFDC2626),
                                              ),
                                            ),
                                          ),
                                          Expanded(
                                            flex: 2,
                                            child: Text(
                                              '${widget.baseCurrency} ${_currency4Format.format(m.unitCost)}',
                                              textAlign: TextAlign.end,
                                              style: const TextStyle(fontSize: 12.5, color: Color(0xFF334155)),
                                            ),
                                          ),
                                          Expanded(
                                            flex: 2,
                                            child: Text(
                                              '${widget.baseCurrency} ${_currency2Format.format(m.totalCost)}',
                                              textAlign: TextAlign.end,
                                              style: const TextStyle(fontSize: 12.5, color: Color(0xFF334155)),
                                            ),
                                          ),
                                          Expanded(
                                            flex: 2,
                                            child: Text(
                                              _qtyFormat.format(m.balanceQty),
                                              textAlign: TextAlign.end,
                                              style: const TextStyle(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w700,
                                                color: Color(0xFF0F172A),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ),

            const Divider(height: 1, color: Color(0xFFE2E8F0)),
            // Modal Footer
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: Color(0xFFCBD5E1)),
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  child: Text(
                    l.close,
                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: Color(0xFF334155)),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static const TextStyle _thStyle = TextStyle(
    fontSize: 11.5,
    fontWeight: FontWeight.w600,
    color: Color(0xFF64748B),
  );
}

class _DateFilterChip extends StatelessWidget {
  final String label;
  final DateTime? date;
  final DateFormat format;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  const _DateFilterChip({
    required this.label,
    required this.date,
    required this.format,
    required this.onTap,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: const TextStyle(fontSize: 12.5, color: Color(0xFF475569))),
        const SizedBox(width: 6),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(6),
          child: Container(
            height: 34,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: const Color(0xFFCBD5E1)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  date != null ? format.format(date!) : 'dd-mm-yyyy',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: date != null ? const Color(0xFF0F172A) : const Color(0xFF94A3B8),
                  ),
                ),
                const SizedBox(width: 6),
                if (onClear != null)
                  GestureDetector(
                    onTap: onClear,
                    child: const Icon(Icons.close, size: 14, color: Color(0xFF64748B)),
                  )
                else
                  const Icon(Icons.calendar_today_outlined, size: 13, color: Color(0xFF64748B)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _WarehouseTag extends StatelessWidget {
  final String label;
  const _WarehouseTag({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w500,
          color: Color(0xFF3B82F6),
        ),
      ),
    );
  }
}

class _MovementTypeBadge extends StatelessWidget {
  final String type;
  final bool isIn;

  const _MovementTypeBadge({required this.type, required this.isIn});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isIn ? const Color(0xFFDCFCE7) : const Color(0xFFFEE2E2),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        type.replaceAll('_', ' '),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: isIn ? const Color(0xFF166534) : const Color(0xFF991B1B),
        ),
      ),
    );
  }
}
