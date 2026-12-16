import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/rounded_card.dart';
import '../data/models/expense_models.dart';
import '../data/services/expense_service.dart';
import 'widgets/expense_status_chip.dart';
import 'widgets/receipt_badge.dart';

class ExpensesScreen extends StatefulWidget {
  final ExpenseService? expenseService;

  const ExpensesScreen({super.key, this.expenseService});

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  late final ExpenseService _service;
  final TextEditingController _searchController = TextEditingController();
  final NumberFormat _currency = NumberFormat('#,##0.00', 'en_US');

  String _statusFilter = 'ALL';
  late Future<List<Expense>> _expensesFuture;

  @override
  void initState() {
    super.initState();
    _service = widget.expenseService ?? ExpenseService();
    _loadExpenses();
  }

  void _loadExpenses() {
    setState(() {
      _expensesFuture = _service.getExpenses(tab: 'all');
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _batchApprovePending() async {
    final all = await _expensesFuture;
    final pendingIds = all.where((e) => e.status == 'SUBMITTED').map((e) => e.id).toList();
    if (pendingIds.isEmpty) return;
    await _service.bulkApprove(pendingIds);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(context.l10n.success), backgroundColor: AppColors.paid),
    );
    _loadExpenses();
  }

  void _showClaimActionsSheet(Expense exp) {
    final l10n = context.l10n;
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
                      exp.expenseNo,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                  ExpenseStatusChip(status: exp.status),
                ],
              ),
              const SizedBox(height: 8),
              Text('${exp.employeeName} · ${exp.categorySummary}', style: const TextStyle(fontSize: 13.5)),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('${l10n.date}: ${exp.expenseDate}', style: const TextStyle(color: AppColors.textSecondary)),
                  Text(
                    '${l10n.currencyAed} ${_currency.format(exp.total)}',
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (exp.status == 'SUBMITTED')
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          Navigator.pop(sheetCtx);
                          await _service.rejectExpense(exp.id, reason: 'Rejected on mobile review');
                          if (mounted) _loadExpenses();
                        },
                        style: OutlinedButton.styleFrom(foregroundColor: AppColors.overdue),
                        child: Text(l10n.rejectClaimLabel),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        onPressed: () async {
                          Navigator.pop(sheetCtx);
                          await _service.approveExpense(exp.id);
                          if (mounted) _loadExpenses();
                        },
                        style: FilledButton.styleFrom(backgroundColor: AppColors.paid),
                        child: Text(l10n.approveClaimLabel),
                      ),
                    ),
                  ],
                )
              else if (exp.status == 'APPROVED' && exp.paidBy == 'EMPLOYEE')
                FilledButton(
                  onPressed: () async {
                    Navigator.pop(sheetCtx);
                    try {
                      final banks = await _service.getBankAccounts();
                      if (banks.isEmpty) {
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(l10n.error),
                            backgroundColor: AppColors.error,
                          ),
                        );
                        return;
                      }
                      await _service.reimburseExpense(
                        exp.id,
                        bankAccountId: banks.first.id,
                      );
                      if (mounted) _loadExpenses();
                    } catch (e) {
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(e.toString()),
                          backgroundColor: AppColors.error,
                        ),
                      );
                    }
                  },
                  child: Text(l10n.reimburse),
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
    final isMobile = screenWidth < 768;

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: isMobile ? 16 : 24, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(l10n.home, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
              const Text('  /  ', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
              Text(
                l10n.expenses,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Flex(
            direction: isMobile ? Axis.vertical : Axis.horizontal,
            crossAxisAlignment: isMobile ? CrossAxisAlignment.start : CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (isMobile) ...[
                Text(
                  l10n.expensesTitle,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.expensesSubtitle,
                  style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 12),
              ] else
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.expensesTitle,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l10n.expensesSubtitle,
                        style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: _batchApprovePending,
                    icon: const Icon(Icons.check_circle_outline_rounded, size: 16),
                    label: Text(l10n.batchApprove, style: const TextStyle(fontSize: 12.5)),
                  ),
                  ElevatedButton.icon(
                    onPressed: () => GoRouter.maybeOf(context)?.push(AppRoutes.expensesNew),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                    ),
                    icon: const Icon(Icons.add_rounded, size: 16),
                    label: Text(l10n.newExpenseClaim, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),

          RoundedCard(
            title: l10n.expensesTitle,
            subtitle: l10n.expensesSubtitle,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: l10n.searchExpensesHint,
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
                      _filterChip('ALL', l10n.all),
                      const SizedBox(width: 8),
                      _filterChip('SUBMITTED', l10n.statusPending),
                      const SizedBox(width: 8),
                      _filterChip('APPROVED', l10n.statusApproved),
                      const SizedBox(width: 8),
                      _filterChip('REIMBURSED', l10n.statusReimbursed),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                FutureBuilder<List<Expense>>(
                  future: _expensesFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    final q = _searchController.text.trim().toLowerCase();
                    final list = (snapshot.data ?? []).where((e) {
                      if (_statusFilter != 'ALL' && e.status != _statusFilter) return false;
                      if (q.isNotEmpty) {
                        return e.expenseNo.toLowerCase().contains(q) ||
                            e.employeeName.toLowerCase().contains(q) ||
                            e.categorySummary.toLowerCase().contains(q);
                      }
                      return true;
                    }).toList();

                    if (list.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.all(24),
                        child: Center(
                          child: Text(
                            l10n.noExpensesFoundTab,
                            style: const TextStyle(color: AppColors.textSecondary),
                          ),
                        ),
                      );
                    }

                    return ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: list.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final exp = list[index];
                        return Card(
                          elevation: 0,
                          margin: EdgeInsets.zero,
                          color: const Color(0xFFF8FAFC),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                            side: const BorderSide(color: AppColors.borderSubtle),
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: () => _showClaimActionsSheet(exp),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          exp.expenseNo,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                      ),
                                      ReceiptBadge(
                                        count: exp.attachmentCount,
                                        isMissing: exp.hasMissingReceipt,
                                      ),
                                      const SizedBox(width: 8),
                                      ExpenseStatusChip(status: exp.status),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    '${exp.employeeName} · ${exp.categorySummary}',
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '${exp.expenseDate} · ${exp.paidByDisplay}',
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        '${l10n.currencyAed} ${_currency.format(exp.total)}',
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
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

  Widget _filterChip(String value, String label) {
    return ChoiceChip(
      label: Text(label, style: const TextStyle(fontSize: 12)),
      selected: _statusFilter == value,
      onSelected: (_) => setState(() => _statusFilter = value),
    );
  }
}
