import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart' as legacy_provider;
import '../../../core/api/dio_client.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/rounded_card.dart';
import '../../../shared/widgets/stat_kpi_card.dart';
import '../../auth/presentation/providers/auth_provider.dart';
import '../data/models/inventory_models.dart';
import '../data/services/inventory_service.dart';
import 'widgets/stock_ledger_modal.dart';
import 'widgets/stock_status_chip.dart';

class InventoryScreen extends ConsumerStatefulWidget {
  final InventoryService? inventoryService;

  const InventoryScreen({super.key, this.inventoryService});

  @override
  ConsumerState<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends ConsumerState<InventoryScreen> {
  late InventoryService _service;
  bool _serviceInitialized = false;
  final TextEditingController _searchController = TextEditingController();
  final NumberFormat _currency = NumberFormat('#,##0.00', 'en_US');
  final NumberFormat _compact = NumberFormat('#,##0', 'en_US');

  String _statusFilter = 'ALL';
  late Future<StockKpis> _kpisFuture;
  late Future<List<StockSummaryItem>> _itemsFuture;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_serviceInitialized) {
      _serviceInitialized = true;
      _service = _resolveService();
      _loadData();
    }
  }

  InventoryService _resolveService() {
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

  void _loadData() {
    setState(() {
      _kpisFuture = _service.getStockKpis();
      _itemsFuture = _service.getStockSummary(
        search: _searchController.text,
        status: _statusFilter == 'ALL' ? null : _statusFilter,
      );
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openItemActions(StockSummaryItem item) {
    final l10n = context.l10n;
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${item.sku} · ${item.name}',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  StockStatusChip(status: item.status),
                ],
              ),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.menu_book_outlined),
              title: Text(l10n.stockLedger),
              onTap: () {
                Navigator.pop(sheetCtx);
                StockLedgerModal.show(
                  context,
                  item: item,
                  inventoryService: _service,
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: Text(l10n.editItemTitle),
              onTap: () {
                Navigator.pop(sheetCtx);
                GoRouter.maybeOf(context)?.push(
                  AppRoutes.inventoryItemDetail.replaceFirst(':id', '${item.id}'),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.tune_outlined),
              title: Text(l10n.stockAdjustment),
              onTap: () {
                Navigator.pop(sheetCtx);
                GoRouter.maybeOf(context)?.push(AppRoutes.inventoryAdjustmentsNew);
              },
            ),
            ListTile(
              leading: const Icon(Icons.swap_horiz_rounded),
              title: Text(l10n.stockTransfer),
              onTap: () {
                Navigator.pop(sheetCtx);
                GoRouter.maybeOf(context)?.push(AppRoutes.inventoryTransfersNew);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 768;

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: isMobile ? 16 : 24, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(l10n.home, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
              const Text('  /  ', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
              Text(
                l10n.inventory,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Flex(
            direction: isMobile ? Axis.vertical : Axis.horizontal,
            crossAxisAlignment: isMobile ? CrossAxisAlignment.start : CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (isMobile) ...[
                Text(
                  l10n.inventoryTitle,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.inventorySubtitle,
                  style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 12),
              ] else
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.inventoryTitle,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l10n.inventorySubtitle,
                        style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => GoRouter.maybeOf(context)?.push(AppRoutes.inventoryAdjustmentsNew),
                    icon: const Icon(Icons.tune_outlined, size: 16),
                    label: Text(l10n.stockAdjustment, style: const TextStyle(fontSize: 12.5)),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => GoRouter.maybeOf(context)?.push(AppRoutes.inventoryTransfersNew),
                    icon: const Icon(Icons.sync_alt_rounded, size: 16),
                    label: Text(l10n.stockTransfer, style: const TextStyle(fontSize: 12.5)),
                  ),
                  ElevatedButton.icon(
                    onPressed: () => GoRouter.maybeOf(context)?.push(AppRoutes.inventoryItemsNew),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                    ),
                    icon: const Icon(Icons.add_rounded, size: 16),
                    label: Text(l10n.newItem, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),

          FutureBuilder<StockKpis>(
            future: _kpisFuture,
            builder: (context, snapshot) {
              final kpis = snapshot.data ??
                  const StockKpis(
                    totalStockValue: 612500.0,
                    activeSkus: 148,
                    totalWarehouses: 2,
                    belowReorderCount: 7,
                    suggestedPoValue: 84200.0,
                    outOfStockCount: 2,
                    openQuotationsCount: 1,
                  );

              return LayoutBuilder(
                builder: (context, constraints) {
                  final cols = constraints.maxWidth >= 900 ? 3 : (constraints.maxWidth >= 550 ? 2 : 1);
                  final itemWidth = (constraints.maxWidth - (cols - 1) * 16) / cols;
                  return Wrap(
                    spacing: 16,
                    runSpacing: 16,
                    children: [
                      SizedBox(
                        width: itemWidth,
                        child: StatKpiCard(
                          title: l10n.totalStockValue,
                          value: 'AED ${_compact.format(kpis.totalStockValue)}',
                          subtitle: l10n.weightedAverageCost,
                          icon: Icons.inventory_2_outlined,
                          iconColor: const Color(0xFFEA580C),
                          iconBgColor: const Color(0xFFFFEDD5),
                        ),
                      ),
                      SizedBox(
                        width: itemWidth,
                        child: StatKpiCard(
                          title: l10n.activeWarehouses,
                          value: '${kpis.totalWarehouses}',
                          subtitle: '${kpis.activeSkus} ${l10n.activeSkus}',
                          icon: Icons.warehouse_outlined,
                          iconColor: const Color(0xFF2563EB),
                          iconBgColor: const Color(0xFFEFF6FF),
                        ),
                      ),
                      SizedBox(
                        width: itemWidth,
                        child: StatKpiCard(
                          title: l10n.belowReorderLevel,
                          value: '${kpis.belowReorderCount}',
                          badgeText: '${kpis.outOfStockCount} ${l10n.outOfStock}',
                          badgeColor: AppColors.overdueBg,
                          badgeTextColor: AppColors.overdue,
                          icon: Icons.warning_amber_rounded,
                          iconColor: const Color(0xFFDC2626),
                          iconBgColor: const Color(0xFFFEE2E2),
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          ),
          const SizedBox(height: 20),

          RoundedCard(
            title: l10n.itemsAndStock,
            subtitle: l10n.inventorySubtitle,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _searchController,
                  onChanged: (_) => _loadData(),
                  decoration: InputDecoration(
                    hintText: l10n.searchSkuBarcode,
                    prefixIcon: const Icon(Icons.search, size: 18),
                    isDense: true,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _filterChip('ALL', l10n.all),
                      const SizedBox(width: 8),
                      _filterChip('IN_STOCK', l10n.inStock),
                      const SizedBox(width: 8),
                      _filterChip('LOW', l10n.lowStock),
                      const SizedBox(width: 8),
                      _filterChip('OUT_OF_STOCK', l10n.outOfStock),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                FutureBuilder<List<StockSummaryItem>>(
                  future: _itemsFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    final items = snapshot.data ?? [];
                    if (items.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.all(24),
                        child: Center(
                          child: Text(
                            l10n.noInventoryItemsFound,
                            style: const TextStyle(color: AppColors.textSecondary),
                          ),
                        ),
                      );
                    }
                    return ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final item = items[index];
                        return Card(
                          elevation: 0,
                          margin: EdgeInsets.zero,
                          color: const Color(0xFFF8FAFC),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                            side: const BorderSide(color: AppColors.borderSubtle),
                          ),
                          child: ListTile(
                            onTap: () => _openItemActions(item),
                            title: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${item.sku} · ${item.name}',
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                StockStatusChip(status: item.status),
                              ],
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                '${item.category} · ${l10n.onHand}: ${item.onHand} · AED ${_currency.format(item.stockValue)}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded),
                          ),
                        );
                      },
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterChip(String value, String label) {
    final selected = _statusFilter == value;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) {
        setState(() => _statusFilter = value);
        _loadData();
      },
    );
  }
}
