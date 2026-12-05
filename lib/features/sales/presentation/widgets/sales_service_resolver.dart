import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as legacy_provider;
import '../../../../core/api/dio_client.dart';
import '../../../../core/services/loading_service.dart';
import '../../../../core/services/token_service.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/services/sales_service.dart';

/// Resolves [SalesService] safely from an override, Riverpod [dioClientProvider],
/// or legacy [Provider<DioClient>] without throwing in isolated widget tests.
SalesService resolveSalesService(
  BuildContext context,
  WidgetRef ref, {
  SalesService? override,
}) {
  if (override != null) return override;

  DioClient? resolvedDio;
  try {
    resolvedDio = ref.read(dioClientProvider);
  } catch (_) {
    try {
      resolvedDio =
          legacy_provider.Provider.of<DioClient>(context, listen: false);
    } catch (_) {
      resolvedDio = null;
    }
  }

  return SalesService(
    dioClient: resolvedDio ??
        DioClient(
          tokenService: TokenService(),
          loadingService: LoadingService(),
        ),
  );
}
