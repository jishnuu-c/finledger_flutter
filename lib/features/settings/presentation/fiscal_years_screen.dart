import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/has_permission.dart';
import '../data/models/settings_models.dart';
import '../data/services/settings_api_error.dart';
import '../data/services/settings_service.dart';
import '../data/services/settings_service_resolver.dart';

class FiscalYearsScreen extends StatefulWidget {
  final SettingsService? settingsService;
  final bool embedded;

  const FiscalYearsScreen({
    super.key,
    this.settingsService,
    this.embedded = false,
  });

  @override
  State<FiscalYearsScreen> createState() => _FiscalYearsScreenState();
}

class _FiscalYearsScreenState extends State<FiscalYearsScreen> {
  late SettingsService _service;
  bool _serviceInitialized = false;

  List<FiscalYearItem> _fiscalYears = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_serviceInitialized) {
      _service = resolveSettingsService(
        context,
        override: widget.settingsService,
      );
      _serviceInitialized = true;
      _load();
    }
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final list = await _service.getFiscalYears();
      if (mounted) {
        setState(() {
          _fiscalYears = list;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = extractSettingsErrorMessage(
            e,
            context.l10n.failedToLoadSettings,
          );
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

  Future<void> _closePeriod(FiscalPeriodItem period) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${l10n.closePeriodLabel} ${period.periodNo}'),
        content: Text(l10n.closePeriodConfirmMsg),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.closePeriodLabel),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await _service.closeFiscalPeriod(period.id);
      _showSnackBar(l10n.periodClosedSuccess);
      await _load();
    } catch (e) {
      _showSnackBar(
        extractSettingsErrorMessage(e, l10n.failedToLoadSettings),
        isError: true,
      );
    }
  }

  Future<void> _openCreateFiscalYearSheet() async {
    final l10n = context.l10n;
    final nextYear = DateTime.now().year + 1;
    final nameCtrl = TextEditingController(text: 'FY$nextYear');
    var startDate = '$nextYear-01-01';
    var endDate = '$nextYear-12-31';
    var autoPeriods = true;
    var saving = false;
    final formKey = GlobalKey<FormState>();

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
                              l10n.newFiscalYearLabel,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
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
                        controller: nameCtrl,
                        decoration: InputDecoration(
                          labelText: '${l10n.fiscalYear} *',
                          border: const OutlineInputBorder(),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? l10n.fiscalYear
                            : null,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () async {
                                final picked = await showDatePicker(
                                  context: ctx,
                                  initialDate: DateTime.tryParse(startDate) ??
                                      DateTime.now(),
                                  firstDate: DateTime(2015),
                                  lastDate: DateTime(2040),
                                );
                                if (picked != null) {
                                  setSheetState(
                                    () => startDate =
                                        picked.toIso8601String().split('T').first,
                                  );
                                }
                              },
                              icon: const Icon(Icons.calendar_today, size: 16),
                              label: Text(startDate),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () async {
                                final picked = await showDatePicker(
                                  context: ctx,
                                  initialDate: DateTime.tryParse(endDate) ??
                                      DateTime.now(),
                                  firstDate: DateTime(2015),
                                  lastDate: DateTime(2040),
                                );
                                if (picked != null) {
                                  setSheetState(
                                    () => endDate =
                                        picked.toIso8601String().split('T').first,
                                  );
                                }
                              },
                              icon: const Icon(Icons.event, size: 16),
                              label: Text(endDate),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(l10n.autoGeneratePeriodsLabel),
                        value: autoPeriods,
                        onChanged: (v) =>
                            setSheetState(() => autoPeriods = v),
                      ),
                      const SizedBox(height: 12),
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
                                        await _service.createFiscalYear(
                                          CreateFiscalYearRequest(
                                            name: nameCtrl.text,
                                            startDate: startDate,
                                            endDate: endDate,
                                            autoGeneratePeriods: autoPeriods,
                                          ),
                                        );
                                        if (ctx.mounted) {
                                          Navigator.of(ctx).pop(true);
                                        }
                                      } catch (e) {
                                        setSheetState(() => saving = false);
                                        _showSnackBar(
                                          extractSettingsErrorMessage(
                                            e,
                                            l10n.failedToLoadSettings,
                                          ),
                                          isError: true,
                                        );
                                      }
                                    },
                              child: saving
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Text(l10n.save),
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
      _showSnackBar(l10n.fiscalYearCreatedSuccess);
      await _load();
    }
  }

  Color _statusColor(String status) {
    switch (status.toUpperCase()) {
      case 'OPEN':
        return AppColors.success;
      case 'CLOSED':
        return AppColors.warning;
      case 'LOCKED':
        return AppColors.error;
      default:
        return AppColors.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final canPop = GoRouter.maybeOf(context)?.canPop() ??
        Navigator.of(context).canPop();

    final body = Column(
      children: [
        if (!widget.embedded) ...[
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(12, 12, 16, 12),
            child: Row(
              children: [
                if (canPop)
                  IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () {
                      final r = GoRouter.maybeOf(context);
                      if (r != null && r.canPop()) {
                        r.pop();
                      } else {
                        Navigator.of(context).maybePop();
                      }
                    },
                  ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.fiscalYearsAndLocking,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l10n.fiscalYearsSubtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
        ],
        Expanded(
          child: _isLoading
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
                              color: AppColors.textMuted,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              _errorMessage!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                              onPressed: _load,
                              icon: const Icon(Icons.refresh),
                              label: Text(l10n.retryLabel),
                            ),
                          ],
                        ),
                      ),
                    )
                  : _fiscalYears.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(l10n.fiscalYearsSubtitle),
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: _load,
                          child: ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
                            itemCount: _fiscalYears.length,
                            itemBuilder: (_, idx) {
                              final fy = _fiscalYears[idx];
                              final fyColor = _statusColor(fy.status);
                              return Card(
                                margin: const EdgeInsets.only(bottom: 12),
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  fy.name,
                                                  style: const TextStyle(
                                                    fontSize: 16,
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                                ),
                                                Text(
                                                  '${fy.startDate} → ${fy.endDate}',
                                                  style: const TextStyle(
                                                    fontSize: 12.5,
                                                    color:
                                                        AppColors.textSecondary,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: fyColor.withValues(
                                                alpha: 0.12,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            child: Text(
                                              fy.status,
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w700,
                                                color: fyColor,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (fy.periods.isNotEmpty) ...[
                                        const Divider(height: 20),
                                        ...fy.periods.map((p) {
                                          final pColor = _statusColor(p.status);
                                          return ListTile(
                                            contentPadding: EdgeInsets.zero,
                                            dense: true,
                                            title: Text(
                                              '${l10n.fiscalPeriodLabel} ${p.periodNo}',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            subtitle: Text(
                                              '${p.startDate} – ${p.endDate}',
                                            ),
                                            trailing: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Chip(
                                                  label: Text(
                                                    p.status,
                                                    style: TextStyle(
                                                      fontSize: 10.5,
                                                      color: pColor,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                                  ),
                                                  visualDensity:
                                                      VisualDensity.compact,
                                                ),
                                                if (p.status.toUpperCase() ==
                                                    'OPEN') ...[
                                                  const SizedBox(width: 6),
                                                  HasPermission(
                                                    permission: 'SETTINGS_EDIT',
                                                    child: TextButton(
                                                      onPressed: () =>
                                                          _closePeriod(p),
                                                      child: Text(
                                                        l10n.closePeriodLabel,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                          );
                                        }),
                                      ],
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
        ),
      ],
    );

    if (widget.embedded) return body;

    return Scaffold(
      backgroundColor: AppColors.contentBackground,
      floatingActionButton: HasPermission(
        permission: 'SETTINGS_EDIT',
        child: FloatingActionButton.extended(
          onPressed: _openCreateFiscalYearSheet,
          icon: const Icon(Icons.add),
          label: Text(l10n.newFiscalYearLabel),
        ),
      ),
      body: SafeArea(child: body),
    );
  }
}
