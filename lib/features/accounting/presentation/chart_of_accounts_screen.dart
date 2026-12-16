import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/localization/locale_provider.dart';
import '../../../../core/services/file_download_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/has_permission.dart';
import '../../settings/data/services/settings_api_error.dart';
import '../../settings/data/services/settings_service_resolver.dart';
import '../data/models/account_model.dart';
import '../data/services/accounting_service.dart';
import 'widgets/new_account_dialog.dart';

class _ParsedAccountRow {
  final String code;
  final String name;
  final AccountType accountType;
  final String rawType;
  final String normalBalance;
  final String? subType;
  final bool isValid;
  String? errorMessage;
  String importStatus; // 'PENDING' | 'SUCCESS' | 'ERROR'

  _ParsedAccountRow({
    required this.code,
    required this.name,
    required this.accountType,
    required this.rawType,
    required this.normalBalance,
    this.subType,
    this.isValid = true,
    this.errorMessage,
  }) : importStatus = 'PENDING';
}

class ChartOfAccountsScreen extends StatefulWidget {
  final AccountingService? accountingService;

  const ChartOfAccountsScreen({super.key, this.accountingService});

  @override
  State<ChartOfAccountsScreen> createState() => _ChartOfAccountsScreenState();
}

class _ChartOfAccountsScreenState extends State<ChartOfAccountsScreen> {
  late AccountingService _accountingService;
  bool _serviceInitialized = false;
  final TextEditingController _searchController = TextEditingController();

  String _selectedType = 'ALL';
  String _selectedStatus = 'ALL';
  List<Account> _allAccounts = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_serviceInitialized) {
      _accountingService = resolveSettingsAccountingService(
        context,
        override: widget.accountingService,
      );
      _serviceInitialized = true;
      _loadAccounts();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadAccounts() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      // Matches Angular's SettingsService.getAccounts(): GET /api/v1/accounts?size=200 (all statuses)
      final page = await _accountingService.getAccountsPage(page: 0, size: 500);
      if (mounted) {
        setState(() {
          _allAccounts = page.content;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _allAccounts = const [];
          _isLoading = false;
          _errorMessage = extractSettingsErrorMessage(
            e,
            context.l10n.failedToLoadSettings,
          );
        });
      }
    }
  }

  List<Account> get _filteredAccounts {
    final q = _searchController.text.trim().toLowerCase();
    return _allAccounts.where((a) {
      if (_selectedType != 'ALL' && a.accountType.code.toUpperCase() != _selectedType) {
        return false;
      }
      if (_selectedStatus == 'ACTIVE' && !a.isActive) return false;
      if (_selectedStatus == 'INACTIVE' && a.isActive) return false;
      if (q.isNotEmpty) {
        final matchesCode = a.code.toLowerCase().contains(q);
        final matchesName = a.name.toLowerCase().contains(q);
        final matchesSub = (a.subType ?? '').toLowerCase().contains(q);
        if (!matchesCode && !matchesName && !matchesSub) return false;
      }
      return true;
    }).toList();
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

  Future<void> _openNewAccountModal() async {
    final l10n = context.l10n;
    final groupAccounts = _allAccounts.where((a) => a.isGroup).toList();
    final saved = await showAccountFormSheet(
      context: context,
      groupAccounts: groupAccounts,
      onSave: (newAccount) async {
        await _accountingService.createAccount(newAccount);
      },
    );
    if (saved == true) {
      _showSnackBar(l10n.settingsSavedSuccess);
      await _loadAccounts();
    }
  }

  Future<void> _openEditAccountModal(Account acc) async {
    final l10n = context.l10n;
    final groupAccounts = _allAccounts.where((a) => a.isGroup && a.id != acc.id).toList();
    final saved = await showAccountFormSheet(
      context: context,
      groupAccounts: groupAccounts,
      initialAccount: acc,
      onSave: (updated) async {
        await _accountingService.updateAccount(acc.id, updated);
      },
    );
    if (saved == true) {
      _showSnackBar(l10n.settingsSavedSuccess);
      await _loadAccounts();
    }
  }

  Future<void> _exportCsv() async {
    final l10n = context.l10n;
    final list = _filteredAccounts;
    final headers = [
      'Code',
      'Name',
      'AccountType',
      'NormalBalance',
      'Classification',
      'Status',
    ];
    final rows = list.map((a) {
      final safeName = a.name.replaceAll('"', '""');
      final cls = a.isGroup ? 'Header Group' : (a.subType ?? 'Transactional');
      final status = a.isActive ? 'Active' : 'Inactive';
      return '"${a.code}","$safeName","${a.accountType.code}","${a.normalBalance}","$cls","$status"';
    });
    final csv = [headers.join(','), ...rows].join('\r\n');
    await Clipboard.setData(ClipboardData(text: csv));
    if (!mounted) return;
    await FileDownloadService.saveAndShowSnackBar(
      context,
      bytes: Uint8List.fromList(utf8.encode(csv)),
      fileName: 'chart-of-accounts.csv',
      mimeType: 'text/csv',
      messagePrefix: '${l10n.coaExportedMsg} (${list.length})',
    );
  }

  List<String> _parseCsvLine(String line) {
    final result = <String>[];
    final cur = StringBuffer();
    var inQuotes = false;
    for (var i = 0; i < line.length; i++) {
      final c = line[i];
      if (c == '"') {
        inQuotes = !inQuotes;
      } else if (c == ',' && !inQuotes) {
        result.add(cur.toString().replaceAll(RegExp(r'^"|"$'), '').trim());
        cur.clear();
      } else {
        cur.write(c);
      }
    }
    result.add(cur.toString().replaceAll(RegExp(r'^"|"$'), '').trim());
    return result;
  }

  List<_ParsedAccountRow> _parseCsvContent(String csv, void Function(String) onError) {
    final lines = csv
        .split(RegExp(r'\r?\n'))
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
    if (lines.length < 2) {
      onError('CSV must include a header row and at least one data row.');
      return [];
    }

    final header = lines.first
        .toLowerCase()
        .split(',')
        .map((h) => h.replaceAll(RegExp(r'''["']'''), '').trim())
        .toList();
    final codeIdx = header.indexWhere((h) => h.contains('code'));
    final nameIdx = header.indexWhere((h) => h.contains('name'));
    final typeIdx = header.indexWhere((h) => h.contains('type'));
    final balIdx = header.indexWhere((h) => h.contains('balance'));
    final subTypeIdx = header.indexWhere((h) => h.contains('subtype') || h.contains('class'));

    if (codeIdx == -1 || nameIdx == -1) {
      onError('CSV header must contain "Code" and "Name" columns.');
      return [];
    }

    const validTypes = ['ASSET', 'LIABILITY', 'EQUITY', 'INCOME', 'EXPENSE'];
    const validBalances = ['DEBIT', 'CREDIT'];
    final parsed = <_ParsedAccountRow>[];

    for (var i = 1; i < lines.length; i++) {
      final cols = _parseCsvLine(lines[i]);
      final code = codeIdx < cols.length ? cols[codeIdx].trim() : '';
      final name = nameIdx < cols.length ? cols[nameIdx].trim() : '';
      final rawType = (typeIdx != -1 && typeIdx < cols.length && cols[typeIdx].trim().isNotEmpty
              ? cols[typeIdx].trim()
              : 'EXPENSE')
          .toUpperCase();
      final defaultBal = (rawType == 'ASSET' || rawType == 'EXPENSE') ? 'DEBIT' : 'CREDIT';
      final rawBal = (balIdx != -1 && balIdx < cols.length && cols[balIdx].trim().isNotEmpty
              ? cols[balIdx].trim()
              : defaultBal)
          .toUpperCase();
      final subType =
          (subTypeIdx != -1 && subTypeIdx < cols.length && cols[subTypeIdx].trim().isNotEmpty)
              ? cols[subTypeIdx].trim()
              : null;

      var isValid = true;
      String? errorMsg;

      if (code.isEmpty) {
        isValid = false;
        errorMsg = 'Missing account code';
      } else if (name.isEmpty) {
        isValid = false;
        errorMsg = 'Missing account name';
      } else if (!validTypes.contains(rawType)) {
        isValid = false;
        errorMsg = 'Invalid AccountType "$rawType"';
      } else if (!validBalances.contains(rawBal)) {
        isValid = false;
        errorMsg = 'Invalid NormalBalance "$rawBal"';
      }

      parsed.add(
        _ParsedAccountRow(
          code: code,
          name: name,
          accountType: AccountType.fromString(rawType),
          rawType: rawType,
          normalBalance: rawBal,
          subType: subType,
          isValid: isValid,
          errorMessage: errorMsg,
        ),
      );
    }
    return parsed;
  }

  Future<void> _openImportCsvSheet() async {
    final l10n = context.l10n;
    final csvCtrl = TextEditingController(
      text: 'Code,Name,AccountType,NormalBalance,SubType\n'
          '5410,Cloud Infrastructure,EXPENSE,DEBIT,OPEX',
    );
    var parsedRows = <_ParsedAccountRow>[];
    String? parseError;
    var importing = false;

    void reparse(void Function(void Function()) setSt) {
      String? err;
      final rows = _parseCsvContent(csvCtrl.text, (m) => err = m);
      setSt(() {
        parsedRows = rows;
        parseError = err;
      });
    }

    parsedRows = _parseCsvContent(csvCtrl.text, (m) => parseError = m);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (c, setSt) {
          final validCount =
              parsedRows.where((r) => r.isValid && r.importStatus != 'SUCCESS').length;
          final totalValid = parsedRows.where((r) => r.isValid).length;

          return Padding(
            padding: EdgeInsetsDirectional.only(
              start: 16,
              end: 16,
              top: 16,
              bottom: MediaQuery.of(c).viewInsets.bottom + 16,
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
                          l10n.importAccountsCsvLabel,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(c).pop(),
                        icon: const Icon(Icons.close_rounded, color: Color(0xFF64748B)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.importCoaHelpText,
                    style: const TextStyle(fontSize: 12.5, color: Color(0xFF475569)),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: importing
                            ? null
                            : () async {
                                final files = await FilePicker.pickFiles(
                                  type: FileType.custom,
                                  allowedExtensions: const ['csv'],
                                );
                                if (files.isNotEmpty) {
                                  final bytes = await files.first.xFile.readAsBytes();
                                  csvCtrl.text = utf8.decode(bytes);
                                  reparse(setSt);
                                }
                              },
                        icon: const Icon(Icons.upload_file, size: 18),
                        label: Text(l10n.pickCsvFile),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: csvCtrl,
                    maxLines: 5,
                    enabled: !importing,
                    onChanged: (_) => reparse(setSt),
                    style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (parseError != null)
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFFECACA)),
                      ),
                      child: Text(
                        parseError!,
                        style: const TextStyle(fontSize: 12.5, color: Color(0xFFDC2626)),
                      ),
                    )
                  else if (parsedRows.isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFBFDBFE)),
                      ),
                      child: Text(
                        '${parsedRows.length} rows ($totalValid ${l10n.validStatus.toLowerCase()}, ${parsedRows.length - totalValid} ${l10n.invalidStatus.toLowerCase()})',
                        style: const TextStyle(fontSize: 12.5, color: Color(0xFF1D4ED8)),
                      ),
                    ),
                    const SizedBox(height: 8),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 220),
                      child: Container(
                        decoration: BoxDecoration(
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: ListView.separated(
                          shrinkWrap: true,
                          itemCount: parsedRows.length,
                          separatorBuilder: (_, _) => const Divider(height: 1, color: Color(0xFFF1F5F9)),
                          itemBuilder: (_, idx) {
                            final r = parsedRows[idx];
                            final isSuccess = r.importStatus == 'SUCCESS';
                            final isError = r.importStatus == 'ERROR' || !r.isValid;
                            final statusLabel = isSuccess
                                ? l10n.importedStatus
                                : r.importStatus == 'ERROR'
                                    ? l10n.failedStatus
                                    : (r.isValid ? l10n.validStatus : l10n.invalidStatus);
                            return Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: isError
                                          ? const Color(0xFFFEE2E2)
                                          : const Color(0xFFDCFCE7),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      statusLabel,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: isError
                                            ? const Color(0xFF991B1B)
                                            : const Color(0xFF166534),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${r.code} • ${r.name} (${r.rawType})',
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                            color: Color(0xFF0F172A),
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        Text(
                                          r.errorMessage ?? l10n.readyForImport,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: isError
                                                ? const Color(0xFFDC2626)
                                                : const Color(0xFF64748B),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton(
                        onPressed: importing ? null : () => Navigator.of(c).pop(),
                        child: Text(l10n.close),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton.icon(
                        onPressed: (importing || validCount == 0)
                            ? null
                            : () async {
                                setSt(() => importing = true);
                                var successes = 0;
                                var failures = 0;
                                for (final r in parsedRows) {
                                  if (!r.isValid || r.importStatus == 'SUCCESS') continue;
                                  try {
                                    await _accountingService.createAccount(
                                      Account(
                                        id: 0,
                                        code: r.code,
                                        name: r.name,
                                        accountType: r.accountType,
                                        normalBalance: r.normalBalance,
                                        subType: r.subType,
                                        isGroup: false,
                                        isActive: true,
                                        currentBalance: 0.0,
                                      ),
                                    );
                                    r.importStatus = 'SUCCESS';
                                    r.errorMessage = null;
                                    successes++;
                                  } catch (e) {
                                    r.importStatus = 'ERROR';
                                    r.errorMessage = extractSettingsErrorMessage(
                                      e,
                                      'Creation failed',
                                    );
                                    failures++;
                                  }
                                  if (c.mounted) setSt(() {});
                                }
                                await _loadAccounts();
                                if (c.mounted) {
                                  setSt(() => importing = false);
                                  if (failures == 0) {
                                    Navigator.of(c).pop();
                                    _showSnackBar('${l10n.coaImportedMsg}: $successes');
                                  } else {
                                    _showSnackBar(
                                      '${l10n.coaImportedMsg}: $successes ($failures ${l10n.failedStatus.toLowerCase()})',
                                      isError: true,
                                    );
                                  }
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2563EB),
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.upload_file, size: 18),
                        label: Text(
                          importing
                              ? l10n.importingLabel
                              : '${l10n.importAccountsBtn} ($validCount)',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    csvCtrl.dispose();
  }

  Widget _buildFilterBar(bool isMobile) {
    final l10n = context.l10n;
    final typeOptions = [
      ('ALL', l10n.allTypes),
      ('ASSET', l10n.accountTypeAsset),
      ('LIABILITY', l10n.accountTypeLiability),
      ('EQUITY', l10n.accountTypeEquity),
      ('INCOME', l10n.accountTypeIncome),
      ('EXPENSE', l10n.accountTypeExpense),
    ];
    final statusOptions = [
      ('ALL', l10n.allStatus),
      ('ACTIVE', l10n.statusActive),
      ('INACTIVE', l10n.statusInactive),
    ];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: isMobile ? double.infinity : 260,
                height: 40,
                child: TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(fontSize: 13.5, color: Color(0xFF1E293B)),
                  decoration: InputDecoration(
                    hintText: l10n.searchAccount,
                    hintStyle: const TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
                    prefixIcon: const Icon(Icons.search, size: 18, color: Color(0xFF64748B)),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Color(0xFF3B82F6)),
                    ),
                  ),
                ),
              ),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: statusOptions.map((opt) {
                  final active = _selectedStatus == opt.$1;
                  return InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: () => setState(() => _selectedStatus = opt.$1),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: active ? const Color(0xFF0F172A) : Colors.white,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: active ? const Color(0xFF0F172A) : const Color(0xFFE2E8F0),
                        ),
                      ),
                      child: Text(
                        opt.$2,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: active ? Colors.white : const Color(0xFF475569),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: typeOptions.map((opt) {
                final active = _selectedType == opt.$1;
                return Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => setState(() => _selectedType = opt.$1),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: active ? const Color(0xFF2563EB) : const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: active ? const Color(0xFF2563EB) : const Color(0xFFE2E8F0),
                        ),
                      ),
                      child: Text(
                        opt.$2,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: active ? Colors.white : const Color(0xFF475569),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileAccountCards(BuildContext context, List<Account> list) {
    final l10n = context.l10n;
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: list.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, idx) {
        final acc = list[idx];
        final classification = acc.isGroup
            ? l10n.headerGroupLabel
            : ((acc.subType != null && acc.subType!.isNotEmpty)
                ? acc.subType!
                : l10n.transactionalLabel);
        return Container(
          decoration: BoxDecoration(
            color: acc.isGroup ? const Color(0xFFF8FAFC) : Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          padding: EdgeInsetsDirectional.fromSTEB(
            14.0 + (acc.parentId != null ? 14.0 : 0.0),
            12,
            14,
            12,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    acc.code,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${acc.isGroup ? '📁 ' : ''}${acc.name}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: acc.isGroup ? FontWeight.w700 : FontWeight.w500,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _AccountTypePill(typeCode: acc.accountType.code),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 12,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    acc.normalBalance == 'DEBIT' ? l10n.debit : l10n.credit,
                    style: const TextStyle(fontSize: 12.5, color: Color(0xFF475569)),
                  ),
                  Text(
                    classification,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: acc.isGroup ? FontWeight.w600 : FontWeight.w400,
                      color: const Color(0xFF334155),
                    ),
                  ),
                  _AccountStatusBadge(isActive: acc.isActive),
                ],
              ),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: HasPermission(
                  permission: 'ACCOUNT_EDIT',
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: OutlinedButton(
                      onPressed: () => _openEditAccountModal(acc),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: Colors.white,
                        side: const BorderSide(color: Color(0xFFCBD5E1)),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                      ),
                      child: Text(
                        l10n.edit,
                        style: const TextStyle(fontSize: 12.5, color: Color(0xFF334155)),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isMobile = MediaQuery.of(context).size.width < 768;
    final visibleAccounts = _filteredAccounts;

    return Scaffold(
      backgroundColor: AppColors.contentBackground,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadAccounts,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsetsDirectional.symmetric(
              horizontal: isMobile ? 12 : 24,
              vertical: isMobile ? 12 : 24,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header
                Wrap(
                  spacing: 16,
                  runSpacing: 12,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.chartOfAccounts,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0F172A),
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l10n.coaSubtitle,
                          style: const TextStyle(fontSize: 13.5, color: Color(0xFF64748B)),
                        ),
                      ],
                    ),
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        OutlinedButton(
                          onPressed: _allAccounts.isEmpty ? null : _exportCsv,
                          style: OutlinedButton.styleFrom(
                            backgroundColor: Colors.white,
                            side: const BorderSide(color: Color(0xFFCBD5E1)),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          child: Text(
                            '📊 ${l10n.exportCsv}',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF334155),
                            ),
                          ),
                        ),
                        HasPermission.any(
                          permissions: const ['ACCOUNT_CREATE', 'ACCOUNT_EDIT'],
                          child: OutlinedButton(
                            onPressed: _openImportCsvSheet,
                            style: OutlinedButton.styleFrom(
                              backgroundColor: Colors.white,
                              side: const BorderSide(color: Color(0xFFCBD5E1)),
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                            child: Text(
                              '📥 ${l10n.importAccountsBtn}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: Color(0xFF334155),
                              ),
                            ),
                          ),
                        ),
                        HasPermission.any(
                          permissions: const ['ACCOUNT_CREATE', 'ACCOUNT_EDIT'],
                          child: ElevatedButton(
                            onPressed: _openNewAccountModal,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF2563EB),
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                            child: Text(
                              '+ ${l10n.newAccount}',
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildFilterBar(isMobile),
                const SizedBox(height: 16),
                if (_isLoading)
                  Container(
                    padding: const EdgeInsets.all(48),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: const Center(child: CircularProgressIndicator()),
                  )
                else if (_errorMessage != null)
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _errorMessage!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: _loadAccounts,
                          icon: const Icon(Icons.refresh),
                          label: Text(l10n.retryLabel),
                        ),
                      ],
                    ),
                  )
                else if (visibleAccounts.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(36),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.account_tree_outlined, size: 36, color: Color(0xFF94A3B8)),
                        const SizedBox(height: 10),
                        Text(
                          l10n.noAccountsFound,
                          style: const TextStyle(color: Color(0xFF64748B), fontSize: 14),
                        ),
                      ],
                    ),
                  )
                else if (isMobile)
                  _buildMobileAccountCards(context, visibleAccounts)
                else
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: LayoutBuilder(
                      builder: (_, constraints) {
                        const minW = 860.0;
                        final tableW = constraints.maxWidth < minW ? minW : constraints.maxWidth;
                        return SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: SizedBox(
                            width: tableW,
                            child: Column(
                              children: [
                                Container(
                                  color: const Color(0xFFF8FAFC),
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                  child: Row(
                                    children: [
                                      Expanded(flex: 2, child: Text(l10n.colCode, style: _thStyle)),
                                      Expanded(flex: 5, child: Text(l10n.colAccountName, style: _thStyle)),
                                      Expanded(flex: 2, child: Text(l10n.type.toUpperCase(), style: _thStyle)),
                                      Expanded(flex: 3, child: Text(l10n.normalBalanceLabel.toUpperCase(), style: _thStyle)),
                                      Expanded(flex: 3, child: Text(l10n.classificationCol, style: _thStyle)),
                                      Expanded(flex: 2, child: Text(l10n.status.toUpperCase(), style: _thStyle)),
                                      Expanded(
                                        flex: 2,
                                        child: Align(
                                          alignment: AlignmentDirectional.centerEnd,
                                          child: Text(l10n.actions.toUpperCase(), style: _thStyle),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Divider(height: 1, color: Color(0xFFE2E8F0)),
                                ListView.separated(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: visibleAccounts.length,
                                  separatorBuilder: (_, _) =>
                                      const Divider(height: 1, color: Color(0xFFF1F5F9)),
                                  itemBuilder: (_, idx) =>
                                      _buildDesktopAccountRow(context, visibleAccounts[idx]),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDesktopAccountRow(BuildContext context, Account acc) {
    final l10n = context.l10n;
    final classification = acc.isGroup
        ? l10n.headerGroupLabel
        : ((acc.subType != null && acc.subType!.isNotEmpty)
            ? acc.subType!
            : l10n.transactionalLabel);

    return Container(
      color: acc.isGroup ? const Color(0xFFF8FAFC) : Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(
              acc.code,
              style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0F172A),
              ),
            ),
          ),
          Expanded(
            flex: 5,
            child: Padding(
              padding: EdgeInsetsDirectional.only(
                start: acc.parentId != null ? 18.0 : 0.0,
                end: 8.0,
              ),
              child: Text(
                '${acc.isGroup ? '📁 ' : ''}${acc.name}',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: acc.isGroup ? FontWeight.w600 : FontWeight.w400,
                  color: const Color(0xFF0F172A),
                ),
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: _AccountTypePill(typeCode: acc.accountType.code),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              acc.normalBalance == 'DEBIT' ? l10n.debit : l10n.credit,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: acc.isGroup ? FontWeight.w600 : FontWeight.w400,
                color: const Color(0xFF0F172A),
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              classification,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: acc.isGroup ? FontWeight.w600 : FontWeight.w400,
                color: const Color(0xFF0F172A),
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: _AccountStatusBadge(isActive: acc.isActive),
            ),
          ),
          Expanded(
            flex: 2,
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: HasPermission(
                permission: 'ACCOUNT_EDIT',
                child: OutlinedButton(
                  onPressed: () => _openEditAccountModal(acc),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: Color(0xFFCBD5E1)),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                  ),
                  child: Text(
                    l10n.edit,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF334155),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static const TextStyle _thStyle = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    color: Color(0xFF64748B),
  );
}

class _AccountTypePill extends StatelessWidget {
  final String typeCode;
  const _AccountTypePill({required this.typeCode});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        typeCode,
        style: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: Color(0xFF1D4ED8),
        ),
      ),
    );
  }
}

class _AccountStatusBadge extends StatelessWidget {
  final bool isActive;
  const _AccountStatusBadge({required this.isActive});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: isActive ? const Color(0xFFDCFCE7) : const Color(0xFFFEE2E2),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        isActive ? l10n.statusActive : l10n.statusInactive,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: isActive ? const Color(0xFF166534) : const Color(0xFF991B1B),
        ),
      ),
    );
  }
}
