import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/has_permission.dart';
import '../data/services/accounting_service.dart';
import 'chart_of_accounts_screen.dart';
import 'journal_entries_list_screen.dart';
import 'ledger_screen.dart';

class AccountingScreen extends ConsumerStatefulWidget {
  final String initialTab;
  final AccountingService? accountingServiceOverride;
  final Set<String>? grantedPermissionsOverride;

  const AccountingScreen({
    super.key,
    this.initialTab = 'journals',
    this.accountingServiceOverride,
    this.grantedPermissionsOverride,
  });

  @override
  ConsumerState<AccountingScreen> createState() => _AccountingScreenState();
}

class _AccountingScreenState extends ConsumerState<AccountingScreen> {
  late String _activeTab;

  @override
  void initState() {
    super.initState();
    _activeTab = _normalizeTab(widget.initialTab);
  }

  @override
  void didUpdateWidget(AccountingScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialTab != oldWidget.initialTab) {
      setState(() => _activeTab = _normalizeTab(widget.initialTab));
    }
  }

  String _normalizeTab(String tab) {
    switch (tab) {
      case 'accounts':
      case 'ledger':
      case 'journals':
        return tab;
      default:
        return 'journals';
    }
  }

  void _selectTab(String tab) {
    if (_activeTab == tab) return;
    setState(() => _activeTab = tab);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final isMobile = MediaQuery.of(context).size.width < 768;

    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        isMobile ? 16 : 24,
        isMobile ? 14 : 20,
        isMobile ? 16 : 24,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 10,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.accountingTitle,
                      style: TextStyle(
                        fontSize: isMobile ? 20 : 22,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l.accountingSubtitle,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              HasPermission(
                permission: 'JOURNAL_CREATE',
                grantedPermissionsOverride: widget.grantedPermissionsOverride,
                child: ElevatedButton.icon(
                  onPressed: () => context.go(AppRoutes.accountingJournalsNew),
                  icon: const Icon(Icons.add, size: 17),
                  label: Text(l.newJournalEntry),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _AccountingTabChip(
                  label: l.journalEntries,
                  icon: Icons.menu_book_outlined,
                  selected: _activeTab == 'journals',
                  onTap: () => _selectTab('journals'),
                ),
                const SizedBox(width: 8),
                _AccountingTabChip(
                  label: l.chartOfAccounts,
                  icon: Icons.account_tree_outlined,
                  selected: _activeTab == 'accounts',
                  onTap: () => _selectTab('accounts'),
                ),
                const SizedBox(width: 8),
                _AccountingTabChip(
                  label: l.ledgerTitle,
                  icon: Icons.fact_check_outlined,
                  selected: _activeTab == 'ledger',
                  onTap: () => _selectTab('ledger'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: _buildTabBody(),
          ),
        ],
      ),
    );
  }

  Widget _buildTabBody() {
    switch (_activeTab) {
      case 'accounts':
        return const ChartOfAccountsScreen();
      case 'ledger':
        return LedgerScreen(
          embedded: true,
          accountingServiceOverride: widget.accountingServiceOverride,
        );
      case 'journals':
      default:
        return JournalEntriesListScreen(
          embedded: true,
          accountingServiceOverride: widget.accountingServiceOverride,
          grantedPermissionsOverride: widget.grantedPermissionsOverride,
        );
    }
  }
}

class _AccountingTabChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _AccountingTabChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      avatar: Icon(
        icon,
        size: 16,
        color: selected ? Colors.white : AppColors.textSecondary,
      ),
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: AppColors.primary,
      backgroundColor: AppColors.cardBackground,
      side: BorderSide(
        color: selected ? AppColors.primary : AppColors.border,
      ),
      labelStyle: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: selected ? Colors.white : AppColors.textPrimary,
      ),
    );
  }
}
