import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:intl/intl.dart';
import '../../../../core/api/dio_client.dart';
import '../../../../core/api/endpoints.dart';
import '../../../../core/services/file_download_service.dart';
import '../models/report_models.dart';

class ReportService {
  final DioClient? dioClient;
  final Dio? _dio;

  ReportService({this.dioClient, Dio? dio}) : _dio = dio ?? dioClient?.dio;

  static const List<ReportTypeConfig> availableReports = [
    ReportTypeConfig(
      code: 'pnl',
      title: 'Statement of Profit or Loss',
      category: 'Financial Statements',
      description:
          'Revenue, Cost of Goods Sold (COGS), operating overheads, and net profit margins',
    ),
    ReportTypeConfig(
      code: 'balance-sheet',
      title: 'Statement of Financial Position (Balance Sheet)',
      category: 'Financial Statements',
      description:
          'Current assets, fixed equipment, liabilities, and owners equity',
    ),
    ReportTypeConfig(
      code: 'general-ledger',
      title: 'General Ledger',
      category: 'General Ledger',
      description:
          'Detailed chronological transaction register with running balance per GL account',
    ),
    ReportTypeConfig(
      code: 'trial-balance',
      title: 'Trial Balance',
      category: 'General Ledger',
      description:
          'Comprehensive listing of all debit and credit account balances verifying equilibrium',
    ),
    ReportTypeConfig(
      code: 'ar-ageing',
      title: 'Aged Receivables (AR)',
      category: 'Cash Flow & Credit',
      description:
          'Outstanding customer balances bucketed into 0-30, 31-60, 61-90, and 90+ days',
    ),
    ReportTypeConfig(
      code: 'ap-ageing',
      title: 'Aged Payables (AP)',
      category: 'Cash Flow & Credit',
      description: 'Vendor bills awaiting payment bucketed by due date ageing',
    ),
    ReportTypeConfig(
      code: 'vat-return',
      title: 'VAT 201 Return',
      category: 'Tax & Compliance',
      description:
          'Standard rated supplies (5%), zero-rated supplies, and recoverable input VAT',
    ),
    ReportTypeConfig(
      code: 'stock-valuation',
      title: 'Inventory Stock Valuation',
      category: 'Operations',
      description:
          'Inventory valuation by warehouse using weighted average unit cost',
    ),
    ReportTypeConfig(
      code: 'stock-movement',
      title: 'Stock Movement',
      category: 'Operations',
      description:
          'Inward receipts, adjustments, transfers, and delivery notes log',
    ),
    ReportTypeConfig(
      code: 'pipeline-forecast',
      title: 'Pipeline Forecast',
      category: 'Sales & CRM',
      description:
          'Probability-weighted opportunity forecasting by sales stage',
    ),
    ReportTypeConfig(
      code: 'expense-analysis',
      title: 'Expense Analysis',
      category: 'Management',
      description:
          'Corporate and employee reimbursement spend broken down by category, employee, and cost center',
    ),
  ];

  static String normalizeCode(String code) {
    if (code == 'profit-loss') return 'pnl';
    return code;
  }

  static String endpointSegment(String code) {
    if (code == 'pnl' || code == 'profit-loss') return 'profit-loss';
    return code;
  }

  Future<FinancialReportData> getFinancialReport({
    required String reportCode,
    String fromDate = '01-Jan-2026',
    String toDate = '31-Oct-2026',
    String? asOfDate,
    String compareOption = 'None',
    String costCenter = 'All Cost Centers',
    int? costCenterId,
    int? accountId,
    int? itemId,
    int? warehouseId,
    String groupBy = 'category',
    int? ownerId,
  }) async {
    final normalized = normalizeCode(reportCode);
    final effectiveAsOf = asOfDate ?? toDate;
    final showComparative =
        compareOption.isNotEmpty && compareOption != 'None';

    final dio = _dio;
    if (dio == null) {
      throw StateError('API client is not initialized.');
    }

    final pathSegment = endpointSegment(normalized);
    final queryParams = <String, dynamic>{
      if (normalized == 'pnl' ||
          normalized == 'vat-return' ||
          normalized == 'general-ledger' ||
          normalized == 'stock-movement' ||
          normalized == 'pipeline-forecast' ||
          normalized == 'expense-analysis') ...{
        'from': fromDate,
        'to': toDate,
      },
      if (normalized == 'balance-sheet' ||
          normalized == 'trial-balance' ||
          normalized == 'ar-ageing' ||
          normalized == 'ap-ageing' ||
          normalized == 'stock-valuation')
        'asOf': effectiveAsOf,
      if (showComparative &&
          (normalized == 'pnl' || normalized == 'balance-sheet'))
        'compare': compareOption == 'Prior Year'
            ? 'PRIOR_YEAR'
            : compareOption == 'Prior Period'
                ? 'PRIOR_PERIOD'
                : compareOption,
      if (normalized == 'pnl' && costCenterId != null)
        'costCenterId': costCenterId,
      if (normalized == 'general-ledger' && accountId != null)
        'accountId': accountId,
      if (normalized == 'stock-movement' && itemId != null) 'itemId': itemId,
      if (normalized == 'stock-valuation' && warehouseId != null)
        'warehouseId': warehouseId,
      if (normalized == 'expense-analysis') 'groupBy': groupBy,
      if (normalized == 'pipeline-forecast' && ownerId != null)
        'ownerId': ownerId,
    };

    final response = await dio.get(
      '${Endpoints.reports}/$pathSegment',
      queryParameters: queryParams,
    );
    if (response.data is Map) {
      final parsed = _parseApiReport(
        normalized,
        Map<String, dynamic>.from(response.data as Map),
        showComparative: showComparative,
      );
      if (parsed != null) return parsed;
    }

    throw StateError('Unexpected response format from $pathSegment report.');
  }

  FinancialReportData? _parseApiReport(
    String code,
    Map<String, dynamic> json, {
    bool showComparative = false,
  }) {
    final currency = json['baseCurrency'] as String? ?? 'AED';
    List<ReportRow> mapLines(dynamic raw) {
      if (raw is! List) return const [];
      return raw.whereType<Map>().map((e) {
        final m = Map<String, dynamic>.from(e);
        final accCode = m['accountCode']?.toString();
        final accName = m['accountName']?.toString() ??
            m['customerName']?.toString() ??
            m['vendorName']?.toString() ??
            m['stageName']?.toString() ??
            m['groupName']?.toString() ??
            m['itemName']?.toString() ??
            '';
        return ReportRow(
          accountId: (m['accountId'] as num?)?.toInt(),
          accountCode: accCode,
          accountName:
              accCode != null && accCode.isNotEmpty && !accName.startsWith(accCode)
                  ? '$accCode $accName'
                  : accName,
          currentAmount:
              (m['amount'] as num? ?? m['totalBalance'] as num? ?? m['closingBalance'] as num? ?? m['totalValue'] as num? ?? m['debit'] as num? ?? 0.0)
                  .toDouble(),
          comparativeAmount:
              (m['compareAmount'] as num? ?? m['overdue'] as num? ?? m['credit'] as num? ?? m['weightedValue'] as num?)
                  ?.toDouble(),
          changePercentage: (m['changePct'] as num?)?.toDouble(),
          indentLevel: 1,
        );
      }).toList();
    }

    switch (code) {
      case 'pnl':
        if (json['revenueLines'] == null && json['expenseLines'] == null) {
          return null;
        }
        return FinancialReportData(
          reportCode: 'pnl',
          reportTitle: 'Statement of Profit or Loss',
          periodDescription:
              'For the period ${json['fromDate'] ?? ''} to ${json['toDate'] ?? ''} ($currency)',
          currentColumnHeader: 'Current Period',
          comparativeColumnHeader: 'Comparative Period',
          showComparative: showComparative,
          sections: [
            ReportSection(
              title: 'OPERATING REVENUE',
              rows: [
                ...mapLines(json['revenueLines']),
                ReportRow(
                  accountName: 'Total Revenue',
                  currentAmount: (json['totalRevenue'] as num?)?.toDouble() ?? 0,
                  comparativeAmount:
                      (json['totalRevenueCompare'] as num?)?.toDouble(),
                  isTotal: true,
                ),
              ],
            ),
            ReportSection(
              title: 'COST OF GOODS SOLD',
              rows: [
                ...mapLines(json['cogsLines']),
                ReportRow(
                  accountName: 'Total Cost of Goods Sold',
                  currentAmount: (json['totalCogs'] as num?)?.toDouble() ?? 0,
                  comparativeAmount:
                      (json['totalCogsCompare'] as num?)?.toDouble(),
                  isTotal: true,
                ),
                ReportRow(
                  accountName: 'Gross Profit',
                  currentAmount: (json['grossProfit'] as num?)?.toDouble() ?? 0,
                  comparativeAmount:
                      (json['grossProfitCompare'] as num?)?.toDouble(),
                  isTotal: true,
                  isMajor: true,
                ),
              ],
            ),
            ReportSection(
              title: 'OPERATING EXPENSES',
              rows: [
                ...mapLines(json['expenseLines']),
                ReportRow(
                  accountName: 'Total Operating Expenses',
                  currentAmount:
                      (json['totalExpenses'] as num?)?.toDouble() ?? 0,
                  comparativeAmount:
                      (json['totalExpensesCompare'] as num?)?.toDouble(),
                  isTotal: true,
                ),
                ReportRow(
                  accountName: 'Net Profit / (Loss)',
                  currentAmount: (json['netProfit'] as num?)?.toDouble() ?? 0,
                  comparativeAmount:
                      (json['netProfitCompare'] as num?)?.toDouble(),
                  isTotal: true,
                  isHighlight: true,
                ),
              ],
            ),
          ],
        );
      case 'balance-sheet':
        if (json['currentAssets'] == null) return null;
        final retainedEarnings =
            (json['retainedEarnings'] as num?)?.toDouble() ?? 0.0;
        final netIncomeYtd =
            (json['netIncomeYearToDate'] as num?)?.toDouble() ?? 0.0;
        final balanced = json['balanced'] as bool? ?? true;
        return FinancialReportData(
          reportCode: 'balance-sheet',
          reportTitle: 'Statement of Financial Position (Balance Sheet)',
          periodDescription: 'As of Date: ${json['asOfDate'] ?? ''} ($currency)',
          accountColumnHeader: 'Classification & Account',
          currentColumnHeader: 'Balance ($currency)',
          showComparative: false,
          isBalanced: balanced,
          statusBannerText: balanced
              ? '✓ Statement of Financial Position is balanced (Assets = Liabilities + Equity)'
              : '⚠ Imbalance detected in Balance Sheet',
          sections: [
            ReportSection(
              title: 'Current Assets',
              rows: [
                ...mapLines(json['currentAssets']),
                ReportRow(
                  accountName: 'Total Current Assets',
                  currentAmount:
                      (json['totalCurrentAssets'] as num?)?.toDouble() ?? 0,
                  isTotal: true,
                ),
              ],
            ),
            ReportSection(
              title: 'Non-Current Assets',
              rows: [
                ...mapLines(json['nonCurrentAssets']),
                ReportRow(
                  accountName: 'Total Non-Current Assets',
                  currentAmount:
                      (json['totalNonCurrentAssets'] as num?)?.toDouble() ?? 0,
                  isTotal: true,
                ),
                ReportRow(
                  accountName: 'Total Assets',
                  currentAmount: (json['totalAssets'] as num?)?.toDouble() ?? 0,
                  isTotal: true,
                  isMajor: true,
                ),
              ],
            ),
            ReportSection(
              title: 'Current Liabilities',
              rows: [
                ...mapLines(json['currentLiabilities']),
                ReportRow(
                  accountName: 'Total Current Liabilities',
                  currentAmount:
                      (json['totalCurrentLiabilities'] as num?)?.toDouble() ??
                          0,
                  isTotal: true,
                ),
              ],
            ),
            ReportSection(
              title: 'Non-Current Liabilities',
              rows: [
                ...mapLines(json['nonCurrentLiabilities']),
                ReportRow(
                  accountName: 'Total Non-Current Liabilities',
                  currentAmount:
                      (json['totalNonCurrentLiabilities'] as num?)
                              ?.toDouble() ??
                          0,
                  isTotal: true,
                ),
              ],
            ),
            ReportSection(
              title: 'EQUITY & RESERVES',
              rows: [
                ...mapLines(json['equityLines']),
                if (retainedEarnings != 0)
                  ReportRow(
                    accountCode: '3200',
                    accountName: 'Retained Earnings',
                    currentAmount: retainedEarnings,
                    indentLevel: 1,
                  ),
                ReportRow(
                  accountName: 'Net Income Year-To-Date',
                  currentAmount: netIncomeYtd,
                  indentLevel: 1,
                ),
                ReportRow(
                  accountName: 'Total Equity',
                  currentAmount: (json['totalEquity'] as num?)?.toDouble() ?? 0,
                  isTotal: true,
                ),
                ReportRow(
                  accountName: 'Total Liabilities & Equity',
                  currentAmount:
                      (json['totalLiabilitiesAndEquity'] as num?)?.toDouble() ??
                          0,
                  isTotal: true,
                  isHighlight: true,
                ),
              ],
            ),
          ],
        );
      case 'trial-balance':
        if (json['lines'] == null) return null;
        final tbLines = (json['lines'] as List).whereType<Map>().map((e) {
          final m = Map<String, dynamic>.from(e);
          final accCode = m['accountCode']?.toString();
          final accName = m['accountName']?.toString() ?? '';
          return ReportRow(
            accountId: (m['accountId'] as num?)?.toInt(),
            accountCode: accCode,
            accountName:
                accCode != null && accCode.isNotEmpty && !accName.startsWith(accCode)
                    ? '$accCode $accName'
                    : accName,
            currentAmount:
                (m['debitBalance'] as num? ?? m['debit'] as num? ?? 0.0)
                    .toDouble(),
            comparativeAmount:
                (m['creditBalance'] as num? ?? m['credit'] as num? ?? 0.0)
                    .toDouble(),
            indentLevel: 1,
          );
        }).toList();
        final isBalanced = json['isBalanced'] != false;
        return FinancialReportData(
          reportCode: 'trial-balance',
          reportTitle: 'Trial Balance',
          periodDescription:
              'As of ${json['asOfDate'] ?? ''} · $currency · ${isBalanced ? 'Balanced' : 'Out of Balance'}',
          currentColumnHeader: 'Debit ($currency)',
          comparativeColumnHeader: 'Credit ($currency)',
          sections: [
            ReportSection(
              title: 'Accounts',
              rows: [
                ...tbLines,
                ReportRow(
                  accountName: 'Trial Balance Totals',
                  currentAmount: (json['totalDebit'] as num?)?.toDouble() ?? 0,
                  comparativeAmount:
                      (json['totalCredit'] as num?)?.toDouble() ?? 0,
                  isTotal: true,
                  isHighlight: true,
                ),
              ],
            ),
          ],
        );
      case 'ar-ageing':
      case 'ap-ageing':
        final listKey = json['customers'] != null ? 'customers' : 'vendors';
        final rawRows = json[listKey];
        if (rawRows is! List) return null;
        final ageingRows = rawRows.whereType<Map>().map((e) {
          final m = Map<String, dynamic>.from(e);
          return ReportRow(
            accountCode: m['customerCode']?.toString() ?? m['vendorCode']?.toString(),
            accountName: m['customerName']?.toString() ??
                m['vendorName']?.toString() ??
                '',
            currentAmount:
                (m['totalOutstanding'] as num? ?? m['total'] as num? ?? 0.0)
                    .toDouble(),
            comparativeAmount:
                (m['daysOver90'] as num? ?? m['days90Plus'] as num?)?.toDouble(),
            indentLevel: 1,
          );
        }).toList();
        return FinancialReportData(
          reportCode: code,
          reportTitle: code == 'ar-ageing'
              ? 'Aged Receivables Summary'
              : 'Aged Payables Summary',
          periodDescription: 'As of ${json['asOfDate'] ?? ''} · $currency',
          currentColumnHeader: 'Total Outstanding ($currency)',
          comparativeColumnHeader: '90+ Days ($currency)',
          sections: [
            ReportSection(
              title: code == 'ar-ageing' ? 'Customers' : 'Vendors',
              rows: [
                ...ageingRows,
                if (json['grandTotal'] != null)
                  ReportRow(
                    accountName: 'Grand Total',
                    currentAmount:
                        (json['grandTotal'] as num?)?.toDouble() ?? 0.0,
                    comparativeAmount:
                        (json['totalOver90'] as num?)?.toDouble() ?? 0.0,
                    isTotal: true,
                    isHighlight: true,
                  ),
              ],
            ),
          ],
        );
      case 'general-ledger':
        final rawGlLines =
            json['lines'] ?? json['entries'] ?? json['transactions'];
        if (rawGlLines is! List) {
          return null;
        }
        final txs = rawGlLines;
        return FinancialReportData(
          reportCode: 'general-ledger',
          reportTitle: 'General Ledger',
          periodDescription:
              '${json['accountCode'] ?? ''} ${json['accountName'] ?? ''} (${json['fromDate'] ?? ''} to ${json['toDate'] ?? ''})',
          currentColumnHeader: 'Debit ($currency)',
          comparativeColumnHeader: 'Credit ($currency)',
          sections: [
            ReportSection(
              title: 'Ledger Entries',
              rows: [
                ReportRow(
                  accountName: 'Opening Balance',
                  currentAmount:
                      (json['openingBalance'] as num?)?.toDouble() ?? 0,
                  isTotal: true,
                ),
                ...txs.whereType<Map>().map((e) {
                  final m = Map<String, dynamic>.from(e);
                  return ReportRow(
                    accountCode: m['reference']?.toString() ??
                        m['entryNo']?.toString(),
                    accountName:
                        '${m['date'] ?? ''} • ${m['entryNo'] ?? ''} ${m['description'] ?? m['narration'] ?? ''}',
                    currentAmount: (m['debit'] as num?)?.toDouble() ?? 0.0,
                    comparativeAmount: (m['credit'] as num?)?.toDouble() ?? 0.0,
                    indentLevel: 1,
                  );
                }),
                ReportRow(
                  accountName: 'Closing Balance',
                  currentAmount:
                      (json['closingBalance'] as num?)?.toDouble() ?? 0,
                  isTotal: true,
                  isHighlight: true,
                ),
              ],
            ),
          ],
        );
      case 'vat-return':
        if (json['standardRatedSalesAmount'] == null &&
            json['totalOutputVat'] == null &&
            json['netVatDue'] == null) {
          return null;
        }
        return _buildVatReturnData(
          fromDate: json['fromDate']?.toString() ?? '',
          toDate: json['toDate']?.toString() ?? '',
          currency: currency,
          standardRatedSalesAmount:
              (json['standardRatedSalesAmount'] as num?)?.toDouble() ?? 0.0,
          standardRatedSalesVat:
              (json['standardRatedSalesVat'] as num?)?.toDouble() ?? 0.0,
          zeroRatedSalesAmount:
              (json['zeroRatedSalesAmount'] as num?)?.toDouble() ?? 0.0,
          exemptSalesAmount:
              (json['exemptSalesAmount'] as num?)?.toDouble() ?? 0.0,
          totalOutputVat: (json['totalOutputVat'] as num?)?.toDouble() ?? 0.0,
          standardRatedPurchasesAmount:
              (json['standardRatedPurchasesAmount'] as num?)?.toDouble() ?? 0.0,
          standardRatedPurchasesVat:
              (json['standardRatedPurchasesVat'] as num?)?.toDouble() ?? 0.0,
          totalInputVat: (json['totalInputVat'] as num?)?.toDouble() ?? 0.0,
          netVatDue: (json['netVatDue'] as num?)?.toDouble() ?? 0.0,
        );
      case 'stock-valuation':
        if (json['items'] == null && json['lines'] == null) return null;
        final rawItems = (json['lines'] ?? json['items']) as List;
        final mappedLines = rawItems
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        return _buildStockValuationData(
          warehouseName: json['warehouseName']?.toString() ?? 'All Warehouses',
          asOfDate: json['asOfDate']?.toString() ?? '',
          currency: currency,
          lines: mappedLines,
          totalItems:
              (json['totalItems'] as num?)?.toInt() ?? mappedLines.length,
          totalValuation:
              (json['totalValuation'] as num? ?? json['totalStockValue'] as num?)
                      ?.toDouble() ??
                  0.0,
        );
      case 'stock-movement':
        if (json['movements'] == null) return null;
        final movs = json['movements'] as List;
        return FinancialReportData(
          reportCode: 'stock-movement',
          reportTitle: 'Stock Movement',
          periodDescription:
              '${json['fromDate'] ?? ''} to ${json['toDate'] ?? ''}',
          currentColumnHeader: 'Qty In',
          comparativeColumnHeader: 'Qty Out',
          sections: [
            ReportSection(
              title: json['itemName']?.toString() ?? 'Item Movements',
              rows: [
                ReportRow(
                  accountName: 'Opening Stock',
                  currentAmount: (json['openingQty'] as num?)?.toDouble() ?? 0,
                  isTotal: true,
                ),
                ...movs.whereType<Map>().map((e) {
                  final m = Map<String, dynamic>.from(e);
                  return ReportRow(
                    accountCode: m['reference']?.toString(),
                    accountName:
                        '${m['date'] ?? ''} • ${m['movementType'] ?? ''} (${m['warehouseName'] ?? ''})',
                    currentAmount: (m['qtyIn'] as num?)?.toDouble() ?? 0.0,
                    comparativeAmount: (m['qtyOut'] as num?)?.toDouble() ?? 0.0,
                    indentLevel: 1,
                  );
                }),
                ReportRow(
                  accountName: 'Closing Stock Qty',
                  currentAmount: (json['closingQty'] as num?)?.toDouble() ?? 0,
                  isTotal: true,
                  isHighlight: true,
                ),
              ],
            ),
          ],
        );
      case 'pipeline-forecast':
        if (json['stages'] == null) return null;
        final stages = json['stages'] as List;
        return FinancialReportData(
          reportCode: 'pipeline-forecast',
          reportTitle: 'Pipeline Forecast',
          periodDescription:
              '${json['fromDate'] ?? ''} to ${json['toDate'] ?? ''} · $currency',
          currentColumnHeader: 'Total Value ($currency)',
          comparativeColumnHeader: 'Weighted ($currency)',
          sections: [
            ReportSection(
              title: 'Sales Stages',
              rows: [
                ...stages.whereType<Map>().map((e) {
                  final m = Map<String, dynamic>.from(e);
                  return ReportRow(
                    accountName:
                        '${m['stageName'] ?? ''} (${m['dealCount'] ?? m['opportunityCount'] ?? 0})',
                    currentAmount: (m['totalValue'] as num?)?.toDouble() ?? 0.0,
                    comparativeAmount:
                        (m['weightedValue'] as num?)?.toDouble() ?? 0.0,
                    indentLevel: 1,
                  );
                }),
                ReportRow(
                  accountName: 'Total Pipeline Forecast',
                  currentAmount:
                      (json['totalPipelineValue'] as num?)?.toDouble() ?? 0.0,
                  comparativeAmount:
                      (json['totalWeightedValue'] as num?)?.toDouble() ?? 0.0,
                  isTotal: true,
                  isHighlight: true,
                ),
              ],
            ),
          ],
        );
      case 'expense-analysis':
        if (json['groups'] == null) return null;
        final groups = json['groups'] as List;
        return FinancialReportData(
          reportCode: 'expense-analysis',
          reportTitle: 'Expense Analysis',
          periodDescription:
              '${json['fromDate'] ?? ''} to ${json['toDate'] ?? ''} · $currency',
          currentColumnHeader: 'Total ($currency)',
          comparativeColumnHeader: 'Reimbursable',
          sections: [
            ReportSection(
              title: 'Spend Breakdown',
              rows: [
                ...groups.whereType<Map>().map((e) {
                  final m = Map<String, dynamic>.from(e);
                  return ReportRow(
                    accountName:
                        '${m['groupName'] ?? ''} (${m['claimCount'] ?? 0})',
                    currentAmount:
                        (m['totalAmount'] as num?)?.toDouble() ?? 0.0,
                    comparativeAmount:
                        (m['reimbursableAmount'] as num?)?.toDouble() ?? 0.0,
                    indentLevel: 1,
                  );
                }),
                ReportRow(
                  accountName: 'Total Expenses',
                  currentAmount:
                      (json['grandTotal'] as num?)?.toDouble() ?? 0.0,
                  isTotal: true,
                  isHighlight: true,
                ),
              ],
            ),
          ],
        );
      default:
        return null;
    }
  }

  Future<List<ReportFilterOption>> fetchAccounts() async {
    try {
      final resp = await _dio?.get(
        Endpoints.accounts,
        queryParameters: {'page': 0, 'size': 200},
      );
      final list = resp?.data is Map
          ? (resp!.data['content'] as List? ?? const [])
          : (resp?.data is List ? resp!.data as List : const []);
      return list
          .whereType<Map>()
          .map(
            (e) => ReportFilterOption(
              id: (e['id'] as num?)?.toInt() ?? 0,
              label: '${e['code'] ?? ''} - ${e['name'] ?? ''}',
            ),
          )
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<List<ReportFilterOption>> fetchCostCenters() async {
    try {
      final resp = await _dio?.get(Endpoints.costCenters);
      final list = resp?.data is List
          ? resp!.data as List
          : (resp?.data is Map ? (resp!.data['content'] as List? ?? []) : []);
      return list
          .whereType<Map>()
          .map(
            (e) => ReportFilterOption(
              id: (e['id'] as num?)?.toInt() ?? 0,
              label: '${e['code'] ?? ''} - ${e['name'] ?? ''}',
            ),
          )
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<List<ReportFilterOption>> fetchWarehouses() async {
    try {
      final resp = await _dio?.get(Endpoints.warehouses);
      final list = resp?.data is List
          ? resp!.data as List
          : (resp?.data is Map ? (resp!.data['content'] as List? ?? const []) : const []);
      return list
          .whereType<Map>()
          .map(
            (e) => ReportFilterOption(
              id: (e['id'] as num?)?.toInt() ?? 0,
              label: e['name']?.toString() ?? '',
            ),
          )
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<List<ReportFilterOption>> fetchItems() async {
    try {
      final resp = await _dio?.get(
        Endpoints.items,
        queryParameters: {'page': 0, 'size': 100, 'active': true},
      );
      final list = resp?.data is Map
          ? (resp!.data['content'] as List? ?? const [])
          : (resp?.data is List ? resp!.data as List : const []);
      return list
          .whereType<Map>()
          .map(
            (e) => ReportFilterOption(
              id: (e['id'] as num?)?.toInt() ?? 0,
              label: '${e['sku'] ?? ''} - ${e['name'] ?? ''}',
            ),
          )
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<List<ReportFilterOption>> fetchUsers() async {
    try {
      final resp = await _dio?.get(
        Endpoints.users,
        queryParameters: {'page': 0, 'size': 100},
      );
      final list = resp?.data is Map
          ? (resp!.data['content'] as List? ?? const [])
          : (resp?.data is List ? resp!.data as List : const []);
      return list
          .whereType<Map>()
          .map(
            (e) => ReportFilterOption(
              id: (e['id'] as num?)?.toInt() ?? 0,
              label: e['fullName']?.toString() ?? '',
            ),
          )
          .toList();
    } catch (_) { return const []; }
  }


  FinancialReportData _buildVatReturnData({
    required String fromDate,
    required String toDate,
    String currency = 'AED',
    required double standardRatedSalesAmount,
    required double standardRatedSalesVat,
    required double zeroRatedSalesAmount,
    required double exemptSalesAmount,
    required double totalOutputVat,
    required double standardRatedPurchasesAmount,
    required double standardRatedPurchasesVat,
    required double totalInputVat,
    required double netVatDue,
  }) {
    return FinancialReportData(
      reportCode: 'vat-return',
      reportTitle: 'VAT 201 Return',
      periodDescription: 'Filter Period: $fromDate - $toDate',
      boxColumnHeader: 'Box #',
      accountColumnHeader: 'Description',
      currentColumnHeader: 'Taxable Amount ($currency)',
      comparativeColumnHeader: 'Tax ($currency)',
      sections: [
        ReportSection(
          title: 'VAT ON SALES AND ALL OTHER OUTPUTS',
          rows: [
            ReportRow(
              accountCode: 'Box 1a',
              accountName: 'Standard Rated Supplies (5%)',
              currentAmount: standardRatedSalesAmount,
              comparativeAmount: standardRatedSalesVat,
            ),
            const ReportRow(
              accountCode: 'Box 2',
              accountName: 'Supplies subject to the reverse charge provisions',
              currentAmount: 0.0,
              comparativeAmount: 0.0,
            ),
            ReportRow(
              accountCode: 'Box 3',
              accountName: 'Zero Rated Supplies (0%)',
              currentAmount: zeroRatedSalesAmount,
              showDashForComparative: true,
            ),
            ReportRow(
              accountCode: 'Box 4',
              accountName: 'Exempt Supplies',
              currentAmount: exemptSalesAmount,
              showDashForComparative: true,
            ),
            ReportRow(
              accountName: 'Total Output Tax Due',
              currentAmount: 0.0,
              comparativeAmount: totalOutputVat,
              hideCurrentAmount: true,
              isTotal: true,
            ),
          ],
        ),
        ReportSection(
          title: 'VAT ON EXPENSES AND ALL OTHER INPUTS',
          rows: [
            ReportRow(
              accountCode: 'Box 1g',
              accountName: 'Standard Rated Expenses (5%)',
              currentAmount: standardRatedPurchasesAmount,
              comparativeAmount: standardRatedPurchasesVat,
            ),
            ReportRow(
              accountName: 'Total Recoverable Input Tax',
              currentAmount: 0.0,
              comparativeAmount: totalInputVat,
              hideCurrentAmount: true,
              isTotal: true,
            ),
          ],
        ),
        ReportSection(
          title: '',
          rows: [
            ReportRow(
              accountName: 'BOX 13: NET VAT PAYABLE / (RECOVERABLE)',
              currentAmount: 0.0,
              comparativeAmount: netVatDue,
              hideCurrentAmount: true,
              isTotal: true,
              isHighlight: true,
            ),
          ],
        ),
      ],
    );
  }


  FinancialReportData _buildStockValuationData({
    required String warehouseName,
    required String asOfDate,
    String currency = 'AED',
    required List<Map<String, dynamic>> lines,
    required int totalItems,
    required double totalValuation,
  }) {
    final fmt = NumberFormat('#,##0.00', 'en_US');
    return FinancialReportData(
      reportCode: 'stock-valuation',
      reportTitle: 'Inventory Stock Valuation',
      periodDescription: 'Warehouse: $warehouseName | As of Date: $asOfDate',
      customColumns: [
        const ReportColumnDef(label: 'SKU Code', flex: 2, isBold: true),
        const ReportColumnDef(label: 'Item Name', flex: 4),
        const ReportColumnDef(label: 'Category', flex: 2),
        const ReportColumnDef(label: 'Warehouse', flex: 3),
        const ReportColumnDef(label: 'Qty On Hand', flex: 2, isNumeric: true),
        const ReportColumnDef(label: 'Avg Cost', flex: 2, isNumeric: true),
        ReportColumnDef(
          label: 'Total Stock Valuation ($currency)',
          flex: 3,
          isNumeric: true,
          isBold: true,
        ),
      ],
      sections: [
        ReportSection(
          title: '',
          rows: [
            ...lines.map((m) {
              final sku = m['sku']?.toString() ?? '';
              final name =
                  m['itemName']?.toString() ?? m['name']?.toString() ?? '';
              final cat = m['categoryName']?.toString() ?? 'General';
              final wh = m['warehouseName']?.toString() ?? warehouseName;
              final qty = (m['quantityOnHand'] as num? ??
                      m['qtyOnHand'] as num? ??
                      m['onHand'] as num? ??
                      0.0)
                  .toDouble();
              final unitCost = (m['unitCost'] as num? ??
                      m['avgCost'] as num? ??
                      (qty > 0
                          ? ((m['totalValue'] as num?)?.toDouble() ?? 0.0) / qty
                          : 0.0))
                  .toDouble();
              final totalVal = (m['totalValue'] as num?)?.toDouble() ?? 0.0;
              return ReportRow(
                accountCode: sku,
                accountName: name,
                currentAmount: totalVal,
                comparativeAmount: qty,
                cells: [
                  sku,
                  name,
                  cat,
                  wh,
                  fmt.format(qty),
                  fmt.format(unitCost),
                  fmt.format(totalVal),
                ],
              );
            }),
            ReportRow(
              accountName:
                  'GRAND TOTAL INVENTORY VALUATION ($totalItems items)',
              currentAmount: totalValuation,
              isTotal: true,
              isHighlight: true,
              cells: [
                'GRAND TOTAL INVENTORY VALUATION ($totalItems items)',
                '',
                '',
                '',
                '',
                '',
                fmt.format(totalValuation),
              ],
            ),
          ],
        ),
      ],
    );
  }


  /// Returns General Ledger drilldown lines for a specific account ID.
  Future<List<GlTransaction>> getGlTransactionsForAccount({
    int? accountId,
    String? fromDate,
    String? toDate,
  }) async {
    final dio = _dio;
    if (dio == null) {
      throw StateError('API client is not initialized.');
    }
    if (accountId == null) {
      return const [];
    }

    final res = await dio.get(
      Endpoints.generalLedger,
      queryParameters: {
        'accountId': accountId,
        if (fromDate != null && fromDate.isNotEmpty) 'from': fromDate,
        if (toDate != null && toDate.isNotEmpty) 'to': toDate,
      },
    );

    if (res.data is Map) {
      final map = Map<String, dynamic>.from(res.data as Map);
      final entries =
          (map['lines'] ?? map['entries'] ?? map['transactions']) as List?;
      if (entries != null) {
        return entries.whereType<Map>().map((e) {
          final m = Map<String, dynamic>.from(e);
          return GlTransaction(
            date: m['date']?.toString() ?? '',
            entryNo: m['entryNo']?.toString() ?? '',
            reference: m['reference']?.toString() ?? '',
            narration:
                m['description']?.toString() ?? m['narration']?.toString() ?? '',
            debit: (m['debit'] as num?)?.toDouble() ?? 0.0,
            credit: (m['credit'] as num?)?.toDouble() ?? 0.0,
            runningBalance: (m['runningBalance'] as num?)?.toDouble() ?? 0.0,
          );
        }).toList();
      }
    }
    return const [];
  }

  Future<({String fileName, Uint8List bytes})> exportReportBytes({
    required String reportCode,
    required String format,
    Map<String, dynamic>? additionalParams,
  }) async {
    final dio = _dio;
    if (dio == null) {
      throw StateError('API client is not initialized.');
    }
    final segment = endpointSegment(reportCode);
    final resp = await dio.get<List<int>>(
      '${Endpoints.reports}/$segment/export',
      queryParameters: {
        'format': format,
        ...?additionalParams,
      },
      options: Options(responseType: ResponseType.bytes),
    );
    final rawBytes = resp.data;
    if (rawBytes == null || rawBytes.isEmpty) {
      throw StateError('Empty export file returned by server.');
    }
    final disposition = resp.headers.value('content-disposition') ?? '';
    final match = RegExp(r'filename="([^"]+)"').firstMatch(disposition);
    final fileName = match?.group(1) ?? '$segment-report.$format';
    return (fileName: fileName, bytes: Uint8List.fromList(rawBytes));
  }

  Future<String> exportReport({
    required String reportCode,
    required String format,
    Map<String, dynamic>? additionalParams,
  }) async {
    final exported = await exportReportBytes(
      reportCode: reportCode,
      format: format,
      additionalParams: additionalParams,
    );
    final saved = await FileDownloadService.saveBytes(
      bytes: exported.bytes,
      fileName: exported.fileName,
    );
    return saved.fileName;
  }
}
