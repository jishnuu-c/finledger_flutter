import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/has_permission.dart';
import '../../sales/data/models/sales_models.dart';
import '../../sales/data/services/sales_service.dart';
import '../data/models/crm_models.dart';
import '../data/services/crm_api_error.dart';
import '../data/services/crm_service.dart';
import '../data/services/crm_service_resolver.dart';
import 'widgets/kanban_column_widget.dart';
import 'widgets/lost_reason_dialog.dart';
import 'widgets/opportunity_card_widget.dart';

class PipelineBoardScreen extends StatefulWidget {
  final CrmService? crmService;
  final SalesService? salesService;

  const PipelineBoardScreen({
    super.key,
    this.crmService,
    this.salesService,
  });

  @override
  State<PipelineBoardScreen> createState() => _PipelineBoardScreenState();
}

class _PipelineBoardScreenState extends State<PipelineBoardScreen> {
  late CrmService _crmService;
  late SalesService _salesService;
  bool _servicesInitialized = false;

  OpportunityBoardData? _boardData;
  List<CrmPipelineStage> _stages = [];
  List<Customer> _customers = [];

  bool _isLoading = true;
  bool _isListView = false;
  String? _errorMessage;

  final TextEditingController _searchController = TextEditingController();
  int? _selectedStageIdFilter;

  static const String _sampleCsvContent =
      'companyName,contactName,email,phone,source,industry,city,countryCode,notes\n'
      '"Emirates Global Log","Rashid Al-Maktoum","rashid@eglog.ae","+971501112233","WEBSITE","Logistics","Dubai","AE","Looking for supply chain ERP"\n'
      '"Gulf Retailers LLC","Sarah Jenkins","sarah@gulfretail.com","+971524445566","REFERRAL","Retail","Abu Dhabi","AE","Expanding POS network"';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_servicesInitialized) {
      _crmService = resolveCrmService(context, override: widget.crmService);
      _salesService = resolveCrmSalesService(
        context,
        override: widget.salesService,
      );
      _servicesInitialized = true;
      _loadBoard();
      _loadAuxiliaryData();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadAuxiliaryData() async {
    try {
      final results = await Future.wait<dynamic>([
        _crmService.getStages(),
        _salesService.getCustomers(isActive: true, size: 100),
      ]);
      if (mounted) {
        setState(() {
          _stages = results[0] as List<CrmPipelineStage>;
          _customers = results[1] as List<Customer>;
        });
      }
    } catch (_) {
      // Auxiliary lists degrade gracefully when user lacks Customer/Stage view.
    }
  }

  Future<void> _loadBoard() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final board = await _crmService.getBoardData();
      if (mounted) {
        setState(() {
          _boardData = board;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = extractCrmErrorMessage(e, context.l10n.failedToLoadCrm);
        });
      }
    }
  }

  void _showSnackBar(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? AppColors.error : AppColors.success,
      ),
    );
  }

  List<Opportunity> get _filteredOpportunities {
    final q = _searchController.text.trim().toLowerCase();
    final list = <Opportunity>[];
    for (final col in _boardData?.columns ?? const <OpportunityStageColumn>[]) {
      list.addAll(col.opportunities);
    }
    return list.where((opp) {
      final matchStage =
          _selectedStageIdFilter == null || opp.stageId == _selectedStageIdFilter;
      final matchSearch = q.isEmpty ||
          opp.title.toLowerCase().contains(q) ||
          opp.opportunityNo.toLowerCase().contains(q) ||
          opp.customerName.toLowerCase().contains(q);
      return matchStage && matchSearch;
    }).toList();
  }

  Future<void> _moveOpportunityToStage({
    required Opportunity opp,
    required OpportunityStageColumn targetColumn,
  }) async {
    if (opp.stageId == targetColumn.stageId) return;
    final l10n = context.l10n;
    final stageType = targetColumn.stageType.toUpperCase();
    String? lostReason;

    if (stageType == 'WON') {
      final moneyFmt = NumberFormat('#,##0.00', 'en_US');
      final currency = opp.currencyCode.isNotEmpty ? opp.currencyCode : 'AED';
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          backgroundColor: Colors.white,
          titlePadding: EdgeInsets.zero,
          title: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.emoji_events_outlined,
                  color: Color(0xFFD97706),
                  size: 22,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.confirmDealWonTitle,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ),
              ],
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.confirmDealWonPrompt(opp.title),
                style: const TextStyle(fontSize: 14, color: Color(0xFF1E293B)),
              ),
              const SizedBox(height: 8),
              Text(
                '${l10n.valueLabel}: $currency${moneyFmt.format(opp.expectedValue)}',
                style: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFF64748B),
                ),
              ),
            ],
          ),
          actions: [
            OutlinedButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF334155),
                side: const BorderSide(color: Color(0xFFCBD5E1)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF16A34A),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              child: Text(l10n.yesMarkAsWonLabel),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    } else if (stageType == 'LOST') {
      lostReason = await showDialog<String>(
        context: context,
        builder: (ctx) => LostReasonDialog(opportunityTitle: opp.title),
      );
      if (lostReason == null || lostReason.trim().isEmpty) return;
    }

    try {
      await _crmService.updateOpportunityStage(
        opportunityId: opp.id,
        stageId: targetColumn.stageId,
        lostReason: lostReason,
      );
      _showSnackBar('${l10n.dealMovedSuccess}: ${targetColumn.stageName}');
      await _loadBoard();
    } catch (e) {
      _showSnackBar(
        extractCrmErrorMessage(e, l10n.failedToLoadCrm),
        isError: true,
      );
    }
  }

  Future<void> _openMoveStageSheet(Opportunity opp) async {
    final columns = _boardData?.columns ?? const <OpportunityStageColumn>[];
    if (columns.isEmpty) return;
    final target = await showModalBottomSheet<OpportunityStageColumn>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                '${ctx.l10n.moveStageLabel}: ${opp.title}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              ...columns.map(
                (col) => ListTile(
                  leading: Icon(
                    col.stageId == opp.stageId
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    color: col.stageId == opp.stageId
                        ? const Color(0xFF2563EB)
                        : const Color(0xFF94A3B8),
                  ),
                  title: Text(col.stageName),
                  trailing: Text('${col.probabilityPct}%'),
                  onTap: () => Navigator.of(ctx).pop(col),
                ),
              ),
            ],
          ),
        );
      },
    );
    if (target != null) {
      await _moveOpportunityToStage(opp: opp, targetColumn: target);
    }
  }

  Future<void> _openImportCsvSheet() async {
    final l10n = context.l10n;
    final csvCtrl = TextEditingController();
    var importing = false;
    LeadImportResult? importResult;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Padding(
              padding: EdgeInsetsDirectional.only(
                start: 20,
                end: 20,
                top: 16,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.download_outlined,
                          color: Color(0xFF2563EB),
                          size: 22,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            l10n.importLeadsFromCsvTitle,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.of(ctx).pop(),
                        ),
                      ],
                    ),
                    const Divider(height: 16),
                    Text(
                      l10n.importLeadsModalDesc,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          csvCtrl.text = _sampleCsvContent;
                          await Clipboard.setData(
                            const ClipboardData(text: _sampleCsvContent),
                          );
                          setSheetState(() {});
                          if (mounted) {
                            _showSnackBar(
                              'Sample CSV template loaded and copied to clipboard',
                            );
                          }
                        },
                        icon: const Icon(Icons.download_rounded, size: 16),
                        label: Text(l10n.downloadSampleCsvTemplateLabel),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF334155),
                          side: const BorderSide(color: Color(0xFFCBD5E1)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFCBD5E1)),
                      ),
                      padding: const EdgeInsets.all(10),
                      child: TextField(
                        controller: csvCtrl,
                        maxLines: 6,
                        onChanged: (_) => setSheetState(() {}),
                        decoration: InputDecoration(
                          hintText: l10n.importCsvHint,
                          hintStyle: const TextStyle(
                            fontSize: 12.5,
                            color: Color(0xFF94A3B8),
                          ),
                          border: InputBorder.none,
                        ),
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 12,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                    ),
                    if (importResult != null) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: importResult!.importedCount > 0
                              ? const Color(0xFFF0FDF4)
                              : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: importResult!.importedCount > 0
                                ? const Color(0xFFBBF7D0)
                                : const Color(0xFFE2E8F0),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.importSummaryLabel,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Wrap(
                              spacing: 8,
                              children: [
                                Text('${l10n.total}: ${importResult!.totalRows}'),
                                Text(
                                  l10n.importedCountLabel(
                                    importResult!.importedCount,
                                  ),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF16A34A),
                                  ),
                                ),
                                Text(
                                  l10n.skippedCountLabel(
                                    importResult!.skippedCount,
                                  ),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFFD97706),
                                  ),
                                ),
                              ],
                            ),
                            if (importResult!.errors.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              ...importResult!.errors.map(
                                (err) => Padding(
                                  padding: const EdgeInsets.only(bottom: 2),
                                  child: Text(
                                    '• $err',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFFDC2626),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 10),
                            FilledButton(
                              onPressed: () {
                                Navigator.of(ctx).pop();
                                context.push('/crm/leads');
                              },
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFF2563EB),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                              child: Text('${l10n.viewLeadsQueueLabel} →'),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        OutlinedButton(
                          onPressed: () => Navigator.of(ctx).pop(),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF334155),
                            side: const BorderSide(color: Color(0xFFCBD5E1)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                          child: Text(l10n.close),
                        ),
                        const SizedBox(width: 10),
                        FilledButton(
                          onPressed: importing || csvCtrl.text.trim().isEmpty
                              ? null
                              : () async {
                                  final raw = csvCtrl.text.trim();
                                  setSheetState(() {
                                    importing = true;
                                    importResult = null;
                                  });
                                  try {
                                    final res =
                                        await _crmService.importLeadsFromCsv(
                                      filename: 'leads_import.csv',
                                      bytes: utf8.encode(raw),
                                    );
                                    setSheetState(() {
                                      importing = false;
                                      importResult = res;
                                    });
                                    _showSnackBar(
                                      'Successfully imported ${res.importedCount} leads!',
                                    );
                                  } catch (e) {
                                    setSheetState(() => importing = false);
                                    _showSnackBar(
                                      extractCrmErrorMessage(
                                        e,
                                        l10n.failedToLoadCrm,
                                      ),
                                      isError: true,
                                    );
                                  }
                                },
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF2563EB),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                          child: Text(
                            importing
                                ? l10n.importingLabel
                                : l10n.uploadAndImportLabel,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
    csvCtrl.dispose();
  }

  Future<void> _openNewDealSheet() async {
    final l10n = context.l10n;
    final formKey = GlobalKey<FormState>();
    final titleCtrl = TextEditingController();
    final valueCtrl = TextEditingController(text: '10000');
    final probCtrl = TextEditingController(
      text: (_stages.isNotEmpty ? _stages.first.probabilityPct : 20).toString(),
    );
    int? selectedStageId = _stages.isNotEmpty
        ? _stages.first.id
        : (_boardData?.columns.isNotEmpty == true
            ? _boardData!.columns.first.stageId
            : null);
    int? selectedCustomerId;
    var closeDate = DateTime.now()
        .add(const Duration(days: 30))
        .toIso8601String()
        .split('T')
        .first;
    var saving = false;

    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
      ),
      builder: (sheetCtx) {
        final stageChoices = _stages.isNotEmpty
            ? _stages
            : (_boardData?.columns ?? const <OpportunityStageColumn>[])
                .map(
                  (c) => CrmPipelineStage(
                    id: c.stageId,
                    name: c.stageName,
                    sortOrder: c.sortOrder,
                    probabilityPct: c.probabilityPct,
                    stageType: c.stageType,
                  ),
                )
                .toList();
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Padding(
              padding: EdgeInsetsDirectional.only(
                start: 20,
                end: 20,
                top: 16,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.add_circle_outline,
                            color: Color(0xFF2563EB),
                            size: 22,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              l10n.createOpportunity,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: () => Navigator.of(ctx).pop(false),
                          ),
                        ],
                      ),
                      const Divider(height: 16),
                      const SizedBox(height: 4),
                      TextFormField(
                        controller: titleCtrl,
                        maxLength: 200,
                        decoration: InputDecoration(
                          labelText: '${l10n.dealTitle} *',
                          hintText: 'e.g. ERP Cloud Implementation - Phase 1',
                          counterText: '',
                          border: const OutlineInputBorder(),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? l10n.titleRequiredError
                            : null,
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int?>(
                        initialValue: selectedCustomerId,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: l10n.customer,
                          border: const OutlineInputBorder(),
                        ),
                        items: [
                          DropdownMenuItem<int?>(
                            value: null,
                            child: Text(l10n.selectCustomerOptional),
                          ),
                          ..._customers.map(
                            (c) => DropdownMenuItem<int?>(
                              value: c.id,
                              child: Text('${c.name} (${c.code})'),
                            ),
                          ),
                        ],
                        onChanged: (v) =>
                            setSheetState(() => selectedCustomerId = v),
                      ),
                      const SizedBox(height: 12),
                      if (stageChoices.isNotEmpty) ...[
                        DropdownButtonFormField<int?>(
                          initialValue: selectedStageId,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: '${l10n.initialStage} *',
                            border: const OutlineInputBorder(),
                          ),
                          items: stageChoices
                              .map(
                                (s) => DropdownMenuItem<int?>(
                                  value: s.id,
                                  child: Text('${s.name} (${s.probabilityPct}%)'),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            setSheetState(() {
                              selectedStageId = v;
                              final picked = stageChoices
                                  .where((s) => s.id == v)
                                  .firstOrNull;
                              if (picked != null) {
                                probCtrl.text =
                                    picked.probabilityPct.toString();
                              }
                            });
                          },
                        ),
                        const SizedBox(height: 12),
                      ],
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: valueCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              decoration: InputDecoration(
                                labelText: '${l10n.expectedValueAed} *',
                                suffixText: 'AED',
                                border: const OutlineInputBorder(),
                              ),
                              validator: (v) {
                                final numVal = double.tryParse(v ?? '');
                                if (numVal == null || numVal < 0) {
                                  return l10n.invalidAmount;
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextFormField(
                              controller: probCtrl,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText: l10n.winProbability,
                                border: const OutlineInputBorder(),
                              ),
                              validator: (v) {
                                if (v == null || v.trim().isEmpty) return null;
                                final pct = int.tryParse(v);
                                if (pct == null || pct < 0 || pct > 100) {
                                  return '0 - 100';
                                }
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      InkWell(
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: ctx,
                            initialDate:
                                DateTime.tryParse(closeDate) ?? DateTime.now(),
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2035),
                          );
                          if (picked != null) {
                            setSheetState(
                              () => closeDate =
                                  picked.toIso8601String().split('T').first,
                            );
                          }
                        },
                        child: InputDecorator(
                          decoration: InputDecoration(
                            labelText: '${l10n.expectedCloseDateLabel} *',
                            border: const OutlineInputBorder(),
                            suffixIcon:
                                const Icon(Icons.calendar_today, size: 18),
                          ),
                          child: Text(closeDate),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: saving
                                  ? null
                                  : () => Navigator.of(ctx).pop(false),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFF334155),
                                side:
                                    const BorderSide(color: Color(0xFFCBD5E1)),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                              child: Text(l10n.cancel),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: FilledButton(
                              onPressed: saving || selectedStageId == null
                                  ? null
                                  : () async {
                                      if (!formKey.currentState!.validate()) {
                                        return;
                                      }
                                      setSheetState(() => saving = true);
                                      try {
                                        final opp = await _crmService
                                            .createOpportunity(
                                          OpportunityRequest(
                                            title: titleCtrl.text,
                                            customerId: selectedCustomerId,
                                            stageId: selectedStageId!,
                                            expectedValue:
                                                double.tryParse(valueCtrl.text),
                                            currencyCode: 'AED',
                                            probabilityPct:
                                                int.tryParse(probCtrl.text),
                                            expectedCloseDate: closeDate,
                                          ),
                                        );
                                        if (ctx.mounted) {
                                          Navigator.of(ctx).pop(true);
                                        }
                                        _showSnackBar(
                                          'Deal "${opp.title}" created successfully!',
                                        );
                                      } catch (e) {
                                        setSheetState(() => saving = false);
                                        _showSnackBar(
                                          extractCrmErrorMessage(
                                            e,
                                            l10n.failedToLoadCrm,
                                          ),
                                          isError: true,
                                        );
                                      }
                                    },
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFF2563EB),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                              child: saving
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Text(l10n.saveDealLabel),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    titleCtrl.dispose();
    valueCtrl.dispose();
    probCtrl.dispose();

    if (created == true) {
      await _loadBoard();
    }
  }

  void _openOpportunityDetail(Opportunity opp) {
    context.push('/crm/opportunities/${opp.id}').then((_) => _loadBoard());
  }

  Widget _buildHeader(BuildContext context, bool isMobile) {
    final l10n = context.l10n;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        isMobile ? 12 : 24,
        isMobile ? 12 : 20,
        isMobile ? 12 : 24,
        16,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 820;
          final titleBlock = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.pipelineTitleLabel,
                style: TextStyle(
                  fontSize: isMobile ? 22 : 26,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF0F172A),
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                l10n.pipelineSubtitleLabel,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: Color(0xFF64748B),
                ),
              ),
            ],
          );

          final actionsBlock = Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _ViewSwitcher(
                isListView: _isListView,
                kanbanLabel: l10n.kanbanLabel,
                listLabel: l10n.listView,
                onChanged: (isList) => setState(() => _isListView = isList),
              ),
              OutlinedButton.icon(
                onPressed: _openImportCsvSheet,
                icon: const Icon(
                  Icons.download_outlined,
                  size: 16,
                  color: Color(0xFF2563EB),
                ),
                label: Text(l10n.importAction),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF334155),
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: Color(0xFFCBD5E1)),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
              HasPermission(
                permission: 'OPPORTUNITY_CREATE',
                child: FilledButton.icon(
                  onPressed: _openNewDealSheet,
                  icon: const Icon(Icons.add, size: 17),
                  label: Text(l10n.newProspectLeadLabel),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 11,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
              ),
            ],
          );

          if (isWide) {
            return Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(child: titleBlock),
                const SizedBox(width: 16),
                actionsBlock,
              ],
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              titleBlock,
              const SizedBox(height: 14),
              actionsBlock,
            ],
          );
        },
      ),
    );
  }

  Widget _buildKpiStrip(BuildContext context, BoardKpis kpis, bool isMobile) {
    final l10n = context.l10n;
    final moneyFmt = NumberFormat('#,##0.00', 'en_US');

    final cards = [
      _AngularKpiCard(
        icon: Icons.work_rounded,
        iconColor: const Color(0xFF92400E),
        label: l10n.openPipeline,
        value: 'AED${moneyFmt.format(kpis.openPipeline)}',
        valueColor: const Color(0xFF0F172A),
        hint: l10n.activeDealsInNegotiationHint,
      ),
      _AngularKpiCard(
        icon: Icons.track_changes_rounded,
        iconColor: const Color(0xFFDC2626),
        label: l10n.weightedForecast,
        value: 'AED${moneyFmt.format(kpis.weightedForecast)}',
        valueColor: const Color(0xFF0F172A),
        hint: l10n.probabilityAdjustedRevenueHint,
      ),
      _AngularKpiCard(
        icon: Icons.emoji_events_rounded,
        iconColor: const Color(0xFFD97706),
        label: l10n.wonThisQuarter,
        value: 'AED${moneyFmt.format(kpis.wonThisQuarter)}',
        valueColor: const Color(0xFF16A34A),
        hint: l10n.closedRevenueBookedHint,
      ),
      _AngularKpiCard(
        icon: Icons.trending_up_rounded,
        iconColor: const Color(0xFFDB2777),
        label: l10n.winRateLabel,
        value: '${kpis.winRatePct.toStringAsFixed(0)}%',
        valueColor: const Color(0xFF0F172A),
        hint: l10n.wonVsClosedRatioHint,
      ),
    ];

    return Padding(
      padding: EdgeInsets.fromLTRB(
        isMobile ? 12 : 24,
        0,
        isMobile ? 12 : 24,
        16,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final cols = width >= 960
              ? 4
              : width >= 540
                  ? 2
                  : 1;
          const spacing = 14.0;
          final itemWidth = (width - spacing * (cols - 1)) / cols;

          return Wrap(
            spacing: spacing,
            runSpacing: spacing,
            children: cards
                .map((c) => SizedBox(width: itemWidth, child: c))
                .toList(),
          );
        },
      ),
    );
  }

  Widget _buildMobileStageTabs(
    BuildContext context,
    OpportunityBoardData board,
  ) {
    final l10n = context.l10n;
    final columns = board.columns;
    if (columns.isEmpty) {
      return Center(child: Text(l10n.pipelineEmptyStage));
    }
    final currencyFmt = NumberFormat('#,##0', 'en_US');

    return DefaultTabController(
      length: columns.length,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final tabsCol = Column(
        children: [
          Container(
            color: Colors.white,
            child: TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              labelColor: const Color(0xFF2563EB),
              unselectedLabelColor: const Color(0xFF64748B),
              indicatorColor: const Color(0xFF2563EB),
              tabs: columns
                  .map(
                    (col) => Tab(
                      text: '${col.stageName} (${col.count})',
                    ),
                  )
                  .toList(),
            ),
          ),
          Expanded(
            child: TabBarView(
              children: columns.map((col) {
                final borderColor = col.stageType.toUpperCase() == 'WON'
                    ? const Color(0xFF16A34A)
                    : col.stageType.toUpperCase() == 'LOST'
                        ? const Color(0xFFDC2626)
                        : const Color(0xFFCBD5E1);
                final countText =
                    '${col.count} ${col.count == 1 ? l10n.dealSingularLabel : l10n.dealsPluralLabel}';

                return RefreshIndicator(
                  onRefresh: _loadBoard,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  col.stageName,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF0F172A),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEFF6FF),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    '${col.probabilityPct}%',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF2563EB),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  countText,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                                Text(
                                  'AED${currencyFmt.format(col.totalValue)}',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF334155),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Container(height: 2, color: borderColor),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (col.opportunities.isEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            vertical: 34,
                            horizontal: 16,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            l10n.dragDealsHereLabel,
                            style: const TextStyle(
                              fontSize: 13,
                              color: Color(0xFF94A3B8),
                            ),
                          ),
                        )
                      else
                        ...col.opportunities.map(
                          (opp) => OpportunityCardWidget(
                            opportunity: opp,
                            stageType: col.stageType,
                            onTap: () => _openOpportunityDetail(opp),
                            onMoveStage: () => _openMoveStageSheet(opp),
                          ),
                        ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      );
          if (constraints.maxHeight < 220) {
            return SingleChildScrollView(
              child: SizedBox(
                height: 480,
                child: tabsCol,
              ),
            );
          }
          return tabsCol;
        },
      ),
    );
  }

  Widget _buildDesktopKanban(BuildContext context, OpportunityBoardData board) {
    final columns = board.columns;
    return ListView.builder(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      itemCount: columns.length,
      itemBuilder: (_, idx) {
        final col = columns[idx];
        return KanbanColumnWidget(
          stageName: col.stageName,
          stageType: col.stageType,
          probabilityPct: col.probabilityPct,
          opportunities: col.opportunities,
          totalValue: col.totalValue,
          onDropOpportunity: (opp, _) =>
              _moveOpportunityToStage(opp: opp, targetColumn: col),
          onOpportunityClick: _openOpportunityDetail,
          onMoveStage: _openMoveStageSheet,
        );
      },
    );
  }

  Widget _buildListView(BuildContext context, bool isMobile) {
    final l10n = context.l10n;
    final opps = _filteredOpportunities;
    final moneyFmt = NumberFormat('#,##0.00', 'en_US');

    final filterCard = Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 640;
          final searchField = TextField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: l10n.searchDealsHint,
              hintStyle: const TextStyle(
                fontSize: 13.5,
                color: Color(0xFF94A3B8),
              ),
              prefixIcon: const Icon(Icons.search, size: 18),
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(6),
                borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(6),
                borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
              ),
            ),
          );

          final stageDropdown = DropdownButtonFormField<int?>(
            initialValue: _selectedStageIdFilter,
            isDense: true,
            isExpanded: true,
            decoration: InputDecoration(
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(6),
                borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(6),
                borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
              ),
            ),
            items: [
              DropdownMenuItem<int?>(
                value: null,
                child: Text(l10n.allStagesLabel),
              ),
              ..._stages.map(
                (s) => DropdownMenuItem<int?>(
                  value: s.id,
                  child: Text('${s.name} (${s.probabilityPct}%)'),
                ),
              ),
            ],
            onChanged: (v) => setState(() => _selectedStageIdFilter = v),
          );

          if (isWide) {
            return Row(
              children: [
                Expanded(child: searchField),
                const SizedBox(width: 12),
                SizedBox(width: 240, child: stageDropdown),
              ],
            );
          }

          return Column(
            children: [
              searchField,
              const SizedBox(height: 10),
              stageDropdown,
            ],
          );
        },
      ),
    );

    return RefreshIndicator(
      onRefresh: _loadBoard,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          isMobile ? 12 : 24,
          0,
          isMobile ? 12 : 24,
          24,
        ),
        children: [
          filterCard,
          const SizedBox(height: 14),
          if (opps.isEmpty)
            Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              alignment: Alignment.center,
              child: Text(
                l10n.noOpportunitiesMatchingFilters,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFF64748B)),
              ),
            )
          else if (!isMobile)
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              clipBehavior: Clip.antiAlias,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  headingRowColor:
                      WidgetStateProperty.all(const Color(0xFFF8FAFC)),
                  columns: [
                    DataColumn(label: Text(l10n.oppNoCol)),
                    DataColumn(label: Text(l10n.titleLabel)),
                    DataColumn(label: Text(l10n.customer)),
                    DataColumn(label: Text(l10n.stageLabel)),
                    DataColumn(label: Text(l10n.probability)),
                    DataColumn(label: Text(l10n.valueLabel)),
                    DataColumn(label: Text(l10n.closeDateLabel)),
                    DataColumn(label: Text(l10n.filterByOwner)),
                    DataColumn(label: Text(l10n.action)),
                  ],
                  rows: opps.map((opp) {
                    final parsedDate =
                        DateTime.tryParse(opp.expectedCloseDate.trim());
                    final formattedDate = parsedDate != null
                        ? DateFormat('dd-MMM-yyyy', 'en_US').format(parsedDate)
                        : (opp.expectedCloseDate.isNotEmpty
                            ? opp.expectedCloseDate
                            : '—');
                    final currency = opp.currencyCode.isNotEmpty
                        ? opp.currencyCode
                        : 'AED';
                    return DataRow(
                      cells: [
                        DataCell(
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              opp.opportunityNo,
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ),
                        DataCell(
                          InkWell(
                            onTap: () => _openOpportunityDetail(opp),
                            child: Text(
                              opp.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                          ),
                        ),
                        DataCell(
                          Text(
                            opp.customerName.isNotEmpty
                                ? opp.customerName
                                : '—',
                          ),
                        ),
                        DataCell(
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE0F2FE),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              opp.stageName.isNotEmpty ? opp.stageName : '—',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF0369A1),
                              ),
                            ),
                          ),
                        ),
                        DataCell(Text('${opp.probabilityPct}%')),
                        DataCell(
                          Text(
                            '$currency${moneyFmt.format(opp.expectedValue)}',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        DataCell(Text(formattedDate)),
                        DataCell(
                          Text(
                            opp.ownerName.isNotEmpty
                                ? opp.ownerName
                                : l10n.unassignedLabel,
                          ),
                        ),
                        DataCell(
                          OutlinedButton(
                            onPressed: () => _openOpportunityDetail(opp),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFF334155),
                              side: const BorderSide(color: Color(0xFFCBD5E1)),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                            child: Text('${l10n.viewDetailLabel} →'),
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
            )
          else
            ...opps.map((opp) {
              final currency =
                  opp.currencyCode.isNotEmpty ? opp.currencyCode : 'AED';
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            opp.opportunityNo,
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontWeight: FontWeight.w600,
                              fontSize: 11.5,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE0F2FE),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${opp.stageName} • ${opp.probabilityPct}%',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF0369A1),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: () => _openOpportunityDetail(opp),
                      child: Text(
                        opp.title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                    ),
                    if (opp.customerName.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        opp.customerName,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF475569),
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '$currency${moneyFmt.format(opp.expectedValue)}',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            HasPermission(
                              permission: 'OPPORTUNITY_EDIT',
                              child: IconButton(
                                onPressed: () => _openMoveStageSheet(opp),
                                icon: const Icon(Icons.swap_horiz, size: 18),
                                tooltip: l10n.moveStageLabel,
                                color: const Color(0xFF2563EB),
                              ),
                            ),
                            OutlinedButton(
                              onPressed: () => _openOpportunityDetail(opp),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFF334155),
                                side:
                                    const BorderSide(color: Color(0xFFCBD5E1)),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                              child: Text('${l10n.viewDetailLabel} →'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isMobile = MediaQuery.of(context).size.width < 768;
    final kpis = _boardData?.kpis ??
        const BoardKpis(
          openPipeline: 0,
          weightedForecast: 0,
          wonThisQuarter: 0,
          winRatePct: 0,
        );

    final bodyContent = _isLoading
        ? const Center(child: CircularProgressIndicator())
        : _errorMessage != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.cloud_off_outlined,
                        size: 40,
                        color: Color(0xFF94A3B8),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _errorMessage!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFF64748B),
                        ),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _loadBoard,
                        icon: const Icon(Icons.refresh),
                        label: Text(l10n.retryLabel),
                      ),
                    ],
                  ),
                ),
              )
            : _boardData == null
                ? Center(child: Text(l10n.pipelineEmptyStage))
                : _isListView
                    ? _buildListView(context, isMobile)
                    : isMobile
                        ? _buildMobileStageTabs(context, _boardData!)
                        : _buildDesktopKanban(context, _boardData!);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: isMobile
            ? NestedScrollView(
                headerSliverBuilder: (context, _) => [
                  SliverToBoxAdapter(child: _buildHeader(context, true)),
                  SliverToBoxAdapter(
                    child: _buildKpiStrip(context, kpis, true),
                  ),
                ],
                body: bodyContent,
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHeader(context, false),
                  _buildKpiStrip(context, kpis, false),
                  Expanded(child: bodyContent),
                ],
              ),
      ),
    );
  }
}

class _ViewSwitcher extends StatelessWidget {
  final bool isListView;
  final String kanbanLabel;
  final String listLabel;
  final ValueChanged<bool> onChanged;

  const _ViewSwitcher({
    required this.isListView,
    required this.kanbanLabel,
    required this.listLabel,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: const Color(0xFFE2E8F0),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _SwitchPill(
            icon: Icons.bar_chart_rounded,
            label: kanbanLabel,
            active: !isListView,
            onTap: () => onChanged(false),
          ),
          const SizedBox(width: 2),
          _SwitchPill(
            icon: Icons.list_alt_rounded,
            label: listLabel,
            active: isListView,
            onTap: () => onChanged(true),
          ),
        ],
      ),
    );
  }
}

class _SwitchPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _SwitchPill({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: active ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(4),
          boxShadow: active
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 3,
                    offset: const Offset(0, 1),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 15,
              color: active ? const Color(0xFF0F172A) : const Color(0xFF475569),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color:
                    active ? const Color(0xFF0F172A) : const Color(0xFF475569),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AngularKpiCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final Color valueColor;
  final String hint;

  const _AngularKpiCard({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.valueColor,
    required this.hint,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 24, color: iconColor),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                    color: Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: valueColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  hint,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF94A3B8),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
