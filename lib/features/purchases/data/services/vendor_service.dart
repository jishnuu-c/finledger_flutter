import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/dio_client.dart';
import '../../../../core/api/endpoints.dart';
import '../../../../features/auth/presentation/providers/auth_provider.dart';
import '../models/purchase_lookup_models.dart';
import '../models/vendor_model.dart';
import 'purchase_api_error.dart';

class VendorService {
  final DioClient dioClient;

  const VendorService({required this.dioClient});

  Future<PurchasePage<Vendor>> getVendors([VendorQuery? query]) async {
    try {
      final response = await dioClient.dio.get<dynamic>(
        Endpoints.vendors,
        queryParameters: query?.toQueryParameters(),
      );
      return PurchasePage.fromDynamic(
        response.data,
        Vendor.fromJson,
        defaultPageSize: query?.size ?? 10,
      );
    } catch (e) {
      throw Exception(extractPurchaseApiError(e));
    }
  }

  Future<Vendor> getVendorById(int id) async {
    try {
      final response = await dioClient.dio.get<Map<String, dynamic>>(
        '${Endpoints.vendors}/$id',
      );
      return Vendor.fromJson(response.data ?? const {});
    } catch (e) {
      throw Exception(extractPurchaseApiError(e));
    }
  }

  Future<Vendor> createVendor(VendorRequest request) async {
    try {
      final response = await dioClient.dio.post<Map<String, dynamic>>(
        Endpoints.vendors,
        data: request.toJson(),
      );
      return Vendor.fromJson(response.data ?? const {});
    } catch (e) {
      throw Exception(extractPurchaseApiError(e));
    }
  }

  Future<Vendor> updateVendor(int id, VendorRequest request) async {
    try {
      final response = await dioClient.dio.put<Map<String, dynamic>>(
        '${Endpoints.vendors}/$id',
        data: request.toJson(),
      );
      return Vendor.fromJson(response.data ?? const {});
    } catch (e) {
      throw Exception(extractPurchaseApiError(e));
    }
  }

  Future<List<OpenBill>> getOpenBills(int vendorId) async {
    try {
      final response = await dioClient.dio.get<dynamic>(
        '${Endpoints.vendors}/$vendorId/open-bills',
      );
      final data = response.data;
      if (data is List) {
        return data
            .map((e) => OpenBill.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      if (data is Map<String, dynamic> && data['content'] is List) {
        return (data['content'] as List)
            .map((e) => OpenBill.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      return const [];
    } catch (e) {
      throw Exception(extractPurchaseApiError(e));
    }
  }
}

final vendorServiceProvider = Provider<VendorService>((ref) {
  final dioClient = ref.watch(dioClientProvider);
  return VendorService(dioClient: dioClient);
});
