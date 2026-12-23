import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/dio_client.dart';
import '../../../../core/api/endpoints.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../crm/data/models/crm_models.dart';
import '../models/delivery_note_model.dart';
import '../models/sales_models.dart';
import 'sales_api_error.dart';

final deliveryNoteServiceProvider = Provider<DeliveryNoteService>((ref) {
  return DeliveryNoteService(dioClient: ref.watch(dioClientProvider));
});

class DeliveryNoteService {
  final DioClient dioClient;

  const DeliveryNoteService({required this.dioClient});

  Future<SalesPage<DeliveryNote>> list({
    String? status,
    String? search,
    int page = 0,
    int size = 20,
  }) async {
    try {
      final resp = await dioClient.dio.get<dynamic>(
        Endpoints.deliveryNotes,
        queryParameters: {
          'page': page,
          'size': size,
          if (status != null && status.isNotEmpty) 'status': status,
          if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        },
      );
      return SalesPage.fromDynamic(
        resp.data,
        DeliveryNote.fromJson,
        defaultPageSize: size,
      );
    } catch (e) {
      throw Exception(extractSalesApiError(e));
    }
  }

  Future<DeliveryNote> getById(int id) async {
    try {
      final resp = await dioClient.dio.get<Map<String, dynamic>>(
        '${Endpoints.deliveryNotes}/$id',
      );
      return DeliveryNote.fromJson(resp.data ?? const {});
    } catch (e) {
      throw Exception(extractSalesApiError(e));
    }
  }

  Future<DeliveryNote> createFromQuotation(int quotationId) async {
    try {
      final resp = await dioClient.dio.post<Map<String, dynamic>>(
        '${Endpoints.deliveryNotes}/from-quotation/$quotationId',
        data: const <String, dynamic>{},
      );
      return DeliveryNote.fromJson(resp.data ?? const {});
    } catch (e) {
      throw Exception(extractSalesApiError(e));
    }
  }

  Future<DeliveryNote> update(int id, DeliveryNoteRequest request) async {
    try {
      final resp = await dioClient.dio.put<Map<String, dynamic>>(
        '${Endpoints.deliveryNotes}/$id',
        data: request.toJson(),
      );
      return DeliveryNote.fromJson(resp.data ?? const {});
    } catch (e) {
      throw Exception(extractSalesApiError(e));
    }
  }

  Future<DeliveryNote> dispatch(int id, {bool createBackorder = false}) async {
    try {
      final resp = await dioClient.dio.post<Map<String, dynamic>>(
        '${Endpoints.deliveryNotes}/$id/dispatch',
        queryParameters: {
          if (createBackorder) 'createBackorder': 'true',
        },
        data: const <String, dynamic>{},
      );
      return DeliveryNote.fromJson(resp.data ?? const {});
    } catch (e) {
      throw Exception(extractSalesApiError(e));
    }
  }

  Future<ConvertToInvoiceResponse> convertToInvoice(
    int id, {
    String? invoiceDate,
    String? dueDate,
    String? notes,
  }) async {
    try {
      final resp = await dioClient.dio.post<Map<String, dynamic>>(
        '${Endpoints.deliveryNotes}/$id/convert-to-invoice',
        queryParameters: {
          if (invoiceDate != null && invoiceDate.isNotEmpty)
            'invoiceDate': invoiceDate,
          if (dueDate != null && dueDate.isNotEmpty) 'dueDate': dueDate,
          if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
        },
        data: const <String, dynamic>{},
      );
      return ConvertToInvoiceResponse.fromJson(resp.data ?? const {});
    } catch (e) {
      throw Exception(extractSalesApiError(e));
    }
  }

  Future<DeliveryNote> voidDeliveryNote(int id, {String? reason}) async {
    try {
      final resp = await dioClient.dio.post<Map<String, dynamic>>(
        '${Endpoints.deliveryNotes}/$id/void',
        queryParameters: {
          if (reason != null && reason.trim().isNotEmpty)
            'reason': reason.trim(),
        },
        data: const <String, dynamic>{},
      );
      return DeliveryNote.fromJson(resp.data ?? const {});
    } catch (e) {
      throw Exception(extractSalesApiError(e));
    }
  }

  Future<Uint8List> getPdfBytes(int id) async {
    try {
      final resp = await dioClient.dio.get<List<int>>(
        '${Endpoints.deliveryNotes}/$id/pdf',
        options: Options(responseType: ResponseType.bytes),
      );
      return Uint8List.fromList(resp.data ?? const <int>[]);
    } catch (e) {
      throw Exception(extractSalesApiError(e));
    }
  }
}
