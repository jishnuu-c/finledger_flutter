import 'package:flutter/material.dart';
import '../../../../core/localization/locale_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../settings/data/services/settings_api_error.dart';
import '../../data/models/account_model.dart';

/// Opens a mobile-friendly bottom sheet (or centered sheet on wide screens)
/// to create or edit a Chart of Accounts entry, matching Angular's modal.
Future<bool?> showAccountFormSheet({
  required BuildContext context,
  required List<Account> groupAccounts,
  Account? initialAccount,
  required Future<void> Function(Account account) onSave,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (_) => NewAccountDialog(
      groupAccounts: groupAccounts,
      initialAccount: initialAccount,
      onSave: onSave,
    ),
  );
}

class NewAccountDialog extends StatefulWidget {
  final List<Account> groupAccounts;
  final Account? initialAccount;
  final Future<void> Function(Account account) onSave;

  const NewAccountDialog({
    super.key,
    required this.groupAccounts,
    this.initialAccount,
    required this.onSave,
  });

  @override
  State<NewAccountDialog> createState() => _NewAccountDialogState();
}

class _NewAccountDialogState extends State<NewAccountDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _codeController;
  late final TextEditingController _nameController;
  late final TextEditingController _subTypeController;

  late AccountType _selectedType;
  late String _normalBalance;
  int? _selectedParentId;
  bool _isGroup = false;
  bool _isActive = true;
  bool _isSaving = false;

  bool get _isEditing => widget.initialAccount != null;

  @override
  void initState() {
    super.initState();
    final acc = widget.initialAccount;
    _codeController = TextEditingController(text: acc?.code ?? '');
    _nameController = TextEditingController(text: acc?.name ?? '');
    _subTypeController = TextEditingController(text: acc?.subType ?? '');
    // Angular defaults to EXPENSE + DEBIT when creating a new account.
    _selectedType = acc?.accountType ?? AccountType.expense;
    _normalBalance = acc?.normalBalance ?? 'DEBIT';
    _selectedParentId = acc?.parentId;
    _isGroup = acc?.isGroup ?? false;
    _isActive = acc?.isActive ?? true;
  }

  @override
  void dispose() {
    _codeController.dispose();
    _nameController.dispose();
    _subTypeController.dispose();
    super.dispose();
  }

  String _localizedTypeLabel(BuildContext context, AccountType type) {
    final l = context.l10n;
    switch (type) {
      case AccountType.asset:
        return l.accountTypeAsset;
      case AccountType.liability:
        return l.accountTypeLiability;
      case AccountType.equity:
        return l.accountTypeEquity;
      case AccountType.income:
        return l.accountTypeIncome;
      case AccountType.expense:
        return l.accountTypeExpense;
    }
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate() || _isSaving) return;

    setState(() => _isSaving = true);
    final l = context.l10n;

    try {
      final existing = widget.initialAccount;
      final subTypeText = _subTypeController.text.trim();
      final account = Account(
        id: existing?.id ?? 0,
        companyId: existing?.companyId ?? 1,
        code: _codeController.text.trim(),
        name: _nameController.text.trim(),
        accountType: _selectedType,
        subType: subTypeText.isNotEmpty ? subTypeText : null,
        parentId: _selectedParentId,
        isGroup: _isGroup,
        normalBalance: _normalBalance,
        currencyCode: existing?.currencyCode ?? 'AED',
        openingBalance: existing?.openingBalance ?? 0.0,
        currentBalance: existing?.currentBalance ?? 0.0,
        isSystem: existing?.isSystem ?? false,
        isActive: _isActive,
      );

      await widget.onSave(account);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(extractSettingsErrorMessage(e, l.failedToLoadSettings)),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final isMobile = MediaQuery.of(context).size.width < 600;
    final availableParents = widget.groupAccounts
        .where((g) => g.id != widget.initialAccount?.id)
        .toList();
    final safeParentId =
        availableParents.any((g) => g.id == _selectedParentId) ? _selectedParentId : null;

    final codeField = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${l.accountCode} *',
          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF334155)),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: _codeController,
          style: const TextStyle(fontSize: 13.5),
          decoration: const InputDecoration(
            hintText: '5230',
            isDense: true,
            border: OutlineInputBorder(),
          ),
          validator: (val) => (val == null || val.trim().isEmpty) ? l.validationRequired : null,
        ),
      ],
    );

    final typeField = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${l.accountTypeLabel} *',
          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF334155)),
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<AccountType>(
          isExpanded: true,
          initialValue: _selectedType,
          isDense: true,
          decoration: const InputDecoration(
            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            border: OutlineInputBorder(),
          ),
          items: AccountType.values
              .map(
                (t) => DropdownMenuItem(
                  value: t,
                  child: Text(
                    _localizedTypeLabel(context, t),
                    style: const TextStyle(fontSize: 13.5),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
              .toList(),
          onChanged: (val) {
            if (val != null) {
              setState(() {
                _selectedType = val;
                _normalBalance =
                    (val == AccountType.asset || val == AccountType.expense) ? 'DEBIT' : 'CREDIT';
              });
            }
          },
        ),
      ],
    );

    final normalBalanceField = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${l.normalBalanceLabel} *',
          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF334155)),
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          isExpanded: true,
          initialValue: _normalBalance,
          isDense: true,
          decoration: const InputDecoration(
            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            border: OutlineInputBorder(),
          ),
          items: [
            DropdownMenuItem(
              value: 'DEBIT',
              child: Text(l.debit, style: const TextStyle(fontSize: 13.5), overflow: TextOverflow.ellipsis),
            ),
            DropdownMenuItem(
              value: 'CREDIT',
              child: Text(l.credit, style: const TextStyle(fontSize: 13.5), overflow: TextOverflow.ellipsis),
            ),
          ],
          onChanged: (val) {
            if (val != null) setState(() => _normalBalance = val);
          },
        ),
      ],
    );

    final subTypeField = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l.subTypeOptional,
          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF334155)),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: _subTypeController,
          style: const TextStyle(fontSize: 13.5),
          decoration: const InputDecoration(
            hintText: 'BANK, EXPENSE',
            isDense: true,
            border: OutlineInputBorder(),
          ),
        ),
      ],
    );

    return Padding(
      padding: EdgeInsetsDirectional.only(
        start: isMobile ? 16 : 24,
        end: isMobile ? 16 : 24,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Modal Header
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _isEditing
                          ? '${l.editAccountTitle}: ${widget.initialAccount!.code}'
                          : l.newGlAccount,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    icon: const Icon(Icons.close_rounded, size: 22, color: Color(0xFF64748B)),
                  ),
                ],
              ),
              const Divider(height: 16, color: Color(0xFFE2E8F0)),
              const SizedBox(height: 8),

              // Code & Account Type
              if (isMobile) ...[
                codeField,
                const SizedBox(height: 12),
                typeField,
              ] else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: codeField),
                    const SizedBox(width: 14),
                    Expanded(child: typeField),
                  ],
                ),
              const SizedBox(height: 12),

              // Account Name
              Text(
                '${l.accountName} *',
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF334155)),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: _nameController,
                style: const TextStyle(fontSize: 13.5),
                decoration: InputDecoration(
                  hintText: l.accountName,
                  isDense: true,
                  border: const OutlineInputBorder(),
                ),
                validator: (val) => (val == null || val.trim().isEmpty) ? l.validationRequired : null,
              ),
              const SizedBox(height: 12),

              // Normal Balance & Sub-Type
              if (isMobile) ...[
                normalBalanceField,
                const SizedBox(height: 12),
                subTypeField,
              ] else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: normalBalanceField),
                    const SizedBox(width: 14),
                    Expanded(child: subTypeField),
                  ],
                ),
              const SizedBox(height: 12),

              // Parent Group Account
              Text(
                l.parentGroupLabel,
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF334155)),
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<int?>(
                isExpanded: true,
                initialValue: safeParentId,
                isDense: true,
                decoration: const InputDecoration(
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  border: OutlineInputBorder(),
                ),
                items: [
                  DropdownMenuItem<int?>(
                    value: null,
                    child: Text(
                      l.rootLevelOption,
                      style: const TextStyle(fontSize: 13.5, color: Color(0xFF64748B)),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  ...availableParents.map(
                    (a) => DropdownMenuItem<int?>(
                      value: a.id,
                      child: Text(
                        '${a.code} - ${a.name}',
                        style: const TextStyle(fontSize: 13.5),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
                onChanged: (val) => setState(() => _selectedParentId = val),
              ),
              const SizedBox(height: 8),

              // Header Group & Active toggles
              Wrap(
                spacing: 16,
                runSpacing: 4,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Checkbox(
                        value: _isGroup,
                        activeColor: const Color(0xFF2563EB),
                        onChanged: (val) => setState(() => _isGroup = val ?? false),
                      ),
                      Flexible(
                        child: GestureDetector(
                          onTap: () => setState(() => _isGroup = !_isGroup),
                          child: Text(
                            l.isGroupLabel,
                            style: const TextStyle(fontSize: 13, color: Color(0xFF334155)),
                          ),
                        ),
                      ),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Checkbox(
                        value: _isActive,
                        activeColor: const Color(0xFF2563EB),
                        onChanged: (val) => setState(() => _isActive = val ?? true),
                      ),
                      GestureDetector(
                        onTap: () => setState(() => _isActive = !_isActive),
                        child: Text(
                          l.statusActive,
                          style: const TextStyle(fontSize: 13, color: Color(0xFF334155)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Footer buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: _isSaving ? null : () => Navigator.of(context).pop(false),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0xFFCBD5E1)),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    child: Text(l.cancel, style: const TextStyle(color: Color(0xFF334155))),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton(
                    onPressed: _isSaving ? null : _handleSubmit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2563EB),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    child: _isSaving
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              ),
                              const SizedBox(width: 8),
                              Text(l.savingAccount),
                            ],
                          )
                        : Text(l.saveAccount),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
