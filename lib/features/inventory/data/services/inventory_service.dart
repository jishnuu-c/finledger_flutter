import 'package:dio/dio.dart';
import '../../../../core/api/dio_client.dart';
import '../../../../core/api/endpoints.dart';
import '../models/inventory_models.dart';

class InventoryService {
  final DioClient? dioClient;
  final Dio? _dio;

  InventoryService({this.dioClient, Dio? dio}) : _dio = dio ?? dioClient?.dio;

  Dio _requireDio() {
    final dio = _dio;
    if (dio == null) throw StateError('API client is not initialized.');
    return dio;
  }

  /// Fetch Warehouses (GET /api/v1/warehouses)
  Future<List<Warehouse>> getWarehouses() async {
    final dio = _dio;
    if (dio == null) throw StateError('API client is not initialized.');
    final response = await dio.get(Endpoints.warehouses);
    final raw = response.data;
    final list = raw is List
        ? raw
        : (raw is Map && raw['data'] is List
            ? raw['data'] as List
            : (raw is Map && raw['content'] is List
                ? raw['content'] as List
                : const []));
    return list
        .whereType<Map>()
        .map((json) => Warehouse.fromJson(Map<String, dynamic>.from(json)))
        .toList();
  }

  /// Fetch Categories (GET /api/v1/item-categories)
  Future<List<ItemCategory>> getCategories() async {
    final dio = _dio;
    if (dio == null) throw StateError('API client is not initialized.');
    final response = await dio.get(Endpoints.itemCategories);
    final raw = response.data;
    final list = raw is List
        ? raw
        : (raw is Map && raw['data'] is List
            ? raw['data'] as List
            : (raw is Map && raw['content'] is List
                ? raw['content'] as List
                : const []));
    return list
        .whereType<Map>()
        .map((json) => ItemCategory.fromJson(Map<String, dynamic>.from(json)))
        .toList();
  }

  /// Fetch 4 KPI Cards
  Future<StockKpis> getStockKpis() async {
    final summary = await getStockSummary();
    return StockKpis(
      totalStockValue: summary.fold(0.0, (s, i) => s + i.stockValue),
      activeSkus: summary.length,
      totalWarehouses: (await getWarehouses()).length,
      belowReorderCount:
          summary.where((i) => i.status == 'LOW_STOCK' || i.status == 'LOW').length,
      suggestedPoValue: 0.0,
      outOfStockCount: summary.where((i) => i.status == 'OUT_OF_STOCK').length,
      openQuotationsCount: 0,
    );
  }

  /// Fetch Stock Summary (GET /api/v1/items/stock-summary)
  Future<List<StockSummaryItem>> getStockSummary({
    String? search,
    String? category,
    int? categoryId,
    String? warehouseCode,
    int? warehouseId,
    String? status,
  }) async {
    final dio = _dio;
    if (dio == null) throw StateError('API client is not initialized.');

    final queryParams = <String, dynamic>{};
    if (categoryId != null) queryParams['categoryId'] = categoryId;
    if (warehouseId != null) {
      queryParams['warehouseId'] = warehouseId;
    } else if (warehouseCode != null && warehouseCode.isNotEmpty) {
      queryParams['warehouseId'] = warehouseCode;
    }
    if (status != null &&
        status.isNotEmpty &&
        status != 'ALL' &&
        status != 'All' &&
        status != 'Stock status') {
      queryParams['status'] = status;
    }
    if (search != null && search.trim().isNotEmpty) {
      queryParams['search'] = search.trim();
    }
    if (category != null && category.isNotEmpty && category != 'All categories') {
      queryParams['category'] = category;
    }

    final response = await dio.get(
      Endpoints.itemStockSummary,
      queryParameters: queryParams.isEmpty ? null : queryParams,
    );
    final raw = response.data;
    final list = raw is List
        ? raw
        : (raw is Map && raw['data'] is List
            ? raw['data'] as List
            : (raw is Map && raw['content'] is List
                ? raw['content'] as List
                : const []));
    return list
        .whereType<Map>()
        .map((json) => StockSummaryItem.fromJson(Map<String, dynamic>.from(json)))
        .toList();
  }

  /// Fetch movements / Stock Ledger for an item (GET /api/v1/items/{id}/movements)
  Future<List<StockMovement>> getItemMovements(
    int itemId, {
    String? warehouseCode,
    int? warehouseId,
    String? fromDate,
    String? toDate,
  }) async {
    final dio = _dio;
    if (dio == null) throw StateError('API client is not initialized.');

    final queryParams = <String, dynamic>{};
    if (warehouseId != null) {
      queryParams['warehouseId'] = warehouseId;
    } else if (warehouseCode != null &&
        warehouseCode.isNotEmpty &&
        warehouseCode != 'All') {
      queryParams['warehouseId'] = warehouseCode;
    }
    if (fromDate != null && fromDate.isNotEmpty) queryParams['from'] = fromDate;
    if (toDate != null && toDate.isNotEmpty) queryParams['to'] = toDate;

    final response = await dio.get(
      '${Endpoints.items}/$itemId/movements',
      queryParameters: queryParams.isEmpty ? null : queryParams,
    );
    final raw = response.data;
    final list = raw is List
        ? raw
        : (raw is Map && raw['data'] is List
            ? raw['data'] as List
            : (raw is Map && raw['content'] is List
                ? raw['content'] as List
                : const []));
    return list
        .whereType<Map>()
        .map((json) => StockMovement.fromJson(Map<String, dynamic>.from(json)))
        .toList();
  }

  /// Get live stock balances for all items in a warehouse (GET /api/v1/stock-balances?warehouseId=)
  Future<List<StockSummaryItem>> getStockBalancesForWarehouse(String warehouseCode) async {
    final dio = _requireDio();
    final response = await dio.get(
      Endpoints.stockBalances,
      queryParameters: {'warehouseId': warehouseCode},
    );
    final raw = response.data;
    final list = raw is List
        ? raw
        : (raw is Map && raw['data'] is List
            ? raw['data'] as List
            : (raw is Map && raw['content'] is List
                ? raw['content'] as List
                : const []));
    return list
        .whereType<Map>()
        .map((json) => StockSummaryItem.fromJson(Map<String, dynamic>.from(json)))
        .toList();
  }

  /// Find item by barcode or exact SKU via GET /api/v1/items?search=...
  Future<StockSummaryItem?> findItemByBarcode(String code) async {
    final trimmed = code.trim();
    if (trimmed.isEmpty) return null;
    final dio = _requireDio();
    final response = await dio.get(
      Endpoints.items,
      queryParameters: {'search': trimmed, 'active': true, 'size': 20},
    );
    final raw = response.data;
    final list = raw is List
        ? raw
        : (raw is Map && raw['content'] is List
            ? raw['content'] as List
            : (raw is Map && raw['data'] is List
                ? raw['data'] as List
                : const []));
    final query = trimmed.toLowerCase();
    final items = list
        .whereType<Map>()
        .map((json) => InventoryItemDetail.fromJson(Map<String, dynamic>.from(json)))
        .toList();
    final match = items
            .where(
              (it) =>
                  (it.barcode ?? '').toLowerCase() == query ||
                  it.sku.toLowerCase() == query,
            )
            .firstOrNull ??
        items.firstOrNull;
    if (match == null) return null;

    final summaryMatches = await getStockSummary(search: match.sku);
    final onHand = match.totalOnHand ?? 0.0;
    return summaryMatches.where((s) => s.id == match.id).firstOrNull ??
        summaryMatches.firstOrNull ??
        StockSummaryItem(
          id: match.id,
          sku: match.sku,
          name: match.name,
          category: match.categoryName ?? '',
          warehouseStock: const {},
          onHand: onHand.round(),
          reorderLevel: match.reorderLevel,
          reorderQty: match.reorderQty,
          avgCost: match.purchasePrice,
          stockValue: onHand * match.purchasePrice,
          status: onHand <= 0
              ? 'OUT_OF_STOCK'
              : (onHand <= match.reorderLevel ? 'LOW_STOCK' : 'IN_STOCK'),
          barcode: match.barcode ?? '',
          unit: match.unit,
        );
  }

  /// Create and optionally post stock adjustment (POST /api/v1/stock-adjustments & /{id}/post)
  Future<StockAdjustment> createStockAdjustment(
    StockAdjustment adjustment, {
    bool postImmediately = false,
  }) async {
    if (adjustment.lines.isEmpty) {
      throw Exception('Adjustment must have at least one line item.');
    }
    final dio = _requireDio();
    final response = await dio.post(
      Endpoints.stockAdjustments,
      data: adjustment.toJson(),
    );
    final raw = response.data is Map<String, dynamic>
        ? (response.data['data'] ?? response.data)
        : response.data;
    final created = StockAdjustment.fromJson(
      Map<String, dynamic>.from(raw as Map),
    );
    if (postImmediately && created.id > 0) {
      return postAdjustment(created.id);
    }
    return created;
  }

  Future<StockAdjustment> voidAdjustment(int id, {String? reason}) async {
    final dio = _requireDio();
    final response = await dio.post(
      '${Endpoints.stockAdjustments}/$id/void',
      queryParameters: {
        if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
      },
      data: const <String, dynamic>{},
    );
    final raw = response.data is Map<String, dynamic>
        ? (response.data['data'] ?? response.data)
        : response.data;
    return StockAdjustment.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  /// Create and optionally dispatch stock transfer (POST /api/v1/stock-transfers & /{id}/dispatch)
  Future<StockTransfer> createStockTransfer(
    StockTransfer transfer, {
    bool dispatchImmediately = false,
  }) async {
    if (transfer.fromWarehouseCode == transfer.toWarehouseCode) {
      throw Exception('Source and destination warehouses cannot be the same.');
    }
    if (transfer.lines.isEmpty) {
      throw Exception('Transfer must have at least one line item.');
    }
    final dio = _requireDio();
    final response = await dio.post(
      Endpoints.stockTransfers,
      data: transfer.toJson(),
    );
    final raw = response.data is Map<String, dynamic>
        ? (response.data['data'] ?? response.data)
        : response.data;
    final created = StockTransfer.fromJson(
      Map<String, dynamic>.from(raw as Map),
    );
    if (dispatchImmediately && created.id > 0) {
      return dispatchTransferById(created.id);
    }
    return created;
  }

  /// Fetch stock transfers list (GET /api/v1/stock-transfers)
  Future<List<StockTransfer>> getTransfers({int page = 0, int size = 20}) async {
    final dio = _requireDio();
    final response = await dio.get(
      Endpoints.stockTransfers,
      queryParameters: {'page': page, 'size': size},
    );
    final raw = response.data;
    final list = raw is List
        ? raw
        : (raw is Map && raw['content'] is List
            ? raw['content'] as List
            : (raw is Map && raw['data'] is List
                ? raw['data'] as List
                : const []));
    return list
        .whereType<Map>()
        .map((e) => StockTransfer.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  /// Fetch stock transfer by ID (GET /api/v1/stock-transfers/{id})
  Future<StockTransfer> getTransferById(int id) async {
    final dio = _requireDio();
    final response = await dio.get('${Endpoints.stockTransfers}/$id');
    final raw = response.data is Map<String, dynamic>
        ? (response.data['data'] ?? response.data)
        : response.data;
    return StockTransfer.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  Future<StockTransfer> receiveTransferById(int id) async {
    final dio = _requireDio();
    final response = await dio.post(
      '${Endpoints.stockTransfers}/$id/receive',
      data: const <String, dynamic>{},
    );
    final raw = response.data is Map<String, dynamic>
        ? (response.data['data'] ?? response.data)
        : response.data;
    return StockTransfer.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  /// Fetch full item catalog record (GET /api/v1/items/{id})
  Future<InventoryItemDetail> getItemById(int id) async {
    final dio = _requireDio();
    final response = await dio.get('${Endpoints.items}/$id');
    final raw = response.data is Map<String, dynamic>
        ? (response.data['data'] ?? response.data)
        : response.data;
    return InventoryItemDetail.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  /// Create catalog item (POST /api/v1/items)
  Future<InventoryItemDetail> createItem(InventoryItemDetail request) async {
    final dio = _requireDio();
    final response = await dio.post(
      Endpoints.items,
      data: request.toRequestJson(),
    );
    final raw = response.data is Map<String, dynamic>
        ? (response.data['data'] ?? response.data)
        : response.data;
    return InventoryItemDetail.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  /// Update catalog item (PUT /api/v1/items/{id})
  Future<InventoryItemDetail> updateItem(int id, InventoryItemDetail request) async {
    final dio = _requireDio();
    final response = await dio.put(
      '${Endpoints.items}/$id',
      data: request.toRequestJson(),
    );
    final raw = response.data is Map<String, dynamic>
        ? (response.data['data'] ?? response.data)
        : response.data;
    return InventoryItemDetail.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  /// Delete catalog item (DELETE /api/v1/items/{id})
  Future<void> deleteItem(int id) async {
    final dio = _requireDio();
    await dio.delete('${Endpoints.items}/$id');
  }

  /// Fetch active INVENTORY catalog items (GET /api/v1/items?itemType=INVENTORY&active=true&size=500)
  Future<List<InventoryItemDetail>> getCatalogInventoryItems() async {
    final response = await _dio?.get(
      Endpoints.items,
      queryParameters: {
        'itemType': 'INVENTORY',
        'active': true,
        'size': 500,
      },
    );
    if (response != null && response.data != null) {
      final raw = response.data;
      final list = raw is List
          ? raw
          : (raw is Map && raw['content'] is List
              ? raw['content'] as List
              : (raw is Map && raw['data'] is List ? raw['data'] as List : <dynamic>[]));
      return list
          .whereType<Map<String, dynamic>>()
          .map(InventoryItemDetail.fromJson)
          .toList();
    }
    return [];
  }

  /// Fetch stock balances for a warehouse (GET /api/v1/stock-balances?warehouseId=)
  Future<List<StockBalanceRecord>> getStockBalancesByWarehouse(int warehouseId) async {
    final response = await _dio?.get(
      Endpoints.stockBalances,
      queryParameters: {'warehouseId': warehouseId},
    );
    if (response != null && response.data != null) {
      final raw = response.data;
      final list = raw is List
          ? raw
          : (raw is Map && raw['data'] is List ? raw['data'] as List : <dynamic>[]);
      return list
          .whereType<Map<String, dynamic>>()
          .map(StockBalanceRecord.fromJson)
          .toList();
    }
    return [];
  }

  /// Fetch stock balance for a single item in a warehouse (GET /api/v1/stock-balances?itemId=&warehouseId=)
  Future<StockBalanceRecord?> getStockBalance(int itemId, int warehouseId) async {
    final response = await _dio?.get(
      Endpoints.stockBalances,
      queryParameters: {
        'itemId': itemId,
        'warehouseId': warehouseId,
      },
    );
    if (response != null && response.data != null) {
      final raw = response.data;
      final list = raw is List
          ? raw
          : (raw is Map && raw['data'] is List ? raw['data'] as List : <dynamic>[]);
      if (list.isNotEmpty && list.first is Map<String, dynamic>) {
        return StockBalanceRecord.fromJson(list.first as Map<String, dynamic>);
      }
    }
    return null;
  }

  /// Create draft stock adjustment (POST /api/v1/stock-adjustments)
  Future<StockAdjustment> createAdjustmentRequest(Map<String, dynamic> payload) async {
    if (_dio == null) {
      throw Exception('Network client not initialized');
    }
    final response = await _dio.post(
      Endpoints.stockAdjustments,
      data: payload,
    );
    final data = response.data is Map<String, dynamic>
        ? (response.data['data'] ?? response.data)
        : response.data;
    return StockAdjustment.fromJson(data as Map<String, dynamic>);
  }

  /// Post stock adjustment to General Ledger (POST /api/v1/stock-adjustments/{id}/post)
  Future<StockAdjustment> postAdjustment(int id) async {
    if (_dio == null) {
      throw Exception('Network client not initialized');
    }
    final response = await _dio.post(
      '${Endpoints.stockAdjustments}/$id/post',
      data: <String, dynamic>{},
    );
    final data = response.data is Map<String, dynamic>
        ? (response.data['data'] ?? response.data)
        : response.data;
    return StockAdjustment.fromJson(data as Map<String, dynamic>);
  }

  /// Create draft stock transfer (POST /api/v1/stock-transfers)
  Future<StockTransfer> createTransferRequest(Map<String, dynamic> payload) async {
    if (_dio == null) {
      throw Exception('Network client not initialized');
    }
    final response = await _dio.post(
      Endpoints.stockTransfers,
      data: payload,
    );
    final data = response.data is Map<String, dynamic>
        ? (response.data['data'] ?? response.data)
        : response.data;
    return StockTransfer.fromJson(data as Map<String, dynamic>);
  }

  /// Dispatch stock transfer (POST /api/v1/stock-transfers/{id}/dispatch)
  Future<StockTransfer> dispatchTransferById(int id) async {
    if (_dio == null) {
      throw Exception('Network client not initialized');
    }
    final response = await _dio.post(
      '${Endpoints.stockTransfers}/$id/dispatch',
      data: <String, dynamic>{},
    );
    final data = response.data is Map<String, dynamic>
        ? (response.data['data'] ?? response.data)
        : response.data;
    return StockTransfer.fromJson(data as Map<String, dynamic>);
  }

  /// Fetch accounts for Item Form GL mapping (GET /api/v1/accounts)
  Future<List<InventorySimpleOption>> getCatalogAccounts() async {
    final dio = _requireDio();
    final response = await dio.get(
      Endpoints.accounts,
      queryParameters: {'page': 0, 'size': 200},
    );
    final raw = response.data is List
        ? response.data as List
        : (response.data is Map ? response.data['content'] ?? response.data['data'] : null);
    if (raw is List) {
      return raw.whereType<Map<String, dynamic>>().map((e) {
        return InventorySimpleOption(
          id: (e['id'] as num?)?.toInt() ?? 0,
          code: e['code'] as String? ?? '',
          name: e['name'] as String? ?? '',
          type: e['accountType'] as String? ?? e['type'] as String? ?? '',
        );
      }).toList();
    }
    return const [];
  }

  /// Fetch tax rates for Item Form (GET /api/v1/tax-rates)
  Future<List<InventorySimpleOption>> getTaxRates() async {
    final dio = _requireDio();
    final response = await dio.get(Endpoints.taxRates);
    final raw = response.data is List
        ? response.data as List
        : (response.data is Map ? response.data['content'] ?? response.data['data'] : null);
    if (raw is List) {
      return raw.whereType<Map<String, dynamic>>().map((e) {
        final rate = (e['rate'] as num?)?.toDouble() ?? 0.0;
        return InventorySimpleOption(
          id: (e['id'] as num?)?.toInt() ?? 0,
          code: '${rate.toStringAsFixed(0)}%',
          name: e['name'] as String? ?? '',
        );
      }).toList();
    }
    return const [];
  }
}
