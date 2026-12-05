import 'package:intl/intl.dart';
import '../../../core/api/dio_client.dart';
import '../../../core/api/endpoints.dart';
import 'dashboard_models.dart';

class DashboardService {
  final DioClient dioClient;

  DashboardService({required this.dioClient});

  /// GET /api/v1/dashboard/summary
  Future<DashboardSummary> getSummary({DateTime? from, DateTime? to}) async {
    final dateFormat = DateFormat('yyyy-MM-dd');
    final queryParams = <String, dynamic>{};
    if (from != null) queryParams['from'] = dateFormat.format(from);
    if (to != null) queryParams['to'] = dateFormat.format(to);

    final response = await dioClient.dio.get(
      Endpoints.dashboardSummary,
      queryParameters: queryParams.isNotEmpty ? queryParams : null,
    );

    final raw = response.data is Map
        ? Map<String, dynamic>.from(response.data as Map)
        : <String, dynamic>{};
    final payload = raw['data'] is Map
        ? Map<String, dynamic>.from(raw['data'] as Map)
        : raw;

    return DashboardSummary.fromJson(payload);
  }
}
