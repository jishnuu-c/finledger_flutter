import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/has_permission.dart';
import '../data/models/settings_models.dart';
import '../data/services/settings_api_error.dart';
import '../data/services/settings_service.dart';
import '../data/services/settings_service_resolver.dart';

class RoleManagementScreen extends StatefulWidget {
  final SettingsService? settingsService;
  final bool embedded;

  const RoleManagementScreen({
    super.key,
    this.settingsService,
    this.embedded = false,
  });

  @override
  State<RoleManagementScreen> createState() => _RoleManagementScreenState();
}

class _RoleManagementScreenState extends State<RoleManagementScreen> {
  late SettingsService _service;
  bool _serviceInitialized = false;

  List<RoleItem> _roles = [];
  List<PermissionItem> _allPermissions = [];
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
      final results = await Future.wait<dynamic>([
        _service.getRoles(),
        _service.getAllPermissions(),
      ]);
      if (mounted) {
        setState(() {
          _roles = results[0] as List<RoleItem>;
          _allPermissions = results[1] as List<PermissionItem>;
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

  Map<String, List<PermissionItem>> get _groupedPermissions {
    final map = <String, List<PermissionItem>>{};
    for (final perm in _allPermissions) {
      map.putIfAbsent(perm.module, () => []).add(perm);
    }
    return Map.fromEntries(
      map.entries.toList()..sort((a, b) => a.key.compareTo(b.key)),
    );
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

  Future<void> _openRoleEditorSheet([RoleItem? existing]) async {
    final l10n = context.l10n;
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final selectedCodes = Set<String>.from(existing?.permissions ?? const []);
    var saving = false;

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetCtx) {
        final groups = _groupedPermissions;
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Padding(
              padding: EdgeInsetsDirectional.only(
                start: 16,
                end: 16,
                top: 16,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
              ),
              child: DraggableScrollableSheet(
                expand: false,
                initialChildSize: 0.85,
                maxChildSize: 0.95,
                minChildSize: 0.5,
                builder: (_, scrollCtrl) {
                  return Form(
                    key: formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                existing == null
                                    ? l10n.newRoleLabel
                                    : '${l10n.editRoleLabel}: ${existing.name}',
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
                        const SizedBox(height: 10),
                        Expanded(
                          child: ListView(
                            controller: scrollCtrl,
                            children: [
                              TextFormField(
                                controller: nameCtrl,
                                decoration: InputDecoration(
                                  labelText: '${l10n.roleDirective} *',
                                  border: const OutlineInputBorder(),
                                ),
                                validator: (v) =>
                                    (v == null || v.trim().isEmpty)
                                        ? l10n.roleDirective
                                        : null,
                              ),
                              const SizedBox(height: 10),
                              TextFormField(
                                controller: descCtrl,
                                decoration: InputDecoration(
                                  labelText: l10n.description,
                                  border: const OutlineInputBorder(),
                                ),
                              ),
                              const SizedBox(height: 14),
                              Text(
                                '${l10n.permissionsByModuleLabel} (${selectedCodes.length})',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 8),
                              ...groups.entries.map(
                                (entry) => Card(
                                  margin: const EdgeInsets.only(bottom: 10),
                                  child: ExpansionTile(
                                    title: Text(
                                      entry.key,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                    initiallyExpanded: true,
                                    children: entry.value
                                        .map(
                                          (perm) => CheckboxListTile(
                                            dense: true,
                                            title: Text(
                                              perm.code,
                                              style: const TextStyle(
                                                fontFamily: 'monospace',
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            subtitle: (perm.description ?? '')
                                                    .isNotEmpty
                                                ? Text(perm.description!)
                                                : null,
                                            value: selectedCodes.contains(
                                              perm.code,
                                            ),
                                            onChanged: (checked) {
                                              setSheetState(() {
                                                if (checked == true) {
                                                  selectedCodes.add(perm.code);
                                                } else {
                                                  selectedCodes.remove(
                                                    perm.code,
                                                  );
                                                }
                                              });
                                            },
                                          ),
                                        )
                                        .toList(),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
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
                                          final req = RoleRequest(
                                            name: nameCtrl.text,
                                            description: descCtrl.text,
                                            permissionCodes:
                                                selectedCodes.toList()..sort(),
                                          );
                                          if (existing == null) {
                                            await _service.createRole(req);
                                          } else {
                                            await _service.updateRole(
                                              existing.id,
                                              req,
                                            );
                                          }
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
                                    : Text(l10n.saveRolePermissionsLabel),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            );
          },
        );
      },
    );

    if (saved == true) {
      _showSnackBar(l10n.settingsSavedSuccess);
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final canPop = GoRouter.maybeOf(context)?.canPop() ??
        Navigator.of(context).canPop();

    final content = Column(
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
                        l10n.rolesTitle,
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
                        l10n.rolesSubtitle,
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
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
                        itemCount: _roles.length,
                        itemBuilder: (_, idx) {
                          final role = _roles[idx];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              role.name,
                                              style: const TextStyle(
                                                fontSize: 15.5,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            if ((role.description ?? '')
                                                .isNotEmpty)
                                              Text(
                                                role.description!,
                                                style: const TextStyle(
                                                  fontSize: 12.5,
                                                  color:
                                                      AppColors.textSecondary,
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                      HasPermission.any(
                                        permissions: const [
                                          'ROLE_EDIT',
                                          'SETTINGS_EDIT',
                                        ],
                                        child: OutlinedButton(
                                          onPressed: () =>
                                              _openRoleEditorSheet(role),
                                          child: Text(l10n.editRoleLabel),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    '${role.permissions.length} ${l10n.permissionsByModuleLabel}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: [
                                      ...role.permissions.take(6).map(
                                            (p) => Chip(
                                              label: Text(
                                                p,
                                                style: const TextStyle(
                                                  fontSize: 10.5,
                                                  fontFamily: 'monospace',
                                                ),
                                              ),
                                              visualDensity:
                                                  VisualDensity.compact,
                                            ),
                                          ),
                                      if (role.permissions.length > 6)
                                        Chip(
                                          label: Text(
                                            '+${role.permissions.length - 6}',
                                            style: const TextStyle(
                                              fontSize: 10.5,
                                            ),
                                          ),
                                          visualDensity: VisualDensity.compact,
                                        ),
                                    ],
                                  ),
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

    if (widget.embedded) return content;

    return Scaffold(
      backgroundColor: AppColors.contentBackground,
      floatingActionButton: HasPermission.any(
        permissions: const ['ROLE_EDIT', 'SETTINGS_EDIT'],
        child: FloatingActionButton.extended(
          onPressed: () => _openRoleEditorSheet(),
          icon: const Icon(Icons.add),
          label: Text(l10n.newRoleLabel),
        ),
      ),
      body: SafeArea(child: content),
    );
  }
}
