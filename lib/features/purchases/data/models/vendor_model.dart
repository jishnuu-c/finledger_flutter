class Vendor {
  final int id;
  final int companyId;
  final String code;
  final String name;
  final String? trn;
  final String? email;
  final String? phone;
  final String? address;
  final String currencyCode;
  final int paymentTermsDays;
  final String? bankIban;
  final int apAccountId;
  final bool isActive;

  const Vendor({
    required this.id,
    this.companyId = 1,
    required this.code,
    required this.name,
    this.trn,
    this.email,
    this.phone,
    this.address,
    this.currencyCode = 'AED',
    this.paymentTermsDays = 30,
    this.bankIban,
    this.apAccountId = 0,
    this.isActive = true,
  });

  factory Vendor.fromJson(Map<String, dynamic> json) {
    return Vendor(
      id: (json['id'] as num?)?.toInt() ?? 0,
      companyId: (json['companyId'] as num?)?.toInt() ?? 1,
      code: json['code']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      trn: json['trn']?.toString(),
      email: json['email']?.toString(),
      phone: json['phone']?.toString(),
      address: json['address']?.toString(),
      currencyCode: json['currencyCode']?.toString() ?? 'AED',
      paymentTermsDays: (json['paymentTermsDays'] as num?)?.toInt() ?? 30,
      bankIban: json['bankIban']?.toString(),
      apAccountId: (json['apAccountId'] as num?)?.toInt() ?? 0,
      isActive: json['isActive'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'companyId': companyId,
        'code': code,
        'name': name,
        'trn': trn,
        'email': email,
        'phone': phone,
        'address': address,
        'currencyCode': currencyCode,
        'paymentTermsDays': paymentTermsDays,
        'bankIban': bankIban,
        'apAccountId': apAccountId,
        'isActive': isActive,
      };
}

class VendorRequest {
  final String code;
  final String name;
  final String? trn;
  final String? email;
  final String? phone;
  final String? address;
  final String currencyCode;
  final int paymentTermsDays;
  final String? bankIban;
  final int apAccountId;
  final bool isActive;

  const VendorRequest({
    required this.code,
    required this.name,
    this.trn,
    this.email,
    this.phone,
    this.address,
    required this.currencyCode,
    required this.paymentTermsDays,
    this.bankIban,
    required this.apAccountId,
    this.isActive = true,
  });

  Map<String, dynamic> toJson() => {
        'code': code.trim().toUpperCase(),
        'name': name.trim(),
        if (trn != null && trn!.trim().isNotEmpty) 'trn': trn!.trim(),
        if (email != null && email!.trim().isNotEmpty) 'email': email!.trim(),
        if (phone != null && phone!.trim().isNotEmpty) 'phone': phone!.trim(),
        if (address != null && address!.trim().isNotEmpty)
          'address': address!.trim(),
        'currencyCode': currencyCode,
        'paymentTermsDays': paymentTermsDays,
        if (bankIban != null && bankIban!.trim().isNotEmpty)
          'bankIban': bankIban!.trim(),
        'apAccountId': apAccountId,
        'isActive': isActive,
      };
}

class VendorQuery {
  final int? page;
  final int? size;
  final String? search;
  final bool? isActive;

  const VendorQuery({
    this.page,
    this.size,
    this.search,
    this.isActive,
  });

  Map<String, dynamic> toQueryParameters() => {
        if (page != null) 'page': page,
        if (size != null) 'size': size,
        if (search != null && search!.trim().isNotEmpty)
          'search': search!.trim(),
        if (isActive != null) 'isActive': isActive,
      };
}

class OpenBill {
  final int id;
  final String billNo;
  final String? vendorInvoiceNo;
  final String billDate;
  final String dueDate;
  final double total;
  final double amountPaid;
  final double balanceDue;

  const OpenBill({
    required this.id,
    required this.billNo,
    this.vendorInvoiceNo,
    required this.billDate,
    required this.dueDate,
    required this.total,
    required this.amountPaid,
    required this.balanceDue,
  });

  factory OpenBill.fromJson(Map<String, dynamic> json) {
    return OpenBill(
      id: (json['id'] as num?)?.toInt() ?? 0,
      billNo: json['billNo']?.toString() ?? '',
      vendorInvoiceNo: json['vendorInvoiceNo']?.toString(),
      billDate: json['billDate']?.toString() ?? '',
      dueDate: json['dueDate']?.toString() ?? '',
      total: (json['total'] as num?)?.toDouble() ?? 0.0,
      amountPaid: (json['amountPaid'] as num?)?.toDouble() ?? 0.0,
      balanceDue: (json['balanceDue'] as num?)?.toDouble() ?? 0.0,
    );
  }
}
