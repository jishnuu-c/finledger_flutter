import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart' as legacy_provider;
import '../../../core/localization/locale_provider.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/services/token_service.dart';
import '../../../core/theme/app_colors.dart';
import 'providers/auth_provider.dart';

/// 403 Unauthorized screen matching `finledger-angular-erp/src/app/features/auth/unauthorized/unauthorized.component.ts`.
class UnauthorizedScreen extends ConsumerWidget {
  const UnauthorizedScreen({super.key});

  Future<void> _switchAccount(BuildContext context, WidgetRef ref) async {
    TokenService? fallbackTokenService;
    try {
      fallbackTokenService =
          legacy_provider.Provider.of<TokenService>(context, listen: false);
    } catch (_) {}

    try {
      await ref.read(authNotifierProvider.notifier).logout();
    } catch (_) {
      if (fallbackTokenService != null) {
        await fallbackTokenService.clearTokens();
      }
    }
    if (context.mounted) {
      context.go(AppRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final isMobile = MediaQuery.of(context).size.width < 600;

    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(isMobile ? 16 : 32),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Card(
              child: Padding(
                padding: EdgeInsets.all(isMobile ? 24 : 36),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.overdueBg,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.gpp_maybe_rounded,
                            color: AppColors.overdue,
                            size: 20,
                          ),
                          SizedBox(width: 6),
                          Text(
                            '403',
                            style: TextStyle(
                              color: AppColors.overdue,
                              fontWeight: FontWeight.w800,
                              fontSize: 20,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      l.accessRestricted,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      l.accessRestrictedDesc,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: AppColors.textSecondary,
                        height: 1.55,
                      ),
                    ),
                    const SizedBox(height: 24),
                    if (isMobile) ...[
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () => context.go(AppRoutes.dashboard),
                          icon: const Icon(Icons.dashboard_outlined, size: 18),
                          label: Text(l.returnToDashboard),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () => _switchAccount(context, ref),
                          icon: const Icon(Icons.switch_account_outlined, size: 18),
                          label: Text(l.switchAccount),
                        ),
                      ),
                    ] else
                      Wrap(
                        spacing: 12,
                        runSpacing: 10,
                        alignment: WrapAlignment.center,
                        children: [
                          ElevatedButton.icon(
                            onPressed: () => context.go(AppRoutes.dashboard),
                            icon: const Icon(Icons.dashboard_outlined, size: 18),
                            label: Text(l.returnToDashboard),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => _switchAccount(context, ref),
                            icon: const Icon(
                              Icons.switch_account_outlined,
                              size: 18,
                            ),
                            label: Text(l.switchAccount),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
