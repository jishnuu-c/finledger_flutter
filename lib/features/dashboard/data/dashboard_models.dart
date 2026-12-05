class FinancialKpis {
  final double revenueYtd;
  final double expensesYtd;
  final double receivables;
  final double cashAndBank;
  final double accountsPayable;

  const FinancialKpis({
    required this.revenueYtd,
    required this.expensesYtd,
    required this.receivables,
    required this.cashAndBank,
    required this.accountsPayable,
  });

  factory FinancialKpis.fromJson(Map<String, dynamic> json) {
    return FinancialKpis(
      revenueYtd: (json['totalRevenueYtd'] as num?)?.toDouble() ?? 0.0,
      expensesYtd: (json['totalExpensesYtd'] as num?)?.toDouble() ?? 0.0,
      receivables: (json['accountsReceivable'] as num?)?.toDouble() ?? 0.0,
      cashAndBank: (json['cashAndBank'] as num?)?.toDouble() ?? 0.0,
      accountsPayable: (json['accountsPayable'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class OperationalKpis {
  final double openPipelineValue;
  final int openPipelineCount;
  final double totalInventoryValue;
  final int lowStockItemCount;
  final int expensesAwaitingApprovalCount;
  final double expensesAwaitingApprovalAmount;
  final int overdueActivitiesCount;

  const OperationalKpis({
    required this.openPipelineValue,
    required this.openPipelineCount,
    required this.totalInventoryValue,
    required this.lowStockItemCount,
    required this.expensesAwaitingApprovalCount,
    required this.expensesAwaitingApprovalAmount,
    required this.overdueActivitiesCount,
  });

  factory OperationalKpis.fromJson(Map<String, dynamic> json) {
    return OperationalKpis(
      openPipelineValue:
          (json['openPipelineValue'] as num?)?.toDouble() ?? 0.0,
      openPipelineCount: (json['openPipelineCount'] as num?)?.toInt() ?? 0,
      totalInventoryValue:
          (json['totalInventoryValue'] as num?)?.toDouble() ?? 0.0,
      lowStockItemCount: (json['lowStockItemCount'] as num?)?.toInt() ?? 0,
      expensesAwaitingApprovalCount:
          (json['expensesAwaitingApprovalCount'] as num?)?.toInt() ?? 0,
      expensesAwaitingApprovalAmount:
          (json['expensesAwaitingApprovalAmount'] as num?)?.toDouble() ?? 0.0,
      overdueActivitiesCount:
          (json['overdueActivitiesCount'] as num?)?.toInt() ?? 0,
    );
  }
}

class MonthlyComparison {
  final String month;
  final double revenue;
  final double expenses;

  const MonthlyComparison({
    required this.month,
    required this.revenue,
    required this.expenses,
  });

  factory MonthlyComparison.fromJson(Map<String, dynamic> json) {
    return MonthlyComparison(
      month: json['month']?.toString() ?? '',
      revenue: (json['revenue'] as num?)?.toDouble() ?? 0.0,
      expenses: (json['expenses'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class ReceivablesAgeingData {
  final double current;
  final double days1To30;
  final double days31To60;
  final double days61To90;
  final double over90;
  final double total;

  const ReceivablesAgeingData({
    required this.current,
    required this.days1To30,
    required this.days31To60,
    required this.days61To90,
    required this.over90,
    required this.total,
  });

  factory ReceivablesAgeingData.fromJson(Map<String, dynamic> json) {
    final current = (json['current'] as num?)?.toDouble() ?? 0.0;
    final days1To30 = (json['days1To30'] as num?)?.toDouble() ?? 0.0;
    final days31To60 = (json['days31To60'] as num?)?.toDouble() ?? 0.0;
    final days61To90 = (json['days61To90'] as num?)?.toDouble() ?? 0.0;
    final over90 = (json['over90'] as num?)?.toDouble() ?? 0.0;
    final total = (json['total'] as num?)?.toDouble() ??
        (current + days1To30 + days31To60 + days61To90 + over90);
    return ReceivablesAgeingData(
      current: current,
      days1To30: days1To30,
      days31To60: days31To60,
      days61To90: days61To90,
      over90: over90,
      total: total,
    );
  }
}

class RecentTransactionItem {
  final int id;
  final String date;
  final String type;
  final String reference;
  final String description;
  final double amount;
  final String status;

  const RecentTransactionItem({
    required this.id,
    required this.date,
    required this.type,
    required this.reference,
    required this.description,
    required this.amount,
    required this.status,
  });

  factory RecentTransactionItem.fromJson(Map<String, dynamic> json) {
    return RecentTransactionItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      date: json['date']?.toString() ?? '',
      type: json['type']?.toString() ?? '',
      reference: json['reference']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      status: json['status']?.toString() ?? 'POSTED',
    );
  }
}

class DashboardSummary {
  final FinancialKpis financial;
  final OperationalKpis operational;
  final List<MonthlyComparison> monthlyRevenueExpenses;
  final ReceivablesAgeingData receivablesAgeing;
  final List<RecentTransactionItem> recentTransactions;

  const DashboardSummary({
    required this.financial,
    required this.operational,
    required this.monthlyRevenueExpenses,
    required this.receivablesAgeing,
    required this.recentTransactions,
  });

  factory DashboardSummary.fromJson(Map<String, dynamic> json) {
    final ageingJson = json['receivablesAgeing'] is Map
        ? Map<String, dynamic>.from(json['receivablesAgeing'] as Map)
        : <String, dynamic>{};

    final rawMonthly = json['monthlyRevenueExpenses'] as List? ?? const [];
    final rawRecent = json['recentTransactions'] as List? ?? const [];

    return DashboardSummary(
      financial: FinancialKpis.fromJson(json),
      operational: OperationalKpis.fromJson(json),
      monthlyRevenueExpenses: rawMonthly
          .whereType<Map>()
          .map((e) => MonthlyComparison.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      receivablesAgeing: ReceivablesAgeingData.fromJson(ageingJson),
      recentTransactions: rawRecent
          .whereType<Map>()
          .map((e) => RecentTransactionItem.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}
