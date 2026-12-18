import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/api/dio_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/router/app_routes.dart';
import '../../../shared/widgets/rounded_card.dart';
import '../../auth/presentation/providers/auth_provider.dart';
import '../data/models/banking_models.dart';
import '../data/services/banking_service.dart';
import 'widgets/import_statement_modal.dart';

class BankingScreen extends ConsumerStatefulWidget {
  final BankingService? bankingService;

  const BankingScreen({super.key, this.bankingService});

  @override
  ConsumerState<BankingScreen> createState() => _BankingScreenState();
}

class _BankingScreenState extends ConsumerState<BankingScreen> {
  late BankingService _service;
  bool _serviceInitialized = false;
  final TextEditingController _searchController = TextEditingController();
  final NumberFormat _currency = NumberFormat('#,##0.00', 'en_US');

  String _matchFilter = 'ALL'; // 'ALL', 'MATCHED', 'PENDING'
  List<BankAccount> _accounts = const [];
  bool _loadingAccounts = true;
  String? _accountsError;
  Future<BankReconciliationSession?>? _sessionFuture;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_serviceInitialized) {
      DioClient? dioClient;
      try {
        dioClient = ref.read(dioClientProvider);
      } catch (_) {}
      _service = widget.bankingService ?? BankingService(dioClient: dioClient);
      _serviceInitialized = true;
      _loadAccountsAndSession();
    }
  }

  Future<void> _loadAccountsAndSession() async {
    setState(() {
      _loadingAccounts = true;
      _accountsError = null;
    });
    try {
      final accounts = await _service.fetchBankAccounts(activeOnly: true);
      if (!mounted) return;
      setState(() {
        _accounts = accounts;
        _loadingAccounts = false;
        _sessionFuture = accounts.isNotEmpty
            ? _service.loadLatestForAccount(accounts.first.id)
            : Future.value(null);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingAccounts = false;
        _accountsError = e.toString();
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openImportModal(BuildContext context) {
    if (_accounts.isEmpty) return;
    final targetAccountId = _accounts.first.id;
    showDialog<void>(
      context: context,
      builder: (ctx) => ImportStatementModal(
        onUploadCsv: (bytes, filename) async {
          final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
          final count = await _service.importStatementCsv(
            bankAccountId: targetAccountId,
            statementDate: today,
            fileBytes: bytes,
            filename: filename,
          );
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(context.l10n.importedStatementLinesMsg(count)),
              backgroundColor: AppColors.paid,
              behavior: SnackBarBehavior.floating,
            ),
          );
          setState(() {
            _sessionFuture = _service.loadLatestForAccount(targetAccountId);
          });
        },
      ),
    );
  }

  void _showStatementActionSheet(BankStatementLine line) {
    final l10n = context.l10n;
    final isNegative = line.amount < 0;
    final amountStr =
        '${isNegative ? '-' : ''}AED ${_currency.format(line.amount.abs())}';
    final matchInfo = line.isChecked
        ? (line.matchRef != null ? 'Matched to ${line.matchRef}' : l10n.reconciled)
        : (line.requiresCreateEntry
            ? l10n.createBankEntry
            : (line.matchRef != null ? 'Suggested: ${line.matchRef}' : l10n.statusPending));

    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      line.description,
                      style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold),
                    ),
                  ),
                  Text(
                    amountStr,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: isNegative ? AppColors.overdue : AppColors.paid,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '${l10n.date}: ${line.date} · $matchInfo',
                style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () {
                  Navigator.pop(sheetCtx);
                  GoRouter.maybeOf(context)?.push(AppRoutes.bankingReconciliation);
                },
                icon: const Icon(Icons.sync_alt_rounded, size: 16),
                label: Text(l10n.bankReconciliation),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 900;

    return SingleChildScrollView(
      padding: EdgeInsetsDirectional.all(isMobile ? 16 : 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Breadcrumb & Page Header
          _buildHeader(context, isMobile),
          const SizedBox(height: 20),

          // Bank Accounts Cards Grid
          if (_loadingAccounts)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_accountsError != null)
            RoundedCard(
              title: l10n.bankAccounts,
              child: Column(
                children: [
                  Text(
                    _accountsError!,
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _loadAccountsAndSession,
                    icon: const Icon(Icons.refresh),
                    label: Text(l10n.retryLabel),
                  ),
                ],
              ),
            )
          else
            LayoutBuilder(
            builder: (context, constraints) {
              final count = constraints.maxWidth > 920
                  ? 3
                  : constraints.maxWidth > 580
                      ? 2
                      : 1;
              return GridView.count(
                crossAxisCount: count,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                childAspectRatio: count == 3 ? 2.3 : (count == 2 ? 2.1 : 2.4),
                children: _accounts.map((acc) {
                  return _buildBankAccountCard(
                    title: acc.name,
                    iban: acc.iban.isNotEmpty ? 'IBAN: ${acc.iban}' : acc.code,
                    balance: '${acc.currency} ${_currency.format(acc.currentBalance)}',
                    status: acc.code == '1110' ? 'Statement loaded' : l10n.statusActive,
                    statusColor: AppColors.paid,
                    accountType: 'GL ${acc.code}',
                  );
                }).toList(),
              );
            },
          ),
          const SizedBox(height: 24),

          // Bank Statement Matcher (Reconciliation Assistant)
          RoundedCard(
            title: l10n.reconciliation,
            subtitle: l10n.bankingSubtitle,
            trailing: OutlinedButton.icon(
              onPressed: () => GoRouter.maybeOf(context)?.push(AppRoutes.bankingReconciliation),
              icon: const Icon(Icons.open_in_new_rounded, size: 14),
              label: Text(l10n.reconciliation),
              style: OutlinedButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsetsDirectional.symmetric(horizontal: 12, vertical: 6),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: l10n.search,
                    prefixIcon: const Icon(Icons.search, size: 18),
                    isDense: true,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ChoiceChip(
                        label: Text(l10n.all, style: const TextStyle(fontSize: 12)),
                        selected: _matchFilter == 'ALL',
                        onSelected: (_) => setState(() => _matchFilter = 'ALL'),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: Text(l10n.reconciled, style: const TextStyle(fontSize: 12)),
                        selected: _matchFilter == 'MATCHED',
                        onSelected: (_) => setState(() => _matchFilter = 'MATCHED'),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: Text(l10n.statusPending, style: const TextStyle(fontSize: 12)),
                        selected: _matchFilter == 'PENDING',
                        onSelected: (_) => setState(() => _matchFilter = 'PENDING'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                FutureBuilder<BankReconciliationSession?>(
                  future: _sessionFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    if (snapshot.hasError) {
                      return Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          snapshot.error.toString(),
                          style: const TextStyle(color: AppColors.overdue),
                        ),
                      );
                    }
                    if (!snapshot.hasData || snapshot.data == null) {
                      return Padding(
                        padding: const EdgeInsets.all(24),
                        child: Center(
                          child: Text(
                            l10n.startReconciliationLabel,
                            style: const TextStyle(color: AppColors.textSecondary),
                          ),
                        ),
                      );
                    }
                    final lines = snapshot.data?.statementLines ?? const [];
                    final q = _searchController.text.trim().toLowerCase();
                    final filtered = lines.where((l) {
                      if (_matchFilter == 'MATCHED' && !l.isChecked) return false;
                      if (_matchFilter == 'PENDING' && l.isChecked) return false;
                      if (q.isNotEmpty) {
                        return l.description.toLowerCase().contains(q) ||
                            (l.matchRef?.toLowerCase().contains(q) ?? false);
                      }
                      return true;
                    }).toList();

                    if (filtered.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.all(24),
                        child: Center(
                          child: Text(
                            l10n.searchNoResultsFor(q.isEmpty ? l10n.reconciliation : q),
                            style: const TextStyle(color: AppColors.textSecondary),
                          ),
                        ),
                      );
                    }

                    return ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final line = filtered[index];
                        final amountStr =
                            '${line.amount < 0 ? '-' : ''}AED ${_currency.format(line.amount.abs())}';
                        final matchInfo = line.isChecked
                            ? (line.matchRef != null ? 'Matched to ${line.matchRef}' : l10n.reconciled)
                            : (line.requiresCreateEntry
                                ? l10n.createBankEntry
                                : (line.matchRef != null ? 'Suggested: ${line.matchRef}' : l10n.statusPending));
                        return InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: () => _showStatementActionSheet(line),
                          child: Card(
                            elevation: 0,
                            margin: EdgeInsets.zero,
                            color: const Color(0xFFF8FAFC),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                              side: const BorderSide(color: AppColors.borderSubtle),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: _buildMatchingRow(
                                context: context,
                                date: line.date,
                                desc: line.description,
                                amount: amountStr,
                                matchInfo: matchInfo,
                                isMatched: line.isChecked,
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, bool isMobile) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Breadcrumb
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              context.l10n.home,
              style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted),
            ),
            const Padding(
              padding: EdgeInsetsDirectional.symmetric(horizontal: 6),
              child: Text('›', style: TextStyle(fontSize: 12.5, color: AppColors.textMuted)),
            ),
            Text(
              context.l10n.bankingTitle,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        // Title and actions
        if (isMobile) ...[
          Text(
            context.l10n.bankingTitle,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            context.l10n.bankingSubtitle,
            style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () => context.go('/banking/reconciliation'),
                icon: const Icon(Icons.sync_alt_rounded, size: 16),
                label: Text(context.l10n.reconciliation),
                style: OutlinedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsetsDirectional.symmetric(horizontal: 14, vertical: 8),
                ),
              ),
              ElevatedButton.icon(
                onPressed: () => _openImportModal(context),
                icon: const Icon(Icons.upload_file_rounded, size: 16),
                label: Text(context.l10n.importBankStatement),
                style: ElevatedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsetsDirectional.symmetric(horizontal: 14, vertical: 8),
                ),
              ),
            ],
          ),
        ] else ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.bankingTitle,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      context.l10n.bankingSubtitle,
                      style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Wrap(
                spacing: 10,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => context.go('/banking/reconciliation'),
                    icon: const Icon(Icons.sync_alt_rounded, size: 16),
                    label: Text(context.l10n.bankReconciliation),
                  ),
                  ElevatedButton.icon(
                    onPressed: () => _openImportModal(context),
                    icon: const Icon(Icons.upload_file_rounded, size: 16),
                    label: Text(context.l10n.importBankStatement),
                  ),
                ],
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildBankAccountCard({
    required String title,
    required String iban,
    required String balance,
    required String status,
    required Color statusColor,
    required String accountType,
  }) {
    return Container(
      padding: const EdgeInsetsDirectional.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.primarySurface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AppColors.primaryLight.withValues(alpha: 0.2),
                  ),
                ),
                child: const Icon(
                  Icons.account_balance_rounded,
                  size: 20,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: AppColors.textPrimary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      accountType,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Text(
            iban,
            style: const TextStyle(
              fontSize: 11,
              fontFamily: 'monospace',
              color: AppColors.textSecondary,
              letterSpacing: 0.2,
            ),
            overflow: TextOverflow.ellipsis,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    balance,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                      color: AppColors.textPrimary,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsetsDirectional.symmetric(horizontal: 8, vertical: 3.5),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: statusColor.withValues(alpha: 0.25)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                        color: statusColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      status,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: statusColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMatchingRow({
    required BuildContext context,
    required String date,
    required String desc,
    required String amount,
    required String matchInfo,
    required bool isMatched,
  }) {
    final isNegative = amount.startsWith('-');
    final amountColor = isNegative ? AppColors.overdue : AppColors.paid;

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 480) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      date,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w500,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    amount,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: amountColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                desc,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsetsDirectional.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: isMatched
                            ? const Color(0xFFDCFCE7)
                            : const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(
                          color: isMatched
                              ? const Color(0xFF86EFAC)
                              : const Color(0xFFFDE68A),
                        ),
                      ),
                      child: Text(
                        matchInfo,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: isMatched ? const Color(0xFF166534) : const Color(0xFFB45309),
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () => context.go('/banking/reconciliation'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isMatched ? AppColors.paid : AppColors.primary,
                      padding: const EdgeInsetsDirectional.symmetric(horizontal: 10, vertical: 6),
                      minimumSize: Size.zero,
                      visualDensity: VisualDensity.compact,
                    ),
                    child: Text(
                      isMatched ? 'Reconciled' : 'Reconcile',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ],
          );
        }

        return Row(
          children: [
            SizedBox(
              width: 85,
              child: Text(
                date,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    desc,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                  const SizedBox(height: 2),
                  Container(
                    padding: const EdgeInsetsDirectional.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: isMatched
                          ? const Color(0xFFDCFCE7)
                          : const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                        color: isMatched
                            ? const Color(0xFF86EFAC)
                            : const Color(0xFFFDE68A),
                      ),
                    ),
                    child: Text(
                      matchInfo,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: isMatched ? const Color(0xFF166534) : const Color(0xFFB45309),
                      ),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(
              amount,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: amountColor,
              ),
            ),
            const SizedBox(width: 14),
            ElevatedButton(
              onPressed: () => context.go('/banking/reconciliation'),
              style: ElevatedButton.styleFrom(
                backgroundColor: isMatched ? AppColors.paid : AppColors.primary,
                padding: const EdgeInsetsDirectional.symmetric(horizontal: 12, vertical: 6),
                minimumSize: Size.zero,
                visualDensity: VisualDensity.compact,
              ),
              child: Text(
                isMatched ? 'Reconciled' : 'Reconcile',
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        );
      },
    );
  }
}
