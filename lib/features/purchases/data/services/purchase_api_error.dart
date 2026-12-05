import 'package:dio/dio.dart';
import '../../../../shared/models/api_error.dart';

String extractPurchaseApiError(Object error) {
  if (error is DioException) {
    if (error.error is ApiError) {
      return (error.error as ApiError).message;
    }
    final data = error.response?.data;
    if (data is Map<String, dynamic>) {
      final msg = data['message']?.toString();
      if (msg != null && msg.isNotEmpty) return msg;
    }
    return error.message ?? 'Network request failed';
  }
  return error.toString().replaceFirst('Exception: ', '');
}
