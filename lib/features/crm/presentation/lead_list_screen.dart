import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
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

class LeadListScreen extends StatefulWidget {
  final CrmService? crmService;
  final SalesService? salesService;

  const LeadListScreen({
    super.key,
    this.crmService,
    this.salesService,
  });

  @override
  State<LeadListScreen> createState() => _LeadListScreenState();
}

class _LeadListScreenState extends State<LeadListScreen> {
  static const List<String> _leadStatuses = [
    'NEW',
    'CONTACTED',
    'QUALIFIED',
    'DISQUALIFIED',
    'CONVERTED',
  ];

  static const List<String> _leadSources = [
    'WEBSITE',
    'REFERRAL',
    'EXHIBITION',
    'SOCIAL',
    'COLD_CALL',
    'IMPORT',
    'OTHER',
  ];

  late CrmService _crmService;
  late SalesService _salesService;
  bool _servicesInitialized = false;

  final TextEditingController _searchController = TextEditingController();
  String _selectedStatus = '';
  String _selectedSource = '';
  int _page = 0;
  static const int _pageSize = 20;

  bool _isLoading = true;
  String? _errorMessage;
  CrmPage<Lead> _leadPage = const CrmPage(
    content: [],
    totalElements: 0,
    totalPages: 1,
    size: _pageSize,
    number: 0,
    first: true,
    last: true,
  );

  List<SalesAccountOption> _arAccounts = [];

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
      _loadLeads();
      _loadArAccounts();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadArAccounts() async {
    try {
      final accounts = await _salesService.getAccounts(type: 'ASSET');
      if (mounted) {
        setState(() => _arAccounts = accounts);
      }
    } catch (_) {
      // Optional AR account dropdown falls back silently if user lacks permission.
    }
  }

  Future<void> _loadLeads({int? targetPage}) async {
    final nextPage = targetPage ?? _page;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _page = nextPage;
    });
    try {
      final page = await _crmService.getLeads(
        status: _selectedStatus.isEmpty ? null : _selectedStatus,
        source: _selectedSource.isEmpty ? null : _selectedSource,
        q: _searchController.text.trim().isEmpty
            ? null
            : _searchController.text.trim(),
        page: nextPage,
        size: _pageSize,
      );
      if (mounted) {
        setState(() {
          _leadPage = page;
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

  String _localizedStatus(BuildContext context, String status) {
    final l10n = context.l10n;
    switch (status.toUpperCase()) {
      case 'NEW':
        return l10n.leadStatusNew;
      case 'CONTACTED':
        return l10n.leadStatusContacted;
      case 'QUALIFIED':
        return l10n.leadStatusQualified;
      case 'DISQUALIFIED':
        return l10n.leadStatusDisqualified;
      case 'CONVERTED':
        return l10n.leadStatusConverted;
      default:
        return status;
    }
  }

  String _localizedSource(BuildContext context, String source) {
    final l10n = context.l10n;
    switch (source.toUpperCase()) {
      case 'WEBSITE':
        return l10n.leadSourceWebsite;
      case 'REFERRAL':
        return l10n.leadSourceReferral;
      case 'EXHIBITION':
        return l10n.leadSourceExhibition;
      case 'SOCIAL':
        return l10n.leadSourceSocial;
      case 'COLD_CALL':
        return l10n.leadSourceColdCall;
      case 'IMPORT':
        return l10n.leadSourceImport;
      case 'OTHER':
        return l10n.leadSourceOther;
      default:
        return source;
    }
  }

  Color _statusBgColor(String status) {
    switch (status.toUpperCase()) {
      case 'NEW':
        return const Color(0xFFE0F2FE);
      case 'CONTACTED':
        return const Color(0xFFFEF3C7);
      case 'QUALIFIED':
        return const Color(0xFFDCFCE7);
      case 'DISQUALIFIED':
        return const Color(0xFFFEE2E2);
      case 'CONVERTED':
        return const Color(0xFFF3E8FF);
      default:
        return const Color(0xFFF1F5F9);
    }
  }

  Color _statusColor(String status) {
    switch (status.toUpperCase()) {
      case 'NEW':
        return const Color(0xFF0369A1);
      case 'CONTACTED':
        return const Color(0xFF92400E);
      case 'QUALIFIED':
        return const Color(0xFF15803D);
      case 'DISQUALIFIED':
        return const Color(0xFFB91C1C);
      case 'CONVERTED':
        return const Color(0xFF7E22CE);
      default:
        return const Color(0xFF475569);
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

  Future<void> _openCreateLeadSheet() async {
    final l10n = context.l10n;
    final formKey = GlobalKey<FormState>();
    final contactCtrl = TextEditingController();
    final companyCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final industryCtrl = TextEditingController();
    final cityCtrl = TextEditingController(text: 'Dubai');
    final countryCodeCtrl = TextEditingController(text: 'AE');
    final notesCtrl = TextEditingController();
    var selectedSource = 'WEBSITE';
    var saving = false;

    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Padding(
              padding: EdgeInsetsDirectional.only(
                start: 16,
                end: 16,
                top: 16,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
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
                          Expanded(
                            child: Text(
                              l10n.newLead,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: () => Navigator.of(ctx).pop(false),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: contactCtrl,
                        decoration: InputDecoration(
                          labelText: '${l10n.contactNameLabel} *',
                          border: const OutlineInputBorder(),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? l10n.contactNameLabel
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: companyCtrl,
                        decoration: InputDecoration(
                          labelText: l10n.leadCompanyName,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        decoration: InputDecoration(
                          labelText: l10n.email,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: phoneCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: InputDecoration(
                          labelText: l10n.phone,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: selectedSource,
                        decoration: InputDecoration(
                          labelText: l10n.leadSourceLabel,
                          border: const OutlineInputBorder(),
                        ),
                        items: _leadSources
                            .map(
                              (s) => DropdownMenuItem(
                                value: s,
                                child: Text(_localizedSource(ctx, s)),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            setSheetState(() => selectedSource = v);
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: industryCtrl,
                        decoration: InputDecoration(
                          labelText: l10n.industryLabel,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: cityCtrl,
                              decoration: InputDecoration(
                                labelText: l10n.cityLabel,
                                border: const OutlineInputBorder(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextFormField(
                              controller: countryCodeCtrl,
                              decoration: InputDecoration(
                                labelText: l10n.countryCodeLabel,
                                border: const OutlineInputBorder(),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: notesCtrl,
                        maxLines: 3,
                        decoration: InputDecoration(
                          labelText: l10n.notes,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: saving
                                  ? null
                                  : () => Navigator.of(ctx).pop(false),
                              child: Text(l10n.cancel),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: FilledButton(
                              onPressed: saving
                                  ? null
                                  : () async {
                                      if (!formKey.currentState!.validate()) {
                                        return;
                                      }
                                      setSheetState(() => saving = true);
                                      try {
                                        await _crmService.createLead(
                                          LeadRequest(
                                            contactName: contactCtrl.text,
                                            companyName: companyCtrl.text,
                                            email: emailCtrl.text,
                                            phone: phoneCtrl.text,
                                            source: selectedSource,
                                            industry: industryCtrl.text,
                                            city: cityCtrl.text,
                                            countryCode: countryCodeCtrl.text,
                                            notes: notesCtrl.text,
                                          ),
                                        );
                                        if (ctx.mounted) {
                                          Navigator.of(ctx).pop(true);
                                        }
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
                              child: saving
                                  ? const SizedBox(
                                      height: 18,
                                      width: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Text(l10n.saveLeadLabel),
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

    if (created == true) {
      _showSnackBar(l10n.leadSavedSuccess);
      await _loadLeads(targetPage: 0);
    }
  }

  Future<void> _openImportCsvSheet() async {
    final l10n = context.l10n;
    final csvCtrl = TextEditingController(
      text:
          'companyName,contactName,email,phone,source,industry,city\n'
          'Sample Medical LLC,Sara Ahmed,sara@samplemed.ae,+971500001122,WEBSITE,Healthcare,Dubai',
    );
    var importing = false;

    final result = await showModalBottomSheet<LeadImportResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Padding(
              padding: EdgeInsetsDirectional.only(
                start: 16,
                end: 16,
                top: 16,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.importLeadsCsvLabel,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.of(ctx).pop(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.importCsvHint,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: csvCtrl,
                      maxLines: 6,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                      ),
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: importing
                          ? null
                          : () async {
                              final raw = csvCtrl.text.trim();
                              if (raw.isEmpty) return;
                              setSheetState(() => importing = true);
                              try {
                                final res = await _crmService.importLeadsFromCsv(
                                  filename: 'leads_import.csv',
                                  bytes: utf8.encode(raw),
                                );
                                if (ctx.mounted) {
                                  Navigator.of(ctx).pop(res);
                                }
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
                      icon: importing
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.upload_file),
                      label: Text(l10n.importLeadsCsvLabel),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (result != null) {
      _showSnackBar(
        '${result.importedCount} / ${result.totalRows} ${l10n.leads}',
      );
      await _loadLeads(targetPage: 0);
    }
  }

  Future<void> _openLeadDetailSheet(Lead initialLead) async {
    var currentLead = initialLead;
    var activities = <CrmActivityItem>[];
    var loadingActs = true;

    Future<void> refreshActivities(StateSetter setSheetState) async {
      try {
        final loaded = await _crmService.getActivities(
          relatedType: 'LEAD',
          relatedId: currentLead.id,
        );
        setSheetState(() {
          activities = loaded;
          loadingActs = false;
        });
      } catch (_) {
        setSheetState(() => loadingActs = false);
      }
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetCtx) {
        var didInit = false;
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            if (!didInit) {
              didInit = true;
              refreshActivities(setSheetState);
            }
            final l10n = ctx.l10n;
            final openTasks = activities
                .where((a) => a.activityType == 'TASK' && !a.isCompleted)
                .toList();
            final timeline = activities
                .where((a) => a.activityType != 'TASK')
                .toList();

            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.85,
              maxChildSize: 0.95,
              minChildSize: 0.5,
              builder: (_, scrollCtrl) {
                return ListView(
                  controller: scrollCtrl,
                  padding: const EdgeInsets.all(16),
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                currentLead.leadNo,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                currentLead.contactName,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              if ((currentLead.companyName ?? '').isNotEmpty)
                                Text(
                                  currentLead.companyName!,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.of(ctx).pop(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Contact Metadata
                    Card(
                      margin: EdgeInsets.zero,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                Chip(
                                  label: Text(
                                    _localizedStatus(ctx, currentLead.status),
                                  ),
                                  backgroundColor: _statusColor(
                                    currentLead.status,
                                  ).withValues(alpha: 0.12),
                                ),
                                Chip(
                                  label: Text(
                                    _localizedSource(ctx, currentLead.source),
                                  ),
                                ),
                              ],
                            ),
                            if ((currentLead.email ?? '').isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  const Icon(Icons.email_outlined, size: 16),
                                  const SizedBox(width: 8),
                                  Expanded(child: Text(currentLead.email!)),
                                ],
                              ),
                            ],
                            if ((currentLead.phone ?? '').isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(Icons.phone_outlined, size: 16),
                                  const SizedBox(width: 8),
                                  Expanded(child: Text(currentLead.phone!)),
                                ],
                              ),
                            ],
                            if ((currentLead.city ?? '').isNotEmpty ||
                                (currentLead.industry ?? '').isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.business_outlined,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      [
                                        if ((currentLead.industry ?? '')
                                            .isNotEmpty)
                                          currentLead.industry!,
                                        if ((currentLead.city ?? '').isNotEmpty)
                                          currentLead.city!,
                                      ].join(' • '),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Status Update + Qualify + Convert Actions
                    if (!currentLead.isConverted) ...[
                      Text(
                        l10n.updateLeadStatusLabel,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      HasPermission(
                        permission: 'LEAD_EDIT',
                        child: DropdownButtonFormField<String>(
                          initialValue: currentLead.status,
                          decoration: const InputDecoration(
                            border: OutlineInputBorder(),
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                          ),
                          items: _leadStatuses
                              .where((s) => s != 'CONVERTED')
                              .map(
                                (s) => DropdownMenuItem(
                                  value: s,
                                  child: Text(_localizedStatus(ctx, s)),
                                ),
                              )
                              .toList(),
                          onChanged: (newStatus) async {
                            if (newStatus == null ||
                                newStatus == currentLead.status) {
                              return;
                            }
                            try {
                              final updated = await _crmService.updateLead(
                                currentLead.id,
                                LeadRequest(
                                  companyName: currentLead.companyName,
                                  contactName: currentLead.contactName,
                                  email: currentLead.email,
                                  phone: currentLead.phone,
                                  source: currentLead.source,
                                  industry: currentLead.industry,
                                  city: currentLead.city,
                                  countryCode: currentLead.countryCode,
                                  notes: currentLead.notes,
                                  status: newStatus,
                                ),
                              );
                              setSheetState(() => currentLead = updated);
                              _loadLeads();
                            } catch (e) {
                              _showSnackBar(
                                extractCrmErrorMessage(e, l10n.failedToLoadCrm),
                                isError: true,
                              );
                            }
                          },
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          HasPermission(
                            permission: 'LEAD_EDIT',
                            child: OutlinedButton.icon(
                              onPressed: () async {
                                try {
                                  final opp = await _crmService.qualifyLead(
                                    currentLead.id,
                                  );
                                  _showSnackBar(l10n.leadQualifiedSuccess);
                                  if (ctx.mounted) Navigator.of(ctx).pop();
                                  await _loadLeads();
                                  if (mounted) {
                                    context.push('/crm/opportunities/${opp.id}');
                                  }
                                } catch (e) {
                                  _showSnackBar(
                                    extractCrmErrorMessage(
                                      e,
                                      l10n.failedToLoadCrm,
                                    ),
                                    isError: true,
                                  );
                                }
                              },
                              icon: const Icon(Icons.trending_up, size: 18),
                              label: Text(l10n.qualifyLeadLabel),
                            ),
                          ),
                          HasPermission(
                            permission: 'LEAD_CONVERT',
                            child: FilledButton.icon(
                              onPressed: () async {
                                final converted = await _openConvertLeadDialog(
                                  currentLead,
                                );
                                if (converted != null) {
                                  if (ctx.mounted) Navigator.of(ctx).pop();
                                  await _loadLeads();
                                }
                              },
                              icon: const Icon(Icons.person_add, size: 18),
                              label: Text(l10n.convertToCustomer),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Quick Activity Log Chips
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ActionChip(
                          avatar: const Icon(Icons.call_outlined, size: 16),
                          label: Text(l10n.logCallLabel),
                          onPressed: () => _openLogActivityDialog(
                            lead: currentLead,
                            activityType: 'CALL',
                            onSaved: () => refreshActivities(setSheetState),
                          ),
                        ),
                        ActionChip(
                          avatar: const Icon(Icons.groups_outlined, size: 16),
                          label: Text(l10n.logMeetingLabel),
                          onPressed: () => _openLogActivityDialog(
                            lead: currentLead,
                            activityType: 'MEETING',
                            onSaved: () => refreshActivities(setSheetState),
                          ),
                        ),
                        ActionChip(
                          avatar: const Icon(Icons.email_outlined, size: 16),
                          label: Text(l10n.logEmailLabel),
                          onPressed: () => _openLogActivityDialog(
                            lead: currentLead,
                            activityType: 'EMAIL',
                            onSaved: () => refreshActivities(setSheetState),
                          ),
                        ),
                        ActionChip(
                          avatar: const Icon(Icons.note_add_outlined, size: 16),
                          label: Text(l10n.logNoteLabel),
                          onPressed: () => _openLogActivityDialog(
                            lead: currentLead,
                            activityType: 'NOTE',
                            onSaved: () => refreshActivities(setSheetState),
                          ),
                        ),
                        ActionChip(
                          avatar: const Icon(Icons.add_task_outlined, size: 16),
                          label: Text(l10n.logTaskLabel),
                          onPressed: () => _openLogActivityDialog(
                            lead: currentLead,
                            activityType: 'TASK',
                            onSaved: () => refreshActivities(setSheetState),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    if (loadingActs)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: CircularProgressIndicator(),
                        ),
                      )
                    else ...[
                      if (openTasks.isNotEmpty) ...[
                        Text(
                          l10n.openTasksLabel,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ...openTasks.map(
                          (task) => Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              title: Text(task.subject),
                              subtitle: task.dueAt != null
                                  ? Text(task.dueAt!.split('T').first)
                                  : null,
                              trailing: IconButton(
                                tooltip: l10n.completeTaskLabel,
                                icon: const Icon(
                                  Icons.check_circle_outline,
                                  color: AppColors.success,
                                ),
                                onPressed: () async {
                                  try {
                                    await _crmService.completeActivity(task.id);
                                    await refreshActivities(setSheetState);
                                  } catch (e) {
                                    _showSnackBar(
                                      extractCrmErrorMessage(
                                        e,
                                        l10n.failedToLoadCrm,
                                      ),
                                      isError: true,
                                    );
                                  }
                                },
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      Text(
                        l10n.activities,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (timeline.isEmpty)
                        Text(
                          l10n.noActivitiesYet,
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 13,
                          ),
                        )
                      else
                        ...timeline.map(
                          (act) => Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              leading: CircleAvatar(
                                radius: 16,
                                backgroundColor: AppColors.primary.withValues(
                                  alpha: 0.1,
                                ),
                                child: Text(
                                  act.activityType.substring(0, 1),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                              title: Text(act.subject),
                              subtitle: (act.details ?? '').isNotEmpty
                                  ? Text(act.details!)
                                  : null,
                            ),
                          ),
                        ),
                    ],
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  Future<LeadConvertResponse?> _openConvertLeadDialog(Lead lead) async {
    final l10n = context.l10n;
    final codeCtrl = TextEditingController(
      text: 'CUST-${1000 + math.Random().nextInt(9000)}',
    );
    final nameCtrl = TextEditingController(
      text: (lead.companyName ?? '').isNotEmpty
          ? lead.companyName!
          : lead.contactName,
    );
    final trnCtrl = TextEditingController();
    int? selectedArId =
        _arAccounts.isNotEmpty ? _arAccounts.first.id : null;
    var converting = false;

    return showDialog<LeadConvertResponse>(
      context: context,
      builder: (dlgCtx) {
        return StatefulBuilder(
          builder: (ctx, setDlgState) {
            return AlertDialog(
              title: Text(l10n.convertToCustomer),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: codeCtrl,
                      decoration: InputDecoration(
                        labelText: l10n.customerCode,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: nameCtrl,
                      decoration: InputDecoration(
                        labelText: '${l10n.customerNameLabel} *',
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: trnCtrl,
                      decoration: InputDecoration(
                        labelText: l10n.trnTaxNumber,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    if (_arAccounts.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int?>(
                        initialValue: selectedArId,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: l10n.arAccountLabel,
                          border: const OutlineInputBorder(),
                        ),
                        items: _arAccounts
                            .map(
                              (a) => DropdownMenuItem<int?>(
                                value: a.id,
                                child: Text('${a.code} - ${a.name}'),
                              ),
                            )
                            .toList(),
                        onChanged: (v) =>
                            setDlgState(() => selectedArId = v),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: converting
                      ? null
                      : () => Navigator.of(ctx).pop(),
                  child: Text(l10n.cancel),
                ),
                FilledButton(
                  onPressed: converting
                      ? null
                      : () async {
                          if (nameCtrl.text.trim().isEmpty) return;
                          setDlgState(() => converting = true);
                          try {
                            final res = await _crmService.convertLead(
                              lead.id,
                              LeadConvertRequest(
                                customerCode: codeCtrl.text,
                                customerName: nameCtrl.text,
                                trn: trnCtrl.text,
                                arAccountId: selectedArId,
                              ),
                            );
                            _showSnackBar(
                              '${l10n.leadConvertedSuccess}: ${res.customerName}',
                            );
                            if (ctx.mounted) Navigator.of(ctx).pop(res);
                          } catch (e) {
                            setDlgState(() => converting = false);
                            _showSnackBar(
                              extractCrmErrorMessage(e, l10n.failedToLoadCrm),
                              isError: true,
                            );
                          }
                        },
                  child: converting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(l10n.convertToCustomer),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _openLogActivityDialog({
    required Lead lead,
    required String activityType,
    required VoidCallback onSaved,
  }) async {
    final l10n = context.l10n;
    final subjectCtrl = TextEditingController();
    final detailsCtrl = TextEditingController();
    DateTime? dueDate;
    var saving = false;

    await showDialog<void>(
      context: context,
      builder: (dlgCtx) {
        return StatefulBuilder(
          builder: (ctx, setDlgState) {
            return AlertDialog(
              title: Text(activityType),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: subjectCtrl,
                      decoration: InputDecoration(
                        labelText: '${l10n.subjectLabel} *',
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: detailsCtrl,
                      maxLines: 3,
                      decoration: InputDecoration(
                        labelText: l10n.notes,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate:
                              DateTime.now().add(const Duration(days: 1)),
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2035),
                        );
                        if (picked != null) {
                          setDlgState(() => dueDate = picked);
                        }
                      },
                      icon: const Icon(Icons.event_outlined, size: 18),
                      label: Text(
                        dueDate == null
                            ? l10n.dueDateOptionalLabel
                            : dueDate!.toIso8601String().split('T').first,
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.of(ctx).pop(),
                  child: Text(l10n.cancel),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          if (subjectCtrl.text.trim().isEmpty) return;
                          setDlgState(() => saving = true);
                          try {
                            await _crmService.createActivity(
                              CrmActivityRequest(
                                activityType: activityType,
                                subject: subjectCtrl.text,
                                details: detailsCtrl.text,
                                relatedType: 'LEAD',
                                relatedId: lead.id,
                                dueAt: dueDate?.toUtc().toIso8601String(),
                              ),
                            );
                            onSaved();
                            if (ctx.mounted) Navigator.of(ctx).pop();
                          } catch (e) {
                            setDlgState(() => saving = false);
                            _showSnackBar(
                              extractCrmErrorMessage(e, l10n.failedToLoadCrm),
                              isError: true,
                            );
                          }
                        },
                  child: Text(l10n.save),
                ),
              ],
            );
          },
        );
      },
    );
  }

  String _formatLeadDate(String? raw) {
    if (raw == null || raw.trim().isEmpty) return '—';
    final parsed = DateTime.tryParse(raw.trim());
    if (parsed == null) return raw;
    return DateFormat('dd-MMM-yyyy', 'en_US').format(parsed);
  }

  Widget _buildHeader(BuildContext context, bool isMobile) {
    final l10n = context.l10n;
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 760;
        final titleBlock = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.leadQueueTitle,
              style: TextStyle(
                fontSize: isMobile ? 22 : 26,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF0F172A),
                height: 1.2,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              l10n.leadQueueSubtitle,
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
            HasPermission(
              permission: 'LEAD_CREATE',
              child: OutlinedButton.icon(
                onPressed: _openImportCsvSheet,
                icon: const Icon(
                  Icons.download_outlined,
                  size: 16,
                  color: Color(0xFF2563EB),
                ),
                label: Text(l10n.importLeadsCsvLabel),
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
            ),
            HasPermission(
              permission: 'LEAD_CREATE',
              child: FilledButton.icon(
                onPressed: _openCreateLeadSheet,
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
    );
  }

  Widget _buildFilterCard(BuildContext context) {
    final l10n = context.l10n;
    const labelStyle = TextStyle(
      fontSize: 11.5,
      fontWeight: FontWeight.w600,
      color: Color(0xFF475569),
      letterSpacing: 0.4,
    );

    return Container(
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
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 760;

          final searchBox = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.search.toUpperCase(), style: labelStyle),
              const SizedBox(height: 6),
              TextField(
                controller: _searchController,
                onSubmitted: (_) => _loadLeads(targetPage: 0),
                decoration: InputDecoration(
                  hintText: l10n.searchLeadsHint,
                  hintStyle: const TextStyle(
                    fontSize: 13.5,
                    color: Color(0xFF94A3B8),
                  ),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            _loadLeads(targetPage: 0);
                          },
                        )
                      : null,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 11,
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
              ),
            ],
          );

          final statusBox = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.status.toUpperCase(), style: labelStyle),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                initialValue: _selectedStatus,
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
                  DropdownMenuItem(
                    value: '',
                    child: Text(l10n.allStatusesLabel),
                  ),
                  ..._leadStatuses.map(
                    (st) => DropdownMenuItem(
                      value: st,
                      child: Text(_localizedStatus(context, st)),
                    ),
                  ),
                ],
                onChanged: (v) {
                  setState(() => _selectedStatus = v ?? '');
                  _loadLeads(targetPage: 0);
                },
              ),
            ],
          );

          final sourceBox = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.leadSourceLabel.toUpperCase(), style: labelStyle),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                initialValue: _selectedSource,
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
                  DropdownMenuItem(
                    value: '',
                    child: Text(l10n.allSourcesLabel),
                  ),
                  ..._leadSources.map(
                    (src) => DropdownMenuItem(
                      value: src,
                      child: Text(
                        _localizedSource(context, src),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
                onChanged: (v) {
                  setState(() => _selectedSource = v ?? '');
                  _loadLeads(targetPage: 0);
                },
              ),
            ],
          );

          final filterButton = OutlinedButton(
            onPressed: () => _loadLeads(targetPage: 0),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF334155),
              backgroundColor: Colors.white,
              side: const BorderSide(color: Color(0xFFCBD5E1)),
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            child: Text(l10n.filterActionLabel),
          );

          if (isWide) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(flex: 2, child: searchBox),
                const SizedBox(width: 14),
                Expanded(child: statusBox),
                const SizedBox(width: 14),
                Expanded(child: sourceBox),
                const SizedBox(width: 14),
                filterButton,
              ],
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              searchBox,
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: statusBox),
                  const SizedBox(width: 10),
                  Expanded(child: sourceBox),
                ],
              ),
              const SizedBox(height: 12),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: filterButton,
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDesktopTable(BuildContext context) {
    final l10n = context.l10n;
    final leads = _leadPage.content;

    return Container(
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
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minWidth: MediaQuery.of(context).size.width - 48,
              ),
              child: DataTable(
                headingRowColor:
                    WidgetStateProperty.all(const Color(0xFFF8FAFC)),
                columns: [
                  const DataColumn(label: Text('#')),
                  DataColumn(label: Text(l10n.contactPersonLabel)),
                  DataColumn(label: Text(l10n.companyLabel)),
                  DataColumn(label: Text(l10n.email)),
                  DataColumn(label: Text(l10n.phone)),
                  DataColumn(label: Text(l10n.leadSourceLabel)),
                  DataColumn(label: Text(l10n.status)),
                  DataColumn(label: Text(l10n.createdLabel)),
                  DataColumn(label: Text(l10n.action)),
                ],
                rows: leads.map((lead) {
                  return DataRow(
                    onSelectChanged: (_) => _openLeadDetailSheet(lead),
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
                            lead.leadNo,
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                      DataCell(
                        Text(
                          lead.contactName,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                      ),
                      DataCell(
                        Text(
                          (lead.companyName ?? '').isNotEmpty
                              ? lead.companyName!
                              : '—',
                        ),
                      ),
                      DataCell(
                        Text(
                          (lead.email ?? '').isNotEmpty ? lead.email! : '—',
                        ),
                      ),
                      DataCell(
                        Text(
                          (lead.phone ?? '').isNotEmpty ? lead.phone! : '—',
                        ),
                      ),
                      DataCell(
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            lead.source,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ),
                      ),
                      DataCell(
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: _statusBgColor(lead.status),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            lead.status,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: _statusColor(lead.status),
                            ),
                          ),
                        ),
                      ),
                      DataCell(Text(_formatLeadDate(lead.createdAt))),
                      DataCell(
                        OutlinedButton(
                          onPressed: () => _openLeadDetailSheet(lead),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF334155),
                            side: const BorderSide(color: Color(0xFFCBD5E1)),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                          child: Text('${l10n.inspectLabel} →'),
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
          if (leads.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
              child: Text(
                l10n.noLeadsFound,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: Color(0xFF64748B),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMobileCards(BuildContext context) {
    final l10n = context.l10n;
    final leads = _leadPage.content;
    if (leads.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        alignment: Alignment.center,
        child: Text(
          l10n.noLeadsFound,
          style: const TextStyle(
            fontSize: 13.5,
            color: Color(0xFF64748B),
          ),
        ),
      );
    }

    return Column(
      children: leads.map((lead) {
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: InkWell(
            onTap: () => _openLeadDetailSheet(lead),
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          lead.leadNo,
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
                          color: _statusBgColor(lead.status),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          _localizedStatus(context, lead.status),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: _statusColor(lead.status),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    lead.contactName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  if ((lead.companyName ?? '').isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      lead.companyName!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF475569),
                      ),
                    ),
                  ],
                  if ((lead.email ?? '').isNotEmpty ||
                      (lead.phone ?? '').isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      [
                        if ((lead.email ?? '').isNotEmpty) lead.email!,
                        if ((lead.phone ?? '').isNotEmpty) lead.phone!,
                      ].join('  •  '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              _localizedSource(context, lead.source),
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _formatLeadDate(lead.createdAt),
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: Color(0xFF94A3B8),
                            ),
                          ),
                        ],
                      ),
                      OutlinedButton(
                        onPressed: () => _openLeadDetailSheet(lead),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF334155),
                          side: const BorderSide(color: Color(0xFFCBD5E1)),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        child: Text('${l10n.inspectLabel} →'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isMobile = MediaQuery.of(context).size.width < 900;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => _loadLeads(),
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              isMobile ? 12 : 24,
              isMobile ? 12 : 20,
              isMobile ? 12 : 24,
              24,
            ),
            children: [
              _buildHeader(context, isMobile),
              const SizedBox(height: 16),
              _buildFilterCard(context),
              const SizedBox(height: 16),
              if (_isLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_errorMessage != null)
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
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
                        style: const TextStyle(color: Color(0xFF64748B)),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: () => _loadLeads(),
                        icon: const Icon(Icons.refresh),
                        label: Text(l10n.retryLabel),
                      ),
                    ],
                  ),
                )
              else ...[
                if (isMobile)
                  _buildMobileCards(context)
                else
                  _buildDesktopTable(context),
                if (_leadPage.totalPages > 1) ...[
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton(
                        onPressed: _leadPage.first
                            ? null
                            : () => _loadLeads(targetPage: _page - 1),
                        child: Text(l10n.back),
                      ),
                      Text('${_page + 1} / ${_leadPage.totalPages}'),
                      TextButton(
                        onPressed: _leadPage.last
                            ? null
                            : () => _loadLeads(targetPage: _page + 1),
                        child: Text(l10n.next),
                      ),
                    ],
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}
