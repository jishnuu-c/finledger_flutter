import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart' as legacy_provider;
import '../../../core/api/dio_client.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/has_permission.dart';
import '../../auth/presentation/providers/auth_provider.dart';
import '../data/models/inventory_models.dart';
import '../data/services/inventory_service.dart';
import 'item_form_screen.dart';
import 'widgets/stock_ledger_modal.dart';

class ItemsAndStockScreen extends ConsumerStatefulWidget {
  final InventoryService? inventoryService;

  const ItemsAndStockScreen({super.key, this.inventoryService});

  @override
  ConsumerState<ItemsAndStockScreen> createState() =>
      _ItemsAndStockScreenState();
}

class _ItemsAndStockScreenState extends ConsumerState<ItemsAndStockScreen> {
  late InventoryService _inventoryService;
  bool _serviceInitialized = false;

  final TextEditingController _searchController = TextEditingController();
  int? _selectedCategoryId;
  int? _selectedWarehouseId;
  String _selectedStatus = 'ALL';

  bool _isLoading = true;
  String? _errorMessage;
  List<StockSummaryItem> _stockList = [];
  List<Warehouse> _warehouses = [];
  List<ItemCategory> _categories = [];

  final NumberFormat _currency2Format = NumberFormat('#,##0.00', 'en_US');
  final NumberFormat _currency4Format = NumberFormat('#,##0.00##', 'en_US');
  final NumberFormat _qtyFormat = NumberFormat('#,##0.##', 'en_US');

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_serviceInitialized) {
      _serviceInitialized = true;
      _inventoryService = _resolveInventoryService();
      _loadInitialData();
    }
  }

  InventoryService _resolveInventoryService() {
    if (widget.inventoryService != null) return widget.inventoryService!;
    DioClient? resolvedDio;
    try {
      resolvedDio = ref.read(dioClientProvider);
    } catch (_) {
      try {
        resolvedDio =
            legacy_provider.Provider.of<DioClient>(context, listen: false);
      } catch (_) {
        resolvedDio = null;
      }
    }
    return InventoryService(dioClient: resolvedDio);
  }

  String _extractError(Object error) {
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map && data['message'] != null) {
        return data['message'].toString();
      }
      if (error.message != null && error.message!.isNotEmpty) {
        return error.message!;
      }
    }
    return context.l10n.failedToLoadStockMsg;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    await Future.wait([
      _loadLookups(),
      _loadStock(),
    ]);
  }

  Future<void> _loadLookups() async {
    try {
      final results = await Future.wait([
        _inventoryService.getWarehouses(),
        _inventoryService.getCategories(),
      ]);
      if (!mounted) return;
      setState(() {
        _warehouses = results[0] as List<Warehouse>;
        _categories = results[1] as List<ItemCategory>;
      });
    } catch (_) {
      // Non-fatal; dropdowns keep All options
    }
  }

  Future<void> _loadStock() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }
    try {
      final data = await _inventoryService.getStockSummary(
        categoryId: _selectedCategoryId,
        warehouseId: _selectedWarehouseId,
        status: _selectedStatus == 'ALL' ? null : _selectedStatus,
      );
      if (!mounted) return;
      setState(() {
        _stockList = data;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = _extractError(e);
      });
    }
  }

  List<StockSummaryItem> get _filteredList {
    final term = _searchController.text.trim().toLowerCase();
    if (term.isEmpty) return _stockList;
    return _stockList.where((item) {
      return item.name.toLowerCase().contains(term) ||
          item.sku.toLowerCase().contains(term) ||
          item.category.toLowerCase().contains(term) ||
          item.barcode.toLowerCase().contains(term);
    }).toList();
  }

  String _resolveBaseCurrency() {
    try {
      final c = ref.watch(authNotifierProvider).user?.company.currency;
      if (c != null && c.isNotEmpty) return c;
    } catch (_) {}
    return 'AED';
  }

  double get _totalStockValue =>
      _stockList.fold(0.0, (sum, item) => sum + item.stockValue);

  int get _activeSkus => _stockList.length;

  int get _belowReorderCount =>
      _stockList.where((i) => i.status == 'LOW_STOCK' || i.status == 'LOW').length;

  int get _outOfStockCount =>
      _stockList.where((i) => i.status == 'OUT_OF_STOCK').length;

  void _openStockLedger(StockSummaryItem item) {
    StockLedgerModal.show(
      context,
      item: item,
      inventoryService: _inventoryService,
      warehouses: _warehouses,
      baseCurrency: _resolveBaseCurrency(),
      initialWarehouseId: _selectedWarehouseId,
    );
  }

  Future<void> _openItemForm({int? itemId}) async {
    final router = GoRouter.maybeOf(context);
    bool? changed;
    if (router != null) {
      final path = itemId == null
          ? AppRoutes.inventoryItemsNew
          : AppRoutes.inventoryItemDetail.replaceFirst(':id', '$itemId');
      changed = await router.push<bool>(path);
    } else {
      changed = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => ItemFormScreen(
            itemId: itemId,
            inventoryService: _inventoryService,
          ),
        ),
      );
    }
    if (changed == true && mounted) {
      _loadStock();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 768;

    return Scaffold(
      backgroundColor: AppColors.contentBackground,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadInitialData,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.symmetric(
              horizontal: isMobile ? 16 : 24,
              vertical: isMobile ? 16 : 24,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeader(isMobile),
                const SizedBox(height: 24),
                _buildKpiGrid(),
                const SizedBox(height: 24),
                _buildFilterBar(isMobile),
                const SizedBox(height: 20),
                _buildStockContent(isMobile),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(bool isMobile) {
    final l = context.l10n;
    return Wrap(
      spacing: 16,
      runSpacing: 16,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l.stockOverviewTitle,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1E293B),
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              l.stockOverviewSubtitle,
              style: const TextStyle(
                fontSize: 13.5,
                color: Color(0xFF64748B),
              ),
            ),
          ],
        ),
        Wrap(
          spacing: 10,
          runSpacing: 8,
          children: [
            HasPermission.any(
              permissions: const ['ITEM_CREATE', 'ITEM_EDIT'],
              child: ElevatedButton.icon(
                onPressed: () => _openItemForm(),
                icon: const Icon(Icons.add, size: 16, color: Colors.white),
                label: Text(
                  l.newCatalogItem,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2563EB),
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ),
            OutlinedButton.icon(
              onPressed: () => GoRouter.maybeOf(context)?.push(AppRoutes.inventoryTransfersNew),
              icon: const Icon(Icons.swap_horiz_rounded, size: 16, color: Color(0xFF334155)),
              label: Text(
                l.newStockTransfer,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF334155),
                ),
              ),
              style: OutlinedButton.styleFrom(
                backgroundColor: Colors.white,
                side: const BorderSide(color: Color(0xFFCBD5E1)),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
            OutlinedButton.icon(
              onPressed: () => GoRouter.maybeOf(context)?.push(AppRoutes.inventoryAdjustmentsNew),
              icon: const Icon(Icons.balance_outlined, size: 16, color: Color(0xFF334155)),
              label: Text(
                l.newStockAdjustment,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF334155),
                ),
              ),
              style: OutlinedButton.styleFrom(
                backgroundColor: Colors.white,
                side: const BorderSide(color: Color(0xFFCBD5E1)),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildKpiGrid() {
    final l = context.l10n;
    final baseCurrency = _resolveBaseCurrency();
    final cards = [
      _KpiCardData(
        emoji: '💰',
        iconBg: const Color(0xFFEFF6FF),
        label: l.totalStockValue.toUpperCase(),
        value: '$baseCurrency ${_currency2Format.format(_totalStockValue)}',
        valueColor: const Color(0xFF0F172A),
        hint: l.acrossAllWarehouses,
      ),
      _KpiCardData(
        emoji: '📦',
        iconBg: const Color(0xFFEEF2FF),
        label: l.activeSkus.toUpperCase(),
        value: '$_activeSkus',
        valueColor: const Color(0xFF0F172A),
        hint: l.catalogInventoryItems,
      ),
      _KpiCardData(
        emoji: '⚠️',
        iconBg: const Color(0xFFFFF7ED),
        label: l.belowReorderLevel.toUpperCase(),
        value: '$_belowReorderCount',
        valueColor: const Color(0xFFD97706),
        hint: l.needsReplenishment,
        leftAccentColor: _belowReorderCount > 0 ? const Color(0xFFF59E0B) : null,
      ),
      _KpiCardData(
        emoji: '🚫',
        iconBg: const Color(0xFFFEF2F2),
        label: l.outOfStock.toUpperCase(),
        value: '$_outOfStockCount',
        valueColor: const Color(0xFFDC2626),
        hint: l.zeroAvailableQuantity,
        leftAccentColor: _outOfStockCount > 0 ? const Color(0xFFEF4444) : null,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final cols = width >= 1024 ? 4 : (width >= 560 ? 2 : 1);
        const gap = 16.0;
        final cardWidth = (width - gap * (cols - 1)) / cols;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: cards
              .map((c) => SizedBox(width: cardWidth, child: _buildKpiCard(c)))
              .toList(),
        );
      },
    );
  }

  Widget _buildKpiCard(_KpiCardData data) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 3,
            offset: Offset(0, 1),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (data.leftAccentColor != null)
              Container(width: 4, color: data.leftAccentColor),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: data.iconBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      alignment: Alignment.center,
                      child: Text(data.emoji, style: const TextStyle(fontSize: 20)),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            data.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF64748B),
                              letterSpacing: 0.4,
                            ),
                          ),
                          const SizedBox(height: 3),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: AlignmentDirectional.centerStart,
                            child: Text(
                              data.value,
                              style: TextStyle(
                                fontSize: 21,
                                fontWeight: FontWeight.w700,
                                color: data.valueColor,
                                letterSpacing: -0.3,
                              ),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            data.hint,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: Color(0xFF94A3B8),
                            ),
                          ),
                        ],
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

  Widget _buildFilterBar(bool isMobile) {
    final l = context.l10n;
    final statusOptions = [
      ('ALL', l.allStock),
      ('IN_STOCK', l.inStock),
      ('LOW_STOCK', l.lowStock),
      ('OUT_OF_STOCK', l.outOfStock),
    ];

    final searchField = SizedBox(
      width: isMobile ? double.infinity : 260,
      height: 40,
      child: TextField(
        controller: _searchController,
        onChanged: (_) => setState(() {}),
        style: const TextStyle(fontSize: 13.5, color: Color(0xFF1E293B)),
        decoration: InputDecoration(
          hintText: l.searchBySkuBarcodeName,
          hintStyle: const TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
          prefixIcon: const Icon(Icons.search, size: 18, color: Color(0xFF64748B)),
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Color(0xFF3B82F6)),
          ),
        ),
      ),
    );

    final warehouseDropdown = Container(
      width: isMobile ? double.infinity : 220,
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFCBD5E1)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int?>(
          value: _warehouses.any((w) => w.id == _selectedWarehouseId) ? _selectedWarehouseId : null,
          isExpanded: true,
          icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: Color(0xFF64748B)),
          style: const TextStyle(fontSize: 13.5, color: Color(0xFF334155)),
          items: [
            DropdownMenuItem<int?>(
              value: null,
              child: Text(l.allWarehouses, overflow: TextOverflow.ellipsis, maxLines: 1),
            ),
            ..._warehouses.map(
              (w) => DropdownMenuItem<int?>(
                value: w.id,
                child: Text('${w.code} — ${w.name}', overflow: TextOverflow.ellipsis, maxLines: 1),
              ),
            ),
          ],
          onChanged: (val) {
            setState(() => _selectedWarehouseId = val);
            _loadStock();
          },
        ),
      ),
    );

    final categoryDropdown = Container(
      width: isMobile ? double.infinity : 200,
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFCBD5E1)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int?>(
          value: _categories.any((c) => c.id == _selectedCategoryId) ? _selectedCategoryId : null,
          isExpanded: true,
          icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: Color(0xFF64748B)),
          style: const TextStyle(fontSize: 13.5, color: Color(0xFF334155)),
          items: [
            DropdownMenuItem<int?>(
              value: null,
              child: Text(l.allCategories, overflow: TextOverflow.ellipsis, maxLines: 1),
            ),
            ..._categories.map(
              (c) => DropdownMenuItem<int?>(
                value: c.id,
                child: Text(c.name, overflow: TextOverflow.ellipsis, maxLines: 1),
              ),
            ),
          ],
          onChanged: (val) {
            setState(() => _selectedCategoryId = val);
            _loadStock();
          },
        ),
      ),
    );

    final statusPills = Wrap(
      spacing: 8,
      runSpacing: 8,
      children: statusOptions.map((opt) {
        final isActive = _selectedStatus == opt.$1;
        Color activeBg;
        switch (opt.$1) {
          case 'IN_STOCK':
            activeBg = const Color(0xFF16A34A);
            break;
          case 'LOW_STOCK':
            activeBg = const Color(0xFFD97706);
            break;
          case 'OUT_OF_STOCK':
            activeBg = const Color(0xFFDC2626);
            break;
          default:
            activeBg = const Color(0xFF0F172A);
        }
        return InkWell(
          onTap: () {
            if (_selectedStatus != opt.$1) {
              setState(() => _selectedStatus = opt.$1);
              _loadStock();
            }
          },
          borderRadius: BorderRadius.circular(999),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: isActive ? activeBg : const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: isActive ? activeBg : const Color(0xFFCBD5E1),
              ),
            ),
            child: Text(
              opt.$2,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: isActive ? Colors.white : const Color(0xFF475569),
              ),
            ),
          ),
        );
      }).toList(),
    );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Wrap(
        spacing: 14,
        runSpacing: 12,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              searchField,
              warehouseDropdown,
              categoryDropdown,
            ],
          ),
          statusPills,
        ],
      ),
    );
  }

  Widget _buildStockContent(bool isMobile) {
    final l = context.l10n;
    if (_isLoading) {
      return Container(
        padding: const EdgeInsets.all(48),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(color: Color(0xFF2563EB)),
              const SizedBox(height: 12),
              Text(
                l.loadingStockSummaryMsg,
                style: const TextStyle(fontSize: 13.5, color: Color(0xFF64748B)),
              ),
            ],
          ),
        ),
      );
    }

    if (_errorMessage != null) {
      return Container(
        padding: const EdgeInsets.all(36),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 36, color: Color(0xFFDC2626)),
              const SizedBox(height: 10),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13.5, color: Color(0xFF475569)),
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: _loadStock,
                icon: const Icon(Icons.refresh, size: 17),
                label: Text(l.retryLabel),
              ),
            ],
          ),
        ),
      );
    }

    final items = _filteredList;
    if (items.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(48),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('📦', style: TextStyle(fontSize: 36)),
              const SizedBox(height: 10),
              Text(
                l.noInventoryItemsMatching,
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
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) => _buildMobileItemCard(items[index]),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, constraints) {
          const minTableWidth = 1200.0;
          final tableWidth = constraints.maxWidth < minTableWidth
              ? minTableWidth
              : constraints.maxWidth;

          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: tableWidth,
              child: Column(
                children: [
                  Container(
                    color: const Color(0xFFF8FAFC),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Row(
                      children: [
                        Expanded(flex: 3, child: Text(l.skuCode, style: _thStyle)),
                        Expanded(flex: 5, child: Text(l.nameCol, style: _thStyle)),
                        Expanded(flex: 3, child: Text(l.category.toUpperCase(), style: _thStyle)),
                        Expanded(flex: 3, child: Text(l.warehousesCol, style: _thStyle)),
                        Expanded(flex: 2, child: Text(l.colOnHand, textAlign: TextAlign.end, style: _thStyle)),
                        Expanded(flex: 2, child: Text(l.reservedQtyCol.toUpperCase(), textAlign: TextAlign.end, style: _thStyle)),
                        Expanded(flex: 2, child: Text(l.availableQtyCol.toUpperCase(), textAlign: TextAlign.end, style: _thStyle)),
                        Expanded(flex: 2, child: Text(l.colReorderLevel, textAlign: TextAlign.end, style: _thStyle)),
                        Expanded(flex: 3, child: Text(l.standardCost, textAlign: TextAlign.end, style: _thStyle)),
                        Expanded(flex: 3, child: Text(l.stockValueCol, textAlign: TextAlign.end, style: _thStyle)),
                        Expanded(flex: 3, child: Center(child: Text(l.status.toUpperCase(), style: _thStyle))),
                        Expanded(flex: 3, child: Center(child: Text(l.generalLedgerEnquiry, textAlign: TextAlign.center, style: _thStyle))),
                        Expanded(flex: 2, child: Align(alignment: AlignmentDirectional.centerEnd, child: Text(l.actions.toUpperCase(), style: _thStyle))),
                      ],
                    ),
                  ),
                  const Divider(height: 1, color: Color(0xFFE2E8F0)),
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const Divider(height: 1, color: Color(0xFFF1F5F9)),
                    itemBuilder: (context, index) => _buildDesktopRow(items[index]),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildDesktopRow(StockSummaryItem item) {
    final l = context.l10n;
    final baseCurrency = _resolveBaseCurrency();
    final whEntries = item.whQuantities.isNotEmpty
        ? item.whQuantities.entries
        : item.warehouseStock.entries.map((e) => MapEntry(e.key, e.value.toDouble()));
    final onHandVal = item.effectiveOnHand;
    final availVal = item.effectiveAvailable;
    final onHandColor = onHandVal <= 0
        ? const Color(0xFFDC2626)
        : (onHandVal <= item.reorderLevel ? const Color(0xFFD97706) : const Color(0xFF0F172A));
    final availColor = availVal <= 0
        ? const Color(0xFFDC2626)
        : (availVal <= item.reorderLevel ? const Color(0xFFD97706) : const Color(0xFF0F172A));

    return InkWell(
      onTap: () => _openStockLedger(item),
      hoverColor: const Color(0xFFF8FAFC),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            // SKU CODE
            Expanded(
              flex: 3,
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    item.sku,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF2563EB),
                    ),
                  ),
                ),
              ),
            ),
            // NAME + UNIT
            Expanded(
              flex: 5,
              child: Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.unit,
                      style: const TextStyle(fontSize: 11.5, color: Color(0xFF94A3B8)),
                    ),
                  ],
                ),
              ),
            ),
            // CATEGORY
            Expanded(
              flex: 3,
              child: Text(
                item.category.isNotEmpty ? item.category : l.uncategorized,
                style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
              ),
            ),
            // WAREHOUSES
            Expanded(
              flex: 3,
              child: whEntries.isEmpty
                  ? Text(l.noneLabel, style: const TextStyle(fontSize: 12.5, color: Color(0xFF94A3B8)))
                  : Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: whEntries
                          .map(
                            (e) => Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                '${e.key}: ${_qtyFormat.format(e.value)}',
                                style: const TextStyle(fontSize: 11.5, color: Color(0xFF475569)),
                              ),
                            ),
                          )
                          .toList(),
                    ),
            ),
            // ON HAND
            Expanded(
              flex: 2,
              child: Text(
                _qtyFormat.format(onHandVal),
                textAlign: TextAlign.end,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: onHandColor,
                ),
              ),
            ),
            // RESERVED
            Expanded(
              flex: 2,
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: item.totalReserved > 0
                        ? const Color(0xFFFEF3C7)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    _qtyFormat.format(item.totalReserved),
                    textAlign: TextAlign.end,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: item.totalReserved > 0
                          ? const Color(0xFFB45309)
                          : const Color(0xFF64748B),
                    ),
                  ),
                ),
              ),
            ),
            // AVAILABLE
            Expanded(
              flex: 2,
              child: Text(
                _qtyFormat.format(availVal),
                textAlign: TextAlign.end,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: availColor,
                ),
              ),
            ),
            // REORDER LEVEL
            Expanded(
              flex: 2,
              child: Text(
                _qtyFormat.format(item.reorderLevel),
                textAlign: TextAlign.end,
                style: const TextStyle(fontSize: 13.5, color: Color(0xFF64748B)),
              ),
            ),
            // STANDARD COST
            Expanded(
              flex: 3,
              child: Text(
                '$baseCurrency ${_currency4Format.format(item.avgCost)}',
                textAlign: TextAlign.end,
                style: const TextStyle(fontSize: 13, color: Color(0xFF334155)),
              ),
            ),
            // STOCK VALUE
            Expanded(
              flex: 3,
              child: Text(
                '$baseCurrency ${_currency2Format.format(item.stockValue)}',
                textAlign: TextAlign.end,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF0F172A),
                ),
              ),
            ),
            // STATUS
            Expanded(
              flex: 3,
              child: Center(child: _AngularStockBadge(status: item.status)),
            ),
            // GENERAL LEDGER ENQUIRY
            Expanded(
              flex: 3,
              child: Center(
                child: IconButton(
                  onPressed: () => _openStockLedger(item),
                  icon: const Text('📜', style: TextStyle(fontSize: 17)),
                  tooltip: l.stockMovementLedger,
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ),
            // ACTIONS
            Expanded(
              flex: 2,
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: HasPermission(
                  permission: 'ITEM_EDIT',
                  child: TextButton(
                    onPressed: () => _openItemForm(itemId: item.id),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      l.edit,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF2563EB),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMobileItemCard(StockSummaryItem item) {
    final l = context.l10n;
    final baseCurrency = _resolveBaseCurrency();
    final whEntries = item.whQuantities.isNotEmpty
        ? item.whQuantities.entries
        : item.warehouseStock.entries.map((e) => MapEntry(e.key, e.value.toDouble()));
    final onHandVal = item.effectiveOnHand;
    final availVal = item.effectiveAvailable;
    final onHandColor = onHandVal <= 0
        ? const Color(0xFFDC2626)
        : (onHandVal <= item.reorderLevel ? const Color(0xFFD97706) : const Color(0xFF0F172A));
    final availColor = availVal <= 0
        ? const Color(0xFFDC2626)
        : (availVal <= item.reorderLevel ? const Color(0xFFD97706) : const Color(0xFF0F172A));

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  item.sku,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF2563EB),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  item.category.isNotEmpty ? item.category : l.uncategorized,
                  style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              _AngularStockBadge(status: item.status),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            item.name,
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            item.unit,
            style: const TextStyle(fontSize: 11.5, color: Color(0xFF94A3B8)),
          ),
          if (whEntries.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: whEntries
                  .map(
                    (e) => Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        '${e.key}: ${_qtyFormat.format(e.value)}',
                        style: const TextStyle(fontSize: 11.5, color: Color(0xFF475569)),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
          const SizedBox(height: 10),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.colOnHand, style: const TextStyle(fontSize: 10.5, color: Color(0xFF94A3B8))),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        '${_qtyFormat.format(onHandVal)} (Min: ${_qtyFormat.format(item.reorderLevel)})',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: onHandColor),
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
                    Text(l.reservedQtyCol, style: const TextStyle(fontSize: 10.5, color: Color(0xFF94A3B8))),
                    const SizedBox(height: 2),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                      decoration: BoxDecoration(
                        color: item.totalReserved > 0
                            ? const Color(0xFFFEF3C7)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        _qtyFormat.format(item.totalReserved),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: item.totalReserved > 0
                              ? const Color(0xFFB45309)
                              : const Color(0xFF64748B),
                        ),
                      ),
                    ),
                  ],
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
                    Text(l.availableQtyCol, style: const TextStyle(fontSize: 10.5, color: Color(0xFF94A3B8))),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        _qtyFormat.format(availVal),
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: availColor),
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
                    Text(l.stockValueCol, style: const TextStyle(fontSize: 10.5, color: Color(0xFF94A3B8))),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerEnd,
                      child: Text(
                        '$baseCurrency ${_currency2Format.format(item.stockValue)}',
                        style: const TextStyle(
                          fontSize: 13.5,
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
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _openStockLedger(item),
                  icon: const Text('📜', style: TextStyle(fontSize: 14)),
                  label: Text(
                    l.stockMovementLedger,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12.5, color: Color(0xFF334155)),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFFE2E8F0)),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ),
              HasPermission(
                permission: 'ITEM_EDIT',
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(start: 8),
                  child: OutlinedButton(
                    onPressed: () => _openItemForm(itemId: item.id),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0xFFBFDBFE)),
                      backgroundColor: const Color(0xFFEFF6FF),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    child: Text(
                      l.edit,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF2563EB),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static const TextStyle _thStyle = TextStyle(
    fontSize: 11.5,
    fontWeight: FontWeight.w600,
    color: Color(0xFF64748B),
    letterSpacing: 0.4,
  );
}

class _KpiCardData {
  final String emoji;
  final Color iconBg;
  final String label;
  final String value;
  final Color valueColor;
  final String hint;
  final Color? leftAccentColor;

  const _KpiCardData({
    required this.emoji,
    required this.iconBg,
    required this.label,
    required this.value,
    required this.valueColor,
    required this.hint,
    this.leftAccentColor,
  });
}

class _AngularStockBadge extends StatelessWidget {
  final String status;

  const _AngularStockBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final norm = status.toUpperCase().replaceAll(' ', '_');

    late final String label;
    late final Color bg;
    late final Color fg;

    switch (norm) {
      case 'IN_STOCK':
      case 'INSTOCK':
        label = l.inStock.toUpperCase();
        bg = const Color(0xFFDCFCE7);
        fg = const Color(0xFF15803D);
        break;
      case 'LOW_STOCK':
      case 'LOW':
        label = l.lowStock.toUpperCase();
        bg = const Color(0xFFFEF3C7);
        fg = const Color(0xFFB45309);
        break;
      case 'OUT_OF_STOCK':
      case 'OUTOFSTOCK':
      default:
        label = l.outOfStock.toUpperCase();
        bg = const Color(0xFFFEE2E2);
        fg = const Color(0xFFB91C1C);
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }
}
