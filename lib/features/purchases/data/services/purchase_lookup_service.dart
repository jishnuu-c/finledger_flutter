import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/dio_client.dart';
import '../../../../core/api/endpoints.dart';
import '../../../../features/auth/presentation/providers/auth_provider.dart';
import '../models/purchase_lookup_models.dart';
import 'purchase_api_error.dart';

/// Fetches supporting master data (Accounts, TaxRates, Warehouses, Items,
/// BankAccounts, StockBalances) required across Purchases forms with zero mocks.
class PurchaseLookupService {
  final DioClient dioClient;

  const PurchaseLookupService({required this.dioClient});

  Future<List<PurchaseAccountOption>> getAccounts({
    String? type,
    bool activeOnly = true,
    int size = 200,
  }) async {
    try {
      final response = await dioClient.dio.get<dynamic>(
        Endpoints.accounts,
        queryParameters: {
          'page': 0,
          'size': size,
          if (type != null && type.isNotEmpty) 'type': type,
          'active': activeOnly,
        },
      );
      final page = PurchasePage.fromDynamic(
        response.data,
        PurchaseAccountOption.fromJson,
        defaultPageSize: size,
      );
      return page.content
          .where((a) => !a.isGroup && (!activeOnly || a.isActive))
          .toList();
    } catch (e) {
      throw Exception(extractPurchaseApiError(e));
    }
  }

  /// Queries strictly Expense-type posting accounts from Spring Boot `/accounts?type=EXPENSE`.
  Future<List<PurchaseAccountOption>> getExpenseAccounts() async {
    final accounts = await getAccounts(type: 'EXPENSE', activeOnly: true);
    return accounts.where((a) => a.isExpenseAccount).toList();
  }

  Future<List<PurchaseTaxRateOption>> getTaxRates() async {
    try {
      final response = await dioClient.dio.get<dynamic>(Endpoints.taxRates);
      final data = response.data;
      if (data is List) {
        return data
            .map((e) => PurchaseTaxRateOption.fromJson(e as Map<String, dynamic>))
            .where((t) => t.isActive)
            .toList();
      }
      return const [];
    } catch (e) {
      throw Exception(extractPurchaseApiError(e));
    }
  }

  Future<List<PurchaseWarehouseOption>> getWarehouses() async {
    try {
      final response = await dioClient.dio.get<dynamic>(Endpoints.warehouses);
      final data = response.data;
      if (data is List) {
        return data
            .map((e) => PurchaseWarehouseOption.fromJson(e as Map<String, dynamic>))
            .where((w) => w.isActive)
            .toList();
      }
      return const [];
    } catch (e) {
      throw Exception(extractPurchaseApiError(e));
    }
  }

  Future<List<PurchaseCatalogItem>> getCatalogItems({int size = 500}) async {
    try {
      final response = await dioClient.dio.get<dynamic>(
        Endpoints.items,
        queryParameters: {'active': true, 'size': size},
      );
      final page = PurchasePage.fromDynamic(
        response.data,
        PurchaseCatalogItem.fromJson,
        defaultPageSize: size,
      );
      return page.content;
    } catch (e) {
      throw Exception(extractPurchaseApiError(e));
    }
  }

  Future<double> getStockBalance(int itemId, int warehouseId) async {
    try {
      final response = await dioClient.dio.get<dynamic>(
        Endpoints.stockBalances,
        queryParameters: {'itemId': itemId, 'warehouseId': warehouseId},
      );
      final data = response.data;
      if (data is List && data.isNotEmpty) {
        final first = data.first as Map<String, dynamic>;
        return (first['qtyOnHand'] as num?)?.toDouble() ?? 0.0;
      }
      return 0.0;
    } catch (_) {
      return 0.0;
    }
  }

  Future<List<PurchaseBankAccountOption>> getBankAccounts({
    bool activeOnly = true,
  }) async {
    try {
      final response = await dioClient.dio.get<dynamic>(
        Endpoints.bankAccounts,
        queryParameters: {'activeOnly': activeOnly},
      );
      final data = response.data;
      if (data is List) {
        return data
            .map(
              (e) => PurchaseBankAccountOption.fromJson(e as Map<String, dynamic>),
            )
            .where((b) => !activeOnly || b.isActive)
            .toList();
      }
      return const [];
    } catch (e) {
      throw Exception(extractPurchaseApiError(e));
    }
  }
}

final purchaseLookupServiceProvider = Provider<PurchaseLookupService>((ref) {
  final dioClient = ref.watch(dioClientProvider);
  return PurchaseLookupService(dioClient: dioClient);
});
