import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as legacy_provider;
import '../../../../core/api/dio_client.dart';
import '../../../../core/services/loading_service.dart';
import '../../../../core/services/token_service.dart';
import '../../../accounting/data/services/accounting_service.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import 'settings_service.dart';

/// Resolves [DioClient] safely across Riverpod, legacy Provider, and isolated widget tests.
DioClient resolveSettingsDioClient(BuildContext context) {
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

SettingsService resolveSettingsService(
  BuildContext context, {
  SettingsService? override,
}) {
  if (override != null) return override;
  return SettingsService(dioClient: resolveSettingsDioClient(context));
}

AccountingService resolveSettingsAccountingService(
  BuildContext context, {
  AccountingService? override,
}) {
  if (override != null) return override;
  return AccountingService(dioClient: resolveSettingsDioClient(context));
}
