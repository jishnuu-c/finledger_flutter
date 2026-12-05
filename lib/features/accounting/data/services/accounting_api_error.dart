import 'dart:convert';
import 'package:dio/dio.dart';

String extractAccountingApiError(Object error) {
  if (error is DioException) {
    final rawData = error.response?.data;
    Map<String, dynamic>? body;

    if (rawData is Map<String, dynamic>) {
      body = rawData;
    } else if (rawData is List<int>) {
      try {
        final decoded = jsonDecode(utf8.decode(rawData));
        if (decoded is Map<String, dynamic>) body = decoded;
      } catch (_) {}
    } else if (rawData is String && rawData.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(rawData);
        if (decoded is Map<String, dynamic>) body = decoded;
      } catch (_) {
        return rawData;
      }
    }

    if (body != null) {
      final msg = body['message']?.toString();
      final err = body['error']?.toString();
      final fieldErrors = body['fieldErrors'] as List?;
      if (fieldErrors != null && fieldErrors.isNotEmpty) {
        final details = fieldErrors
            .whereType<Map>()
            .map((e) => '${e['field']}: ${e['message']}')
            .join(', ');
        if (details.isNotEmpty) {
          return msg != null && msg.isNotEmpty ? '$msg ($details)' : details;
        }
      }
      if (msg != null && msg.isNotEmpty) return msg;
      if (err != null && err.isNotEmpty) return err;
    }
    return error.message ?? 'Network request failed';
  }
  return error.toString().replaceFirst('Exception: ', '');
}
