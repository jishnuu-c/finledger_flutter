import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/dio_client.dart';
import '../../../../core/api/endpoints.dart';
import '../../../../features/auth/presentation/providers/auth_provider.dart';
import '../models/payment_model.dart';
import '../models/purchase_lookup_models.dart';
import 'purchase_api_error.dart';

class PaymentService {
  final DioClient dioClient;

  const PaymentService({required this.dioClient});

  Future<PurchasePage<VendorPayment>> getPayments([PaymentQuery? query]) async {
    try {
      final response = await dioClient.dio.get<dynamic>(
        Endpoints.payments,
        queryParameters: query?.toQueryParameters(),
      );
      return PurchasePage.fromDynamic(
        response.data,
        VendorPayment.fromJson,
        defaultPageSize: query?.size ?? 15,
      );
    } catch (e) {
      throw Exception(extractPurchaseApiError(e));
    }
  }

  Future<VendorPayment> getPaymentById(int id) async {
    try {
      final response = await dioClient.dio.get<Map<String, dynamic>>(
        '${Endpoints.payments}/$id',
      );
      return VendorPayment.fromJson(response.data ?? const {});
    } catch (e) {
      throw Exception(extractPurchaseApiError(e));
    }
  }

  Future<VendorPayment> createPayment(PaymentRequest request) async {
    try {
      final response = await dioClient.dio.post<Map<String, dynamic>>(
        Endpoints.payments,
        data: request.toJson(),
      );
      return VendorPayment.fromJson(response.data ?? const {});
    } catch (e) {
      throw Exception(extractPurchaseApiError(e));
    }
  }

  Future<VendorPayment> voidPayment(int id, {String? reason}) async {
    final effectiveReason =
        (reason != null && reason.trim().isNotEmpty)
            ? reason.trim()
            : 'Voided by user';
    try {
      final response = await dioClient.dio.post<Map<String, dynamic>>(
        '${Endpoints.payments}/$id/void',
        queryParameters: {'reason': effectiveReason},
        data: {'reason': effectiveReason},
      );
      return VendorPayment.fromJson(response.data ?? const {});
    } catch (e) {
      throw Exception(extractPurchaseApiError(e));
    }
  }
}

final paymentServiceProvider = Provider<PaymentService>((ref) {
  final dioClient = ref.watch(dioClientProvider);
  return PaymentService(dioClient: dioClient);
});
