import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/language_switcher.dart';
import '../data/models/settings_models.dart';
import '../data/services/settings_service.dart';
import '../data/services/settings_service_resolver.dart';

class SettingsScreen extends StatefulWidget {
  final SettingsService? settingsService;

  const SettingsScreen({super.key, this.settingsService});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late SettingsService _service;
  bool _serviceInitialized = false;
  CompanyProfile? _company;
  bool _isLoading = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_serviceInitialized) {
      _service = resolveSettingsService(
        context,
        override: widget.settingsService,
      );
      _serviceInitialized = true;
      _loadSummary();
    }
  }

  Future<void> _loadSummary() async {
    try {
      final profile = await _service.getCompanyProfile();
      if (mounted) {
        setState(() {
          _company = profile;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _navigate(BuildContext context, String route) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push(route);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final items = [
      (
        icon: Icons.business_outlined,
        title: l10n.companyCurrentTitle,
        subtitle: l10n.companyCurrentSubtitle,
        route: AppRoutes.settingsCompany,
      ),
      (
        icon: Icons.calendar_month_outlined,
        title: l10n.fiscalYearsAndLocking,
        subtitle: l10n.fiscalYearsSubtitle,
        route: AppRoutes.settingsFiscalYears,
      ),
      (
        icon: Icons.people_alt_outlined,
        title: l10n.usersTitle,
        subtitle: l10n.usersSubtitle,
        route: AppRoutes.settingsUsers,
      ),
      (
        icon: Icons.verified_user_outlined,
        title: l10n.rolesTitle,
        subtitle: l10n.rolesSubtitle,
        route: AppRoutes.settingsRoles,
      ),
      (
        icon: Icons.account_tree_outlined,
        title: l10n.chartOfAccounts,
        subtitle: l10n.accountingSubtitle,
        route: AppRoutes.settingsAccounts,
      ),
      (
        icon: Icons.tune_outlined,
        title: l10n.masterSetupTitle,
        subtitle: l10n.masterSetupSubtitle,
        route: AppRoutes.settingsSetup,
      ),
    ];

    return Scaffold(
      backgroundColor: AppColors.contentBackground,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadSummary,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                l10n.systemSettings,
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                l10n.companyCurrentSubtitle,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              LanguageSwitcher.settingsCard(),
              const SizedBox(height: 16),
              if (!_isLoading && _company != null) ...[
                Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                      child: const Icon(
                        Icons.apartment,
                        color: AppColors.primary,
                      ),
                    ),
                    title: Text(
                      _company!.legalName,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '${_company!.baseCurrency} • ${_company!.countryCode}${(_company!.trn ?? '').isNotEmpty ? ' • TRN ${_company!.trn}' : ''}',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _navigate(context, AppRoutes.settingsCompany),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              ...items.map(
                (item) => Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppColors.primarySurface,
                      child: Icon(item.icon, color: AppColors.primary),
                    ),
                    title: Text(
                      item.title,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      item.subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _navigate(context, item.route),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
