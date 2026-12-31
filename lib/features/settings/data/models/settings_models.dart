class SettingsPage<T> {
  final List<T> content;
  final int totalElements;
  final int totalPages;
  final int size;
  final int number;
  final bool first;
  final bool last;

  const SettingsPage({
    required this.content,
    required this.totalElements,
    required this.totalPages,
    required this.size,
    required this.number,
    required this.first,
    required this.last,
  });

  factory SettingsPage.fromDynamic(
    dynamic data,
    T Function(Map<String, dynamic>) fromJson, {
    int defaultPageSize = 25,
  }) {
    if (data is List) {
      final items = data
          .whereType<Map>()
          .map((e) => fromJson(Map<String, dynamic>.from(e)))
          .toList();
      return SettingsPage<T>(
        content: items,
        totalElements: items.length,
        totalPages: 1,
        size: items.isEmpty ? defaultPageSize : items.length,
        number: 0,
        first: true,
        last: true,
      );
    }
    if (data is Map) {
      final map = Map<String, dynamic>.from(data);
      final raw = map['content'];
      final items = raw is List
          ? raw
              .whereType<Map>()
              .map((e) => fromJson(Map<String, dynamic>.from(e)))
              .toList()
          : <T>[];
      final totalElements =
          (map['totalElements'] as num?)?.toInt() ?? items.length;
      final size = (map['size'] as num?)?.toInt() ?? defaultPageSize;
      final totalPages = (map['totalPages'] as num?)?.toInt() ??
          (size > 0 ? (totalElements / size).ceil() : 1);
      final number = (map['number'] as num?)?.toInt() ?? 0;
      return SettingsPage<T>(
        content: items,
        totalElements: totalElements,
        totalPages: totalPages < 1 ? 1 : totalPages,
        size: size,
        number: number,
        first: map['first'] as bool? ?? number == 0,
        last: map['last'] as bool? ?? (number + 1 >= totalPages),
      );
    }
    return SettingsPage<T>(
      content: const [],
      totalElements: 0,
      totalPages: 1,
      size: defaultPageSize,
      number: 0,
      first: true,
      last: true,
    );
  }
}

class CompanyProfile {
  final int id;
  final String code;
  final String legalName;
  final String? legalNameAr;
  final String? trn;
  final String countryCode;
  final String baseCurrency;
  final int fiscalYearStartMonth;
  final String? address;
  final String? addressAr;
  final String? email;
  final String? phone;
  final String? logoPath;
  final bool isActive;
  final bool allowNegativeStock;
  final String? crNumber;
  final String? streetName;
  final String? buildingNumber;
  final String? district;
  final String? city;
  final String? postalCode;

  const CompanyProfile({
    this.id = 0,
    this.code = '',
    required this.legalName,
    this.legalNameAr,
    this.trn,
    this.countryCode = 'AE',
    this.baseCurrency = 'AED',
    this.fiscalYearStartMonth = 1,
    this.address,
    this.addressAr,
    this.email,
    this.phone,
    this.logoPath,
    this.isActive = true,
    this.allowNegativeStock = false,
    this.crNumber,
    this.streetName,
    this.buildingNumber,
    this.district,
    this.city,
    this.postalCode,
  });

  factory CompanyProfile.fromJson(Map<String, dynamic> json) {
    return CompanyProfile(
      id: (json['id'] as num?)?.toInt() ?? 0,
      code: json['code'] as String? ?? '',
      legalName: json['legalName'] as String? ??
          json['companyName'] as String? ??
          '',
      legalNameAr: json['legalNameAr'] as String?,
      trn: json['trn'] as String?,
      countryCode: json['countryCode'] as String? ?? 'AE',
      baseCurrency: json['baseCurrency'] as String? ?? 'AED',
      fiscalYearStartMonth:
          (json['fiscalYearStartMonth'] as num?)?.toInt() ?? 1,
      address: json['address'] as String?,
      addressAr: json['addressAr'] as String?,
      email: json['email'] as String?,
      phone: json['phone'] as String?,
      logoPath: json['logoPath'] as String?,
      isActive: json['isActive'] as bool? ?? true,
      allowNegativeStock: json['allowNegativeStock'] as bool? ?? false,
      crNumber: json['crNumber'] as String?,
      streetName: json['streetName'] as String?,
      buildingNumber: json['buildingNumber'] as String?,
      district: json['district'] as String?,
      city: json['city'] as String?,
      postalCode: json['postalCode'] as String?,
    );
  }
}

class CompanyUpdateRequest {
  final String legalName;
  final String? legalNameAr;
  final String? trn;
  final String countryCode;
  final String baseCurrency;
  final int fiscalYearStartMonth;
  final String? address;
  final String? addressAr;
  final String? email;
  final String? phone;
  final bool allowNegativeStock;
  final bool isActive;
  final bool removeLogo;
  final String? crNumber;
  final String? streetName;
  final String? buildingNumber;
  final String? district;
  final String? city;
  final String? postalCode;

  const CompanyUpdateRequest({
    required this.legalName,
    this.legalNameAr,
    this.trn,
    required this.countryCode,
    required this.baseCurrency,
    required this.fiscalYearStartMonth,
    this.address,
    this.addressAr,
    this.email,
    this.phone,
    this.allowNegativeStock = false,
    this.isActive = true,
    this.removeLogo = false,
    this.crNumber,
    this.streetName,
    this.buildingNumber,
    this.district,
    this.city,
    this.postalCode,
  });

  Map<String, dynamic> toJson() => {
        'legalName': legalName.trim(),
        if (legalNameAr != null && legalNameAr!.trim().isNotEmpty)
          'legalNameAr': legalNameAr!.trim(),
        if (trn != null && trn!.trim().isNotEmpty) 'trn': trn!.trim(),
        'countryCode': countryCode,
        'baseCurrency': baseCurrency,
        'fiscalYearStartMonth': fiscalYearStartMonth,
        if (address != null && address!.trim().isNotEmpty)
          'address': address!.trim(),
        if (addressAr != null && addressAr!.trim().isNotEmpty)
          'addressAr': addressAr!.trim(),
        if (email != null && email!.trim().isNotEmpty) 'email': email!.trim(),
        if (phone != null && phone!.trim().isNotEmpty) 'phone': phone!.trim(),
        'allowNegativeStock': allowNegativeStock,
        'isActive': isActive,
        'removeLogo': removeLogo,
        if (crNumber != null && crNumber!.trim().isNotEmpty)
          'crNumber': crNumber!.trim(),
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

class ZatcaStatusInfo {
  final String environment; // 'SANDBOX' | 'SIMULATION' | 'PRODUCTION'
  final bool complianceOnboarded;
  final bool productionOnboarded;
  final int icvCounter;
  final String? onboardedAt;
  final String? csidExpiresAt;
  final bool expiringSoon;

  const ZatcaStatusInfo({
    this.environment = 'SANDBOX',
    this.complianceOnboarded = false,
    this.productionOnboarded = false,
    this.icvCounter = 0,
    this.onboardedAt,
    this.csidExpiresAt,
    this.expiringSoon = false,
  });

  factory ZatcaStatusInfo.fromJson(Map<String, dynamic> json) {
    return ZatcaStatusInfo(
      environment: json['environment']?.toString() ?? 'SANDBOX',
      complianceOnboarded: json['complianceOnboarded'] as bool? ?? false,
      productionOnboarded: json['productionOnboarded'] as bool? ?? false,
      icvCounter: (json['icvCounter'] as num?)?.toInt() ?? 0,
      onboardedAt: json['onboardedAt']?.toString(),
      csidExpiresAt: json['csidExpiresAt']?.toString(),
      expiringSoon: json['expiringSoon'] as bool? ?? false,
    );
  }
}

class PermissionItem {
  final int id;
  final String code;
  final String module;
  final String? description;

  const PermissionItem({
    required this.id,
    required this.code,
    required this.module,
    this.description,
  });

  factory PermissionItem.fromJson(Map<String, dynamic> json) {
    return PermissionItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      code: json['code'] as String? ?? '',
      module: json['module'] as String? ?? 'GENERAL',
      description: json['description'] as String?,
    );
  }
}

class RoleItem {
  final int id;
  final int? companyId;
  final String name;
  final String? description;
  final List<String> permissions;

  const RoleItem({
    required this.id,
    this.companyId,
    required this.name,
    this.description,
    this.permissions = const [],
  });

  factory RoleItem.fromJson(Map<String, dynamic> json) {
    final raw = json['permissions'];
    return RoleItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      companyId: (json['companyId'] as num?)?.toInt(),
      name: json['name'] as String? ?? '',
      description: json['description'] as String?,
      permissions: raw is List
          ? raw.map((e) => e.toString()).toList()
          : const [],
    );
  }
}

class RoleRequest {
  final String name;
  final String? description;
  final List<String> permissionCodes;

  const RoleRequest({
    required this.name,
    this.description,
    required this.permissionCodes,
  });

  Map<String, dynamic> toJson() => {
        'name': name.trim(),
        if (description != null && description!.trim().isNotEmpty)
          'description': description!.trim(),
        'permissionCodes': permissionCodes,
      };
}

class SettingsUser {
  final int id;
  final int? companyId;
  final String email;
  final String fullName;
  final String status; // ACTIVE, LOCKED, DISABLED
  final List<String> roles;
  final String? lastLoginAt;
  final String? createdAt;

  const SettingsUser({
    required this.id,
    this.companyId,
    required this.email,
    required this.fullName,
    this.status = 'ACTIVE',
    this.roles = const [],
    this.lastLoginAt,
    this.createdAt,
  });

  factory SettingsUser.fromJson(Map<String, dynamic> json) {
    final rawRoles = json['roles'];
    return SettingsUser(
      id: (json['id'] as num?)?.toInt() ?? 0,
      companyId: (json['companyId'] as num?)?.toInt(),
      email: json['email'] as String? ?? '',
      fullName: json['fullName'] as String? ?? '',
      status: json['status'] as String? ?? 'ACTIVE',
      roles: rawRoles is List
          ? rawRoles.map((e) => e.toString()).toList()
          : const [],
      lastLoginAt: json['lastLoginAt'] as String?,
      createdAt: json['createdAt'] as String?,
    );
  }
}

class CreateUserRequest {
  final String email;
  final String password;
  final String fullName;
  final List<int> roleIds;

  const CreateUserRequest({
    required this.email,
    required this.password,
    required this.fullName,
    required this.roleIds,
  });

  Map<String, dynamic> toJson() => {
        'email': email.trim(),
        'password': password,
        'fullName': fullName.trim(),
        'roleIds': roleIds,
      };
}

class UpdateUserRequest {
  final String fullName;
  final String? status;
  final List<int>? roleIds;

  const UpdateUserRequest({
    required this.fullName,
    this.status,
    this.roleIds,
  });

  Map<String, dynamic> toJson() => {
        'fullName': fullName.trim(),
        if (status != null && status!.isNotEmpty) 'status': status,
        if (roleIds != null) 'roleIds': roleIds,
      };
}

class FiscalPeriodItem {
  final int id;
  final int? fiscalYearId;
  final int periodNo;
  final String startDate;
  final String endDate;
  final String status; // OPEN, CLOSED, LOCKED

  const FiscalPeriodItem({
    required this.id,
    this.fiscalYearId,
    required this.periodNo,
    required this.startDate,
    required this.endDate,
    required this.status,
  });

  factory FiscalPeriodItem.fromJson(Map<String, dynamic> json) {
    return FiscalPeriodItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      fiscalYearId: (json['fiscalYearId'] as num?)?.toInt(),
      periodNo: (json['periodNo'] as num?)?.toInt() ?? 0,
      startDate: json['startDate'] as String? ?? '',
      endDate: json['endDate'] as String? ?? '',
      status: json['status'] as String? ?? 'OPEN',
    );
  }
}

class FiscalYearItem {
  final int id;
  final int? companyId;
  final String name;
  final String startDate;
  final String endDate;
  final String status; // OPEN, CLOSED
  final List<FiscalPeriodItem> periods;

  const FiscalYearItem({
    required this.id,
    this.companyId,
    required this.name,
    required this.startDate,
    required this.endDate,
    required this.status,
    this.periods = const [],
  });

  factory FiscalYearItem.fromJson(Map<String, dynamic> json) {
    final rawPeriods = json['periods'];
    return FiscalYearItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      companyId: (json['companyId'] as num?)?.toInt(),
      name: json['name'] as String? ?? '',
      startDate: json['startDate'] as String? ?? '',
      endDate: json['endDate'] as String? ?? '',
      status: json['status'] as String? ?? 'OPEN',
      periods: rawPeriods is List
          ? rawPeriods
              .whereType<Map>()
              .map(
                (e) =>
                    FiscalPeriodItem.fromJson(Map<String, dynamic>.from(e)),
              )
              .toList()
          : const [],
    );
  }
}

class CreateFiscalYearRequest {
  final String name;
  final String startDate;
  final String endDate;
  final bool autoGeneratePeriods;

  const CreateFiscalYearRequest({
    required this.name,
    required this.startDate,
    required this.endDate,
    this.autoGeneratePeriods = true,
  });

  Map<String, dynamic> toJson() => {
        'name': name.trim(),
        'startDate': startDate,
        'endDate': endDate,
        'autoGeneratePeriods': autoGeneratePeriods,
      };
}

class TaxRateConfig {
  final int id;
  final String code;
  final String name;
  final double rate;
  final String taxType; // STANDARD, ZERO, EXEMPT, OUT_OF_SCOPE
  final bool isActive;

  const TaxRateConfig({
    this.id = 0,
    required this.code,
    required this.name,
    required this.rate,
    required this.taxType,
    this.isActive = true,
  });

  factory TaxRateConfig.fromJson(Map<String, dynamic> json) {
    return TaxRateConfig(
      id: (json['id'] as num?)?.toInt() ?? 0,
      code: json['code'] as String? ?? '',
      name: json['name'] as String? ?? '',
      rate: (json['rate'] as num?)?.toDouble() ?? 0.0,
      taxType: json['taxType'] as String? ?? 'STANDARD',
      isActive: json['isActive'] as bool? ?? true,
    );
  }
}

class TaxRateRequest {
  final String code;
  final String name;
  final String taxType;
  final double rate;

  const TaxRateRequest({
    required this.code,
    required this.name,
    required this.taxType,
    required this.rate,
  });

  Map<String, dynamic> toJson() => {
        'code': code.trim(),
        'name': name.trim(),
        'taxType': taxType,
        'rate': rate,
      };
}

class CurrencyItem {
  final String code;
  final String name;
  final String symbol;
  final int decimalPlaces;

  const CurrencyItem({
    required this.code,
    required this.name,
    required this.symbol,
    this.decimalPlaces = 2,
  });

  factory CurrencyItem.fromJson(Map<String, dynamic> json) {
    return CurrencyItem(
      code: json['code'] as String? ?? '',
      name: json['name'] as String? ?? '',
      symbol: json['symbol'] as String? ?? '',
      decimalPlaces: (json['decimalPlaces'] as num?)?.toInt() ?? 2,
    );
  }
}

class ExchangeRateItem {
  final int id;
  final String fromCurrency;
  final String toCurrency;
  final String rateDate;
  final double rate;

  const ExchangeRateItem({
    required this.id,
    required this.fromCurrency,
    required this.toCurrency,
    required this.rateDate,
    required this.rate,
  });

  factory ExchangeRateItem.fromJson(Map<String, dynamic> json) {
    return ExchangeRateItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      fromCurrency: json['fromCurrency'] as String? ?? '',
      toCurrency: json['toCurrency'] as String? ?? '',
      rateDate: json['rateDate'] as String? ?? '',
      rate: (json['rate'] as num?)?.toDouble() ?? 1.0,
    );
  }
}

class ExchangeRateRequest {
  final String fromCurrency;
  final String toCurrency;
  final String rateDate;
  final double rate;

  const ExchangeRateRequest({
    required this.fromCurrency,
    required this.toCurrency,
    required this.rateDate,
    required this.rate,
  });

  Map<String, dynamic> toJson() => {
        'fromCurrency': fromCurrency,
        'toCurrency': toCurrency,
        'rateDate': rateDate,
        'rate': rate,
      };
}

class SettingsBankAccount {
  final int id;
  final String name;
  final String? bankName;
  final String? iban;
  final String currencyCode;
  final String accountKind;
  final int glAccountId;

  const SettingsBankAccount({
    required this.id,
    required this.name,
    this.bankName,
    this.iban,
    required this.currencyCode,
    required this.accountKind,
    required this.glAccountId,
  });

  factory SettingsBankAccount.fromJson(Map<String, dynamic> json) {
    return SettingsBankAccount(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name'] as String? ?? '',
      bankName: json['bankName'] as String?,
      iban: json['iban'] as String?,
      currencyCode: json['currencyCode'] as String? ?? 'AED',
      accountKind: json['accountKind'] as String? ?? 'BANK',
      glAccountId: (json['glAccountId'] as num?)?.toInt() ?? 0,
    );
  }
}

class SettingsExpenseCategory {
  final int id;
  final String name;
  final int accountId;
  final double? limitPerClaim;
  final bool receiptRequired;

  const SettingsExpenseCategory({
    required this.id,
    required this.name,
    required this.accountId,
    this.limitPerClaim,
    this.receiptRequired = true,
  });

  factory SettingsExpenseCategory.fromJson(Map<String, dynamic> json) {
    return SettingsExpenseCategory(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name'] as String? ?? '',
      accountId: (json['accountId'] as num?)?.toInt() ?? 0,
      limitPerClaim: (json['limitPerClaim'] as num?)?.toDouble(),
      receiptRequired: json['receiptRequired'] as bool? ?? true,
    );
  }
}

class SettingsWarehouse {
  final int id;
  final String code;
  final String name;
  final String? address;
  final bool isDefault;

  const SettingsWarehouse({
    required this.id,
    required this.code,
    required this.name,
    this.address,
    this.isDefault = false,
  });

  factory SettingsWarehouse.fromJson(Map<String, dynamic> json) {
    return SettingsWarehouse(
      id: (json['id'] as num?)?.toInt() ?? 0,
      code: json['code'] as String? ?? '',
      name: json['name'] as String? ?? '',
      address: json['address'] as String?,
      isDefault: json['isDefault'] as bool? ?? false,
    );
  }
}

class SettingsCrmStage {
  final int id;
  final String name;
  final int sortOrder;
  final int probabilityPct;
  final String stageType; // OPEN, WON, LOST

  const SettingsCrmStage({
    required this.id,
    required this.name,
    required this.sortOrder,
    required this.probabilityPct,
    required this.stageType,
  });

  factory SettingsCrmStage.fromJson(Map<String, dynamic> json) {
    return SettingsCrmStage(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name'] as String? ?? '',
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
      probabilityPct: (json['probabilityPct'] as num?)?.toInt() ?? 0,
      stageType: json['stageType'] as String? ?? 'OPEN',
    );
  }
}

class NumberSeriesItem {
  final int id;
  final String docType;
  final String prefix;
  final int nextNumber;
  final int padding;

  const NumberSeriesItem({
    required this.id,
    required this.docType,
    required this.prefix,
    required this.nextNumber,
    required this.padding,
  });

  String get sample => '$prefix${nextNumber.toString().padLeft(padding, '0')}';

  factory NumberSeriesItem.fromJson(Map<String, dynamic> json) {
    return NumberSeriesItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      docType: json['docType'] as String? ?? '',
      prefix: json['prefix'] as String? ?? '',
      nextNumber: (json['nextNumber'] as num?)?.toInt() ?? 1,
      padding: (json['padding'] as num?)?.toInt() ?? 4,
    );
  }
}

class AuditLogItem {
  final int id;
  final int? userId;
  final String userName;
  final String entityName;
  final int entityId;
  final String action;
  final String? oldValues;
  final String? newValues;
  final String? ipAddress;
  final String createdAt;

  const AuditLogItem({
    required this.id,
    this.userId,
    required this.userName,
    required this.entityName,
    required this.entityId,
    required this.action,
    this.oldValues,
    this.newValues,
    this.ipAddress,
    required this.createdAt,
  });

  factory AuditLogItem.fromJson(Map<String, dynamic> json) {
    return AuditLogItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      userId: (json['userId'] as num?)?.toInt(),
      userName: json['userName'] as String? ?? 'System',
      entityName: json['entityName'] as String? ?? '',
      entityId: (json['entityId'] as num?)?.toInt() ?? 0,
      action: json['action'] as String? ?? '',
      oldValues: json['oldValues'] as String?,
      newValues: json['newValues'] as String?,
      ipAddress: json['ipAddress'] as String?,
      createdAt: json['createdAt'] as String? ?? '',
    );
  }
}

class SettingsItemCategory {
  final int id;
  final String name;
  final int? parentId;
  final String? parentName;
  final int? incomeAccountId;
  final int? inventoryAccountId;
  final int? cogsAccountId;

  const SettingsItemCategory({
    required this.id,
    required this.name,
    this.parentId,
    this.parentName,
    this.incomeAccountId,
    this.inventoryAccountId,
    this.cogsAccountId,
  });

  factory SettingsItemCategory.fromJson(Map<String, dynamic> json) {
    return SettingsItemCategory(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name'] as String? ?? '',
      parentId: (json['parentId'] as num?)?.toInt(),
      parentName: json['parentName'] as String?,
      incomeAccountId: (json['incomeAccountId'] as num?)?.toInt(),
      inventoryAccountId: (json['inventoryAccountId'] as num?)?.toInt(),
      cogsAccountId: (json['cogsAccountId'] as num?)?.toInt(),
    );
  }
}
