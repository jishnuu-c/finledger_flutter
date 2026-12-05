import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as legacy_provider;
import '../../../../core/api/dio_client.dart';
import '../../../../core/services/loading_service.dart';
import '../../../../core/services/token_service.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../sales/data/services/sales_service.dart';
import 'crm_service.dart';

/// Resolves [DioClient] safely across Riverpod, legacy Provider, and isolated widget tests.
DioClient resolveCrmDioClient(BuildContext context) {
  try {
    final container = ProviderScope.containerOf(context, listen: false);
    return container.read(dioClientProvider);
  } catch (_) {
    try {
      return legacy_provider.Provider.of<DioClient>(context, listen: false);
    } catch (_) {
      return DioClient(
        tokenService: TokenService(),
        loadingService: LoadingService(),
      );
    }
  }
}

CrmService resolveCrmService(BuildContext context, {CrmService? override}) {
  if (override != null) return override;
  return CrmService(dioClient: resolveCrmDioClient(context));
}

SalesService resolveCrmSalesService(
  BuildContext context, {
  SalesService? override,
}) {
  if (override != null) return override;
  return SalesService(dioClient: resolveCrmDioClient(context));
}
