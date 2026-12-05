import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/has_permission.dart';
import '../data/models/settings_models.dart';
import '../data/services/settings_api_error.dart';
import '../data/services/settings_service.dart';
import '../data/services/settings_service_resolver.dart';

class UserManagementScreen extends StatefulWidget {
  final SettingsService? settingsService;
  final bool embedded;

  const UserManagementScreen({
    super.key,
    this.settingsService,
    this.embedded = false,
  });

  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen> {
  late SettingsService _service;
  bool _serviceInitialized = false;

  List<SettingsUser> _users = [];
  List<RoleItem> _roles = [];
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
        _service.getUsers(page: 0, size: 50),
        _service.getRoles().catchError((_) => <RoleItem>[]),
      ]);
      if (mounted) {
        setState(() {
          _users = (results[0] as SettingsPage<SettingsUser>).content;
          _roles = results[1] as List<RoleItem>;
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

  Future<void> _unlockUser(SettingsUser user) async {
    final l10n = context.l10n;
    final roleIds = _roles
        .where((r) => user.roles.contains(r.name))
        .map((r) => r.id)
        .toList();
    try {
      await _service.updateUser(
        user.id,
        UpdateUserRequest(
          fullName: user.fullName,
          status: 'ACTIVE',
          roleIds: roleIds.isEmpty ? null : roleIds,
        ),
      );
      _showSnackBar(l10n.settingsSavedSuccess);
      await _load();
    } catch (e) {
      _showSnackBar(
        extractSettingsErrorMessage(e, l10n.failedToLoadSettings),
        isError: true,
      );
    }
  }

  Future<void> _openUserSheet([SettingsUser? existing]) async {
    final l10n = context.l10n;
    final formKey = GlobalKey<FormState>();
    final fullNameCtrl = TextEditingController(text: existing?.fullName ?? '');
    final emailCtrl = TextEditingController(text: existing?.email ?? '');
    final passwordCtrl = TextEditingController();
    var selectedStatus = existing?.status ?? 'ACTIVE';
    final selectedRoleIds = <int>{
      for (final r in _roles)
        if (existing?.roles.contains(r.name) == true) r.id,
    };
    var saving = false;

    final saved = await showModalBottomSheet<bool>(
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
                              existing == null
                                  ? l10n.newUserLabel
                                  : '${l10n.editUserLabel}: ${existing.fullName}',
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
                        controller: fullNameCtrl,
                        decoration: InputDecoration(
                          labelText: '${l10n.fullName} *',
                          border: const OutlineInputBorder(),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? l10n.fullName
                            : null,
                      ),
                      if (existing == null) ...[
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: emailCtrl,
                          keyboardType: TextInputType.emailAddress,
                          decoration: InputDecoration(
                            labelText: '${l10n.email} *',
                            border: const OutlineInputBorder(),
                          ),
                          validator: (v) =>
                              (v == null || !v.contains('@')) ? l10n.email : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: passwordCtrl,
                          obscureText: true,
                          decoration: InputDecoration(
                            labelText: '${l10n.tempPasswordLabel} *',
                            border: const OutlineInputBorder(),
                          ),
                          validator: (v) => (v == null || v.length < 8)
                              ? l10n.tempPasswordLabel
                              : null,
                        ),
                      ] else ...[
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          initialValue: selectedStatus,
                          decoration: InputDecoration(
                            labelText: l10n.status,
                            border: const OutlineInputBorder(),
                          ),
                          items: [
                            DropdownMenuItem(
                              value: 'ACTIVE',
                              child: Text(l10n.statusActive),
                            ),
                            DropdownMenuItem(
                              value: 'LOCKED',
                              child: Text(l10n.userStatusLocked),
                            ),
                            DropdownMenuItem(
                              value: 'DISABLED',
                              child: Text(l10n.userStatusDisabled),
                            ),
                          ],
                          onChanged: (v) {
                            if (v != null) {
                              setSheetState(() => selectedStatus = v);
                            }
                          },
                        ),
                      ],
                      if (_roles.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        Text(
                          l10n.assignedRolesLabel,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        ..._roles.map(
                          (role) => CheckboxListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            title: Text(role.name),
                            subtitle: (role.description ?? '').isNotEmpty
                                ? Text(role.description!)
                                : null,
                            value: selectedRoleIds.contains(role.id),
                            onChanged: (checked) {
                              setSheetState(() {
                                if (checked == true) {
                                  selectedRoleIds.add(role.id);
                                } else {
                                  selectedRoleIds.remove(role.id);
                                }
                              });
                            },
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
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
                                        if (existing == null) {
                                          await _service.createUser(
                                            CreateUserRequest(
                                              email: emailCtrl.text,
                                              password: passwordCtrl.text,
                                              fullName: fullNameCtrl.text,
                                              roleIds: selectedRoleIds.toList(),
                                            ),
                                          );
                                        } else {
                                          await _service.updateUser(
                                            existing.id,
                                            UpdateUserRequest(
                                              fullName: fullNameCtrl.text,
                                              status: selectedStatus,
                                              roleIds: selectedRoleIds.toList(),
                                            ),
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

    if (saved == true) {
      _showSnackBar(l10n.settingsSavedSuccess);
      await _load();
    }
  }

  Color _statusColor(String status) {
    switch (status.toUpperCase()) {
      case 'ACTIVE':
        return AppColors.success;
      case 'LOCKED':
        return AppColors.warning;
      case 'DISABLED':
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
                        l10n.usersTitle,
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
                        l10n.usersSubtitle,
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
                        itemCount: _users.length,
                        itemBuilder: (_, idx) {
                          final u = _users[idx];
                          final stColor = _statusColor(u.status);
                          final isLocked = u.status == 'LOCKED' ||
                              u.status == 'DISABLED';
                          return Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      CircleAvatar(
                                        backgroundColor: AppColors.primary
                                            .withValues(alpha: 0.1),
                                        child: Text(
                                          u.fullName.isNotEmpty
                                              ? u.fullName[0].toUpperCase()
                                              : 'U',
                                          style: const TextStyle(
                                            color: AppColors.primary,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              u.fullName,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                                fontSize: 15,
                                              ),
                                            ),
                                            Text(
                                              u.email,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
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
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: stColor.withValues(
                                            alpha: 0.12,
                                          ),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        child: Text(
                                          u.status,
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: stColor,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: u.roles
                                        .map(
                                          (r) => Chip(
                                            label: Text(
                                              r,
                                              style: const TextStyle(
                                                fontSize: 11,
                                              ),
                                            ),
                                            visualDensity:
                                                VisualDensity.compact,
                                          ),
                                        )
                                        .toList(),
                                  ),
                                  const SizedBox(height: 6),
                                  HasPermission.any(
                                    permissions: const [
                                      'USER_EDIT',
                                      'SETTINGS_EDIT',
                                    ],
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.end,
                                      children: [
                                        if (isLocked)
                                          TextButton.icon(
                                            onPressed: () => _unlockUser(u),
                                            icon: const Icon(
                                              Icons.lock_open,
                                              size: 16,
                                            ),
                                            label: Text(l10n.unlockUserLabel),
                                          ),
                                        TextButton.icon(
                                          onPressed: () => _openUserSheet(u),
                                          icon: const Icon(
                                            Icons.edit_outlined,
                                            size: 16,
                                          ),
                                          label: Text(l10n.edit),
                                        ),
                                      ],
                                    ),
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

    if (widget.embedded) return body;

    return Scaffold(
      backgroundColor: AppColors.contentBackground,
      floatingActionButton: HasPermission.any(
        permissions: const ['USER_CREATE', 'SETTINGS_EDIT'],
        child: FloatingActionButton.extended(
          onPressed: () => _openUserSheet(),
          icon: const Icon(Icons.person_add),
          label: Text(l10n.newUserLabel),
        ),
      ),
      body: SafeArea(child: body),
    );
  }
}
