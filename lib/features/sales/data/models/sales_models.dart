class SalesPage<T> {
  final List<T> content;
  final int page;
  final int size;
  final int totalElements;
  final int totalPages;

  const SalesPage({
    required this.content,
    required this.page,
    required this.size,
    required this.totalElements,
    required this.totalPages,
  });

  factory SalesPage.fromDynamic(
    dynamic raw,
    T Function(Map<String, dynamic> json) itemParser, {
    int defaultPageSize = 15,
  }) {
    if (raw is Map<String, dynamic>) {
      final list = raw['content'] as List? ?? const [];
      final parsed = list
          .whereType<Map<String, dynamic>>()
          .map(itemParser)
          .toList();
      return SalesPage<T>(
        content: parsed,
        page: (raw['page'] as num?)?.toInt() ?? 0,
        size: (raw['size'] as num?)?.toInt() ?? defaultPageSize,
        totalElements: (raw['totalElements'] as num?)?.toInt() ?? parsed.length,
        totalPages:
            (raw['totalPages'] as num?)?.toInt() ?? (parsed.isEmpty ? 0 : 1),
      );
    }
    if (raw is List) {
      final parsed = raw
          .whereType<Map<String, dynamic>>()
          .map(itemParser)
          .toList();
      return SalesPage<T>(
        content: parsed,
        page: 0,
        size: parsed.isEmpty ? defaultPageSize : parsed.length,
        totalElements: parsed.length,
        totalPages: parsed.isEmpty ? 0 : 1,
      );
    }
    return SalesPage<T>(
      content: const [],
      page: 0,
      size: defaultPageSize,
      totalElements: 0,
      totalPages: 0,
    );
  }
}

class SalesLineCalculationResult {
  final double grossAmount;
  final double discountAmount;
  final double netAmount;
  final double taxAmount;
  final double lineTotal;

  const SalesLineCalculationResult({
    required this.grossAmount,
    required this.discountAmount,
    required this.netAmount,
    required this.taxAmount,
    required this.lineTotal,
  });
}

class InvoiceCalculationSummary {
  final double subtotal;
  final double discountTotal;
  final double taxTotal;
  final double total;

  const InvoiceCalculationSummary({
    required this.subtotal,
    required this.discountTotal,
    required this.taxTotal,
    required this.total,
  });
}

/// Exact Dart port of Angular `LineTotalsCalculator` (`line-totals.calculator.ts`).
class SalesLineCalculator {
  const SalesLineCalculator._();

  static double _round2(double value) => (value * 100).roundToDouble() / 100;

  static SalesLineCalculationResult calculateLine({
    required double quantity,
    required double unitPrice,
    double discountPct = 0.0,
    double taxRatePct = 0.0,
  }) {
    final qty = quantity < 0 ? 0.0 : quantity;
    final price = unitPrice < 0 ? 0.0 : unitPrice;
    final discPct = discountPct.clamp(0.0, 100.0);
    final taxPct = taxRatePct < 0 ? 0.0 : taxRatePct;

    final gross = _round2(qty * price);
    final discount = _round2(gross * (discPct / 100));
    final net = _round2(gross - discount);
    final tax = _round2(net * (taxPct / 100));
    final total = _round2(net + tax);

    return SalesLineCalculationResult(
      grossAmount: gross,
      discountAmount: discount,
      netAmount: net,
      taxAmount: tax,
      lineTotal: total,
    );
  }

  static InvoiceCalculationSummary calculateInvoiceTotals(
    Iterable<
        ({
          double quantity,
          double unitPrice,
          double discountPct,
          double taxRatePct,
        })> lines,
  ) {
    double subtotal = 0.0;
    double discountTotal = 0.0;
    double taxTotal = 0.0;
    double total = 0.0;

    for (final l in lines) {
      final res = calculateLine(
        quantity: l.quantity,
        unitPrice: l.unitPrice,
        discountPct: l.discountPct,
        taxRatePct: l.taxRatePct,
      );
      subtotal += res.netAmount;
      discountTotal += res.discountAmount;
      taxTotal += res.taxAmount;
      total += res.lineTotal;
    }

    return InvoiceCalculationSummary(
      subtotal: _round2(subtotal),
      discountTotal: _round2(discountTotal),
      taxTotal: _round2(taxTotal),
      total: _round2(total),
    );
  }
}

class SalesAccountOption {
  final int id;
  final String code;
  final String name;
  final String accountType; // ASSET, LIABILITY, EQUITY, INCOME, EXPENSE
  final String? subType;
  final bool isGroup;
  final bool isActive;

  const SalesAccountOption({
    required this.id,
    required this.code,
    required this.name,
    required this.accountType,
    this.subType,
    this.isGroup = false,
    this.isActive = true,
  });

  bool get isIncomeAccount =>
      !isGroup &&
      isActive &&
      (accountType.toUpperCase() == 'INCOME' || code.startsWith('4'));

  bool get isReceivableAccount =>
      !isGroup &&
      isActive &&
      (code == '1200' ||
          subType?.toUpperCase() == 'RECEIVABLE' ||
          name.toLowerCase().contains('receivable') ||
          accountType.toUpperCase() == 'ASSET');

  String get displayLabel => '$code - $name';

  factory SalesAccountOption.fromJson(Map<String, dynamic> json) {
    return SalesAccountOption(
      id: (json['id'] as num?)?.toInt() ?? 0,
      code: json['code']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      accountType: json['accountType']?.toString() ??
          json['type']?.toString() ??
          'INCOME',
      subType: json['subType']?.toString(),
      isGroup: json['isGroup'] as bool? ?? false,
      isActive: json['isActive'] as bool? ?? true,
    );
  }
}

class SalesTaxRateOption {
  final int id;
  final String code;
  final String name;
  final double rate;
  final bool isActive;

  const SalesTaxRateOption({
    required this.id,
    required this.code,
    required this.name,
    required this.rate,
    this.isActive = true,
  });

  factory SalesTaxRateOption.fromJson(Map<String, dynamic> json) {
    return SalesTaxRateOption(
      id: (json['id'] as num?)?.toInt() ?? 0,
      code: json['code']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      rate: (json['rate'] as num?)?.toDouble() ?? 0.0,
      isActive: json['isActive'] as bool? ?? true,
    );
  }
}

class SalesWarehouseOption {
  final int id;
  final String code;
  final String name;
  final bool isDefault;
  final bool isActive;

  const SalesWarehouseOption({
    required this.id,
    required this.code,
    required this.name,
    this.isDefault = false,
    this.isActive = true,
  });

  factory SalesWarehouseOption.fromJson(Map<String, dynamic> json) {
    return SalesWarehouseOption(
      id: (json['id'] as num?)?.toInt() ?? 0,
      code: json['code']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      isDefault: json['isDefault'] as bool? ?? false,
      isActive: json['isActive'] as bool? ?? true,
    );
  }
}

class SalesBankAccountOption {
  final int id;
  final String name;
  final String accountNumber;
  final String currencyCode;
  final bool isActive;

  const SalesBankAccountOption({
    required this.id,
    required this.name,
    required this.accountNumber,
    this.currencyCode = 'AED',
    this.isActive = true,
  });

  factory SalesBankAccountOption.fromJson(Map<String, dynamic> json) {
    return SalesBankAccountOption(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name']?.toString() ?? '',
      accountNumber: json['accountNumber']?.toString() ?? '',
      currencyCode: json['currencyCode']?.toString() ?? 'AED',
      isActive: json['isActive'] as bool? ?? true,
    );
  }
}

class BillableExpenseOption {
  final int id;
  final String expenseNo;
  final String? categoryName;
  final String description;
  final double amount;
  final int? taxRateId;
  final String expenseDate;

  const BillableExpenseOption({
    required this.id,
    this.expenseNo = '',
    this.categoryName,
    required this.description,
    required this.amount,
    this.taxRateId,
    this.expenseDate = '',
  });

  factory BillableExpenseOption.fromJson(Map<String, dynamic> json) {
    return BillableExpenseOption(
      id: (json['id'] as num?)?.toInt() ?? 0,
      expenseNo: json['expenseNo']?.toString() ?? '',
      categoryName: json['categoryName']?.toString(),
      description: json['description']?.toString() ?? 'Billable Expense',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      taxRateId: (json['taxRateId'] as num?)?.toInt(),
      expenseDate: json['expenseDate']?.toString() ?? '',
    );
  }
}

class Customer {
  final int id;
  final int companyId;
  final String code;
  final String name;
  final String? trn;
  final String? email;
  final String? phone;
  final String? billingAddress;
  final String countryCode;
  final String currencyCode;
  final int paymentTermsDays;
  final double? creditLimit;
  final int arAccountId;
  final int? accountManagerId;
  final int? sourceLeadId;
  final bool isActive;
  final String? streetName;
  final String? buildingNumber;
  final String? district;
  final String? city;
  final String? postalCode;

  const Customer({
    required this.id,
    this.companyId = 1,
    required this.code,
    required this.name,
    this.trn,
    this.email,
    this.phone,
    this.billingAddress,
    this.countryCode = 'AE',
    this.currencyCode = 'AED',
    this.paymentTermsDays = 30,
    this.creditLimit,
    this.arAccountId = 0,
    this.accountManagerId,
    this.sourceLeadId,
    this.isActive = true,
    this.streetName,
    this.buildingNumber,
    this.district,
    this.city,
    this.postalCode,
  });

  factory Customer.fromJson(Map<String, dynamic> json) {
    return Customer(
      id: (json['id'] as num?)?.toInt() ?? 0,
      companyId: (json['companyId'] as num?)?.toInt() ?? 1,
      code: json['code']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      trn: json['trn']?.toString(),
      email: json['email']?.toString(),
      phone: json['phone']?.toString(),
      billingAddress:
          json['billingAddress']?.toString() ?? json['billing_address']?.toString(),
      countryCode:
          json['countryCode']?.toString() ?? json['country_code']?.toString() ?? 'AE',
      currencyCode:
          json['currencyCode']?.toString() ?? json['currency_code']?.toString() ?? 'AED',
      paymentTermsDays: (json['paymentTermsDays'] as num?)?.toInt() ??
          (json['payment_terms_days'] as num?)?.toInt() ??
          30,
      creditLimit: (json['creditLimit'] as num?)?.toDouble() ??
          (json['credit_limit'] as num?)?.toDouble(),
      arAccountId: (json['arAccountId'] as num?)?.toInt() ??
          (json['ar_account_id'] as num?)?.toInt() ??
          0,
      accountManagerId: (json['accountManagerId'] as num?)?.toInt(),
      sourceLeadId: (json['sourceLeadId'] as num?)?.toInt(),
      isActive: json['isActive'] as bool? ?? true,
      streetName: json['streetName']?.toString(),
      buildingNumber: json['buildingNumber']?.toString(),
      district: json['district']?.toString(),
      city: json['city']?.toString(),
      postalCode: json['postalCode']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'companyId': companyId,
      'code': code,
      'name': name,
      'trn': trn,
      'email': email,
      'phone': phone,
      'billingAddress': billingAddress,
      'countryCode': countryCode,
      'currencyCode': currencyCode,
      'paymentTermsDays': paymentTermsDays,
      'creditLimit': creditLimit,
      'arAccountId': arAccountId,
      'accountManagerId': accountManagerId,
      'sourceLeadId': sourceLeadId,
      'isActive': isActive,
      'streetName': streetName,
      'buildingNumber': buildingNumber,
      'district': district,
      'city': city,
      'postalCode': postalCode,
    };
  }
}

class CustomerRequest {
  final String code;
  final String name;
  final String? trn;
  final String? email;
  final String? phone;
  final String? billingAddress;
  final String? countryCode;
  final String currencyCode;
  final int? paymentTermsDays;
  final double? creditLimit;
  final int arAccountId;
  final bool isActive;
  final String? streetName;
  final String? buildingNumber;
  final String? district;
  final String? city;
  final String? postalCode;

  const CustomerRequest({
    required this.code,
    required this.name,
    this.trn,
    this.email,
    this.phone,
    this.billingAddress,
    this.countryCode = 'AE',
    this.currencyCode = 'AED',
    this.paymentTermsDays = 30,
    this.creditLimit,
    required this.arAccountId,
    this.isActive = true,
    this.streetName,
    this.buildingNumber,
    this.district,
    this.city,
    this.postalCode,
  });

  Map<String, dynamic> toJson() {
    return {
      'code': code.trim().toUpperCase(),
      'name': name.trim(),
      if (trn != null && trn!.trim().isNotEmpty) 'trn': trn!.trim(),
      if (email != null && email!.trim().isNotEmpty) 'email': email!.trim(),
      if (phone != null && phone!.trim().isNotEmpty) 'phone': phone!.trim(),
      if (billingAddress != null && billingAddress!.trim().isNotEmpty)
        'billingAddress': billingAddress!.trim(),
      if (countryCode != null && countryCode!.trim().isNotEmpty)
        'countryCode': countryCode!.trim().toUpperCase(),
      'currencyCode': currencyCode,
      if (paymentTermsDays != null) 'paymentTermsDays': paymentTermsDays,
      if (creditLimit != null) 'creditLimit': creditLimit,
      'arAccountId': arAccountId,
      'isActive': isActive,
      if (streetName != null && streetName!.trim().isNotEmpty)
        'streetName': streetName!.trim(),
      if (buildingNumber != null && buildingNumber!.trim().isNotEmpty)
        'buildingNumber': buildingNumber!.trim(),
      if (district != null && district!.trim().isNotEmpty)
        'district': district!.trim(),
      if (city != null && city!.trim().isNotEmpty) 'city': city!.trim(),
      if (postalCode != null && postalCode!.trim().isNotEmpty)
        'postalCode': postalCode!.trim(),
    };
  }
}

class SalesItem {
  final int id;
  final String code;
  final String name;
  final String itemType; // INVENTORY, SERVICE, NON_INVENTORY
  final String unit;
  final double unitPrice;
  final double defaultDiscountPct;
  final double defaultTaxRate;
  final int? taxRateId;
  final int? incomeAccountId;
  final int? cogsAccountId;
  final double? stockAvailable;
  final String warehouseName;

  const SalesItem({
    required this.id,
    required this.code,
    required this.name,
    this.itemType = 'INVENTORY',
    this.unit = 'PCS',
    required this.unitPrice,
    this.defaultDiscountPct = 0.0,
    this.defaultTaxRate = 5.0,
    this.taxRateId,
    this.incomeAccountId,
    this.cogsAccountId,
    this.stockAvailable,
    this.warehouseName = '',
  });

  bool get isInventory => itemType.toUpperCase() == 'INVENTORY';
  String get sku => code;

  factory SalesItem.fromJson(Map<String, dynamic> json) {
    return SalesItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      code: json['sku']?.toString() ??
          json['code']?.toString() ??
          '',
      name: json['name']?.toString() ?? '',
      itemType: json['itemType']?.toString() ??
          json['item_type']?.toString() ??
          'INVENTORY',
      unit: json['unit']?.toString() ?? 'PCS',
      unitPrice: (json['salesPrice'] as num?)?.toDouble() ??
          (json['unitPrice'] as num?)?.toDouble() ??
          (json['unit_price'] as num?)?.toDouble() ??
          0.0,
      defaultDiscountPct: (json['defaultDiscountPct'] as num?)?.toDouble() ??
          (json['default_discount_pct'] as num?)?.toDouble() ??
          0.0,
      defaultTaxRate: (json['defaultTaxRate'] as num?)?.toDouble() ??
          (json['default_tax_rate'] as num?)?.toDouble() ??
          5.0,
      taxRateId: (json['taxRateId'] as num?)?.toInt(),
      incomeAccountId: (json['incomeAccountId'] as num?)?.toInt(),
      cogsAccountId: (json['cogsAccountId'] as num?)?.toInt(),
      stockAvailable: (json['stockAvailable'] as num?)?.toDouble() ??
          (json['stock_available'] as num?)?.toDouble(),
      warehouseName: json['warehouseName']?.toString() ??
          json['warehouse_name']?.toString() ??
          '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'sku': code,
      'name': name,
      'itemType': itemType,
      'unit': unit,
      'salesPrice': unitPrice,
      'defaultDiscountPct': defaultDiscountPct,
      'defaultTaxRate': defaultTaxRate,
      'taxRateId': taxRateId,
      'incomeAccountId': incomeAccountId,
      'cogsAccountId': cogsAccountId,
    };
  }
}

class InvoiceLine {
  final int? id;
  final int? lineNo;
  final int? itemId;
  final String itemCode;
  final String description;
  final double quantity;
  final double unitPrice;
  final double discountPct;
  final int? taxRateId;
  final double taxRatePct;
  final double taxAmount;
  final double lineTotal;
  final int accountId;
  final int? warehouseId;
  final int? costCenterId;

  const InvoiceLine({
    this.id,
    this.lineNo,
    this.itemId,
    this.itemCode = '',
    required this.description,
    required this.quantity,
    required this.unitPrice,
    this.discountPct = 0.0,
    this.taxRateId,
    this.taxRatePct = 5.0,
    this.taxAmount = 0.0,
    this.lineTotal = 0.0,
    this.accountId = 0,
    this.warehouseId,
    this.costCenterId,
  });

  double get grossTotal => lineTotal + taxAmount;

  factory InvoiceLine.fromJson(Map<String, dynamic> json) {
    return InvoiceLine(
      id: (json['id'] as num?)?.toInt(),
      lineNo: (json['lineNo'] as num?)?.toInt(),
      itemId: (json['itemId'] as num?)?.toInt() ??
          (json['item_id'] as num?)?.toInt(),
      itemCode:
          json['itemCode']?.toString() ?? json['item_code']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      quantity: (json['quantity'] as num?)?.toDouble() ?? 0.0,
      unitPrice: (json['unitPrice'] as num?)?.toDouble() ??
          (json['unit_price'] as num?)?.toDouble() ??
          0.0,
      discountPct: (json['discountPct'] as num?)?.toDouble() ??
          (json['discount_pct'] as num?)?.toDouble() ??
          0.0,
      taxRateId: (json['taxRateId'] as num?)?.toInt(),
      taxRatePct: (json['taxRatePct'] as num?)?.toDouble() ??
          (json['tax_rate_pct'] as num?)?.toDouble() ??
          5.0,
      taxAmount: (json['taxAmount'] as num?)?.toDouble() ??
          (json['tax_amount'] as num?)?.toDouble() ??
          0.0,
      lineTotal: (json['lineTotal'] as num?)?.toDouble() ??
          (json['line_total'] as num?)?.toDouble() ??
          0.0,
      accountId: (json['accountId'] as num?)?.toInt() ?? 0,
      warehouseId: (json['warehouseId'] as num?)?.toInt(),
      costCenterId: (json['costCenterId'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      if (lineNo != null) 'lineNo': lineNo,
      if (itemId != null) 'itemId': itemId,
      'description': description,
      'quantity': quantity,
      'unitPrice': unitPrice,
      'discountPct': discountPct,
      if (taxRateId != null) 'taxRateId': taxRateId,
      'accountId': accountId,
      if (warehouseId != null) 'warehouseId': warehouseId,
      if (costCenterId != null) 'costCenterId': costCenterId,
    };
  }
}

class InvoiceLineRequest {
  final int? lineNo;
  final int? itemId;
  final int? warehouseId;
  final String description;
  final double quantity;
  final double unitPrice;
  final double discountPct;
  final int? taxRateId;
  final int accountId;
  final int? costCenterId;

  const InvoiceLineRequest({
    this.lineNo,
    this.itemId,
    this.warehouseId,
    required this.description,
    required this.quantity,
    required this.unitPrice,
    this.discountPct = 0.0,
    this.taxRateId,
    required this.accountId,
    this.costCenterId,
  });

  Map<String, dynamic> toJson() {
    return {
      if (lineNo != null) 'lineNo': lineNo,
      if (itemId != null) 'itemId': itemId,
      if (warehouseId != null) 'warehouseId': warehouseId,
      'description': description.trim(),
      'quantity': quantity,
      'unitPrice': unitPrice,
      'discountPct': discountPct,
      if (taxRateId != null) 'taxRateId': taxRateId,
      'accountId': accountId,
      if (costCenterId != null) 'costCenterId': costCenterId,
    };
  }
}

class InvoiceRequest {
  final String docType; // INVOICE | CREDIT_NOTE
  final String? zatcaInvoiceType; // STANDARD | SIMPLIFIED
  final int customerId;
  final String invoiceDate;
  final String? dueDate;
  final String? currencyCode;
  final double? exchangeRate;
  final String? notes;
  final String? returnReason;
  final bool? restockInventory;
  final int? quotationId;
  final int? salespersonUserId;
  final bool? send;
  final List<InvoiceLineRequest> lines;

  const InvoiceRequest({
    this.docType = 'INVOICE',
    this.zatcaInvoiceType,
    required this.customerId,
    required this.invoiceDate,
    this.dueDate,
    this.currencyCode = 'AED',
    this.exchangeRate = 1.0,
    this.notes,
    this.returnReason,
    this.restockInventory,
    this.quotationId,
    this.salespersonUserId,
    this.send,
    required this.lines,
  });

  Map<String, dynamic> toJson() {
    return {
      'docType': docType,
      if (zatcaInvoiceType != null && zatcaInvoiceType!.isNotEmpty)
        'zatcaInvoiceType': zatcaInvoiceType,
      'customerId': customerId,
      'invoiceDate': invoiceDate,
      if (dueDate != null && dueDate!.isNotEmpty) 'dueDate': dueDate,
      if (currencyCode != null && currencyCode!.isNotEmpty)
        'currencyCode': currencyCode,
      if (exchangeRate != null) 'exchangeRate': exchangeRate,
      if (notes != null && notes!.trim().isNotEmpty) 'notes': notes!.trim(),
      if (docType == 'CREDIT_NOTE' &&
          returnReason != null &&
          returnReason!.trim().isNotEmpty)
        'returnReason': returnReason!.trim(),
      if (docType == 'CREDIT_NOTE' && restockInventory != null)
        'restockInventory': restockInventory,
      if (quotationId != null) 'quotationId': quotationId,
      if (salespersonUserId != null) 'salespersonUserId': salespersonUserId,
      if (send != null) 'send': send,
      'lines': lines.map((l) => l.toJson()).toList(),
    };
  }
}

class Invoice {
  final int id;
  final int companyId;
  final String invoiceNo;
  final String docType;
  final int customerId;
  final String customerName;
  final String customerCode;
  final String? customerTrn;
  final String? customerAddress;
  final String invoiceDate;
  final String paymentTerms;
  final String dueDate;
  final String currencyCode;
  final double exchangeRate;
  final double subtotal;
  final double discountTotal;
  final double taxTotal;
  final double total;
  final double amountPaid;
  final double balanceDue;
  final String status;
  final String? notes;
  final int? quotationId;
  final int? salespersonUserId;
  final int? journalEntryId;
  final String? zatcaUuid;
  final String? zatcaStatus;
  final String? zatcaInvoiceType;
  final String? zatcaError;
  final String? zatcaQrCode;
  final List<InvoiceLine> lines;

  const Invoice({
    required this.id,
    this.companyId = 1,
    required this.invoiceNo,
    this.docType = 'INVOICE',
    required this.customerId,
    required this.customerName,
    this.customerCode = '',
    this.customerTrn,
    this.customerAddress,
    required this.invoiceDate,
    this.paymentTerms = 'Net 30',
    required this.dueDate,
    this.currencyCode = 'AED',
    this.exchangeRate = 1.0,
    required this.subtotal,
    this.discountTotal = 0.0,
    required this.taxTotal,
    required this.total,
    this.amountPaid = 0.0,
    required this.balanceDue,
    required this.status,
    this.notes,
    this.quotationId,
    this.salespersonUserId,
    this.journalEntryId,
    this.zatcaUuid,
    this.zatcaStatus,
    this.zatcaInvoiceType,
    this.zatcaError,
    this.zatcaQrCode,
    this.lines = const [],
  });

  bool isOverdue([String? todayIso]) {
    if (status == 'PAID' || status == 'VOID') return false;
    final today = todayIso ?? DateTime.now().toIso8601String().substring(0, 10);
    return dueDate.isNotEmpty &&
        dueDate != '—' &&
        dueDate.compareTo(today) < 0 &&
        balanceDue > 0;
  }

  factory Invoice.fromJson(Map<String, dynamic> json) {
    return Invoice(
      id: (json['id'] as num?)?.toInt() ?? 0,
      companyId: (json['companyId'] as num?)?.toInt() ?? 1,
      invoiceNo: json['invoiceNo']?.toString() ??
          json['invoice_no']?.toString() ??
          '',
      docType: json['docType']?.toString() ??
          json['doc_type']?.toString() ??
          'INVOICE',
      customerId: (json['customerId'] as num?)?.toInt() ??
          (json['customer_id'] as num?)?.toInt() ??
          0,
      customerName: json['customerName']?.toString() ??
          json['customer_name']?.toString() ??
          '',
      customerCode: json['customerCode']?.toString() ?? '',
      customerTrn: json['customerTrn']?.toString() ??
          json['customer_trn']?.toString(),
      customerAddress: json['customerAddress']?.toString() ??
          json['customer_address']?.toString(),
      invoiceDate: json['invoiceDate']?.toString() ??
          json['invoice_date']?.toString() ??
          '',
      paymentTerms: json['paymentTerms']?.toString() ??
          json['payment_terms']?.toString() ??
          'Net 30',
      dueDate:
          json['dueDate']?.toString() ?? json['due_date']?.toString() ?? '',
      currencyCode: json['currencyCode']?.toString() ??
          json['currency_code']?.toString() ??
          'AED',
      exchangeRate: (json['exchangeRate'] as num?)?.toDouble() ?? 1.0,
      subtotal: (json['subtotal'] as num?)?.toDouble() ?? 0.0,
      discountTotal: (json['discountTotal'] as num?)?.toDouble() ??
          (json['discount_total'] as num?)?.toDouble() ??
          0.0,
      taxTotal: (json['taxTotal'] as num?)?.toDouble() ??
          (json['tax_total'] as num?)?.toDouble() ??
          0.0,
      total: (json['total'] as num?)?.toDouble() ?? 0.0,
      amountPaid: (json['amountPaid'] as num?)?.toDouble() ??
          (json['amount_paid'] as num?)?.toDouble() ??
          0.0,
      balanceDue: (json['balanceDue'] as num?)?.toDouble() ??
          (json['balance_due'] as num?)?.toDouble() ??
          0.0,
      status: json['status']?.toString() ?? 'DRAFT',
      notes: json['notes']?.toString(),
      quotationId: (json['quotationId'] as num?)?.toInt(),
      salespersonUserId: (json['salespersonUserId'] as num?)?.toInt(),
      journalEntryId: (json['journalEntryId'] as num?)?.toInt(),
      zatcaUuid: json['zatcaUuid']?.toString(),
      zatcaStatus: json['zatcaStatus']?.toString(),
      zatcaInvoiceType: json['zatcaInvoiceType']?.toString(),
      zatcaError: json['zatcaError']?.toString(),
      zatcaQrCode: json['zatcaQrCode']?.toString(),
      lines: ((json['lines'] as List?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(InvoiceLine.fromJson)
          .toList(),
    );
  }
}

class InvoiceKpis {
  final int draftCount;
  final double unpaidAmount;
  final double overdueAmount;
  final double paidThisMonthAmount;

  const InvoiceKpis({
    this.draftCount = 0,
    this.unpaidAmount = 0.0,
    this.overdueAmount = 0.0,
    this.paidThisMonthAmount = 0.0,
  });

  /// Exact port of Angular `InvoiceListComponent.calculateSummary`.
  factory InvoiceKpis.fromInvoices(
    List<Invoice> invoices, {
    String? todayIso,
  }) {
    final today = todayIso ?? DateTime.now().toIso8601String().substring(0, 10);
    final currentYearMonth = today.substring(0, 7);

    int draftCount = 0;
    double unpaidTotal = 0.0;
    double overdueTotal = 0.0;
    double paidThisMonthTotal = 0.0;

    for (final inv in invoices) {
      if (inv.status == 'DRAFT') {
        draftCount++;
      }
      if (inv.status != 'VOID' && inv.status != 'PAID') {
        unpaidTotal += inv.balanceDue;
      }
      if (inv.status == 'OVERDUE' || inv.isOverdue(today)) {
        overdueTotal += inv.balanceDue;
      }
      if (inv.invoiceDate.startsWith(currentYearMonth)) {
        paidThisMonthTotal += inv.amountPaid;
      }
    }

    return InvoiceKpis(
      draftCount: draftCount,
      unpaidAmount: unpaidTotal,
      overdueAmount: overdueTotal,
      paidThisMonthAmount: paidThisMonthTotal,
    );
  }
}

class CustomerOpenInvoice {
  final int id;
  final String invoiceNo;
  final String docType;
  final String invoiceDate;
  final String dueDate;
  final String currencyCode;
  final double total;
  final double amountPaid;
  final double balanceDue;
  final double appliedPayment;
  final bool isSelected;

  const CustomerOpenInvoice({
    required this.id,
    required this.invoiceNo,
    this.docType = 'INVOICE',
    required this.invoiceDate,
    this.dueDate = '',
    this.currencyCode = 'AED',
    required this.total,
    this.amountPaid = 0.0,
    required this.balanceDue,
    this.appliedPayment = 0.0,
    this.isSelected = false,
  });

  int get invoiceId => id;
  double get outstanding => balanceDue;

  CustomerOpenInvoice copyWith({
    int? id,
    String? invoiceNo,
    String? docType,
    String? invoiceDate,
    String? dueDate,
    String? currencyCode,
    double? total,
    double? amountPaid,
    double? balanceDue,
    double? appliedPayment,
    bool? isSelected,
  }) {
    return CustomerOpenInvoice(
      id: id ?? this.id,
      invoiceNo: invoiceNo ?? this.invoiceNo,
      docType: docType ?? this.docType,
      invoiceDate: invoiceDate ?? this.invoiceDate,
      dueDate: dueDate ?? this.dueDate,
      currencyCode: currencyCode ?? this.currencyCode,
      total: total ?? this.total,
      amountPaid: amountPaid ?? this.amountPaid,
      balanceDue: balanceDue ?? this.balanceDue,
      appliedPayment: appliedPayment ?? this.appliedPayment,
      isSelected: isSelected ?? this.isSelected,
    );
  }

  factory CustomerOpenInvoice.fromJson(Map<String, dynamic> json) {
    return CustomerOpenInvoice(
      id: (json['id'] as num?)?.toInt() ??
          (json['invoiceId'] as num?)?.toInt() ??
          (json['invoice_id'] as num?)?.toInt() ??
          0,
      invoiceNo: json['invoiceNo']?.toString() ??
          json['invoice_no']?.toString() ??
          '',
      docType: json['docType']?.toString() ?? 'INVOICE',
      invoiceDate: json['invoiceDate']?.toString() ??
          json['invoice_date']?.toString() ??
          '',
      dueDate: json['dueDate']?.toString() ??
          json['due_date']?.toString() ??
          '',
      currencyCode: json['currencyCode']?.toString() ?? 'AED',
      total: (json['total'] as num?)?.toDouble() ?? 0.0,
      amountPaid: (json['amountPaid'] as num?)?.toDouble() ?? 0.0,
      balanceDue: (json['balanceDue'] as num?)?.toDouble() ??
          (json['outstanding'] as num?)?.toDouble() ??
          0.0,
      appliedPayment: (json['appliedPayment'] as num?)?.toDouble() ?? 0.0,
      isSelected: json['isSelected'] as bool? ?? false,
    );
  }
}

class ReceiptAllocation {
  final int? id;
  final int invoiceId;
  final String? invoiceNo;
  final double amount;

  const ReceiptAllocation({
    this.id,
    required this.invoiceId,
    this.invoiceNo,
    required this.amount,
  });

  factory ReceiptAllocation.fromJson(Map<String, dynamic> json) {
    return ReceiptAllocation(
      id: (json['id'] as num?)?.toInt(),
      invoiceId: (json['invoiceId'] as num?)?.toInt() ??
          (json['invoice_id'] as num?)?.toInt() ??
          0,
      invoiceNo:
          json['invoiceNo']?.toString() ?? json['invoice_no']?.toString(),
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class ReceiptAllocationRequest {
  final int invoiceId;
  final double amount;

  const ReceiptAllocationRequest({
    required this.invoiceId,
    required this.amount,
  });

  Map<String, dynamic> toJson() => {
        'invoiceId': invoiceId,
        'amount': amount,
      };
}

class ReceiptRequest {
  final int customerId;
  final String receiptDate;
  final int bankAccountId;
  final String paymentMethod; // BANK_TRANSFER | CHEQUE | CASH | CARD
  final String? reference;
  final String? currencyCode;
  final double amount;
  final double? exchangeRate;
  final List<ReceiptAllocationRequest> allocations;

  const ReceiptRequest({
    required this.customerId,
    required this.receiptDate,
    required this.bankAccountId,
    required this.paymentMethod,
    this.reference,
    this.currencyCode = 'AED',
    required this.amount,
    this.exchangeRate,
    required this.allocations,
  });

  Map<String, dynamic> toJson() => {
        'customerId': customerId,
        'receiptDate': receiptDate,
        'bankAccountId': bankAccountId,
        'paymentMethod': paymentMethod,
        if (reference != null && reference!.trim().isNotEmpty)
          'reference': reference!.trim(),
        if (currencyCode != null && currencyCode!.isNotEmpty)
          'currencyCode': currencyCode,
        'amount': amount,
        if (exchangeRate != null) 'exchangeRate': exchangeRate,
        'allocations': allocations.map((a) => a.toJson()).toList(),
      };
}

class CustomerReceipt {
  final int id;
  final int companyId;
  final String receiptNo;
  final int customerId;
  final String customerName;
  final String customerCode;
  final String receiptDate;
  final int bankAccountId;
  final String bankAccountName;
  final String paymentMethod;
  final String? reference;
  final String currencyCode;
  final double amount;
  final double unappliedAmount;
  final String status;
  final int? journalEntryId;
  final List<ReceiptAllocation> allocations;

  const CustomerReceipt({
    required this.id,
    this.companyId = 1,
    required this.receiptNo,
    required this.customerId,
    required this.customerName,
    this.customerCode = '',
    required this.receiptDate,
    required this.bankAccountId,
    required this.bankAccountName,
    required this.paymentMethod,
    this.reference,
    this.currencyCode = 'AED',
    required this.amount,
    this.unappliedAmount = 0.0,
    this.status = 'POSTED',
    this.journalEntryId,
    this.allocations = const [],
  });

  double get appliedAmount => (amount - unappliedAmount).clamp(0.0, amount);

  factory CustomerReceipt.fromJson(Map<String, dynamic> json) {
    return CustomerReceipt(
      id: (json['id'] as num?)?.toInt() ?? 0,
      companyId: (json['companyId'] as num?)?.toInt() ?? 1,
      receiptNo: json['receiptNo']?.toString() ??
          json['receipt_no']?.toString() ??
          '',
      customerId: (json['customerId'] as num?)?.toInt() ??
          (json['customer_id'] as num?)?.toInt() ??
          0,
      customerName: json['customerName']?.toString() ??
          json['customer_name']?.toString() ??
          '',
      customerCode: json['customerCode']?.toString() ?? '',
      receiptDate: json['receiptDate']?.toString() ??
          json['receipt_date']?.toString() ??
          '',
      bankAccountId: (json['bankAccountId'] as num?)?.toInt() ??
          (json['depositToAccountId'] as num?)?.toInt() ??
          0,
      bankAccountName: json['bankAccountName']?.toString() ??
          json['depositToAccountName']?.toString() ??
          '',
      paymentMethod: json['paymentMethod']?.toString() ?? 'BANK_TRANSFER',
      reference: json['reference']?.toString(),
      currencyCode: json['currencyCode']?.toString() ?? 'AED',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      unappliedAmount: (json['unappliedAmount'] as num?)?.toDouble() ?? 0.0,
      status: json['status']?.toString() ?? 'POSTED',
      journalEntryId: (json['journalEntryId'] as num?)?.toInt(),
      allocations: ((json['allocations'] as List?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(ReceiptAllocation.fromJson)
          .toList(),
    );
  }
}
