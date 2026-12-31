import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart' as legacy_provider;
import '../../../core/api/dio_client.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/services/file_download_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/presentation/providers/auth_provider.dart';
import '../data/models/report_models.dart';
import '../data/services/report_service.dart';
import 'widgets/gl_drilldown_modal.dart';

class ReportsViewerScreen extends ConsumerStatefulWidget {
  final ReportService? reportService;
  final String initialReportType;

  const ReportsViewerScreen({
    super.key,
    this.reportService,
    this.initialReportType = 'pnl',
  });

  @override
  ConsumerState<ReportsViewerScreen> createState() =>
      _ReportsViewerScreenState();
}

class _ReportsViewerScreenState extends ConsumerState<ReportsViewerScreen> {
  late ReportService _service;
  bool _serviceInitialized = false;
  late String _currentReportCode;
  FinancialReportData? _reportData;
  bool _isLoading = true;
  String? _errorMessage;

  String _fromDate = '${DateTime.now().year}-01-01';
  String _toDate = DateTime.now().toIso8601String().split('T').first;
  String _asOfDate = DateTime.now().toIso8601String().split('T').first;
  String _compareOption = 'None';
  int? _selectedCostCenterId;
  int? _selectedAccountId;
  int? _selectedItemId;
  int? _selectedWarehouseId;
  String _expenseGroupBy = 'category';
  int? _selectedOwnerId;

  List<ReportFilterOption> _accounts = const [];
  List<ReportFilterOption> _costCenters = const [];
  List<ReportFilterOption> _warehouses = const [];
  List<ReportFilterOption> _items = const [];
  List<ReportFilterOption> _users = const [];

  final NumberFormat _currencyFormat = NumberFormat('#,##0.00', 'en_US');

  bool get _usesDateRange => const {
        'pnl',
        'vat-return',
        'general-ledger',
        'stock-movement',
        'pipeline-forecast',
        'expense-analysis',
      }.contains(_currentReportCode);

  bool get _usesAsOfDate => const {
        'balance-sheet',
        'trial-balance',
        'ar-ageing',
        'ap-ageing',
        'stock-valuation',
      }.contains(_currentReportCode);

  @override
  void initState() {
    super.initState();
    _currentReportCode = ReportService.normalizeCode(widget.initialReportType);
  }

  @override
  void didUpdateWidget(covariant ReportsViewerScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextCode = ReportService.normalizeCode(widget.initialReportType);
    if (nextCode != _currentReportCode) {
      setState(() {
        _currentReportCode = nextCode;
        _reportData = null;
        _errorMessage = null;
      });
      _runReport();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_serviceInitialized) {
      _serviceInitialized = true;
      _service = _resolveReportService();
      _loadCatalogs();
      _runReport();
    }
  }

  ReportService _resolveReportService() {
    if (widget.reportService != null) return widget.reportService!;
    DioClient? resolvedDio;
    try {
      resolvedDio = ref.read(dioClientProvider);
    } catch (_) {
      try {
        resolvedDio =
            legacy_provider.Provider.of<DioClient>(context, listen: false);
      } catch (_) {
        resolvedDio = null;
      }
    }
    return ReportService(dioClient: resolvedDio);
  }

  String _extractError(Object error) {
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map && data['message'] != null) {
        return data['message'].toString();
      }
      if (error.message != null && error.message!.isNotEmpty) {
        return error.message!;
      }
    }
    return context.l10n.failedToLoadReportMsg;
  }

  Future<void> _loadCatalogs() async {
    final results = await Future.wait<List<ReportFilterOption>>([
      _service.fetchAccounts(),
      _service.fetchCostCenters(),
      _service.fetchWarehouses(),
      _service.fetchItems(),
      _service.fetchUsers(),
    ]);
    if (!mounted) return;
    setState(() {
      _accounts = results[0];
      _costCenters = results[1];
      _warehouses = results[2];
      _items = results[3];
      _users = results[4];
      if (_selectedAccountId == null && _accounts.isNotEmpty) {
        _selectedAccountId = _accounts.first.id;
      }
      if (_selectedItemId == null && _items.isNotEmpty) {
        _selectedItemId = _items.first.id;
      }
    });
  }

  Future<void> _runReport() async {
    final requestedCode = _currentReportCode;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final data = await _service.getFinancialReport(
        reportCode: requestedCode,
        fromDate: _fromDate,
        toDate: _toDate,
        asOfDate: _asOfDate,
        compareOption: _compareOption,
        costCenterId: _selectedCostCenterId,
        accountId: _selectedAccountId,
        itemId: _selectedItemId,
        warehouseId: _selectedWarehouseId,
        groupBy: _expenseGroupBy,
        ownerId: _selectedOwnerId,
      );
      if (!mounted || requestedCode != _currentReportCode) return;
      setState(() {
        _reportData = data;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted || requestedCode != _currentReportCode) return;
      setState(() {
        _isLoading = false;
        _errorMessage = _extractError(e);
      });
    }
  }

  void _onReportTypeChanged(String newCode) {
    final normalized = ReportService.normalizeCode(newCode);
    if (normalized == _currentReportCode) return;
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.go('/reports/${ReportService.endpointSegment(normalized)}');
      return;
    }
    setState(() {
      _currentReportCode = normalized;
      _reportData = null;
      _errorMessage = null;
    });
    _runReport();
  }

  void _openGlDrilldown(ReportRow row) {
    if (!row.isDrillable) return;
    showDialog(
      context: context,
      builder: (ctx) => GlDrilldownModal(
        accountId: row.accountId,
        accountCode: row.accountCode ?? '${row.accountId}',
        accountName: row.accountName,
        fromDate: _fromDate,
        toDate: _usesAsOfDate ? _asOfDate : _toDate,
        reportService: _service,
      ),
    );
  }

  Future<void> _handleExport(String format) async {
    final l10n = context.l10n;
    setState(() => _isLoading = true);
    try {
      final compareVal = _compareOption == 'Prior Year'
          ? 'PRIOR_YEAR'
          : _compareOption == 'Prior Period'
              ? 'PRIOR_PERIOD'
              : null;
      final exported = await _service.exportReportBytes(
        reportCode: _currentReportCode,
        format: format,
        additionalParams: {
          'from': _fromDate,
          'to': _toDate,
          'asOf': _asOfDate,
          'compare': ?compareVal,
          'costCenterId': ?_selectedCostCenterId,
          'accountId': ?_selectedAccountId,
          'itemId': ?_selectedItemId,
          'warehouseId': ?_selectedWarehouseId,
          if (_currentReportCode == 'expense-analysis')
            'groupBy': _expenseGroupBy,
          'ownerId': ?_selectedOwnerId,
        },
      );
      if (!mounted) return;
      setState(() => _isLoading = false);
      await FileDownloadService.saveAndShowSnackBar(
        context,
        bytes: exported.bytes,
        fileName: exported.fileName,
        messagePrefix: l10n.reportExportedMsg(format.toUpperCase()),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_extractError(e)),
          backgroundColor: const Color(0xFFDC2626),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    try {
      ref.watch(localeNotifierProvider);
    } catch (_) {}

    final currentConfig = ReportService.availableReports.firstWhere(
      (r) => r.code == _currentReportCode,
      orElse: () => ReportService.availableReports.first,
    );

    final isMobile = MediaQuery.of(context).size.width < 768;

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(isMobile ? 16 : 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(currentConfig),
            const SizedBox(height: 16),
            _buildControlsBar(),
            const SizedBox(height: 16),
            if (_isLoading)
              const ContainerLoadingPlaceholder()
            else if (_errorMessage != null)
              _buildErrorCard()
            else if (_reportData != null)
              _buildReportPaperSheet(),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorCard() {
    final l10n = context.l10n;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 38,
            color: Color(0xFFDC2626),
          ),
          const SizedBox(height: 10),
          Text(
            _errorMessage ?? l10n.failedToLoadReportMsg,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, color: Color(0xFF475569)),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: _runReport,
            icon: const Icon(Icons.refresh_rounded, size: 17),
            label: Text(l10n.retryLabel),
          ),
        ],
      ),
    );
  }

  String _localizedReportTitle(
    BuildContext context,
    String code,
    String fallback,
  ) {
    final l10n = context.l10n;
    switch (ReportService.normalizeCode(code)) {
      case 'pnl':
        return l10n.navProfitLossLabel;
      case 'balance-sheet':
        return l10n.balanceSheet;
      case 'vat-return':
        return l10n.vatReturn;
      case 'stock-valuation':
        return l10n.stockValuationTitle;
      case 'trial-balance':
        return l10n.trialBalance;
      case 'general-ledger':
        return l10n.generalLedgerEnquiry;
      default:
        return fallback;
    }
  }

  Widget _buildHeader(ReportTypeConfig config) {
    final l10n = context.l10n;
    final localizedTitle = _localizedReportTitle(
      context,
      config.code,
      config.title,
    );
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 16,
      runSpacing: 12,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                InkWell(
                  onTap: () => GoRouter.maybeOf(context)?.go('/dashboard'),
                  child: Text(
                    l10n.navExecutiveDashboardLabel,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF2563EB),
                    ),
                  ),
                ),
                const Text(
                  ' / ',
                  style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                ),
                InkWell(
                  onTap: () => GoRouter.maybeOf(context)?.go('/reports'),
                  child: Text(
                    l10n.navFinancialReportsLabel,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ),
                const Text(
                  ' / ',
                  style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                ),
                Text(
                  localizedTitle,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF0F172A),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              localizedTitle,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0F172A),
                letterSpacing: -0.3,
              ),
            ),
          ],
        ),
        Wrap(
          spacing: 10,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Container(
              height: 40,
              constraints: BoxConstraints(
                minWidth: 200,
                maxWidth: (MediaQuery.of(context).size.width - 32).clamp(
                  200.0,
                  280.0,
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: const Color(0xFFCBD5E1)),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _currentReportCode,
                  isExpanded: true,
                  icon: const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 18,
                    color: Color(0xFF475569),
                  ),
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1E293B),
                  ),
                  items: ReportService.availableReports
                      .map(
                        (r) => DropdownMenuItem<String>(
                          value: r.code,
                          child: Text(
                            _localizedReportTitle(context, r.code, r.title),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val != null) _onReportTypeChanged(val);
                  },
                ),
              ),
            ),
            ElevatedButton.icon(
              onPressed: _isLoading ? null : () => _handleExport('pdf'),
              icon: const Icon(Icons.description_outlined, size: 16),
              label: Text(l10n.exportPdf),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0284C7),
                foregroundColor: Colors.white,
                elevation: 0,
                minimumSize: const Size(0, 40),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
                textStyle: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            ElevatedButton.icon(
              onPressed: _isLoading ? null : () => _handleExport('xlsx'),
              icon: const Icon(Icons.table_chart_outlined, size: 16),
              label: Text(l10n.exportExcel),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF10B981),
                foregroundColor: Colors.white,
                elevation: 0,
                minimumSize: const Size(0, 40),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
                textStyle: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildControlsBar() {
    final l10n = context.l10n;
    final filterWidgets = <Widget>[
      if (_usesDateRange) ...[
        _buildLabeledFilter(
          label: l10n.fromDateLabel,
          child: _buildDatePickerField(
            isoDate: _fromDate,
            onPicked: (val) {
              setState(() => _fromDate = val);
              _runReport();
            },
          ),
        ),
        _buildLabeledFilter(
          label: l10n.toDateLabel,
          child: _buildDatePickerField(
            isoDate: _toDate,
            onPicked: (val) {
              setState(() => _toDate = val);
              _runReport();
            },
          ),
        ),
      ],
      if (_usesAsOfDate)
        _buildLabeledFilter(
          label: l10n.asOfDateLabel,
          child: _buildDatePickerField(
            isoDate: _asOfDate,
            onPicked: (val) {
              setState(() => _asOfDate = val);
              _runReport();
            },
          ),
        ),
      if (_currentReportCode == 'pnl' || _currentReportCode == 'balance-sheet')
        _buildLabeledFilter(
          label: l10n.comparePeriodFieldLabel,
          child: _buildCompareDropdown(),
        ),
      if (_currentReportCode == 'pnl')
        _buildLabeledFilter(
          label: l10n.costCenter,
          child: _buildCostCenterDropdown(),
        ),
      if (_currentReportCode == 'general-ledger')
        _buildLabeledFilter(
          label: 'Select Account',
          child: _buildAccountDropdown(),
        ),
      if (_currentReportCode == 'stock-movement')
        _buildLabeledFilter(
          label: l10n.selectItemFilterLabel,
          child: _buildItemDropdown(),
        ),
      if (_currentReportCode == 'stock-valuation')
        _buildLabeledFilter(
          label: l10n.warehouse,
          child: _buildWarehouseDropdown(),
        ),
      if (_currentReportCode == 'expense-analysis')
        _buildLabeledFilter(
          label: l10n.groupByFilterLabel,
          child: _buildGroupByDropdown(),
        ),
      if (_currentReportCode == 'pipeline-forecast')
        _buildLabeledFilter(
          label: l10n.filterByOwner,
          child: _buildOwnerDropdown(),
        ),
      _buildRunButton(),
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Wrap(
        spacing: 14,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.end,
        children: filterWidgets,
      ),
    );
  }

  Widget _buildLabeledFilter({
    required String label,
    required Widget child,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
            color: Color(0xFF475569),
          ),
        ),
        const SizedBox(height: 5),
        child,
      ],
    );
  }

  String _formatDisplayDate(String iso) {
    final dt = DateTime.tryParse(iso);
    if (dt == null) return iso;
    return DateFormat('dd - MM - yyyy').format(dt);
  }

  Widget _buildDatePickerField({
    required String isoDate,
    required ValueChanged<String> onPicked,
  }) {
    return InkWell(
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: DateTime.tryParse(isoDate) ?? DateTime.now(),
          firstDate: DateTime(2015),
          lastDate: DateTime(2035),
        );
        if (picked != null) {
          onPicked(picked.toIso8601String().split('T').first);
        }
      },
      borderRadius: BorderRadius.circular(6),
      child: Container(
        height: 40,
        constraints: const BoxConstraints(minWidth: 148),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: const Color(0xFFCBD5E1)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              _formatDisplayDate(isoDate),
              style: const TextStyle(
                fontSize: 13.5,
                color: Color(0xFF1E293B),
              ),
            ),
            const SizedBox(width: 12),
            const Icon(
              Icons.calendar_today_outlined,
              size: 14,
              color: Color(0xFF475569),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStyledDropdown<T>({
    required T value,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
  }) {
    final maxAllowedWidth = (MediaQuery.of(context).size.width - 72).clamp(180.0, 280.0);
    return Container(
      height: 40,
      constraints: BoxConstraints(maxWidth: maxAllowedWidth),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.border),
        color: Colors.white,
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isExpanded: false,
          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            size: 16,
            color: Color(0xFF64748B),
          ),
          style: const TextStyle(
            fontSize: 12.5,
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w500,
          ),
          selectedItemBuilder: (ctx) => items
              .map(
                (item) => Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: maxAllowedWidth - 44),
                    child: DefaultTextStyle.merge(
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                      child: item.child,
                    ),
                  ),
                ),
              )
              .toList(),
          items: items,
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _buildCompareDropdown() {
    return _buildStyledDropdown<String>(
      value: _compareOption,
      items: [
        DropdownMenuItem(
          value: 'None',
          child: Text(context.l10n.compareNone),
        ),
        DropdownMenuItem(
          value: 'Prior Year',
          child: Text(context.l10n.comparePriorYear),
        ),
        DropdownMenuItem(
          value: 'Prior Period',
          child: Text(context.l10n.comparePriorPeriod),
        ),
      ],
      onChanged: (val) {
        if (val != null) {
          setState(() => _compareOption = val);
          _runReport();
        }
      },
    );
  }

  Widget _buildCostCenterDropdown() {
    return _buildStyledDropdown<int?>(
      value: _costCenters.any((c) => c.id == _selectedCostCenterId)
          ? _selectedCostCenterId
          : null,
      items: [
        DropdownMenuItem<int?>(
          value: null,
          child: Text(context.l10n.allCostCenters),
        ),
        ..._costCenters.map(
          (c) => DropdownMenuItem<int?>(value: c.id, child: Text(c.label)),
        ),
      ],
      onChanged: (val) {
        setState(() => _selectedCostCenterId = val);
        _runReport();
      },
    );
  }

  Widget _buildAccountDropdown() {
    if (_accounts.isEmpty) return const SizedBox.shrink();
    return _buildStyledDropdown<int>(
      value: _accounts.any((a) => a.id == _selectedAccountId)
          ? _selectedAccountId!
          : _accounts.first.id,
      items: _accounts
          .map(
            (a) => DropdownMenuItem<int>(
              value: a.id,
              child: Text(a.label, overflow: TextOverflow.ellipsis),
            ),
          )
          .toList(),
      onChanged: (val) {
        if (val != null) {
          setState(() => _selectedAccountId = val);
          _runReport();
        }
      },
    );
  }

  Widget _buildItemDropdown() {
    if (_items.isEmpty) return const SizedBox.shrink();
    return _buildStyledDropdown<int>(
      value: _items.any((i) => i.id == _selectedItemId)
          ? _selectedItemId!
          : _items.first.id,
      items: _items
          .map(
            (i) => DropdownMenuItem<int>(
              value: i.id,
              child: Text(i.label, overflow: TextOverflow.ellipsis),
            ),
          )
          .toList(),
      onChanged: (val) {
        if (val != null) {
          setState(() => _selectedItemId = val);
          _runReport();
        }
      },
    );
  }

  Widget _buildWarehouseDropdown() {
    return _buildStyledDropdown<int?>(
      value: _warehouses.any((w) => w.id == _selectedWarehouseId)
          ? _selectedWarehouseId
          : null,
      items: [
        DropdownMenuItem<int?>(
          value: null,
          child: Text(context.l10n.allWarehousesLabel),
        ),
        ..._warehouses.map(
          (w) => DropdownMenuItem<int?>(value: w.id, child: Text(w.label)),
        ),
      ],
      onChanged: (val) {
        setState(() => _selectedWarehouseId = val);
        _runReport();
      },
    );
  }

  Widget _buildGroupByDropdown() {
    final l10n = context.l10n;
    return _buildStyledDropdown<String>(
      value: _expenseGroupBy,
      items: [
        DropdownMenuItem(value: 'category', child: Text(l10n.groupByCategory)),
        DropdownMenuItem(value: 'employee', child: Text(l10n.groupByEmployee)),
        DropdownMenuItem(
          value: 'costCenter',
          child: Text(l10n.groupByCostCenter),
        ),
      ],
      onChanged: (val) {
        if (val != null) {
          setState(() => _expenseGroupBy = val);
          _runReport();
        }
      },
    );
  }

  Widget _buildOwnerDropdown() {
    return _buildStyledDropdown<int?>(
      value: _users.any((u) => u.id == _selectedOwnerId)
          ? _selectedOwnerId
          : null,
      items: [
        DropdownMenuItem<int?>(
          value: null,
          child: Text(context.l10n.allOwnersLabel),
        ),
        ..._users.map(
          (u) => DropdownMenuItem<int?>(value: u.id, child: Text(u.label)),
        ),
      ],
      onChanged: (val) {
        setState(() => _selectedOwnerId = val);
        _runReport();
      },
    );
  }

  Widget _buildRunButton() {
    final l10n = context.l10n;
    return ElevatedButton(
      onPressed: _isLoading ? null : _runReport,
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF2563EB),
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        minimumSize: const Size(0, 40),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        elevation: 0,
      ),
      child: Text(
        _isLoading ? l10n.generatingBtn : l10n.runReport,
        style: const TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
    );
  }

  String _resolveBaseCurrency() {
    try {
      final c = ref.watch(authNotifierProvider).user?.company.currency;
      if (c != null && c.isNotEmpty) return c;
    } catch (_) {}
    return 'AED';
  }

  FinancialReportData _localizeReportData(
    BuildContext context,
    FinancialReportData data,
  ) {
    final l10n = context.l10n;
    final currency = _resolveBaseCurrency();

    if (data.reportCode == 'stock-valuation') {
      final selectedWarehouse = _warehouses
              .where((w) => w.id == _selectedWarehouseId)
              .firstOrNull
              ?.label ??
          l10n.allWarehousesLabel;
      final itemCount = data.sections.isNotEmpty
          ? data.sections.first.rows
              .where((r) => !r.isTotal && !r.isHighlight)
              .length
          : 0;
      return FinancialReportData(
        reportCode: data.reportCode,
        companyName: data.companyName,
        reportTitle: l10n.stockValuationTitle,
        periodDescription:
            l10n.warehouseAsOfSubtitle(selectedWarehouse, _asOfDate),
        boxColumnHeader: data.boxColumnHeader,
        accountColumnHeader: data.accountColumnHeader,
        currentColumnHeader: data.currentColumnHeader,
        comparativeColumnHeader: data.comparativeColumnHeader,
        showComparative: data.showComparative,
        isBalanced: data.isBalanced,
        statusBannerText: data.statusBannerText,
        customColumns: [
          ReportColumnDef(label: l10n.skuCodeCol, flex: 2, isBold: true),
          ReportColumnDef(label: l10n.itemNameCol, flex: 4),
          ReportColumnDef(label: l10n.category, flex: 2),
          ReportColumnDef(label: l10n.warehouse, flex: 3),
          ReportColumnDef(label: l10n.qtyOnHandCol, flex: 2, isNumeric: true),
          ReportColumnDef(label: l10n.avgCostCol, flex: 2, isNumeric: true),
          ReportColumnDef(
            label: l10n.totalValuationCol(currency),
            flex: 3,
            isNumeric: true,
            isBold: true,
          ),
        ],
        sections: data.sections
            .map(
              (s) => ReportSection(
                title: s.title,
                rows: s.rows
                    .map(
                      (r) => (r.isTotal || r.isHighlight)
                          ? ReportRow(
                              accountId: r.accountId,
                              accountCode: r.accountCode,
                              accountName:
                                  l10n.grandTotalValuationLabel(itemCount),
                              currentAmount: r.currentAmount,
                              comparativeAmount: r.comparativeAmount,
                              changePercentage: r.changePercentage,
                              isSectionHeader: r.isSectionHeader,
                              isTotal: r.isTotal,
                              isMajor: r.isMajor,
                              isHighlight: r.isHighlight,
                              hideCurrentAmount: r.hideCurrentAmount,
                              showDashForComparative: r.showDashForComparative,
                              indentLevel: r.indentLevel,
                              cells: [
                                l10n.grandTotalValuationLabel(itemCount),
                                '',
                                '',
                                '',
                                '',
                                '',
                                if (r.cells != null && r.cells!.isNotEmpty)
                                  r.cells!.last
                                else
                                  _currencyFormat.format(r.currentAmount),
                              ],
                            )
                          : (r.cells != null && r.cells!.length >= 7)
                              ? ReportRow(
                                  accountId: r.accountId,
                                  accountCode: r.accountCode,
                                  accountName: r.accountName,
                                  currentAmount: r.currentAmount,
                                  comparativeAmount: r.comparativeAmount,
                                  changePercentage: r.changePercentage,
                                  isSectionHeader: r.isSectionHeader,
                                  isTotal: r.isTotal,
                                  isMajor: r.isMajor,
                                  isHighlight: r.isHighlight,
                                  hideCurrentAmount: r.hideCurrentAmount,
                                  showDashForComparative:
                                      r.showDashForComparative,
                                  indentLevel: r.indentLevel,
                                  cells: [
                                    r.cells![0],
                                    r.cells![1],
                                    r.cells![2] == 'General'
                                        ? l10n.uncategorized
                                        : r.cells![2],
                                    r.cells![3] == 'All Warehouses'
                                        ? l10n.allWarehousesLabel
                                        : r.cells![3],
                                    r.cells![4],
                                    r.cells![5],
                                    r.cells![6],
                                  ],
                                )
                              : r,
                    )
                    .toList(),
              ),
            )
            .toList(),
      );
    }

    if (data.reportCode == 'pnl') {
      String mapPnlLabel(String label) {
        switch (label) {
          case 'OPERATING REVENUE':
          case 'Revenue':
          case 'Operating Revenue':
            return l10n.operatingRevenueSection;
          case 'Total Revenue':
            return l10n.totalRevenueRow;
          case 'COST OF GOODS SOLD':
          case 'Cost of Goods Sold':
            return l10n.cogsSection;
          case 'Total Cost of Goods Sold':
            return l10n.totalCogsRow;
          case 'Gross Profit':
            return l10n.grossProfitRow;
          case 'OPERATING EXPENSES':
          case 'Operating Expenses':
            return l10n.operatingExpensesSection;
          case 'Total Operating Expenses':
            return l10n.totalOperatingExpensesRow;
          case 'Net Profit / (Loss)':
            return l10n.netProfitLossRow;
          default:
            return label;
        }
      }

      return FinancialReportData(
        reportCode: data.reportCode,
        companyName: data.companyName,
        reportTitle: l10n.statementOfProfitOrLossTitle,
        periodDescription: l10n.filterPeriodLabel(_fromDate, _toDate),
        boxColumnHeader: data.boxColumnHeader,
        accountColumnHeader: l10n.colAccount,
        currentColumnHeader: l10n.currentPeriodCol(currency),
        comparativeColumnHeader: l10n.priorPeriodCol(currency),
        showComparative: data.showComparative,
        isBalanced: data.isBalanced,
        statusBannerText: data.statusBannerText,
        customColumns: data.customColumns,
        sections: data.sections
            .map(
              (s) => ReportSection(
                title: mapPnlLabel(s.title),
                rows: s.rows
                    .map(
                      (r) => ReportRow(
                        accountId: r.accountId,
                        accountCode: r.accountCode,
                        accountName: mapPnlLabel(r.accountName),
                        currentAmount: r.currentAmount,
                        comparativeAmount: r.comparativeAmount,
                        changePercentage: r.changePercentage,
                        isSectionHeader: r.isSectionHeader,
                        isTotal: r.isTotal,
                        isMajor: r.isMajor,
                        isHighlight: r.isHighlight,
                        hideCurrentAmount: r.hideCurrentAmount,
                        showDashForComparative: r.showDashForComparative,
                        indentLevel: r.indentLevel,
                        cells: r.cells,
                      ),
                    )
                    .toList(),
              ),
            )
            .toList(),
      );
    }

    if (data.reportCode == 'balance-sheet') {
      String mapBsLabel(String label) {
        switch (label) {
          case 'Current Assets':
            return l10n.currentAssetsSection;
          case 'Total Current Assets':
            return l10n.totalCurrentAssetsRow;
          case 'Non-Current Assets':
            return l10n.nonCurrentAssetsSection;
          case 'Total Non-Current Assets':
            return l10n.totalNonCurrentAssetsRow;
          case 'Total Assets':
            return l10n.totalAssetsRow;
          case 'Current Liabilities':
            return l10n.currentLiabilitiesSection;
          case 'Total Current Liabilities':
            return l10n.totalCurrentLiabilitiesRow;
          case 'Non-Current Liabilities':
            return l10n.nonCurrentLiabilitiesSection;
          case 'Total Non-Current Liabilities':
            return l10n.totalNonCurrentLiabilitiesRow;
          case 'EQUITY & RESERVES':
            return l10n.equityReservesSection;
          case 'Retained Earnings':
            return l10n.retainedEarningsRow;
          case 'Net Income Year-To-Date':
            return l10n.netIncomeYtdRow;
          case 'Total Equity':
            return l10n.totalEquityRow;
          case 'Total Liabilities & Equity':
            return l10n.totalLiabilitiesEquityRow;
          default:
            return label;
        }
      }

      return FinancialReportData(
        reportCode: data.reportCode,
        companyName: data.companyName,
        reportTitle: l10n.balanceSheetTitle,
        periodDescription: l10n.asOfDateCurrencySubtitle(_asOfDate, currency),
        boxColumnHeader: data.boxColumnHeader,
        accountColumnHeader: l10n.classificationAccountCol,
        currentColumnHeader: l10n.balanceCurrencyCol(currency),
        comparativeColumnHeader: data.comparativeColumnHeader,
        showComparative: data.showComparative,
        isBalanced: data.isBalanced,
        statusBannerText: (data.isBalanced ?? true)
            ? l10n.bsBalancedBanner
            : l10n.bsImbalancedBanner,
        customColumns: data.customColumns,
        sections: data.sections
            .map(
              (s) => ReportSection(
                title: mapBsLabel(s.title),
                rows: s.rows
                    .map(
                      (r) => ReportRow(
                        accountId: r.accountId,
                        accountCode: r.accountCode,
                        accountName: mapBsLabel(r.accountName),
                        currentAmount: r.currentAmount,
                        comparativeAmount: r.comparativeAmount,
                        changePercentage: r.changePercentage,
                        isSectionHeader: r.isSectionHeader,
                        isTotal: r.isTotal,
                        isMajor: r.isMajor,
                        isHighlight: r.isHighlight,
                        hideCurrentAmount: r.hideCurrentAmount,
                        showDashForComparative: r.showDashForComparative,
                        indentLevel: r.indentLevel,
                        cells: r.cells,
                      ),
                    )
                    .toList(),
              ),
            )
            .toList(),
      );
    }

    if (data.reportCode != 'vat-return') return data;

    String mapLabel(String label) {
      switch (label) {
        case 'VAT ON SALES AND ALL OTHER OUTPUTS':
          return l10n.vatOnSalesSection;
        case 'Standard Rated Supplies (5%)':
          return l10n.vatStandardRatedSupplies;
        case 'Supplies subject to the reverse charge provisions':
          return l10n.vatReverseChargeSupplies;
        case 'Zero Rated Supplies (0%)':
          return l10n.vatZeroRatedSupplies;
        case 'Exempt Supplies':
          return l10n.vatExemptSupplies;
        case 'Total Output Tax Due':
          return l10n.vatTotalOutputTaxDue;
        case 'VAT ON EXPENSES AND ALL OTHER INPUTS':
          return l10n.vatOnExpensesSection;
        case 'Standard Rated Expenses (5%)':
          return l10n.vatStandardRatedExpenses;
        case 'Total Recoverable Input Tax':
          return l10n.vatTotalRecoverableInputTax;
        case 'BOX 13: NET VAT PAYABLE / (RECOVERABLE)':
          return l10n.vatBox13NetVat;
        default:
          return label;
      }
    }

    String mapBoxCode(String? code) {
      if (code == null || code.isEmpty) return '';
      if (code.startsWith('Box ')) {
        return '${l10n.vatBoxPrefix} ${code.substring(4)}';
      }
      return code;
    }

    return FinancialReportData(
      reportCode: data.reportCode,
      companyName: data.companyName,
      reportTitle: l10n.vatReturn,
      periodDescription: l10n.filterPeriodLabel(_fromDate, _toDate),
      boxColumnHeader: l10n.vatBoxNoHeader,
      accountColumnHeader: l10n.description,
      currentColumnHeader: l10n.vatTaxableAmountHeader(currency),
      comparativeColumnHeader: l10n.vatTaxHeader(currency),
      showComparative: data.showComparative,
      isBalanced: data.isBalanced,
      statusBannerText: data.statusBannerText,
      customColumns: data.customColumns,
      sections: data.sections
          .map(
            (s) => ReportSection(
              title: mapLabel(s.title),
              rows: s.rows
                  .map(
                    (r) => ReportRow(
                      accountId: r.accountId,
                      accountCode: mapBoxCode(r.accountCode),
                      accountName: mapLabel(r.accountName),
                      currentAmount: r.currentAmount,
                      comparativeAmount: r.comparativeAmount,
                      changePercentage: r.changePercentage,
                      isSectionHeader: r.isSectionHeader,
                      isTotal: r.isTotal,
                      isMajor: r.isMajor,
                      isHighlight: r.isHighlight,
                      hideCurrentAmount: r.hideCurrentAmount,
                      showDashForComparative: r.showDashForComparative,
                      indentLevel: r.indentLevel,
                      cells: r.cells,
                    ),
                  )
                  .toList(),
            ),
          )
          .toList(),
    );
  }

  Widget _buildReportPaperSheet() {
    final data = _localizeReportData(context, _reportData!);
    final isMobile = MediaQuery.of(context).size.width < 768;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      padding: EdgeInsets.all(isMobile ? 16 : 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.only(bottom: 16),
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: Color(0xFFE2E8F0), width: 2),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  data.reportTitle,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  data.periodDescription,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          isMobile
              ? _buildMobileCardsView(data)
              : (data.customColumns != null
                  ? _buildCustomTable(data)
                  : _buildStatementTable(data)),
          if (data.statusBannerText != null) ...[
            const SizedBox(height: 20),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: (data.isBalanced ?? true)
                    ? const Color(0xFFDCFCE7)
                    : const Color(0xFFFEE2E2),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: (data.isBalanced ?? true)
                      ? const Color(0xFFBBF7D0)
                      : const Color(0xFFFECACA),
                ),
              ),
              child: Text(
                data.statusBannerText!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: (data.isBalanced ?? true)
                      ? const Color(0xFF166534)
                      : const Color(0xFF991B1B),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAccountNameWidget(
    ReportRow row, {
    TextStyle? nameStyle,
  }) {
    final code = row.accountCode;
    if (code != null && code.isNotEmpty) {
      final cleanName = row.accountName.startsWith('$code ')
          ? row.accountName.substring(code.length + 1)
          : row.accountName;
      return Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '$code  ',
              style: const TextStyle(
                fontFamily: 'monospace',
                fontWeight: FontWeight.w600,
                color: Color(0xFF2563EB),
                fontSize: 13.5,
              ),
            ),
            TextSpan(
              text: cleanName,
              style: nameStyle ??
                  const TextStyle(
                    fontSize: 13.5,
                    color: Color(0xFF334155),
                  ),
            ),
          ],
        ),
        overflow: TextOverflow.ellipsis,
      );
    }
    return Text(
      row.accountName,
      overflow: TextOverflow.ellipsis,
      style: nameStyle ??
          const TextStyle(
            fontSize: 13.5,
            color: Color(0xFF334155),
          ),
    );
  }

  Widget _buildMobileCardsView(FinancialReportData data) {
    final showCompare = data.showComparative;
    final isBoxTable = data.boxColumnHeader != null;
    final customCols = data.customColumns;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final section in data.sections) ...[
          if (section.title.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              margin: const EdgeInsets.only(top: 12, bottom: 6),
              decoration: const BoxDecoration(
                color: Color(0xFFF8FAFC),
                border: Border(
                  bottom: BorderSide(color: Color(0xFFCBD5E1)),
                ),
              ),
              child: Text(
                section.title,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1E293B),
                ),
              ),
            ),
          for (final row in section.rows)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Material(
                color: row.isMajor
                    ? const Color(0xFFF1F5F9)
                    : row.isHighlight
                        ? const Color(0xFFF8FAFC)
                        : Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                  side: BorderSide(
                    color: row.isHighlight
                        ? const Color(0xFF0F172A)
                        : row.isMajor
                            ? const Color(0xFF94A3B8)
                            : const Color(0xFFE2E8F0),
                    width: (row.isHighlight || row.isMajor) ? 1.5 : 1,
                  ),
                ),
                child: ListTile(
                dense: true,
                onTap: (!isBoxTable && customCols == null && row.isDrillable)
                    ? () => _openGlDrilldown(row)
                    : null,
                title: customCols != null && row.cells != null
                    ? Text(
                        row.isHighlight || row.isTotal
                            ? row.accountName
                            : '${row.cells![0]} · ${row.cells!.length > 1 ? row.cells![1] : ''}',
                        style: TextStyle(
                          fontSize: row.isHighlight ? 14 : 13.5,
                          fontWeight:
                              (row.isTotal || row.isMajor || row.isHighlight)
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                          color: const Color(0xFF0F172A),
                        ),
                      )
                    : isBoxTable
                        ? Text(
                            row.accountCode != null &&
                                    row.accountCode!.isNotEmpty
                                ? '${row.accountCode} · ${row.accountName}'
                                : row.accountName,
                            style: TextStyle(
                              fontSize: row.isHighlight ? 14 : 13.5,
                              fontWeight:
                                  (row.isTotal || row.isMajor || row.isHighlight)
                                      ? FontWeight.w700
                                      : FontWeight.w600,
                              color: const Color(0xFF0F172A),
                            ),
                          )
                        : _buildAccountNameWidget(
                            row,
                            nameStyle: TextStyle(
                              fontSize: row.isHighlight ? 14.5 : 13.5,
                              fontWeight:
                                  (row.isTotal || row.isMajor || row.isHighlight)
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                              color: const Color(0xFF0F172A),
                            ),
                          ),
                subtitle: customCols != null &&
                        row.cells != null &&
                        !row.isHighlight &&
                        !row.isTotal &&
                        row.cells!.length >= 6
                    ? Text(
                        '${row.cells![2]} · ${row.cells![3]} · ${context.l10n.qtyShortLabel}: ${row.cells![4]} × ${row.cells![5]}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF64748B),
                        ),
                      )
                    : isBoxTable
                        ? (!row.hideCurrentAmount
                            ? Text(
                                '${data.currentColumnHeader}: ${_currencyFormat.format(row.currentAmount)}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF64748B),
                                ),
                              )
                            : null)
                        : (showCompare && row.comparativeAmount != null)
                            ? Text(
                                '${data.comparativeColumnHeader}: ${_currencyFormat.format(row.comparativeAmount!)}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF64748B),
                                ),
                              )
                            : null,
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      customCols != null && row.cells != null
                          ? row.cells!.last
                          : isBoxTable
                              ? (row.showDashForComparative
                                  ? '-'
                                  : _currencyFormat
                                      .format(row.comparativeAmount ?? 0))
                              : _currencyFormat.format(row.currentAmount),
                      style: TextStyle(
                        fontSize: row.isHighlight ? 14.5 : 13.5,
                        fontWeight: FontWeight.w700,
                        color: row.isHighlight && customCols == null
                            ? (isBoxTable
                                ? ((row.comparativeAmount ?? 0) >= 0
                                    ? const Color(0xFF2563EB)
                                    : const Color(0xFF10B981))
                                : (row.currentAmount >= 0
                                    ? const Color(0xFF10B981)
                                    : const Color(0xFFEF4444)))
                            : const Color(0xFF0F172A),
                      ),
                    ),
                    if (customCols == null &&
                        !isBoxTable &&
                        showCompare &&
                        row.changePercentage != null)
                      Text(
                        '${row.changePercentage!.toStringAsFixed(1)}%',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: row.changePercentage! >= 0
                              ? const Color(0xFF10B981)
                              : const Color(0xFFEF4444),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            ),
        ],
      ],
    );
  }

  Widget _buildCustomTable(FinancialReportData data) {
    final cols = data.customColumns!;
    return LayoutBuilder(
      builder: (context, constraints) {
        final minWidth = (cols.length * 125.0).clamp(640.0, 960.0);
        final effectiveWidth =
            constraints.maxWidth > minWidth ? constraints.maxWidth : minWidth;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: effectiveWidth,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 11,
                  ),
                  decoration: const BoxDecoration(
                    color: Color(0xFFF8FAFC),
                    border: Border(
                      bottom: BorderSide(color: Color(0xFFCBD5E1), width: 2),
                    ),
                  ),
                  child: Row(
                    children: [
                      for (final col in cols)
                        Expanded(
                          flex: col.flex,
                          child: Text(
                            col.label,
                            textAlign:
                                col.isNumeric ? TextAlign.end : TextAlign.center,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF475569),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                for (final section in data.sections)
                  for (final row in section.rows)
                    if (row.isHighlight || row.isTotal)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          vertical: 12,
                          horizontal: 12,
                        ),
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          border: Border(
                            top: BorderSide(color: Color(0xFF0F172A), width: 2),
                            bottom: BorderSide(color: Color(0xFF0F172A), width: 3),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              flex: cols
                                  .take(cols.length - 1)
                                  .fold<int>(0, (s, c) => s + c.flex),
                              child: Text(
                                row.accountName,
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                            ),
                            Expanded(
                              flex: cols.last.flex,
                              child: Text(
                                row.cells?.last ??
                                    _currencyFormat.format(row.currentAmount),
                                textAlign: TextAlign.end,
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      Container(
                        padding: const EdgeInsets.symmetric(
                          vertical: 10,
                          horizontal: 12,
                        ),
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          border: Border(
                            bottom: BorderSide(color: Color(0xFFF1F5F9)),
                          ),
                        ),
                        child: Row(
                          children: [
                            for (var i = 0; i < cols.length; i++)
                              Expanded(
                                flex: cols[i].flex,
                                child: Text(
                                  (row.cells != null && i < row.cells!.length)
                                      ? row.cells![i]
                                      : '',
                                  textAlign: cols[i].isNumeric
                                      ? TextAlign.end
                                      : TextAlign.start,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: cols[i].isBold
                                        ? FontWeight.w700
                                        : FontWeight.w400,
                                    color: cols[i].isBold
                                        ? const Color(0xFF0F172A)
                                        : const Color(0xFF334155),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatementTable(FinancialReportData data) {
    final showCompare = data.showComparative;
    final isBoxTable = data.boxColumnHeader != null;
    return LayoutBuilder(
      builder: (context, constraints) {
        final minWidth = (showCompare || isBoxTable) ? 760.0 : 600.0;
        final effectiveWidth =
            constraints.maxWidth > minWidth ? constraints.maxWidth : minWidth;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: effectiveWidth,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 11,
                  ),
                  decoration: const BoxDecoration(
                    color: Color(0xFFF8FAFC),
                    border: Border(
                      bottom: BorderSide(color: Color(0xFFCBD5E1), width: 2),
                    ),
                  ),
                  child: Row(
                    children: [
                      if (isBoxTable)
                        Expanded(
                          flex: 2,
                          child: Text(
                            data.boxColumnHeader!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF475569),
                            ),
                          ),
                        ),
                      Expanded(
                        flex: 5,
                        child: Text(
                          data.accountColumnHeader,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF475569),
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          data.currentColumnHeader,
                          textAlign: TextAlign.end,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF475569),
                          ),
                        ),
                      ),
                      if (isBoxTable)
                        Expanded(
                          flex: 2,
                          child: Text(
                            data.comparativeColumnHeader,
                            textAlign: TextAlign.end,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF475569),
                            ),
                          ),
                        )
                      else if (showCompare) ...[
                        Expanded(
                          flex: 2,
                          child: Text(
                            data.comparativeColumnHeader,
                            textAlign: TextAlign.end,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF475569),
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 1,
                          child: Text(
                            context.l10n.changePctCol,
                            textAlign: TextAlign.end,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF475569),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                for (final section in data.sections) ...[
                  if (section.title.isNotEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.only(
                        top: 14,
                        bottom: 9,
                        left: 12,
                        right: 12,
                      ),
                      decoration: const BoxDecoration(
                        color: Color(0xFFF8FAFC),
                        border: Border(
                          bottom: BorderSide(color: Color(0xFFCBD5E1)),
                        ),
                      ),
                      child: Text(
                        section.title,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                    ),
                  for (final row in section.rows)
                    _buildStatementRow(
                      row,
                      showCompare: showCompare,
                      isBoxTable: isBoxTable,
                    ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatementRow(
    ReportRow row, {
    bool showCompare = false,
    bool isBoxTable = false,
  }) {
    final hasCompare = row.comparativeAmount != null;
    final change = row.changePercentage;

    final Color bgColor;
    final Border? rowBorder;
    final TextStyle labelStyle;
    final TextStyle amountStyle;
    final EdgeInsets padding;

    if (row.isHighlight) {
      bgColor = Colors.white;
      rowBorder = const Border(
        top: BorderSide(color: Color(0xFF0F172A), width: 2),
        bottom: BorderSide(color: Color(0xFF0F172A), width: 3),
      );
      labelStyle = const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w800,
        color: Color(0xFF0F172A),
      );
      amountStyle = TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w800,
        color: row.currentAmount >= 0
            ? const Color(0xFF10B981)
            : const Color(0xFFEF4444),
      );
      padding = const EdgeInsets.symmetric(vertical: 12, horizontal: 12);
    } else if (row.isMajor) {
      bgColor = const Color(0xFFF1F5F9);
      rowBorder = const Border(
        top: BorderSide(color: Color(0xFF94A3B8), width: 2),
        bottom: BorderSide(color: Color(0xFF94A3B8), width: 2),
      );
      labelStyle = const TextStyle(
        fontSize: 14.5,
        fontWeight: FontWeight.w800,
        color: Color(0xFF0F172A),
      );
      amountStyle = labelStyle;
      padding = const EdgeInsets.symmetric(vertical: 10, horizontal: 12);
    } else if (row.isTotal) {
      bgColor = Colors.white;
      rowBorder = const Border(
        top: BorderSide(color: Color(0xFFCBD5E1)),
        bottom: BorderSide(color: Color(0xFFCBD5E1)),
      );
      labelStyle = const TextStyle(
        fontSize: 13.5,
        fontWeight: FontWeight.w700,
        color: Color(0xFF0F172A),
      );
      amountStyle = labelStyle;
      padding = const EdgeInsets.symmetric(vertical: 9, horizontal: 12);
    } else {
      bgColor = Colors.white;
      rowBorder = const Border(
        bottom: BorderSide(color: Color(0xFFF1F5F9)),
      );
      labelStyle = const TextStyle(
        fontSize: 13.5,
        color: Color(0xFF334155),
      );
      amountStyle = const TextStyle(
        fontSize: 13.5,
        color: Color(0xFF334155),
      );
      padding = const EdgeInsets.symmetric(vertical: 9, horizontal: 12);
    }

    final rowContent = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: bgColor,
        border: rowBorder,
      ),
      child: Row(
        children: [
          if (isBoxTable && (row.isTotal || row.isHighlight)) ...[
            Expanded(
              flex: 9,
              child: Text(row.accountName, style: labelStyle),
            ),
            Expanded(
              flex: 2,
              child: Text(
                _currencyFormat.format(row.comparativeAmount ?? 0),
                textAlign: TextAlign.end,
                style: row.isHighlight
                    ? amountStyle.copyWith(
                        color: (row.comparativeAmount ?? 0) >= 0
                            ? const Color(0xFF2563EB)
                            : const Color(0xFF10B981),
                      )
                    : amountStyle,
              ),
            ),
          ] else if (isBoxTable) ...[
            Expanded(
              flex: 2,
              child: Text(
                row.accountCode ?? '',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F172A),
                ),
              ),
            ),
            Expanded(
              flex: 5,
              child: Text(row.accountName, style: labelStyle),
            ),
            Expanded(
              flex: 2,
              child: Text(
                _currencyFormat.format(row.currentAmount),
                textAlign: TextAlign.end,
                style: amountStyle,
              ),
            ),
            Expanded(
              flex: 2,
              child: Text(
                row.showDashForComparative
                    ? '-'
                    : _currencyFormat.format(row.comparativeAmount ?? 0),
                textAlign: TextAlign.end,
                style: amountStyle.copyWith(
                  fontWeight: (row.comparativeAmount ?? 0) != 0
                      ? FontWeight.w700
                      : FontWeight.w400,
                ),
              ),
            ),
          ] else ...[
            Expanded(
              flex: 5,
              child: Padding(
                padding: EdgeInsetsDirectional.only(start: row.indentLevel * 18.0),
                child: _buildAccountNameWidget(row, nameStyle: labelStyle),
              ),
            ),
            Expanded(
              flex: 2,
              child: Text(
                _currencyFormat.format(row.currentAmount),
                textAlign: TextAlign.end,
                style: amountStyle,
              ),
            ),
            if (showCompare) ...[
              Expanded(
                flex: 2,
                child: Text(
                  hasCompare
                      ? _currencyFormat.format(row.comparativeAmount!)
                      : '—',
                  textAlign: TextAlign.end,
                  style: amountStyle.copyWith(
                    color: (row.isTotal || row.isMajor || row.isHighlight)
                        ? amountStyle.color
                        : const Color(0xFF94A3B8),
                  ),
                ),
              ),
              Expanded(
                flex: 1,
                child: Text(
                  change != null ? '${change.toStringAsFixed(1)}%' : '—',
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: (change ?? 0) >= 0
                        ? const Color(0xFF10B981)
                        : const Color(0xFFEF4444),
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );

    if (!isBoxTable &&
        row.isDrillable &&
        !row.isTotal &&
        !row.isMajor &&
        !row.isHighlight) {
      return InkWell(
        onTap: () => _openGlDrilldown(row),
        hoverColor: const Color(0xFFF1F5F9),
        child: rowContent,
      );
    }
    return rowContent;
  }
}

class ContainerLoadingPlaceholder extends StatelessWidget {
  const ContainerLoadingPlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 300,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: const Center(child: CircularProgressIndicator()),
    );
  }
}
