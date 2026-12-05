class BillLine {
  final int? id;
  final int? lineNo;
  final int? itemId;
  final String description;
  final double quantity;
  final double unitPrice;
  final int? taxRateId;
  final double taxAmount;
  final double lineTotal;
  final int accountId;
  final int? warehouseId;
  final int? costCenterId;

  const BillLine({
    this.id,
    this.lineNo,
    this.itemId,
    required this.description,
    required this.quantity,
    required this.unitPrice,
    this.taxRateId,
    this.taxAmount = 0.0,
    this.lineTotal = 0.0,
    required this.accountId,
    this.warehouseId,
    this.costCenterId,
  });

  factory BillLine.fromJson(Map<String, dynamic> json) {
    return BillLine(
      id: (json['id'] as num?)?.toInt(),
      lineNo: (json['lineNo'] as num?)?.toInt(),
      itemId: (json['itemId'] as num?)?.toInt(),
      description: json['description']?.toString() ?? '',
      quantity: (json['quantity'] as num?)?.toDouble() ?? 0.0,
      unitPrice: (json['unitPrice'] as num?)?.toDouble() ?? 0.0,
      taxRateId: (json['taxRateId'] as num?)?.toInt(),
      taxAmount: (json['taxAmount'] as num?)?.toDouble() ?? 0.0,
      lineTotal: (json['lineTotal'] as num?)?.toDouble() ?? 0.0,
      accountId: (json['accountId'] as num?)?.toInt() ?? 0,
      warehouseId: (json['warehouseId'] as num?)?.toInt(),
      costCenterId: (json['costCenterId'] as num?)?.toInt(),
    );
  }
}

class Bill {
  final int id;
  final int companyId;
  final String billNo;
  final String? vendorInvoiceNo;
  final String docType; // 'BILL' | 'DEBIT_NOTE'
  final int vendorId;
  final String vendorName;
  final String vendorCode;
  final String billDate;
  final String dueDate;
  final String currencyCode;
  final double exchangeRate;
  final double subtotal;
  final double taxTotal;
  final double total;
  final double amountPaid;
  final double balanceDue;
  final String status; // 'DRAFT' | 'APPROVED' | 'PARTIAL' | 'PAID' | 'OVERDUE' | 'VOID'
  final String? notes;
  final int? journalEntryId;
  final List<BillLine> lines;

  const Bill({
    required this.id,
    this.companyId = 1,
    required this.billNo,
    this.vendorInvoiceNo,
    this.docType = 'BILL',
    required this.vendorId,
    required this.vendorName,
    this.vendorCode = '',
    required this.billDate,
    required this.dueDate,
    this.currencyCode = 'AED',
    this.exchangeRate = 1.0,
    this.subtotal = 0.0,
    this.taxTotal = 0.0,
    required this.total,
    this.amountPaid = 0.0,
    required this.balanceDue,
    required this.status,
    this.notes,
    this.journalEntryId,
    this.lines = const [],
  });

  bool isOverdue([String? todayIso]) {
    if (status == 'PAID' || status == 'VOID') return false;
    final today = todayIso ?? DateTime.now().toIso8601String().substring(0, 10);
    return dueDate.isNotEmpty && dueDate.compareTo(today) < 0 && balanceDue > 0;
  }

  factory Bill.fromJson(Map<String, dynamic> json) {
    final rawLines = json['lines'] as List? ?? const [];
    return Bill(
      id: (json['id'] as num?)?.toInt() ?? 0,
      companyId: (json['companyId'] as num?)?.toInt() ?? 1,
      billNo: json['billNo']?.toString() ?? '',
      vendorInvoiceNo: json['vendorInvoiceNo']?.toString(),
      docType: json['docType']?.toString() ?? 'BILL',
      vendorId: (json['vendorId'] as num?)?.toInt() ?? 0,
      vendorName: json['vendorName']?.toString() ?? '',
      vendorCode: json['vendorCode']?.toString() ?? '',
      billDate: json['billDate']?.toString() ?? '',
      dueDate: json['dueDate']?.toString() ?? '',
      currencyCode: json['currencyCode']?.toString() ?? 'AED',
      exchangeRate: (json['exchangeRate'] as num?)?.toDouble() ?? 1.0,
      subtotal: (json['subtotal'] as num?)?.toDouble() ?? 0.0,
      taxTotal: (json['taxTotal'] as num?)?.toDouble() ?? 0.0,
      total: (json['total'] as num?)?.toDouble() ?? 0.0,
      amountPaid: (json['amountPaid'] as num?)?.toDouble() ?? 0.0,
      balanceDue: (json['balanceDue'] as num?)?.toDouble() ?? 0.0,
      status: json['status']?.toString() ?? 'DRAFT',
      notes: json['notes']?.toString(),
      journalEntryId: (json['journalEntryId'] as num?)?.toInt(),
      lines: rawLines
          .map((e) => BillLine.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class BillLineRequest {
  final int? lineNo;
  final int? itemId;
  final String description;
  final double quantity;
  final double unitPrice;
  final int? taxRateId;
  final int accountId;
  final int? warehouseId;
  final int? costCenterId;

  const BillLineRequest({
    this.lineNo,
    this.itemId,
    required this.description,
    required this.quantity,
    required this.unitPrice,
    this.taxRateId,
    required this.accountId,
    this.warehouseId,
    this.costCenterId,
  });

  Map<String, dynamic> toJson() => {
        if (lineNo != null) 'lineNo': lineNo,
        if (itemId != null) 'itemId': itemId,
        if (warehouseId != null) 'warehouseId': warehouseId,
        'description': description.trim(),
        'quantity': quantity,
        'unitPrice': unitPrice,
        if (taxRateId != null) 'taxRateId': taxRateId,
        'accountId': accountId,
        if (costCenterId != null) 'costCenterId': costCenterId,
      };
}

class BillRequest {
  final String docType;
  final String? vendorInvoiceNo;
  final int vendorId;
  final String billDate;
  final String? dueDate;
  final String? currencyCode;
  final double? exchangeRate;
  final String? notes;
  final List<BillLineRequest> lines;

  const BillRequest({
    this.docType = 'BILL',
    this.vendorInvoiceNo,
    required this.vendorId,
    required this.billDate,
    this.dueDate,
    this.currencyCode,
    this.exchangeRate,
    this.notes,
    required this.lines,
  });

  Map<String, dynamic> toJson() => {
        'docType': docType,
        if (vendorInvoiceNo != null && vendorInvoiceNo!.trim().isNotEmpty)
          'vendorInvoiceNo': vendorInvoiceNo!.trim(),
        'vendorId': vendorId,
        'billDate': billDate,
        if (dueDate != null && dueDate!.isNotEmpty) 'dueDate': dueDate,
        if (currencyCode != null && currencyCode!.isNotEmpty)
          'currencyCode': currencyCode,
        if (exchangeRate != null) 'exchangeRate': exchangeRate,
        if (notes != null && notes!.trim().isNotEmpty) 'notes': notes!.trim(),
        'lines': lines.map((l) => l.toJson()).toList(),
      };
}

class BillQuery {
  final int? page;
  final int? size;
  final int? vendorId;
  final String? status;
  final String? from;
  final String? to;
  final String? q;

  const BillQuery({
    this.page,
    this.size,
    this.vendorId,
    this.status,
    this.from,
    this.to,
    this.q,
  });

  Map<String, dynamic> toQueryParameters() => {
        if (page != null) 'page': page,
        if (size != null) 'size': size,
        if (vendorId != null) 'vendorId': vendorId,
        if (status != null && status!.isNotEmpty) 'status': status,
        if (from != null && from!.isNotEmpty) 'from': from,
        if (to != null && to!.isNotEmpty) 'to': to,
        if (q != null && q!.trim().isNotEmpty) 'q': q!.trim(),
      };
}

class BillSummaryStats {
  final int draftCount;
  final double unpaidTotal;
  final double overdueTotal;
  final double paidThisMonthTotal;

  const BillSummaryStats({
    this.draftCount = 0,
    this.unpaidTotal = 0.0,
    this.overdueTotal = 0.0,
    this.paidThisMonthTotal = 0.0,
  });

  factory BillSummaryStats.fromBills(List<Bill> bills) {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final currentMonth = today.substring(0, 7);

    int drafts = 0;
    double unpaid = 0.0;
    double overdue = 0.0;
    double paidMonth = 0.0;

    for (final b in bills) {
      if (b.status == 'DRAFT') {
        drafts++;
      }
      if (b.status != 'VOID' && b.status != 'PAID') {
        unpaid += b.balanceDue;
      }
      if (b.status == 'OVERDUE' || b.isOverdue(today)) {
        overdue += b.balanceDue;
      }
      if (b.billDate.startsWith(currentMonth)) {
        paidMonth += b.amountPaid;
      }
    }

    return BillSummaryStats(
      draftCount: drafts,
      unpaidTotal: unpaid,
      overdueTotal: overdue,
      paidThisMonthTotal: paidMonth,
    );
  }
}
