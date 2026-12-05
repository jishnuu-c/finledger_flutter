class PaymentAllocation {
  final int? id;
  final int billId;
  final String? billNo;
  final double amount;

  const PaymentAllocation({
    this.id,
    required this.billId,
    this.billNo,
    required this.amount,
  });

  factory PaymentAllocation.fromJson(Map<String, dynamic> json) {
    return PaymentAllocation(
      id: (json['id'] as num?)?.toInt(),
      billId: (json['billId'] as num?)?.toInt() ?? 0,
      billNo: json['billNo']?.toString(),
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class VendorPayment {
  final int id;
  final int companyId;
  final String paymentNo;
  final int vendorId;
  final String vendorName;
  final String vendorCode;
  final String paymentDate;
  final int bankAccountId;
  final String bankAccountName;
  final String paymentMethod; // 'BANK_TRANSFER' | 'CHEQUE' | 'CASH' | 'CARD'
  final String? reference;
  final String currencyCode;
  final double amount;
  final double unappliedAmount;
  final String status; // 'DRAFT' | 'POSTED' | 'VOID'
  final int? journalEntryId;
  final List<PaymentAllocation> allocations;

  const VendorPayment({
    required this.id,
    this.companyId = 1,
    required this.paymentNo,
    required this.vendorId,
    required this.vendorName,
    this.vendorCode = '',
    required this.paymentDate,
    required this.bankAccountId,
    required this.bankAccountName,
    required this.paymentMethod,
    this.reference,
    this.currencyCode = 'AED',
    required this.amount,
    this.unappliedAmount = 0.0,
    required this.status,
    this.journalEntryId,
    this.allocations = const [],
  });

  factory VendorPayment.fromJson(Map<String, dynamic> json) {
    final rawAllocs = json['allocations'] as List? ?? const [];
    return VendorPayment(
      id: (json['id'] as num?)?.toInt() ?? 0,
      companyId: (json['companyId'] as num?)?.toInt() ?? 1,
      paymentNo: json['paymentNo']?.toString() ?? '',
      vendorId: (json['vendorId'] as num?)?.toInt() ?? 0,
      vendorName: json['vendorName']?.toString() ?? '',
      vendorCode: json['vendorCode']?.toString() ?? '',
      paymentDate: json['paymentDate']?.toString() ?? '',
      bankAccountId: (json['bankAccountId'] as num?)?.toInt() ?? 0,
      bankAccountName: json['bankAccountName']?.toString() ?? '',
      paymentMethod: json['paymentMethod']?.toString() ?? 'BANK_TRANSFER',
      reference: json['reference']?.toString(),
      currencyCode: json['currencyCode']?.toString() ?? 'AED',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      unappliedAmount: (json['unappliedAmount'] as num?)?.toDouble() ?? 0.0,
      status: json['status']?.toString() ?? 'POSTED',
      journalEntryId: (json['journalEntryId'] as num?)?.toInt(),
      allocations: rawAllocs
          .map((e) => PaymentAllocation.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class PaymentAllocationRequest {
  final int billId;
  final double amount;

  const PaymentAllocationRequest({
    required this.billId,
    required this.amount,
  });

  Map<String, dynamic> toJson() => {
        'billId': billId,
        'amount': amount,
      };
}

class PaymentRequest {
  final int vendorId;
  final String paymentDate;
  final int bankAccountId;
  final String paymentMethod;
  final String? reference;
  final String? currencyCode;
  final double amount;
  final List<PaymentAllocationRequest> allocations;

  const PaymentRequest({
    required this.vendorId,
    required this.paymentDate,
    required this.bankAccountId,
    required this.paymentMethod,
    this.reference,
    this.currencyCode,
    required this.amount,
    required this.allocations,
  });

  Map<String, dynamic> toJson() => {
        'vendorId': vendorId,
        'paymentDate': paymentDate,
        'bankAccountId': bankAccountId,
        'paymentMethod': paymentMethod,
        if (reference != null && reference!.trim().isNotEmpty)
          'reference': reference!.trim(),
        if (currencyCode != null && currencyCode!.isNotEmpty)
          'currencyCode': currencyCode,
        'amount': amount,
        'allocations': allocations.map((a) => a.toJson()).toList(),
      };
}

class PaymentQuery {
  final int? page;
  final int? size;
  final int? vendorId;

  const PaymentQuery({
    this.page,
    this.size,
    this.vendorId,
  });

  Map<String, dynamic> toQueryParameters() => {
        if (page != null) 'page': page,
        if (size != null) 'size': size,
        if (vendorId != null) 'vendorId': vendorId,
      };
}
