class BankAccount {
  final int id;
  final int companyId;
  final String code;
  final String name;
  final String? bankName;
  final String? accountNumber;
  final String iban;
  final String? swiftCode;
  final String currency;
  final double currentBalance;
  final int glAccountId;
  final String accountKind;
  final bool isActive;

  const BankAccount({
    required this.id,
    this.companyId = 1,
    required this.code,
    required this.name,
    this.bankName,
    this.accountNumber,
    required this.iban,
    this.swiftCode,
    this.currency = 'AED',
    required this.currentBalance,
    required this.glAccountId,
    this.accountKind = 'BANK',
    this.isActive = true,
  });

  String get displayName => '$name ($currency)';

  factory BankAccount.fromJson(Map<String, dynamic> json) {
    return BankAccount(
      id: (json['id'] as num?)?.toInt() ?? 0,
      companyId: (json['companyId'] as num?)?.toInt() ?? 1,
      code: json['code']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      bankName: json['bankName']?.toString(),
      accountNumber: json['accountNumber']?.toString(),
      iban: json['iban']?.toString() ?? '',
      swiftCode: json['swiftCode']?.toString(),
      currency: json['currencyCode']?.toString() ??
          (json['currency']?.toString() ?? 'AED'),
      currentBalance: (json['currentBalance'] as num?)?.toDouble() ?? 0.0,
      glAccountId: (json['glAccountId'] as num?)?.toInt() ?? 0,
      accountKind: json['accountKind']?.toString() ?? 'BANK',
      isActive: json['isActive'] != false && json['isActive'] != 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'companyId': companyId,
        'code': code,
        'name': name,
        if (bankName != null) 'bankName': bankName,
        if (accountNumber != null) 'accountNumber': accountNumber,
        'iban': iban,
        if (swiftCode != null) 'swiftCode': swiftCode,
        'currencyCode': currency,
        'currentBalance': currentBalance,
        'glAccountId': glAccountId,
        'accountKind': accountKind,
        'isActive': isActive,
      };
}

class BankStatementLine {
  final String id;
  final int? apiId;
  final String date;
  final String description;
  final String reference;
  final double amount;
  bool isChecked;
  String? matchRef;
  bool isSuggested;
  bool requiresCreateEntry;
  String matchStatus; // 'UNMATCHED', 'SUGGESTED', 'MATCHED', 'IGNORED'

  BankStatementLine({
    required this.id,
    this.apiId,
    required this.date,
    required this.description,
    this.reference = '',
    required this.amount,
    this.isChecked = false,
    this.matchRef,
    this.isSuggested = false,
    this.requiresCreateEntry = false,
    String? matchStatus,
  }) : matchStatus = matchStatus ??
            (isChecked ? 'MATCHED' : (isSuggested ? 'SUGGESTED' : 'UNMATCHED'));

  factory BankStatementLine.fromJson(Map<String, dynamic> json) {
    final rawStatus = json['matchStatus'] as String?;
    final isCheckedVal =
        rawStatus != null ? rawStatus == 'MATCHED' : (json['isChecked'] as bool? ?? false);
    final isSuggestedVal =
        rawStatus != null ? rawStatus == 'SUGGESTED' : (json['isSuggested'] as bool? ?? false);

    return BankStatementLine(
      id: json['id']?.toString() ?? '',
      apiId: (json['id'] as num?)?.toInt(),
      date: json['txnDate'] as String? ?? (json['date'] as String? ?? ''),
      description: json['description'] as String? ?? '',
      reference: json['reference'] as String? ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      isChecked: isCheckedVal,
      matchRef: json['matchRef'] as String? ??
          (json['matchedJournalLineId'] != null
              ? '#${json['matchedJournalLineId']}'
              : null),
      isSuggested: isSuggestedVal,
      requiresCreateEntry: json['requiresCreateEntry'] as bool? ?? false,
      matchStatus: rawStatus,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'txnDate': date,
        'description': description,
        'reference': reference,
        'amount': amount,
        'isChecked': isChecked,
        'matchRef': matchRef,
        'isSuggested': isSuggested,
        'requiresCreateEntry': requiresCreateEntry,
        'matchStatus': matchStatus,
      };
}

class BookTransaction {
  final String id;
  final int? journalLineId;
  final String date;
  final String reference;
  final String description;
  final double debit;
  final double credit;
  final double amount;
  bool isChecked;
  bool isCleared;
  String? matchedStatementLineId;

  BookTransaction({
    required this.id,
    this.journalLineId,
    required this.date,
    required this.reference,
    this.description = '',
    double? debit,
    double? credit,
    required this.amount,
    this.isChecked = false,
    this.isCleared = false,
    this.matchedStatementLineId,
  })  : debit = debit ?? (amount > 0 ? amount : 0.0),
        credit = credit ?? (amount < 0 ? amount.abs() : 0.0);

  factory BookTransaction.fromJson(Map<String, dynamic> json) {
    final debitVal = (json['debit'] as num?)?.toDouble() ?? 0.0;
    final creditVal = (json['credit'] as num?)?.toDouble() ?? 0.0;
    final net = (json['netAmount'] as num?)?.toDouble() ??
        (json['amount'] as num?)?.toDouble() ??
        (debitVal - creditVal);
    final reconciled =
        json['isReconciled'] as bool? ?? (json['isChecked'] as bool? ?? false);

    return BookTransaction(
      id: (json['journalLineId'] ?? json['id'])?.toString() ?? '',
      journalLineId: (json['journalLineId'] as num?)?.toInt(),
      date: json['entryDate'] as String? ?? (json['date'] as String? ?? ''),
      reference: json['entryNo'] as String? ??
          (json['reference'] as String? ?? ''),
      description: json['description'] as String? ??
          (json['reference'] as String? ?? ''),
      debit: debitVal,
      credit: creditVal,
      amount: net,
      isChecked: reconciled,
      isCleared: reconciled || (json['isCleared'] as bool? ?? false),
      matchedStatementLineId: json['matchedStatementLineId']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'journalLineId': journalLineId,
        'entryDate': date,
        'entryNo': reference,
        'description': description,
        'debit': debit,
        'credit': credit,
        'netAmount': amount,
        'isReconciled': isChecked,
        'isCleared': isCleared,
        'matchedStatementLineId': matchedStatementLineId,
      };
}

class BankReconciliationSession {
  final int? reconciliationId;
  final int bankAccountId;
  final String bankAccountName;
  final String statementDate;
  double statementEndingBalance;
  double baseClearedBalance;
  final double? apiBookBalance;
  final double? apiDifference;
  final int? apiMatchedCount;
  final int? apiUnmatchedStmtCount;
  final int? apiUnmatchedBookCount;
  final String status; // 'IN_PROGRESS', 'COMPLETED'
  List<BankStatementLine> statementLines;
  List<BookTransaction> bookTransactions;
  bool isFinished;

  BankReconciliationSession({
    this.reconciliationId,
    required this.bankAccountId,
    required this.bankAccountName,
    required this.statementDate,
    required this.statementEndingBalance,
    required this.baseClearedBalance,
    this.apiBookBalance,
    this.apiDifference,
    this.apiMatchedCount,
    this.apiUnmatchedStmtCount,
    this.apiUnmatchedBookCount,
    String? status,
    required this.statementLines,
    required this.bookTransactions,
    this.isFinished = false,
  }) : status = status ?? (isFinished ? 'COMPLETED' : 'IN_PROGRESS');

  factory BankReconciliationSession.fromApiJson(Map<String, dynamic> json) {
    final stmtLines = (json['statementLines'] as List? ?? [])
        .whereType<Map>()
        .map((e) => BankStatementLine.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    final bookTxs = (json['bookTransactions'] as List? ?? [])
        .whereType<Map>()
        .map((e) => BookTransaction.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    final statusStr = json['status'] as String? ?? 'IN_PROGRESS';

    return BankReconciliationSession(
      reconciliationId: (json['id'] as num?)?.toInt(),
      bankAccountId: (json['bankAccountId'] as num?)?.toInt() ?? 1,
      bankAccountName: json['bankAccountName'] as String? ?? '',
      statementDate: json['statementDate'] as String? ?? '',
      statementEndingBalance:
          (json['statementBalance'] as num?)?.toDouble() ??
              (json['statementEndingBalance'] as num?)?.toDouble() ??
              0.0,
      baseClearedBalance:
          (json['baseClearedBalance'] as num?)?.toDouble() ?? 0.0,
      apiBookBalance: (json['bookBalance'] as num?)?.toDouble(),
      apiDifference: (json['difference'] as num?)?.toDouble(),
      apiMatchedCount: (json['matchedCount'] as num?)?.toInt(),
      apiUnmatchedStmtCount:
          (json['unmatchedStatementCount'] as num?)?.toInt(),
      apiUnmatchedBookCount: (json['unmatchedBookCount'] as num?)?.toInt(),
      status: statusStr,
      isFinished: statusStr == 'COMPLETED',
      statementLines: stmtLines,
      bookTransactions: bookTxs,
    );
  }

  /// Dynamic cleared book balance calculated from base cleared balance + checked book transactions
  double get clearedBookBalance {
    if (apiBookBalance != null) return apiBookBalance!;
    double sum = baseClearedBalance;
    for (final tx in bookTransactions) {
      if (tx.isChecked) {
        sum += tx.amount;
      }
    }
    return sum;
  }

  /// Difference = statementEndingBalance - clearedBookBalance
  double get difference {
    if (apiDifference != null) return (apiDifference! * 100).roundToDouble() / 100;
    final diff = statementEndingBalance - clearedBookBalance;
    return (diff * 100).roundToDouble() / 100;
  }

  int get matchedCount =>
      apiMatchedCount ??
      statementLines.where((l) => l.isChecked || l.matchStatus == 'MATCHED').length;

  int get unmatchedStatementCount =>
      apiUnmatchedStmtCount ??
      statementLines.where((l) => !l.isChecked && l.matchStatus != 'MATCHED').length;

  int get unmatchedBookCount =>
      apiUnmatchedBookCount ??
      bookTransactions.where((b) => !b.isChecked && !b.isCleared).length;

  /// Finish button is ONLY enabled when difference == 0.00
  bool get canFinishReconciliation =>
      difference.abs() < 0.001 && status != 'COMPLETED';
}
