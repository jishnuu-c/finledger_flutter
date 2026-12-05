import 'dart:math' as math;
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/api/dio_client.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/has_permission.dart';
import '../data/dashboard_models.dart';
import '../data/dashboard_service.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late final DashboardService _dashboardService;
  final NumberFormat _amountFormat = NumberFormat('#,##0.00', 'en_US');
  DashboardSummary? _summary;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final dioClient = context.read<DioClient>();
    _dashboardService = DashboardService(dioClient: dioClient);
    _loadDashboardData();
  }

  String _extractError(Object error) {
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map && data['message'] != null) {
        return data['message'].toString();
      }
      if (error.message != null && error.message!.isNotEmpty) {
        return error.message!;
      }
    }
    return context.l10n.failedToLoadDashboardMsg;
  }

  Future<void> _loadDashboardData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final data = await _dashboardService.getSummary();
      if (!mounted) return;
      setState(() {
        _summary = data;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      final msg = _extractError(e);
      setState(() {
        _isLoading = false;
        if (_summary == null) {
          _errorMessage = msg;
        }
      });
      if (_summary != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(msg),
            backgroundColor: const Color(0xFFDC2626),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isMobile = MediaQuery.of(context).size.width < 768;

    return SafeArea(
      child: _isLoading && _summary == null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(
                      width: 32,
                      height: 32,
                      child: CircularProgressIndicator(
                        strokeWidth: 3,
                        color: Color(0xFF2563EB),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      l10n.consolidatingMetricsMsg,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : _errorMessage != null && _summary == null
              ? _buildErrorState(isMobile)
              : RefreshIndicator(
                  onRefresh: _loadDashboardData,
                  color: const Color(0xFF2563EB),
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsetsDirectional.all(isMobile ? 12 : 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildPageHeader(isMobile),
                        const SizedBox(height: 20),
                        if (_summary != null) ...[
                          // ROW 1: Financial Performance
                          HasPermission.any(
                            permissions: const [
                              'REPORT_VIEW',
                              'LEDGER_VIEW',
                              'JOURNAL_VIEW',
                            ],
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildSectionTitle(
                                  l10n.financialPerformanceYtd.toUpperCase(),
                                ),
                                const SizedBox(height: 12),
                                _buildFinancialKpis(_summary!.financial),
                                const SizedBox(height: 24),
                              ],
                            ),
                          ),

                          // ROW 2: Operational Efficiency
                          HasPermission.any(
                            permissions: const [
                              'OPPORTUNITY_VIEW',
                              'CRM_VIEW_ALL',
                              'ITEM_VIEW',
                              'EXPENSE_VIEW',
                              'EXPENSE_APPROVE',
                            ],
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildSectionTitle(
                                  l10n.operationalEfficiencyPipeline
                                      .toUpperCase(),
                                ),
                                const SizedBox(height: 12),
                                _buildOperationalKpis(_summary!.operational),
                                const SizedBox(height: 24),
                              ],
                            ),
                          ),

                          // ROW 3: Visualizations Grid
                          HasPermission.any(
                            permissions: const ['REPORT_VIEW', 'LEDGER_VIEW'],
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                if (constraints.maxWidth > 1024) {
                                  return Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        flex: 2,
                                        child: _buildRevenueExpensesChartCard(
                                          _summary!.monthlyRevenueExpenses,
                                        ),
                                      ),
                                      const SizedBox(width: 20),
                                      Expanded(
                                        flex: 1,
                                        child: _buildReceivablesAgeingCard(
                                          _summary!.receivablesAgeing,
                                        ),
                                      ),
                                    ],
                                  );
                                }
                                return Column(
                                  children: [
                                    _buildRevenueExpensesChartCard(
                                      _summary!.monthlyRevenueExpenses,
                                    ),
                                    const SizedBox(height: 16),
                                    _buildReceivablesAgeingCard(
                                      _summary!.receivablesAgeing,
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 24),

                          // ROW 4: Recent Transactions
                          HasPermission.any(
                            permissions: const [
                              'JOURNAL_VIEW',
                              'LEDGER_VIEW',
                              'REPORT_VIEW',
                            ],
                            child: _buildRecentTransactionsCard(
                              _summary!.recentTransactions,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
    );
  }

  Widget _buildErrorState(bool isMobile) {
    final l10n = context.l10n;
    return SingleChildScrollView(
      padding: EdgeInsetsDirectional.all(isMobile ? 16 : 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildPageHeader(isMobile),
          const SizedBox(height: 24),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  size: 40,
                  color: Color(0xFFDC2626),
                ),
                const SizedBox(height: 12),
                Text(
                  _errorMessage ?? l10n.failedToLoadDashboardMsg,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFF475569),
                  ),
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: _loadDashboardData,
                  icon: const Icon(Icons.refresh_rounded, size: 17),
                  label: Text(l10n.retryLabel),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPageHeader(bool isMobile) {
    final l10n = context.l10n;
    final titleCol = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.executiveDashboardTitle,
          style: TextStyle(
            fontSize: isMobile ? 20 : 24,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF0F172A),
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          l10n.executiveDashboardSubtitle,
          style: const TextStyle(
            fontSize: 13.5,
            color: Color(0xFF64748B),
          ),
        ),
      ],
    );

    final refreshBtn = ElevatedButton.icon(
      onPressed: _isLoading ? null : _loadDashboardData,
      icon: const Icon(Icons.refresh_rounded, size: 16),
      label: Text(l10n.refresh),
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF0284C7),
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
    );

    final viewAllBtn = HasPermission(
      permission: 'REPORT_VIEW',
      child: ElevatedButton.icon(
        onPressed: () => GoRouter.maybeOf(context)?.go('/reports/profit-loss'),
        icon: const Icon(Icons.trending_up_rounded, size: 16),
        label: Text(l10n.viewAllLabel),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF2563EB),
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        ),
      ),
    );

    if (isMobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          titleCol,
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: refreshBtn),
              const SizedBox(width: 10),
              Expanded(child: viewAllBtn),
            ],
          ),
        ],
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(child: titleCol),
        const SizedBox(width: 16),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          children: [refreshBtn, viewAllBtn],
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    return Container(
      decoration: const BoxDecoration(
        border: BorderDirectional(
          start: BorderSide(color: Color(0xFF2563EB), width: 3),
        ),
      ),
      padding: const EdgeInsetsDirectional.only(start: 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
          color: Color(0xFF475569),
        ),
      ),
    );
  }

  Widget _buildFinancialKpis(FinancialKpis f) {
    final l10n = context.l10n;
    final cards = [
      _KpiCardData(
        icon: Icons.monetization_on_outlined,
        iconBg: const Color(0xFFDBEAFE),
        iconColor: const Color(0xFF2563EB),
        label: l10n.totalRevenue.toUpperCase(),
        value: _amountFormat.format(f.revenueYtd),
        hint: '↑ ${l10n.operatingRevenueLabel}',
        hintColor: const Color(0xFF10B981),
      ),
      _KpiCardData(
        icon: Icons.trending_down_rounded,
        iconBg: const Color(0xFFFEE2E2),
        iconColor: const Color(0xFFEF4444),
        label: l10n.operatingExpensesLabel.toUpperCase(),
        value: _amountFormat.format(f.expensesYtd),
        hint: l10n.operatingExpensesLabel,
        hintColor: const Color(0xFF94A3B8),
      ),
      _KpiCardData(
        icon: Icons.receipt_long_outlined,
        iconBg: const Color(0xFFFEF3C7),
        iconColor: const Color(0xFFD97706),
        label: l10n.balanceDue.toUpperCase(),
        value: _amountFormat.format(f.receivables),
        hint: '${l10n.invoices} →',
        hintColor: const Color(0xFF2563EB),
        isLink: true,
        route: '/reports/ar-ageing',
      ),
      _KpiCardData(
        icon: Icons.account_balance_outlined,
        iconBg: const Color(0xFFDCFCE7),
        iconColor: const Color(0xFF16A34A),
        label: l10n.cashAtBankLabel.toUpperCase(),
        value: _amountFormat.format(f.cashAndBank),
        hint: '${l10n.bankReconciliation} →',
        hintColor: const Color(0xFF2563EB),
        isLink: true,
        route: AppRoutes.bankingReconciliation,
      ),
      _KpiCardData(
        icon: Icons.move_to_inbox_outlined,
        iconBg: const Color(0xFFF3E8FF),
        iconColor: const Color(0xFF9333EA),
        label: l10n.balanceDue.toUpperCase(),
        value: _amountFormat.format(f.accountsPayable),
        hint: '${l10n.bills} →',
        hintColor: const Color(0xFF2563EB),
        isLink: true,
        route: '/reports/ap-ageing',
      ),
    ];

    return _buildResponsiveKpiGrid(cards, minCardWidth: 210);
  }

  Widget _buildOperationalKpis(OperationalKpis o) {
    final l10n = context.l10n;
    final items = <Widget>[
      HasPermission.any(
        permissions: const ['OPPORTUNITY_VIEW', 'CRM_VIEW_ALL'],
        child: _buildAngularKpiCard(
          _KpiCardData(
            icon: Icons.track_changes_rounded,
            iconBg: const Color(0xFFE0E7FF),
            iconColor: const Color(0xFF4F46E5),
            label: l10n.openCrmPipelineLabel.toUpperCase(),
            value: _amountFormat.format(o.openPipelineValue),
            hint: '${o.openPipelineCount} ${l10n.activeOpportunitiesCount}',
            hintColor: const Color(0xFF0F172A),
            boldHint: true,
            route: AppRoutes.crmPipeline,
          ),
        ),
      ),
      HasPermission(
        permission: 'ITEM_VIEW',
        child: _buildAngularKpiCard(
          _KpiCardData(
            icon: Icons.inventory_2_outlined,
            iconBg: const Color(0xFFCCFBF1),
            iconColor: const Color(0xFF0D9488),
            label: l10n.inventoryValuationLabel.toUpperCase(),
            value: _amountFormat.format(o.totalInventoryValue),
            hint: o.lowStockItemCount > 0
                ? '⚠ ${o.lowStockItemCount} ${l10n.itemsBelowReorderLabel}'
                : '✓ ${l10n.stockHealthyLabel}',
            hintColor: o.lowStockItemCount > 0
                ? const Color(0xFFEF4444)
                : const Color(0xFF10B981),
            route: AppRoutes.inventoryItems,
          ),
        ),
      ),
      HasPermission.any(
        permissions: const ['EXPENSE_APPROVE', 'EXPENSE_VIEW'],
        child: _buildAngularKpiCard(
          _KpiCardData(
            icon: Icons.hourglass_empty_rounded,
            iconBg: const Color(0xFFFFEDD5),
            iconColor: const Color(0xFFEA580C),
            label: l10n.expensesAwaitingApproval.toUpperCase(),
            value: _amountFormat.format(o.expensesAwaitingApprovalAmount),
            hint: '${o.expensesAwaitingApprovalCount} ${l10n.pendingClaims}',
            hintColor: const Color(0xFFF59E0B),
            boldHint: true,
            route: AppRoutes.expensesApprovals,
          ),
        ),
      ),
      if (o.overdueActivitiesCount > 0)
        _buildAngularKpiCard(
          _KpiCardData(
            icon: Icons.alarm_rounded,
            iconBg: const Color(0xFFFEE2E2),
            iconColor: const Color(0xFFEF4444),
            label: l10n.overdueTasksLabel.toUpperCase(),
            value: '${o.overdueActivitiesCount}',
            showCurrency: false,
            hint: l10n.requireFollowUpLabel,
            hintColor: const Color(0xFFEF4444),
            boldHint: true,
          ),
        ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final cols = width < 600
            ? 1
            : math.max(1, math.min(items.length, (width / 260).floor()));
        const spacing = 16.0;
        final itemWidth = (width - (cols - 1) * spacing) / cols;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: items
              .map((card) => SizedBox(width: itemWidth, child: card))
              .toList(),
        );
      },
    );
  }

  Widget _buildResponsiveKpiGrid(
    List<_KpiCardData> cards, {
    required double minCardWidth,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final cols = width < 600
            ? 1
            : math.max(1, math.min(cards.length, (width / minCardWidth).floor()));
        const spacing = 16.0;
        final itemWidth = (width - (cols - 1) * spacing) / cols;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: cards
              .map(
                (data) => SizedBox(
                  width: itemWidth,
                  child: _buildAngularKpiCard(data),
                ),
              )
              .toList(),
        );
      },
    );
  }

  Widget _buildAngularKpiCard(_KpiCardData data) {
    final content = Container(
      padding: const EdgeInsetsDirectional.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: data.iconBg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(data.icon, color: data.iconColor, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  data.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 3),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: RichText(
                    text: TextSpan(
                      children: [
                        TextSpan(
                          text: data.value,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        if (data.showCurrency) ...[
                          const TextSpan(text: ' '),
                          TextSpan(
                            text: context.l10n.currencyAed,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF94A3B8),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  data.hint,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: (data.isLink || data.boldHint)
                        ? FontWeight.w600
                        : FontWeight.w400,
                    color: data.hintColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    if (data.route != null) {
      return Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => GoRouter.maybeOf(context)?.go(data.route!),
          child: content,
        ),
      );
    }
    return content;
  }

  Widget _buildRevenueExpensesChartCard(List<MonthlyComparison> data) {
    final l10n = context.l10n;
    double maxVal = 1000.0;
    for (final m in data) {
      if (m.revenue > maxVal) maxVal = m.revenue;
      if (m.expenses > maxVal) maxVal = m.expenses;
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: 20,
              vertical: 14,
            ),
            decoration: const BoxDecoration(
              color: Color(0xFFF8FAFC),
              border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    l10n.monthlyRevenueVsExpenses,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    l10n.last6MonthsLabel,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF475569),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.all(20),
            child: data.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: Center(
                      child: Text(
                        l10n.noMonthlyDataMsg,
                        style: const TextStyle(
                          fontSize: 13.5,
                          color: Color(0xFF94A3B8),
                        ),
                      ),
                    ),
                  )
                : Column(
                    children: [
                      LayoutBuilder(
                        builder: (context, constraints) {
                          return SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                minWidth: constraints.maxWidth < 300
                                    ? 300
                                    : constraints.maxWidth,
                              ),
                              child: Container(
                                height: 220,
                                decoration: const BoxDecoration(
                                  border: Border(
                                    bottom: BorderSide(color: Color(0xFFE2E8F0)),
                                  ),
                                ),
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceAround,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: data.map((m) {
                                    final revH = (m.revenue / maxVal * 180)
                                        .clamp(9.0, 180.0);
                                    final expH = (m.expenses / maxVal * 180)
                                        .clamp(9.0, 180.0);
                                    return Column(
                                      mainAxisAlignment: MainAxisAlignment.end,
                                      children: [
                                        SizedBox(
                                          height: 180,
                                          child: Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.end,
                                            children: [
                                              Tooltip(
                                                message:
                                                    '${l10n.revenue}: ${_amountFormat.format(m.revenue)} ${l10n.currencyAed}',
                                                child: Container(
                                                  width: 16,
                                                  height: revH,
                                                  decoration:
                                                      const BoxDecoration(
                                                    color: Color(0xFF2563EB),
                                                    borderRadius:
                                                        BorderRadius.vertical(
                                                      top: Radius.circular(4),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 6),
                                              Tooltip(
                                                message:
                                                    '${l10n.expenses}: ${_amountFormat.format(m.expenses)} ${l10n.currencyAed}',
                                                child: Container(
                                                  width: 16,
                                                  height: expH,
                                                  decoration:
                                                      const BoxDecoration(
                                                    color: Color(0xFFEF4444),
                                                    borderRadius:
                                                        BorderRadius.vertical(
                                                      top: Radius.circular(4),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          m.month,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: Color(0xFF64748B),
                                          ),
                                        ),
                                      ],
                                    );
                                  }).toList(),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 24,
                        runSpacing: 8,
                        alignment: WrapAlignment.center,
                        children: [
                          _buildLegendItem(
                            const Color(0xFF2563EB),
                            l10n.revenue,
                          ),
                          _buildLegendItem(
                            const Color(0xFFEF4444),
                            l10n.operatingExpensesLabel,
                          ),
                        ],
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildLegendItem(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Color(0xFF475569),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildReceivablesAgeingCard(ReceivablesAgeingData ageing) {
    final l10n = context.l10n;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: 20,
              vertical: 14,
            ),
            decoration: const BoxDecoration(
              color: Color(0xFFF8FAFC),
              border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    l10n.receivablesAgeingBuckets,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                InkWell(
                  onTap: () =>
                      GoRouter.maybeOf(context)?.go('/reports/ar-ageing'),
                  child: Text(
                    '${l10n.viewReportLabel} →',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF2563EB),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.all(20),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          l10n.totalOutstandingArLabel,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '${_amountFormat.format(ageing.total)} ${l10n.currencyAed}',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _buildBucketRow(
                  l10n.currentNotOverdueLabel,
                  ageing.current,
                  const Color(0xFF10B981),
                ),
                _buildBucketRow(
                  l10n.days1To30OverdueLabel,
                  ageing.days1To30,
                  const Color(0xFF0F172A),
                ),
                _buildBucketRow(
                  l10n.days31To60OverdueLabel,
                  ageing.days31To60,
                  const Color(0xFFF59E0B),
                ),
                _buildBucketRow(
                  l10n.days61To90OverdueLabel,
                  ageing.days61To90,
                  const Color(0xFFEA580C),
                ),
                _buildBucketRow(
                  l10n.over90DaysLabel,
                  ageing.over90,
                  const Color(0xFFEF4444),
                  isLast: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBucketRow(
    String label,
    double amount,
    Color valueColor, {
    bool isLast = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        border: isLast
            ? null
            : const Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFF475569),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            _amountFormat.format(amount),
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }

  String _localizedStatus(BuildContext context, String status) {
    final l10n = context.l10n;
    switch (status.toUpperCase()) {
      case 'POSTED':
        return l10n.statusPosted;
      case 'DRAFT':
        return l10n.statusDraft;
      case 'VOID':
        return l10n.statusVoid;
      case 'PAID':
        return l10n.statusPaid;
      case 'APPROVED':
        return l10n.statusApproved;
      default:
        return status;
    }
  }

  Widget _buildRecentTransactionsCard(List<RecentTransactionItem> items) {
    final l10n = context.l10n;
    final isMobile = MediaQuery.of(context).size.width < 768;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: 20,
              vertical: 14,
            ),
            decoration: const BoxDecoration(
              color: Color(0xFFF8FAFC),
              border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
            ),
            child: Text(
              l10n.recentTransactionsLabel,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0F172A),
              ),
            ),
          ),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: Text(
                  l10n.noRecentTransactionsLabel,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF94A3B8),
                  ),
                ),
              ),
            )
          else if (isMobile)
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.all(12),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final tx = items[index];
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
                    onTap: () => _showTransactionDetailSheet(tx),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  tx.reference,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF0F172A),
                                  ),
                                ),
                              ),
                              _buildTypePill(tx.type),
                              const SizedBox(width: 6),
                              _buildStatusPill(context, tx.status),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            tx.description.isEmpty ? '-' : tx.description,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: Color(0xFF334155),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  tx.date,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${l10n.currencyAed} ${_amountFormat.format(tx.amount)}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF0F172A),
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
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 820),
                child: DataTable(
                  headingRowHeight: 40,
                  dataRowMinHeight: 46,
                  dataRowMaxHeight: 46,
                  horizontalMargin: 16,
                  columnSpacing: 28,
                  headingRowColor:
                      WidgetStateProperty.all(const Color(0xFFF8FAFC)),
                  columns: [
                    DataColumn(
                      label: Text(
                        l10n.date,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ),
                    DataColumn(
                      label: Text(
                        l10n.type,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ),
                    DataColumn(
                      label: Text(
                        l10n.reference,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ),
                    DataColumn(
                      label: Text(
                        l10n.description,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ),
                    DataColumn(
                      numeric: true,
                      label: Text(
                        '${l10n.amount} (${l10n.currencyAed})',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ),
                    DataColumn(
                      label: Text(
                        l10n.status,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ),
                  ],
                  rows: items.map((tx) {
                    return DataRow(
                      onSelectChanged: (_) => _showTransactionDetailSheet(tx),
                      cells: [
                        DataCell(
                          Text(tx.date, style: const TextStyle(fontSize: 12.5)),
                        ),
                        DataCell(_buildTypePill(tx.type)),
                        DataCell(
                          Text(
                            tx.reference,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        DataCell(
                          Text(
                            tx.description.isEmpty ? '-' : tx.description,
                            style: const TextStyle(fontSize: 12.5),
                          ),
                        ),
                        DataCell(
                          Text(
                            _amountFormat.format(tx.amount),
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        DataCell(_buildStatusPill(context, tx.status)),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _showTransactionDetailSheet(RecentTransactionItem tx) {
    final l10n = context.l10n;
    final lowerType = tx.type.toLowerCase();
    final targetRoute = lowerType == 'bill'
        ? AppRoutes.purchasesBills
        : (lowerType == 'receipt' || lowerType == 'invoice'
            ? AppRoutes.salesInvoices
            : AppRoutes.accountingJournals);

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
                      tx.reference,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  _buildTypePill(tx.type),
                  const SizedBox(width: 6),
                  _buildStatusPill(context, tx.status),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                tx.description.isEmpty ? '-' : tx.description,
                style: const TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${l10n.date}: ${tx.date}',
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                  Text(
                    '${l10n.currencyAed} ${_amountFormat.format(tx.amount)}',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () {
                  Navigator.pop(sheetCtx);
                  GoRouter.maybeOf(context)?.go(targetRoute);
                },
                icon: const Icon(Icons.open_in_new_rounded, size: 16),
                label: Text(l10n.quickActionsLabel),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTypePill(String type) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        type.toUpperCase(),
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: Color(0xFF475569),
        ),
      ),
    );
  }

  Widget _buildStatusPill(BuildContext context, String status) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xFFDCFCE7),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        _localizedStatus(context, status),
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: Color(0xFF166534),
        ),
      ),
    );
  }
}

class _KpiCardData {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String label;
  final String value;
  final String hint;
  final Color hintColor;
  final bool isLink;
  final bool boldHint;
  final bool showCurrency;
  final String? route;

  const _KpiCardData({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.hint,
    required this.hintColor,
    this.isLink = false,
    this.boldHint = false,
    this.showCurrency = true,
    this.route,
  });
}
