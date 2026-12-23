import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/dio_client.dart';
import '../../../../core/api/endpoints.dart';
import '../../../accounting/data/models/account_model.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../models/settings_models.dart';

final settingsServiceProvider = Provider<SettingsService>((ref) {
  return SettingsService(dioClient: ref.read(dioClientProvider));
});

class SettingsService {
  final DioClient dioClient;

  SettingsService({required this.dioClient});

  // =========================================================================
  // COMPANY PROFILE & LOGO
  // =========================================================================

  /// GET /api/v1/companies/current
  Future<CompanyProfile> getCompanyProfile() async {
    final resp = await dioClient.dio.get(Endpoints.companyCurrent);
    return CompanyProfile.fromJson(
      Map<String, dynamic>.from(resp.data as Map),
    );
  }

  /// PUT /api/v1/companies/current
  Future<CompanyProfile> updateCompanyProfile(
    CompanyUpdateRequest request, {
    List<int>? logoBytes,
    String? logoFilename,
  }) async {
    if (logoBytes != null && logoBytes.isNotEmpty) {
      final formData = FormData.fromMap({
        'data': MultipartFile.fromString(
          jsonEncode(request.toJson()),
          contentType: DioMediaType('application', 'json'),
        ),
        'logoFile': MultipartFile.fromBytes(
          logoBytes,
          filename: logoFilename ?? 'company_logo.png',
        ),
      });
      final resp = await dioClient.dio.put(
        Endpoints.companyCurrent,
        data: formData,
      );
      return CompanyProfile.fromJson(
        Map<String, dynamic>.from(resp.data as Map),
      );
    }

    final resp = await dioClient.dio.put(
      Endpoints.companyCurrent,
      data: request.toJson(),
    );
    return CompanyProfile.fromJson(
      Map<String, dynamic>.from(resp.data as Map),
    );
  }

  /// GET /api/v1/companies/current/logo
  Future<Uint8List?> getCompanyLogo() async {
    try {
      final resp = await dioClient.dio.get<List<int>>(
        Endpoints.companyCurrentLogo,
        options: Options(responseType: ResponseType.bytes),
      );
      final bytes = resp.data;
      if (bytes == null || bytes.isEmpty) return null;
      return Uint8List.fromList(bytes);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      rethrow;
    }
  }

  // =========================================================================
  // ZATCA PHASE 2
  // =========================================================================

  /// GET /api/v1/zatca/status
  Future<ZatcaStatusInfo> getZatcaStatus() async {
    final resp = await dioClient.dio.get(Endpoints.zatcaStatus);
    return ZatcaStatusInfo.fromJson(
      Map<String, dynamic>.from(resp.data as Map),
    );
  }

  /// POST /api/v1/zatca/onboard
  Future<ZatcaStatusInfo> onboardZatca(String otp) async {
    final resp = await dioClient.dio.post(
      Endpoints.zatcaOnboard,
      data: {'otp': otp.trim()},
    );
    return ZatcaStatusInfo.fromJson(
      Map<String, dynamic>.from(resp.data as Map),
    );
  }

  /// POST /api/v1/zatca/renew
  Future<ZatcaStatusInfo> renewZatcaCsid(String otp) async {
    final resp = await dioClient.dio.post(
      Endpoints.zatcaRenew,
      data: {'otp': otp.trim()},
    );
    return ZatcaStatusInfo.fromJson(
      Map<String, dynamic>.from(resp.data as Map),
    );
  }

  // =========================================================================
  // USERS
  // =========================================================================

  /// GET /api/v1/users
  Future<SettingsPage<SettingsUser>> getUsers({
    int page = 0,
    int size = 50,
  }) async {
    final resp = await dioClient.dio.get(
      Endpoints.users,
      queryParameters: {'page': page, 'size': size},
    );
    return SettingsPage.fromDynamic(
      resp.data,
      SettingsUser.fromJson,
      defaultPageSize: size,
    );
  }

  /// POST /api/v1/users
  Future<SettingsUser> createUser(CreateUserRequest request) async {
    final resp = await dioClient.dio.post(
      Endpoints.users,
      data: request.toJson(),
    );
    return SettingsUser.fromJson(Map<String, dynamic>.from(resp.data as Map));
  }

  /// PUT /api/v1/users/{id}
  Future<SettingsUser> updateUser(int id, UpdateUserRequest request) async {
    final resp = await dioClient.dio.put(
      '${Endpoints.users}/$id',
      data: request.toJson(),
    );
    return SettingsUser.fromJson(Map<String, dynamic>.from(resp.data as Map));
  }

  // =========================================================================
  // ROLES & PERMISSIONS
  // =========================================================================

  /// GET /api/v1/roles
  Future<List<RoleItem>> getRoles() async {
    final resp = await dioClient.dio.get(Endpoints.roles);
    return SettingsPage.fromDynamic(resp.data, RoleItem.fromJson).content;
  }

  /// POST /api/v1/roles
  Future<RoleItem> createRole(RoleRequest request) async {
    final resp = await dioClient.dio.post(
      Endpoints.roles,
      data: request.toJson(),
    );
    return RoleItem.fromJson(Map<String, dynamic>.from(resp.data as Map));
  }

  /// PUT /api/v1/roles/{id}
  Future<RoleItem> updateRole(int id, RoleRequest request) async {
    final resp = await dioClient.dio.put(
      '${Endpoints.roles}/$id',
      data: request.toJson(),
    );
    return RoleItem.fromJson(Map<String, dynamic>.from(resp.data as Map));
  }

  /// GET /api/v1/roles/permissions
  Future<List<PermissionItem>> getAllPermissions() async {
    final resp = await dioClient.dio.get(Endpoints.rolePermissions);
    return SettingsPage.fromDynamic(resp.data, PermissionItem.fromJson).content;
  }

  // =========================================================================
  // FISCAL YEARS & PERIODS
  // =========================================================================

  /// GET /api/v1/fiscal-years
  Future<List<FiscalYearItem>> getFiscalYears() async {
    final resp = await dioClient.dio.get(Endpoints.fiscalYears);
    return SettingsPage.fromDynamic(resp.data, FiscalYearItem.fromJson).content;
  }

  /// POST /api/v1/fiscal-years
  Future<FiscalYearItem> createFiscalYear(
    CreateFiscalYearRequest request,
  ) async {
    final resp = await dioClient.dio.post(
      Endpoints.fiscalYears,
      data: request.toJson(),
    );
    return FiscalYearItem.fromJson(
      Map<String, dynamic>.from(resp.data as Map),
    );
  }

  /// POST /api/v1/fiscal-periods/{id}/close
  Future<FiscalPeriodItem> closeFiscalPeriod(int periodId) async {
    final resp = await dioClient.dio.post(
      '${Endpoints.fiscalPeriods}/$periodId/close',
      data: const <String, dynamic>{},
    );
    return FiscalPeriodItem.fromJson(
      Map<String, dynamic>.from(resp.data as Map),
    );
  }

  /// POST /api/v1/fiscal-periods/{id}/lock
  Future<FiscalPeriodItem> lockFiscalPeriod(int periodId) async {
    final resp = await dioClient.dio.post(
      '${Endpoints.fiscalPeriods}/$periodId/lock',
      data: const <String, dynamic>{},
    );
    return FiscalPeriodItem.fromJson(
      Map<String, dynamic>.from(resp.data as Map),
    );
  }

  // =========================================================================
  // MASTER SETUP: BANKS, TAXES, CURRENCIES, CATEGORIES, WAREHOUSES, STAGES, SERIES, AUDIT
  // =========================================================================

  /// GET /api/v1/accounts
  Future<List<Account>> getAccounts({int size = 200}) async {
    final resp = await dioClient.dio.get(
      Endpoints.accounts,
      queryParameters: {'page': 0, 'size': size},
    );
    return SettingsPage.fromDynamic(resp.data, Account.fromJson).content;
  }

  /// GET /api/v1/bank-accounts?activeOnly=false
  Future<List<SettingsBankAccount>> getBankAccounts() async {
    final resp = await dioClient.dio.get(
      Endpoints.bankAccounts,
      queryParameters: {'activeOnly': false},
    );
    return SettingsPage.fromDynamic(
      resp.data,
      SettingsBankAccount.fromJson,
    ).content;
  }

  /// POST /api/v1/bank-accounts
  Future<SettingsBankAccount> createBankAccount({
    required String name,
    String? bankName,
    String? iban,
    required String currencyCode,
    required String accountKind,
    required int glAccountId,
  }) async {
    final resp = await dioClient.dio.post(
      Endpoints.bankAccounts,
      data: {
        'name': name.trim(),
        if (bankName != null && bankName.trim().isNotEmpty)
          'bankName': bankName.trim(),
        if (iban != null && iban.trim().isNotEmpty) 'iban': iban.trim(),
        'currencyCode': currencyCode.trim().toUpperCase(),
        'accountKind': accountKind,
        'glAccountId': glAccountId,
      },
    );
    return SettingsBankAccount.fromJson(
      Map<String, dynamic>.from(resp.data as Map),
    );
  }

  /// GET /api/v1/tax-rates
  Future<List<TaxRateConfig>> getTaxRates() async {
    final resp = await dioClient.dio.get(Endpoints.taxRates);
    return SettingsPage.fromDynamic(resp.data, TaxRateConfig.fromJson).content;
  }

  /// POST /api/v1/tax-rates
  Future<TaxRateConfig> createTaxRate(TaxRateRequest request) async {
    final resp = await dioClient.dio.post(
      Endpoints.taxRates,
      data: request.toJson(),
    );
    return TaxRateConfig.fromJson(
      Map<String, dynamic>.from(resp.data as Map),
    );
  }

  /// GET /api/v1/currencies
  Future<List<CurrencyItem>> getCurrencies() async {
    final resp = await dioClient.dio.get(Endpoints.currencies);
    return SettingsPage.fromDynamic(resp.data, CurrencyItem.fromJson).content;
  }

  /// GET /api/v1/currencies/exchange-rates
  Future<List<ExchangeRateItem>> getExchangeRates() async {
    final resp = await dioClient.dio.get(Endpoints.exchangeRates);
    return SettingsPage.fromDynamic(
      resp.data,
      ExchangeRateItem.fromJson,
    ).content;
  }

  /// POST /api/v1/currencies/exchange-rates
  Future<ExchangeRateItem> setExchangeRate(ExchangeRateRequest request) async {
    final resp = await dioClient.dio.post(
      Endpoints.exchangeRates,
      data: request.toJson(),
    );
    return ExchangeRateItem.fromJson(
      Map<String, dynamic>.from(resp.data as Map),
    );
  }

  /// GET /api/v1/expense-categories/all
  Future<List<SettingsExpenseCategory>> getExpenseCategories() async {
    final resp = await dioClient.dio.get(Endpoints.expenseCategoriesAll);
    return SettingsPage.fromDynamic(
      resp.data,
      SettingsExpenseCategory.fromJson,
    ).content;
  }

  /// POST /api/v1/expense-categories
  Future<SettingsExpenseCategory> createExpenseCategory({
    required String name,
    required int accountId,
    double? limitPerClaim,
    bool receiptRequired = true,
  }) async {
    final resp = await dioClient.dio.post(
      Endpoints.expenseCategories,
      data: {
        'name': name.trim(),
        'accountId': accountId,
        'limitPerClaim': ?limitPerClaim,
        'receiptRequired': receiptRequired,
      },
    );
    return SettingsExpenseCategory.fromJson(
      Map<String, dynamic>.from(resp.data as Map),
    );
  }

  /// GET /api/v1/warehouses
  Future<List<SettingsWarehouse>> getWarehouses() async {
    final resp = await dioClient.dio.get(Endpoints.warehouses);
    return SettingsPage.fromDynamic(
      resp.data,
      SettingsWarehouse.fromJson,
    ).content;
  }

  /// POST /api/v1/warehouses
  Future<SettingsWarehouse> createWarehouse({
    required String code,
    required String name,
    String? address,
    bool isDefault = false,
  }) async {
    final resp = await dioClient.dio.post(
      Endpoints.warehouses,
      data: {
        'code': code.trim(),
        'name': name.trim(),
        if (address != null && address.trim().isNotEmpty)
          'address': address.trim(),
        'isDefault': isDefault,
      },
    );
    return SettingsWarehouse.fromJson(
      Map<String, dynamic>.from(resp.data as Map),
    );
  }

  /// GET /api/v1/crm/stages
  Future<List<SettingsCrmStage>> getCrmStages() async {
    final resp = await dioClient.dio.get(Endpoints.crmStages);
    final list = SettingsPage.fromDynamic(
      resp.data,
      SettingsCrmStage.fromJson,
    ).content;
    list.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return list;
  }

  /// POST /api/v1/crm/stages
  Future<SettingsCrmStage> createCrmStage({
    required String name,
    required int sortOrder,
    required int probabilityPct,
    required String stageType,
  }) async {
    final resp = await dioClient.dio.post(
      Endpoints.crmStages,
      data: {
        'name': name.trim(),
        'sortOrder': sortOrder,
        'probabilityPct': probabilityPct,
        'stageType': stageType,
      },
    );
    return SettingsCrmStage.fromJson(
      Map<String, dynamic>.from(resp.data as Map),
    );
  }

  /// GET /api/v1/number-series
  Future<List<NumberSeriesItem>> getNumberSeries() async {
    final resp = await dioClient.dio.get(Endpoints.numberSeries);
    return SettingsPage.fromDynamic(
      resp.data,
      NumberSeriesItem.fromJson,
    ).content;
  }

  /// PUT /api/v1/number-series/{id}
  Future<NumberSeriesItem> updateNumberSeries(
    int id, {
    required String prefix,
    required int nextNumber,
    required int padding,
  }) async {
    final resp = await dioClient.dio.put(
      '${Endpoints.numberSeries}/$id',
      data: {
        'prefix': prefix.trim(),
        'nextNumber': nextNumber,
        'padding': padding,
      },
    );
    return NumberSeriesItem.fromJson(
      Map<String, dynamic>.from(resp.data as Map),
    );
  }

  /// GET /api/v1/item-categories
  Future<List<SettingsItemCategory>> getItemCategories() async {
    final resp = await dioClient.dio.get(Endpoints.itemCategories);
    return SettingsPage.fromDynamic(
      resp.data,
      SettingsItemCategory.fromJson,
    ).content;
  }

  /// POST /api/v1/item-categories
  Future<SettingsItemCategory> createItemCategory({
    required String name,
    int? parentId,
    int? incomeAccountId,
    int? inventoryAccountId,
    int? cogsAccountId,
  }) async {
    final resp = await dioClient.dio.post(
      Endpoints.itemCategories,
      data: {
        'name': name.trim(),
        'parentId': ?parentId,
        'incomeAccountId': ?incomeAccountId,
        'inventoryAccountId': ?inventoryAccountId,
        'cogsAccountId': ?cogsAccountId,
      },
    );
    return SettingsItemCategory.fromJson(
      Map<String, dynamic>.from(resp.data as Map),
    );
  }

  /// PUT /api/v1/item-categories/{id}
  Future<SettingsItemCategory> updateItemCategory(
    int id, {
    required String name,
    int? parentId,
    int? incomeAccountId,
    int? inventoryAccountId,
    int? cogsAccountId,
  }) async {
    final resp = await dioClient.dio.put(
      '${Endpoints.itemCategories}/$id',
      data: {
        'name': name.trim(),
        'parentId': ?parentId,
        'incomeAccountId': ?incomeAccountId,
        'inventoryAccountId': ?inventoryAccountId,
        'cogsAccountId': ?cogsAccountId,
      },
    );
    return SettingsItemCategory.fromJson(
      Map<String, dynamic>.from(resp.data as Map),
    );
  }

  /// DELETE /api/v1/item-categories/{id}
  Future<void> deleteItemCategory(int id) async {
    await dioClient.dio.delete('${Endpoints.itemCategories}/$id');
  }

  /// GET /api/v1/audit-logs
  Future<SettingsPage<AuditLogItem>> getAuditLogs({
    String? entity,
    String? action,
    String? from,
    String? to,
    int page = 0,
    int size = 25,
  }) async {
    final resp = await dioClient.dio.get(
      Endpoints.auditLogs,
      queryParameters: {
        'page': page,
        'size': size,
        if (entity != null && entity.trim().isNotEmpty) 'entity': entity.trim(),
        if (action != null && action.trim().isNotEmpty) 'action': action.trim(),
        if (from != null && from.trim().isNotEmpty) 'from': from.trim(),
        if (to != null && to.trim().isNotEmpty) 'to': to.trim(),
      },
    );
    return SettingsPage.fromDynamic(
      resp.data,
      AuditLogItem.fromJson,
      defaultPageSize: size,
    );
  }
}
