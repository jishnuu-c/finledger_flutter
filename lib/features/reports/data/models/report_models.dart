class ReportTypeConfig {
  final String code;
  final String title;
  final String category;
  final String description;

  const ReportTypeConfig({
    required this.code,
    required this.title,
    required this.category,
    required this.description,
  });
}

class ReportFilterOption {
  final int id;
  final String label;

  const ReportFilterOption({required this.id, required this.label});
}

class ReportColumnDef {
  final String label;
  final int flex;
  final bool isNumeric;
  final bool isBold;

  const ReportColumnDef({
    required this.label,
    this.flex = 2,
    this.isNumeric = false,
    this.isBold = false,
  });
}

class ReportRow {
  final int? accountId;
  final String? accountCode;
  final String accountName;
  final double currentAmount;
  final double? comparativeAmount;
  final double? changePercentage;
  final bool isSectionHeader;
  final bool isTotal;
  final bool isMajor;
  final bool isHighlight;
  final bool hideCurrentAmount;
  final bool showDashForComparative;
  final int indentLevel;
  final List<String>? cells;

  const ReportRow({
    this.accountId,
    this.accountCode,
    required this.accountName,
    required this.currentAmount,
    this.comparativeAmount,
    this.changePercentage,
    this.isSectionHeader = false,
    this.isTotal = false,
    this.isMajor = false,
    this.isHighlight = false,
    this.hideCurrentAmount = false,
    this.showDashForComparative = false,
    this.indentLevel = 0,
    this.cells,
  });

  bool get isDrillable => accountId != null;
}

class ReportSection {
  final String title;
  final List<ReportRow> rows;

  const ReportSection({
    required this.title,
    required this.rows,
  });
}

class FinancialReportData {
  final String reportCode;
  final String companyName;
  final String reportTitle;
  final String periodDescription;
  final String? boxColumnHeader;
  final String accountColumnHeader;
  final String currentColumnHeader;
  final String comparativeColumnHeader;
  final bool showComparative;
  final bool? isBalanced;
  final String? statusBannerText;
  final List<ReportColumnDef>? customColumns;
  final List<ReportSection> sections;

  const FinancialReportData({
    required this.reportCode,
    this.companyName = 'BSB Trading LLC',
    required this.reportTitle,
    required this.periodDescription,
    this.boxColumnHeader,
    this.accountColumnHeader = 'Account',
    this.currentColumnHeader = 'Current Period',
    this.comparativeColumnHeader = 'Comparative Period',
    this.showComparative = false,
    this.isBalanced,
    this.statusBannerText,
    this.customColumns,
    required this.sections,
  });
}

class GlTransaction {
  final String date;
  final String entryNo;
  final String reference;
  final String narration;
  final double debit;
  final double credit;
  final double runningBalance;

  const GlTransaction({
    required this.date,
    required this.entryNo,
    required this.reference,
    required this.narration,
    required this.debit,
    required this.credit,
    required this.runningBalance,
  });
}
