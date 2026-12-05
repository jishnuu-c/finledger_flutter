import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as legacy_provider;
import '../../../../core/api/dio_client.dart';
import '../../../../core/services/loading_service.dart';
import '../../../../core/services/token_service.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/services/accounting_service.dart';

/// Resolves [AccountingService] safely from an override, Riverpod [dioClientProvider],
/// or legacy [Provider<DioClient>] without throwing in isolated tests.
AccountingService resolveAccountingService(
  BuildContext context,
  WidgetRef ref, {
  AccountingService? override,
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

  return AccountingService(
    dioClient: resolvedDio ??
        DioClient(
          tokenService: TokenService(),
          loadingService: LoadingService(),
        ),
  );
}
