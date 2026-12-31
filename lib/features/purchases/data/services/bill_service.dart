import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/dio_client.dart';
import '../../../../core/api/endpoints.dart';
import '../../../../features/auth/presentation/providers/auth_provider.dart';
import '../models/bill_model.dart';
import '../models/purchase_lookup_models.dart';
import 'purchase_api_error.dart';

class BillService {
  final DioClient dioClient;

  const BillService({required this.dioClient});

  Future<PurchasePage<Bill>> getBills([BillQuery? query]) async {
    try {
      final response = await dioClient.dio.get<dynamic>(
        Endpoints.bills,
        queryParameters: query?.toQueryParameters(),
      );
      return PurchasePage.fromDynamic(
        response.data,
        Bill.fromJson,
        defaultPageSize: query?.size ?? 15,
      );
    } catch (e) {
      throw Exception(extractPurchaseApiError(e));
    }
  }

  Future<Bill> getBillById(int id) async {
    try {
      final response = await dioClient.dio.get<Map<String, dynamic>>(
        '${Endpoints.bills}/$id',
      );
      return Bill.fromJson(response.data ?? const {});
    } catch (e) {
      throw Exception(extractPurchaseApiError(e));
    }
  }

  Future<Bill> createBill(BillRequest request) async {
    try {
      final response = await dioClient.dio.post<Map<String, dynamic>>(
        Endpoints.bills,
        data: request.toJson(),
      );
      return Bill.fromJson(response.data ?? const {});
    } catch (e) {
      throw Exception(extractPurchaseApiError(e));
    }
  }

  Future<Bill> updateBill(int id, BillRequest request) async {
    try {
      final response = await dioClient.dio.put<Map<String, dynamic>>(
        '${Endpoints.bills}/$id',
        data: request.toJson(),
      );
      return Bill.fromJson(response.data ?? const {});
    } catch (e) {
      throw Exception(extractPurchaseApiError(e));
    }
  }

  Future<Bill> approveBill(int id) async {
    try {
      final response = await dioClient.dio.post<Map<String, dynamic>>(
        '${Endpoints.bills}/$id/approve',
        data: const <String, dynamic>{},
      );
      return Bill.fromJson(response.data ?? const {});
    } catch (e) {
      throw Exception(extractPurchaseApiError(e));
    }
  }

  Future<Bill> voidBill(int id, {String? reason}) async {
    final effectiveReason =
        (reason != null && reason.trim().isNotEmpty)
            ? reason.trim()
            : 'Voided by user';
    try {
      final response = await dioClient.dio.post<Map<String, dynamic>>(
        '${Endpoints.bills}/$id/void',
        queryParameters: {'reason': effectiveReason},
        data: {'reason': effectiveReason},
      );
      return Bill.fromJson(response.data ?? const {});
    } catch (e) {
      throw Exception(extractPurchaseApiError(e));
    }
  }

  Future<List<Map<String, dynamic>>> getBankAccounts() async {
    try {
      final response = await dioClient.dio.get(
        Endpoints.bankAccounts,
        queryParameters: {'activeOnly': true},
      );
      final raw = response.data;
      if (raw is List) {
        return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
      }
      if (raw is Map && raw['content'] is List) {
        return (raw['content'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
      return const [];
    } catch (e) {
      throw Exception(extractPurchaseApiError(e));
    }
  }

  Future<Bill> refundDebitNote(
    int id, {
    required int bankAccountId,
    required String refundDate,
    required double amount,
    required String paymentMethod,
    String? reference,
    String? notes,
  }) async {
    try {
      final response = await dioClient.dio.post<Map<String, dynamic>>(
        '${Endpoints.bills}/$id/refund',
        data: {
          'bankAccountId': bankAccountId,
          'refundDate': refundDate,
          'amount': amount,
          'paymentMethod': paymentMethod,
          if (reference != null && reference.trim().isNotEmpty)
            'reference': reference.trim(),
          if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
        },
      );
      return Bill.fromJson(response.data ?? const {});
    } catch (e) {
      throw Exception(extractPurchaseApiError(e));
    }
  }
}

final billServiceProvider = Provider<BillService>((ref) {
  final dioClient = ref.watch(dioClientProvider);
  return BillService(dioClient: dioClient);
});
