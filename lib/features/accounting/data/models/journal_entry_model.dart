class AccountingPage<T> {
  final List<T> content;
  final int page;
  final int size;
  final int totalElements;
  final int totalPages;

  const AccountingPage({
    required this.content,
    required this.page,
    required this.size,
    required this.totalElements,
    required this.totalPages,
  });

  factory AccountingPage.fromDynamic(
    dynamic raw,
    T Function(Map<String, dynamic> json) itemParser, {
    int defaultPageSize = 15,
  }) {
    if (raw is Map<String, dynamic>) {
      final list = raw['content'] as List? ?? const [];
      final parsed =
          list.whereType<Map<String, dynamic>>().map(itemParser).toList();
      return AccountingPage<T>(
        content: parsed,
        page: (raw['page'] as num?)?.toInt() ?? 0,
        size: (raw['size'] as num?)?.toInt() ?? defaultPageSize,
        totalElements: (raw['totalElements'] as num?)?.toInt() ?? parsed.length,
        totalPages:
            (raw['totalPages'] as num?)?.toInt() ?? (parsed.isEmpty ? 0 : 1),
      );
    }
    if (raw is List) {
      final parsed =
          raw.whereType<Map<String, dynamic>>().map(itemParser).toList();
      return AccountingPage<T>(
        content: parsed,
        page: 0,
        size: parsed.isEmpty ? defaultPageSize : parsed.length,
        totalElements: parsed.length,
        totalPages: parsed.isEmpty ? 0 : 1,
      );
    }
    return AccountingPage<T>(
      content: const [],
      page: 0,
      size: defaultPageSize,
      totalElements: 0,
      totalPages: 0,
    );
  }
}

class CostCenter {
  final int id;
  final int companyId;
  final String code;
  final String name;
  final int? parentId;
  final bool isActive;

  const CostCenter({
    required this.id,
    this.companyId = 1,
    required this.code,
    required this.name,
    this.parentId,
    this.isActive = true,
  });

  String get displayLabel => '$code - $name';

  factory CostCenter.fromJson(Map<String, dynamic> json) {
    return CostCenter(
      id: (json['id'] as num?)?.toInt() ?? 0,
      companyId: (json['companyId'] as num?)?.toInt() ?? 1,
      code: json['code']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      parentId: (json['parentId'] as num?)?.toInt(),
      isActive: json['isActive'] as bool? ?? true,
    );
  }
}

class GeneralLedgerLine {
  final String date;
  final String entryNo;
  final String? reference;
  final String? description;
  final double debit;
  final double credit;
  final double runningBalance;

  const GeneralLedgerLine({
    required this.date,
    required this.entryNo,
    this.reference,
    this.description,
    required this.debit,
    required this.credit,
    required this.runningBalance,
  });

  factory GeneralLedgerLine.fromJson(Map<String, dynamic> json) {
    return GeneralLedgerLine(
      date: json['date']?.toString() ?? '',
      entryNo: json['entryNo']?.toString() ?? '',
      reference: json['reference']?.toString(),
      description: json['description']?.toString(),
      debit: (json['debit'] as num?)?.toDouble() ?? 0.0,
      credit: (json['credit'] as num?)?.toDouble() ?? 0.0,
      runningBalance: (json['runningBalance'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class GeneralLedgerReport {
  final int accountId;
  final String accountCode;
  final String accountName;
  final String accountType;
  final String normalBalance;
  final String fromDate;
  final String toDate;
  final double openingBalance;
  final double totalDebit;
  final double totalCredit;
  final double closingBalance;
  final List<GeneralLedgerLine> lines;

  const GeneralLedgerReport({
    required this.accountId,
    required this.accountCode,
    required this.accountName,
    required this.accountType,
    required this.normalBalance,
    required this.fromDate,
    required this.toDate,
    required this.openingBalance,
    required this.totalDebit,
    required this.totalCredit,
    required this.closingBalance,
    this.lines = const [],
  });

  factory GeneralLedgerReport.fromJson(Map<String, dynamic> json) {
    final rawLines = json['lines'] as List? ?? const [];
    return GeneralLedgerReport(
      accountId: (json['accountId'] as num?)?.toInt() ?? 0,
      accountCode: json['accountCode']?.toString() ?? '',
      accountName: json['accountName']?.toString() ?? '',
      accountType: json['accountType']?.toString() ?? '',
      normalBalance: json['normalBalance']?.toString() ?? 'DEBIT',
      fromDate: json['fromDate']?.toString() ?? '',
      toDate: json['toDate']?.toString() ?? '',
      openingBalance: (json['openingBalance'] as num?)?.toDouble() ?? 0.0,
      totalDebit: (json['totalDebit'] as num?)?.toDouble() ?? 0.0,
      totalCredit: (json['totalCredit'] as num?)?.toDouble() ?? 0.0,
      closingBalance: (json['closingBalance'] as num?)?.toDouble() ?? 0.0,
      lines: rawLines
          .whereType<Map<String, dynamic>>()
          .map(GeneralLedgerLine.fromJson)
          .toList(),
    );
  }
}

class JournalLine {
  final int? id;
  final int lineNo;
  final int accountId;
  final String accountCode;
  final String accountName;
  final int? costCenterId;
  final String costCenter;
  final String description;
  final double debit;
  final double credit;

  const JournalLine({
    this.id,
    required this.lineNo,
    required this.accountId,
    required this.accountCode,
    required this.accountName,
    this.costCenterId,
    this.costCenter = '',
    this.description = '',
    required this.debit,
    required this.credit,
  });

  factory JournalLine.fromJson(Map<String, dynamic> json) {
    return JournalLine(
      id: (json['id'] as num?)?.toInt(),
      lineNo: ((json['lineNo'] ?? json['line_no']) as num?)?.toInt() ?? 1,
      accountId:
          ((json['accountId'] ?? json['account_id']) as num?)?.toInt() ?? 0,
      accountCode:
          (json['accountCode'] ?? json['account_code'])?.toString() ?? '',
      accountName:
          (json['accountName'] ?? json['account_name'])?.toString() ?? '',
      costCenterId:
          ((json['costCenterId'] ?? json['cost_center_id']) as num?)?.toInt(),
      costCenter: (json['costCenterName'] ??
                  json['costCenterCode'] ??
                  json['costCenter'] ??
                  json['cost_center'])
              ?.toString() ??
          '',
      description: json['description']?.toString() ?? '',
      debit: (json['debit'] as num?)?.toDouble() ?? 0.0,
      credit: (json['credit'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() => {
        if (id != null) 'id': id,
        'lineNo': lineNo,
        'accountId': accountId,
        if (costCenterId != null) 'costCenterId': costCenterId,
        'description': description,
        'debit': debit,
        'credit': credit,
      };

  JournalLine copyWith({
    int? id,
    int? lineNo,
    int? accountId,
    String? accountCode,
    String? accountName,
    int? costCenterId,
    String? costCenter,
    String? description,
    double? debit,
    double? credit,
  }) {
    return JournalLine(
      id: id ?? this.id,
      lineNo: lineNo ?? this.lineNo,
      accountId: accountId ?? this.accountId,
      accountCode: accountCode ?? this.accountCode,
      accountName: accountName ?? this.accountName,
      costCenterId: costCenterId ?? this.costCenterId,
      costCenter: costCenter ?? this.costCenter,
      description: description ?? this.description,
      debit: debit ?? this.debit,
      credit: credit ?? this.credit,
    );
  }
}

class JournalLineRequest {
  final int accountId;
  final int? costCenterId;
  final String? description;
  final double debit;
  final double credit;

  const JournalLineRequest({
    required this.accountId,
    this.costCenterId,
    this.description,
    required this.debit,
    required this.credit,
  });

  Map<String, dynamic> toJson() => {
        'accountId': accountId,
        'costCenterId': costCenterId,
        if (description != null && description!.trim().isNotEmpty)
          'description': description!.trim(),
        'debit': debit,
        'credit': credit,
      };
}

class CreateJournalEntryRequest {
  final String entryDate;
  final String? reference;
  final String? narration;
  final String sourceType;
  final String currencyCode;
  final double exchangeRate;
  final List<JournalLineRequest> lines;
  final bool postImmediately;

  const CreateJournalEntryRequest({
    required this.entryDate,
    this.reference,
    this.narration,
    this.sourceType = 'MANUAL',
    this.currencyCode = 'AED',
    this.exchangeRate = 1.0,
    required this.lines,
    this.postImmediately = false,
  });

  Map<String, dynamic> toJson() => {
        'entryDate': entryDate,
        if (reference != null && reference!.trim().isNotEmpty)
          'reference': reference!.trim(),
        if (narration != null && narration!.trim().isNotEmpty)
          'narration': narration!.trim(),
        'sourceType': sourceType,
        'currencyCode': currencyCode,
        'exchangeRate': exchangeRate,
        'lines': lines.map((l) => l.toJson()).toList(),
        'postImmediately': postImmediately,
      };
}

class JournalEntry {
  final int id;
  final String entryNo;
  final String entryDate;
  final String reference;
  final String narration;
  final String sourceType;
  final String currencyCode;
  final double exchangeRate;
  final double totalDebit;
  final double totalCredit;
  final String status; // 'DRAFT', 'POSTED', 'VOID'
  final bool isReversed;
  final int? reversalOfId;
  final List<JournalLine> lines;

  const JournalEntry({
    required this.id,
    required this.entryNo,
    required this.entryDate,
    this.reference = '',
    this.narration = '',
    this.sourceType = 'MANUAL',
    this.currencyCode = 'AED',
    this.exchangeRate = 1.0,
    required this.totalDebit,
    required this.totalCredit,
    required this.status,
    this.isReversed = false,
    this.reversalOfId,
    this.lines = const [],
  });

  bool get isBalanced =>
      (totalDebit - totalCredit).abs() < 0.005 && totalDebit > 0;
  double get difference => (totalDebit - totalCredit).abs();

  factory JournalEntry.fromJson(Map<String, dynamic> json) {
    final rawLines = json['lines'] as List? ?? const [];
    final parsedLines = rawLines
        .whereType<Map<String, dynamic>>()
        .map(JournalLine.fromJson)
        .toList();

    final parsedDebit =
        ((json['totalDebit'] ?? json['total_debit']) as num?)?.toDouble();
    final parsedCredit =
        ((json['totalCredit'] ?? json['total_credit']) as num?)?.toDouble();

    final computedDebit = parsedDebit ??
        parsedLines.fold<double>(0.0, (sum, l) => sum + l.debit);
    final computedCredit = parsedCredit ??
        parsedLines.fold<double>(0.0, (sum, l) => sum + l.credit);

    return JournalEntry(
      id: (json['id'] as num?)?.toInt() ?? 0,
      entryNo: (json['entryNo'] ?? json['entry_no'])?.toString() ?? '',
      entryDate: (json['entryDate'] ?? json['entry_date'])?.toString() ?? '',
      reference: json['reference']?.toString() ?? '',
      narration: json['narration']?.toString() ?? '',
      sourceType:
          (json['sourceType'] ?? json['source_type'])?.toString() ?? 'MANUAL',
      currencyCode:
          (json['currencyCode'] ?? json['currency_code'])?.toString() ?? 'AED',
      exchangeRate:
          ((json['exchangeRate'] ?? json['exchange_rate']) as num?)
                  ?.toDouble() ??
              1.0,
      totalDebit: computedDebit,
      totalCredit: computedCredit,
      status: json['status']?.toString() ?? 'DRAFT',
      isReversed: json['isReversed'] as bool? ?? false,
      reversalOfId:
          ((json['reversalOfId'] ?? json['reversal_of_id']) as num?)?.toInt(),
      lines: parsedLines,
    );
  }
}

class BalancedLinesValidationResult {
  final bool minLines;
  final bool negativeAmounts;
  final bool invalidLineAmounts;
  final bool unbalanced;
  final double totalDebit;
  final double totalCredit;
  final double difference;

  const BalancedLinesValidationResult({
    this.minLines = false,
    this.negativeAmounts = false,
    this.invalidLineAmounts = false,
    this.unbalanced = false,
    required this.totalDebit,
    required this.totalCredit,
    required this.difference,
  });

  bool get isValid =>
      !minLines && !negativeAmounts && !invalidLineAmounts && !unbalanced;
}

/// Exact Dart port of Angular `balancedLinesValidator` (`balanced-lines.validator.ts`).
class BalancedLinesValidator {
  const BalancedLinesValidator._();

  static double _round2(double value) => (value * 100).roundToDouble() / 100;

  static BalancedLinesValidationResult validate(
    List<({double debit, double credit})> lines,
  ) {
    if (lines.length < 2) {
      final sumD =
          _round2(lines.fold<double>(0.0, (sum, l) => sum + l.debit));
      final sumC =
          _round2(lines.fold<double>(0.0, (sum, l) => sum + l.credit));
      return BalancedLinesValidationResult(
        minLines: true,
        totalDebit: sumD,
        totalCredit: sumC,
        difference: (sumD - sumC).abs(),
      );
    }

    double totalDebit = 0.0;
    double totalCredit = 0.0;
    bool hasInvalidLine = false;
    bool hasNegativeAmount = false;

    for (final line in lines) {
      if (line.debit < 0 || line.credit < 0) {
        hasNegativeAmount = true;
      }

      final hasDebit = line.debit > 0;
      final hasCredit = line.credit > 0;
      if ((hasDebit && hasCredit) || (!hasDebit && !hasCredit)) {
        hasInvalidLine = true;
      }

      totalDebit += line.debit;
      totalCredit += line.credit;
    }

    final roundedDebit = _round2(totalDebit);
    final roundedCredit = _round2(totalCredit);
    final diff = _round2((roundedDebit - roundedCredit).abs());

    if (hasNegativeAmount) {
      return BalancedLinesValidationResult(
        negativeAmounts: true,
        totalDebit: roundedDebit,
        totalCredit: roundedCredit,
        difference: diff,
      );
    }

    if (hasInvalidLine) {
      return BalancedLinesValidationResult(
        invalidLineAmounts: true,
        totalDebit: roundedDebit,
        totalCredit: roundedCredit,
        difference: diff,
      );
    }

    if (diff >= 0.005 || roundedDebit == 0) {
      return BalancedLinesValidationResult(
        unbalanced: true,
        totalDebit: roundedDebit,
        totalCredit: roundedCredit,
        difference: diff,
      );
    }

    return BalancedLinesValidationResult(
      totalDebit: roundedDebit,
      totalCredit: roundedCredit,
      difference: diff,
    );
  }
}
