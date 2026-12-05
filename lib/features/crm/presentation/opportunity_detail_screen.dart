import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/has_permission.dart';
import '../data/models/crm_models.dart';
import '../data/services/crm_api_error.dart';
import '../data/services/crm_service.dart';
import '../data/services/crm_service_resolver.dart';
import 'widgets/lost_reason_dialog.dart';

class OpportunityDetailScreen extends StatefulWidget {
  final int opportunityId;
  final CrmService? crmService;

  const OpportunityDetailScreen({
    super.key,
    required this.opportunityId,
    this.crmService,
  });

  @override
  State<OpportunityDetailScreen> createState() =>
      _OpportunityDetailScreenState();
}

class _OpportunityDetailScreenState extends State<OpportunityDetailScreen> {
  late CrmService _crmService;
  bool _servicesInitialized = false;

  OpportunityDetail? _detail;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_servicesInitialized) {
      _crmService = resolveCrmService(context, override: widget.crmService);
      _servicesInitialized = true;
      _loadDetail();
    }
  }

  Future<void> _loadDetail() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final detail = await _crmService.getOpportunityDetail(
        widget.opportunityId,
      );
      if (mounted) {
        setState(() {
          _detail = detail;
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

  Future<void> _handleStageChange(CrmPipelineStage stage) async {
    final detail = _detail;
    if (detail == null || detail.opportunity.stageId == stage.id) return;
    final l10n = context.l10n;
    String? lostReason;

    if (stage.isWon) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(l10n.confirmWonTitle),
          content: Text(l10n.confirmWonMessage),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(l10n.stageWon),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    } else if (stage.isLost) {
      lostReason = await showDialog<String>(
        context: context,
        builder: (ctx) =>
            LostReasonDialog(opportunityTitle: detail.opportunity.title),
      );
      if (lostReason == null || lostReason.trim().isEmpty) return;
    }

    try {
      await _crmService.updateOpportunityStage(
        opportunityId: detail.opportunity.id,
        stageId: stage.id,
        lostReason: lostReason,
      );
      _showSnackBar('${l10n.dealMovedSuccess}: ${stage.name}');
      await _loadDetail();
    } catch (e) {
      _showSnackBar(
        extractCrmErrorMessage(e, l10n.failedToLoadCrm),
        isError: true,
      );
    }
  }

  Future<void> _openQuickLogDialog(String activityType) async {
    final l10n = context.l10n;
    final subjectCtrl = TextEditingController();
    final detailsCtrl = TextEditingController();
    DateTime? dueDate;
    var saving = false;

    final saved = await showDialog<bool>(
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
                      icon: const Icon(Icons.event, size: 18),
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
                  onPressed: saving ? null : () => Navigator.of(ctx).pop(false),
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
                                relatedType: 'OPPORTUNITY',
                                relatedId: widget.opportunityId,
                                dueAt: dueDate?.toUtc().toIso8601String(),
                              ),
                            );
                            if (ctx.mounted) Navigator.of(ctx).pop(true);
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

    if (saved == true) {
      await _loadDetail();
    }
  }

  void _openGenerateQuotation(Opportunity opp) {
    final params = <String, String>{
      'opportunityId': opp.id.toString(),
      if (opp.customerId != null) 'customerId': opp.customerId.toString(),
      if (opp.leadId != null) 'leadId': opp.leadId.toString(),
    };
    final query = Uri(queryParameters: params).query;
    context.push('/crm/quotations/new?$query').then((_) => _loadDetail());
  }

  Widget _buildDealSummaryCard(BuildContext context, Opportunity opp) {
    final l10n = context.l10n;
    final fmt = NumberFormat('#,##0.00', 'en_US');
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.dealDetails,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            _InfoRow(label: l10n.customer, value: opp.customerName),
            _InfoRow(
              label: l10n.expectedValueAed,
              value: '${opp.currencyCode} ${fmt.format(opp.expectedValue)}',
            ),
            _InfoRow(
              label: l10n.winProbability,
              value: '${opp.probabilityPct}%',
            ),
            _InfoRow(
              label: l10n.salesOwner,
              value: opp.ownerName,
            ),
            if (opp.expectedCloseDate.isNotEmpty)
              _InfoRow(label: l10n.expectedClose, value: opp.expectedCloseDate),
            if ((opp.lostReason ?? '').isNotEmpty)
              _InfoRow(label: l10n.primaryReason, value: opp.lostReason!),
          ],
        ),
      ),
    );
  }

  Widget _buildContactCard(BuildContext context, CrmContact? contact) {
    final l10n = context.l10n;
    if (contact == null) return const SizedBox.shrink();
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AppColors.primary.withValues(alpha: 0.12),
          child: Text(
            contact.initials,
            style: const TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Text(contact.fullName),
        subtitle: Text(
          [
            if ((contact.jobTitle ?? '').isNotEmpty) contact.jobTitle!,
            if ((contact.email ?? '').isNotEmpty) contact.email!,
            if ((contact.phone ?? '').isNotEmpty) contact.phone!,
          ].join(' • '),
        ),
        trailing: Text(
          l10n.contactPerson,
          style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
        ),
      ),
    );
  }

  Widget _buildActivitiesAndTasks(
    BuildContext context,
    OpportunityDetail detail,
  ) {
    final l10n = context.l10n;
    final timeline = detail.activities
        .where((a) => a.activityType != 'TASK')
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ActionChip(
              avatar: const Icon(Icons.call_outlined, size: 16),
              label: Text(l10n.logCallLabel),
              onPressed: () => _openQuickLogDialog('CALL'),
            ),
            ActionChip(
              avatar: const Icon(Icons.groups_outlined, size: 16),
              label: Text(l10n.logMeetingLabel),
              onPressed: () => _openQuickLogDialog('MEETING'),
            ),
            ActionChip(
              avatar: const Icon(Icons.email_outlined, size: 16),
              label: Text(l10n.logEmailLabel),
              onPressed: () => _openQuickLogDialog('EMAIL'),
            ),
            ActionChip(
              avatar: const Icon(Icons.chat_outlined, size: 16),
              label: Text(l10n.logWhatsappLabel),
              onPressed: () => _openQuickLogDialog('WHATSAPP'),
            ),
            ActionChip(
              avatar: const Icon(Icons.note_add_outlined, size: 16),
              label: Text(l10n.logNoteLabel),
              onPressed: () => _openQuickLogDialog('NOTE'),
            ),
            ActionChip(
              avatar: const Icon(Icons.add_task_outlined, size: 16),
              label: Text(l10n.logTaskLabel),
              onPressed: () => _openQuickLogDialog('TASK'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.openTasksLabel,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                if (detail.openTasks.isEmpty)
                  Text(
                    l10n.allTasksCompleted,
                    style: const TextStyle(color: AppColors.textSecondary),
                  )
                else
                  ...detail.openTasks.map(
                    (task) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(task.title),
                      subtitle: Text(task.dueDateLabel),
                      trailing: IconButton(
                        tooltip: l10n.completeTaskLabel,
                        icon: const Icon(
                          Icons.check_circle_outline,
                          color: AppColors.success,
                        ),
                        onPressed: () async {
                          try {
                            await _crmService.completeActivity(
                              task.activityId ?? task.id,
                            );
                            await _loadDetail();
                          } catch (e) {
                            _showSnackBar(
                              extractCrmErrorMessage(e, l10n.failedToLoadCrm),
                              isError: true,
                            );
                          }
                        },
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.activities,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                if (timeline.isEmpty)
                  Text(
                    l10n.noActivitiesYet,
                    style: const TextStyle(color: AppColors.textSecondary),
                  )
                else
                  ...timeline.map(
                    (act) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        radius: 16,
                        backgroundColor: AppColors.primary.withValues(
                          alpha: 0.1,
                        ),
                        child: Text(
                          act.activityType.substring(0, 1),
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      title: Text(act.subject),
                      subtitle: (act.details ?? '').isNotEmpty
                          ? Text(act.details!)
                          : null,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQuotationsCard(BuildContext context, OpportunityDetail detail) {
    final l10n = context.l10n;
    final money = NumberFormat('#,##0.00', 'en_US');
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.quotationsList,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                HasPermission(
                  permission: 'QUOTATION_CREATE',
                  child: FilledButton.tonalIcon(
                    onPressed: () =>
                        _openGenerateQuotation(detail.opportunity),
                    icon: const Icon(Icons.add, size: 16),
                    label: Text(l10n.generateQuotation),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (detail.quotations.isEmpty)
              Text(
                l10n.noQuotationsFound,
                style: const TextStyle(color: AppColors.textSecondary),
              )
            else
              ...detail.quotations.map(
                (q) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(q.quotationNo),
                  subtitle: Text('${q.quoteDate} • ${q.status}'),
                  trailing: Text(
                    '${q.currencyCode} ${money.format(q.total)}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  onTap: () => context
                      .push('/crm/quotations/${q.id}')
                      .then((_) => _loadDetail()),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final opp = _detail?.opportunity;

    return Scaffold(
      backgroundColor: AppColors.contentBackground,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(12, 10, 16, 10),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back),
                    tooltip: l10n.backToPipeline,
                    onPressed: () => context.canPop()
                        ? context.pop()
                        : context.go('/crm/pipeline'),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          opp?.title ?? l10n.dealDetails,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        if (opp != null)
                          Text(
                            '${opp.opportunityNo} • ${opp.stage}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _errorMessage != null || _detail == null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.cloud_off_outlined,
                                  size: 40,
                                  color: AppColors.textMuted,
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  _errorMessage ?? l10n.failedToLoadCrm,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                OutlinedButton.icon(
                                  onPressed: _loadDetail,
                                  icon: const Icon(Icons.refresh),
                                  label: Text(l10n.retryLabel),
                                ),
                              ],
                            ),
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: _loadDetail,
                          child: ListView(
                            padding: const EdgeInsets.all(16),
                            children: [
                              if (_detail!.stages.isNotEmpty) ...[
                                SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  child: Row(
                                    children: _detail!.stages.map((st) {
                                      final isCurrent = st.id == opp!.stageId;
                                      return Padding(
                                        padding:
                                            const EdgeInsetsDirectional.only(
                                          end: 8,
                                        ),
                                        child: HasPermission(
                                          permission: 'OPPORTUNITY_EDIT',
                                          fallback: Chip(label: Text(st.name)),
                                          child: ChoiceChip(
                                            label: Text(st.name),
                                            selected: isCurrent,
                                            onSelected: (_) =>
                                                _handleStageChange(st),
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ),
                                const SizedBox(height: 12),
                              ],
                              LayoutBuilder(
                                builder: (_, constraints) {
                                  final wide = constraints.maxWidth >= 900;
                                  if (!wide) {
                                    return Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        _buildDealSummaryCard(context, opp!),
                                        _buildContactCard(
                                          context,
                                          _detail!.contact,
                                        ),
                                        _buildQuotationsCard(context, _detail!),
                                        _buildActivitiesAndTasks(
                                          context,
                                          _detail!,
                                        ),
                                      ],
                                    );
                                  }
                                  return Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        flex: 4,
                                        child: Column(
                                          children: [
                                            _buildDealSummaryCard(
                                              context,
                                              opp!,
                                            ),
                                            _buildContactCard(
                                              context,
                                              _detail!.contact,
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        flex: 5,
                                        child: _buildActivitiesAndTasks(
                                          context,
                                          _detail!,
                                        ),
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        flex: 4,
                                        child: _buildQuotationsCard(
                                          context,
                                          _detail!,
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
