class PurchasePage<T> {
  final List<T> content;
  final int page;
  final int size;
  final int totalElements;
  final int totalPages;

  const PurchasePage({
    required this.content,
    required this.page,
    required this.size,
    required this.totalElements,
    required this.totalPages,
  });

  factory PurchasePage.fromDynamic(
    dynamic raw,
    T Function(Map<String, dynamic> json) itemParser, {
    int defaultPageSize = 15,
  }) {
    if (raw is Map<String, dynamic>) {
      final list = raw['content'] as List? ?? const [];
      final parsed = list
          .map((e) => itemParser(e as Map<String, dynamic>))
          .toList();
      return PurchasePage<T>(
        content: parsed,
        page: (raw['page'] as num?)?.toInt() ?? 0,
        size: (raw['size'] as num?)?.toInt() ?? defaultPageSize,
        totalElements: (raw['totalElements'] as num?)?.toInt() ?? parsed.length,
        totalPages: (raw['totalPages'] as num?)?.toInt() ??
            (parsed.isEmpty ? 0 : 1),
      );
    }
    if (raw is List) {
      final parsed = raw
          .map((e) => itemParser(e as Map<String, dynamic>))
          .toList();
      return PurchasePage<T>(
        content: parsed,
        page: 0,
        size: parsed.isEmpty ? defaultPageSize : parsed.length,
        totalElements: parsed.length,
        totalPages: parsed.isEmpty ? 0 : 1,
      );
    }
    return PurchasePage<T>(
      content: const [],
      page: 0,
      size: defaultPageSize,
      totalElements: 0,
      totalPages: 0,
    );
  }
}

class PurchaseAccountOption {
  final int id;
  final String code;
  final String name;
  final String accountType; // ASSET, LIABILITY, EQUITY, INCOME, EXPENSE
  final String? subType;
  final bool isGroup;
  final bool isActive;

  const PurchaseAccountOption({
    required this.id,
    required this.code,
    required this.name,
    required this.accountType,
    this.subType,
    this.isGroup = false,
    this.isActive = true,
  });

  bool get isExpenseAccount =>
      !isGroup &&
      isActive &&
      (accountType.toUpperCase() == 'EXPENSE' || code.startsWith('5'));

  bool get isPayableAccount =>
      !isGroup &&
      isActive &&
      (code == '2100' ||
          code == '2000' ||
          subType?.toUpperCase() == 'PAYABLE' ||
          name.toLowerCase().contains('payable') ||
          accountType.toUpperCase() == 'LIABILITY');

  String get displayLabel => '$code - $name';

  factory PurchaseAccountOption.fromJson(Map<String, dynamic> json) {
    return PurchaseAccountOption(
      id: (json['id'] as num?)?.toInt() ?? 0,
      code: json['code']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      accountType: json['accountType']?.toString() ?? 'EXPENSE',
      subType: json['subType']?.toString(),
      isGroup: json['isGroup'] as bool? ?? false,
      isActive: json['isActive'] as bool? ?? true,
    );
  }
}

class PurchaseTaxRateOption {
  final int id;
  final String code;
  final String name;
  final double rate;
  final bool isActive;

  const PurchaseTaxRateOption({
    required this.id,
    required this.code,
    required this.name,
    required this.rate,
    this.isActive = true,
  });

  factory PurchaseTaxRateOption.fromJson(Map<String, dynamic> json) {
    return PurchaseTaxRateOption(
      id: (json['id'] as num?)?.toInt() ?? 0,
      code: json['code']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      rate: (json['rate'] as num?)?.toDouble() ?? 0.0,
      isActive: json['isActive'] as bool? ?? true,
    );
  }
}

class PurchaseWarehouseOption {
  final int id;
  final String code;
  final String name;
  final bool isDefault;
  final bool isActive;

  const PurchaseWarehouseOption({
    required this.id,
    required this.code,
    required this.name,
    this.isDefault = false,
    this.isActive = true,
  });

  factory PurchaseWarehouseOption.fromJson(Map<String, dynamic> json) {
    return PurchaseWarehouseOption(
      id: (json['id'] as num?)?.toInt() ?? 0,
      code: json['code']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      isDefault: json['isDefault'] as bool? ?? false,
      isActive: json['isActive'] as bool? ?? true,
    );
  }
}

class PurchaseCatalogItem {
  final int id;
  final String sku;
  final String name;
  final String unit;
  final double purchasePrice;
  final int? taxRateId;
  final int? inventoryAccountId;
  final int? cogsAccountId;

  const PurchaseCatalogItem({
    required this.id,
    required this.sku,
    required this.name,
    this.unit = 'PCS',
    this.purchasePrice = 0.0,
    this.taxRateId,
    this.inventoryAccountId,
    this.cogsAccountId,
  });

  factory PurchaseCatalogItem.fromJson(Map<String, dynamic> json) {
    return PurchaseCatalogItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      sku: json['sku']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      unit: json['unit']?.toString() ?? 'PCS',
      purchasePrice: (json['purchasePrice'] as num?)?.toDouble() ?? 0.0,
      taxRateId: (json['taxRateId'] as num?)?.toInt(),
      inventoryAccountId: (json['inventoryAccountId'] as num?)?.toInt(),
      cogsAccountId: (json['cogsAccountId'] as num?)?.toInt(),
    );
  }
}

class PurchaseBankAccountOption {
  final int id;
  final String name;
  final String accountNumber;
  final String currencyCode;
  final bool isActive;

  const PurchaseBankAccountOption({
    required this.id,
    required this.name,
    required this.accountNumber,
    this.currencyCode = 'AED',
    this.isActive = true,
  });

  factory PurchaseBankAccountOption.fromJson(Map<String, dynamic> json) {
    return PurchaseBankAccountOption(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name']?.toString() ?? '',
      accountNumber: json['accountNumber']?.toString() ?? '',
      currencyCode: json['currencyCode']?.toString() ?? 'AED',
      isActive: json['isActive'] as bool? ?? true,
    );
  }
}
