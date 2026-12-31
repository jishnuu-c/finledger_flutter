import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../l10n/app_localizations.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/services/file_download_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/has_permission.dart';
import '../../auth/presentation/providers/auth_provider.dart';
import '../data/models/sales_models.dart';
import '../data/services/sales_api_error.dart';
import '../data/services/sales_service.dart';
import 'widgets/invoice_pdf_preview_dialog.dart';
import 'widgets/sales_service_resolver.dart';

class SalesInvoicesListScreen extends ConsumerStatefulWidget {
  final bool embedded;
  final SalesService? salesService;
  final Set<String>? grantedPermissionsOverride;

  const SalesInvoicesListScreen({
    super.key,
    this.embedded = false,
    this.salesService,
    this.grantedPermissionsOverride,
  });

  @override
  ConsumerState<SalesInvoicesListScreen> createState() =>
      _SalesInvoicesListScreenState();
}

class _SalesInvoicesListScreenState
    extends ConsumerState<SalesInvoicesListScreen> {
  final TextEditingController _searchController = TextEditingController();
  final NumberFormat _amtFmt = NumberFormat('#,##0.00', 'en_US');

  late final SalesService _salesService;
  bool _serviceInitialized = false;

  SalesPage<Invoice> _pageData = const SalesPage(
    content: [],
    page: 0,
    size: 15,
    totalElements: 0,
    totalPages: 0,
  );
  InvoiceKpis _kpis = const InvoiceKpis();
  bool _isLoading = true;
  String? _errorMessage;
  int? _sendingId;
  int? _zatcaSubmittingId;
  int? _zatcaXmlLoadingId;

  String _selectedStatus = '';
  String _selectedDocType = '';
  String _fromDate = '';
  String _toDate = '';
  int _currentPage = 0;
  static const int _pageSize = 15;

  static const List<String> _statuses = [
    '',
    'DRAFT',
    'SENT',
    'PARTIAL',
    'PAID',
    'OVERDUE',
    'VOID',
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_serviceInitialized) {
      _serviceInitialized = true;
      _salesService = resolveSalesService(
        context,
        ref,
        override: widget.salesService,
      );
      _loadInvoices();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadInvoices() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final res = await _salesService.getInvoicesPage(
        page: _currentPage,
        size: _pageSize,
        from: _fromDate.isEmpty ? null : _fromDate,
        to: _toDate.isEmpty ? null : _toDate,
        status: _selectedStatus.isEmpty ? null : _selectedStatus,
        docType: _selectedDocType.isEmpty ? null : _selectedDocType,
        q: _searchController.text.trim(),
      );
      if (!mounted) return;
      setState(() {
        _pageData = res;
        _kpis = InvoiceKpis.fromInvoices(res.content);
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = extractSalesApiError(e);
      });
    }
  }

  Future<void> _pickDate({required bool isFrom}) async {
    final currentText = isFrom ? _fromDate : _toDate;
    final initial = DateTime.tryParse(currentText) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) return;
    final iso = picked.toIso8601String().substring(0, 10);
    setState(() {
      if (isFrom) {
        _fromDate = iso;
      } else {
        _toDate = iso;
      }
    });
  }

  void _resetFilters() {
    _searchController.clear();
    setState(() {
      _selectedStatus = '';
      _selectedDocType = '';
      _fromDate = '';
      _toDate = '';
      _currentPage = 0;
    });
    _loadInvoices();
  }

  Future<void> _sendInvoice(Invoice invoice) async {
    final l = context.l10n;
    setState(() => _sendingId = invoice.id);
    try {
      await _salesService.sendInvoice(invoice.id);
      if (!mounted) return;
      setState(() => _sendingId = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l.invoiceSentMsg),
          backgroundColor: AppColors.paid,
        ),
      );
      await _loadInvoices();
    } catch (e) {
      if (!mounted) return;
      setState(() => _sendingId = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(extractSalesApiError(e)),
          backgroundColor: AppColors.overdue,
        ),
      );
    }
  }

  Future<void> _submitToZatca(Invoice invoice) async {
    setState(() => _zatcaSubmittingId = invoice.id);
    try {
      final updated = await _salesService.submitToZatca(invoice.id);
      if (!mounted) return;
      setState(() => _zatcaSubmittingId = null);
      final rejected = updated.zatcaStatus == 'REJECTED';
      final l = context.l10n;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            rejected
                ? (updated.zatcaError ?? l.zatcaRejectedMsg(updated.invoiceNo))
                : l.zatcaSubmittedMsg(
                    _localizedZatcaStatus(
                      l,
                      updated.zatcaStatus ?? 'SUBMITTED',
                    ),
                    updated.invoiceNo,
                  ),
          ),
          backgroundColor: rejected ? AppColors.overdue : AppColors.paid,
        ),
      );
      await _loadInvoices();
    } catch (e) {
      if (!mounted) return;
      setState(() => _zatcaSubmittingId = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(extractSalesApiError(e)),
          backgroundColor: AppColors.overdue,
        ),
      );
    }
  }

  Future<void> _downloadZatcaXml(Invoice invoice) async {
    setState(() => _zatcaXmlLoadingId = invoice.id);
    try {
      final bytes = await _salesService.downloadZatcaXmlBytes(invoice.id);
      if (!mounted) return;
      setState(() => _zatcaXmlLoadingId = null);
      await FileDownloadService.saveAndShowSnackBar(
        context,
        bytes: bytes,
        fileName: '${invoice.invoiceNo}-zatca.xml',
        mimeType: 'application/xml',
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _zatcaXmlLoadingId = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(extractSalesApiError(e)),
          backgroundColor: AppColors.overdue,
        ),
      );
    }
  }

  Future<void> _openVoidDialog(Invoice invoice) async {
    final l = context.l10n;
    final reasonCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        backgroundColor: Colors.white,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${l.voidInvoiceLabel} ${invoice.invoiceNo}',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(false),
                      icon: const Icon(Icons.close, size: 20),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      l.voidWarningText,
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: Color(0xFFDC2626),
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      l.reasonForVoidingLabel,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF475569),
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: reasonCtrl,
                      maxLines: 3,
                      decoration: InputDecoration(
                        hintText: l.voidReasonHint,
                        hintStyle: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF94A3B8),
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(6),
                          borderSide:
                              const BorderSide(color: Color(0xFFCBD5E1)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                decoration: const BoxDecoration(
                  color: Color(0xFFF8FAFC),
                  border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(8),
                    bottomRight: Radius.circular(8),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton(
                      onPressed: () => Navigator.of(ctx).pop(false),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF334155),
                        side: const BorderSide(color: Color(0xFFCBD5E1)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      child: Text(l.cancel),
                    ),
                    const SizedBox(width: 10),
                    FilledButton(
                      onPressed: () => Navigator.of(ctx).pop(true),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFDC2626),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      child: Text(l.confirmVoidBtn),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    final reason = reasonCtrl.text.trim();
    reasonCtrl.dispose();

    if (confirmed != true || !mounted) return;
    try {
      await _salesService.voidInvoice(
        invoice.id,
        reason: reason.isEmpty ? null : reason,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l.invoiceVoidedMsg),
          backgroundColor: AppColors.paid,
        ),
      );
      await _loadInvoices();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(extractSalesApiError(e)),
          backgroundColor: AppColors.overdue,
        ),
      );
    }
  }

  Future<void> _showPdfPreview(Invoice invoice) async {
    if (invoice.id > 0) {
      try {
        final bytes = await _salesService.getInvoicePdfBytes(invoice.id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '${invoice.invoiceNo} PDF (${bytes.length} bytes)',
              ),
              backgroundColor: AppColors.paid,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(extractSalesApiError(e)),
              backgroundColor: AppColors.overdue,
            ),
          );
        }
      }
    }
    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (_) => InvoicePdfPreviewDialog(invoice: invoice),
    );
  }

  void _openDetailSheet(Invoice invoice) {
    final isMobile = MediaQuery.of(context).size.width < 768;
    final sheet = _InvoiceDetailSheet(
      invoice: invoice,
      amtFmt: _amtFmt,
      grantedPermissionsOverride: widget.grantedPermissionsOverride,
      onPreviewPdf: () {
        Navigator.of(context).pop();
        _showPdfPreview(invoice);
      },
      onSend: () {
        Navigator.of(context).pop();
        _sendInvoice(invoice);
      },
      onSubmitZatca: _zatcaSubmittingId == invoice.id
          ? null
          : () {
              Navigator.of(context).pop();
              _submitToZatca(invoice);
            },
      onDownloadZatcaXml: _zatcaXmlLoadingId == invoice.id
          ? null
          : () {
              Navigator.of(context).pop();
              _downloadZatcaXml(invoice);
            },
      onVoid: () {
        Navigator.of(context).pop();
        _openVoidDialog(invoice);
      },
    );

    if (isMobile) {
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: AppColors.cardBackground,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (_) => FractionallySizedBox(heightFactor: 0.78, child: sheet),
      );
    } else {
      showDialog<void>(
        context: context,
        builder: (_) => Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620, maxHeight: 720),
            child: sheet,
          ),
        ),
      );
    }
  }

  String _statusLabel(BuildContext context, String status) {
    final l = context.l10n;
    switch (status) {
      case '':
        return l.allStatus;
      case 'DRAFT':
        return l.statusDraft;
      case 'SENT':
        return l.statusSent;
      case 'PARTIAL':
        return l.statusPartial;
      case 'PAID':
        return l.statusPaid;
      case 'OVERDUE':
        return l.statusOverdue;
      case 'VOID':
        return l.statusVoid;
      default:
        return status;
    }
  }

  String _formatDdMmmYyyy(BuildContext context, String raw) {
    if (raw.trim().isEmpty) return '—';
    final parsed = DateTime.tryParse(raw.trim());
    if (parsed == null) return raw;
    final localeTag = ref.watch(localeNotifierProvider).toLanguageTag();
    return DateFormat.yMMMd(localeTag).format(parsed);
  }

  String _localizedDocType(AppLocalizations l, String docType) {
    switch (docType.trim().toUpperCase()) {
      case 'CREDIT_NOTE':
        return l.creditNoteLabel;
      case 'DEBIT_NOTE':
        return l.debitNoteTypeLabel;
      case 'INVOICE':
      default:
        return l.invoiceTypeLabel;
    }
  }

  String _localizedZatcaStatus(AppLocalizations l, String raw) {
    switch (raw.trim().toUpperCase()) {
      case 'CLEARED':
        return l.zatcaStatusCleared;
      case 'REPORTED':
        return l.zatcaStatusReported;
      case 'WARNING':
        return l.zatcaStatusWarning;
      case 'REJECTED':
        return l.statusRejected;
      case 'SUBMITTED':
        return l.statusSubmitted;
      case 'PENDING':
        return l.statusPending;
      case 'NOT_SUBMITTED':
      default:
        return l.zatcaStatusNotSubmitted;
    }
  }

  String _formatDdMmYyyy(BuildContext context, String raw) {
    if (raw.trim().isEmpty) return context.l10n.dateFilterPlaceholder;
    final parsed = DateTime.tryParse(raw.trim());
    if (parsed == null) return raw;
    final localeTag = ref.watch(localeNotifierProvider).toLanguageTag();
    return DateFormat.yMd(localeTag).format(parsed);
  }

  bool _needsZatcaSubmit(Invoice inv) {
    final s = inv.status.toUpperCase();
    final zs = (inv.zatcaStatus ?? '').toUpperCase();
    return s != 'DRAFT' &&
        s != 'VOID' &&
        zs != 'CLEARED' &&
        zs != 'REPORTED' &&
        zs != 'WARNING';
  }

  bool _isOpenCreditNote(Invoice inv) {
    final s = inv.status.toUpperCase();
    return inv.docType.toUpperCase() == 'CREDIT_NOTE' &&
        (s == 'SENT' || s == 'PARTIAL') &&
        inv.balanceDue > 0;
  }

  Widget _zatcaTypeChip(Invoice inv) {
    final t = (inv.zatcaInvoiceType ?? '').trim().toUpperCase();
    if (t.isEmpty) return const SizedBox.shrink();
    final isB2b = t == 'STANDARD';
    final l = context.l10n;
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: isB2b ? const Color(0xFFEFF6FF) : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        isB2b ? l.zatcaB2bLabel : l.zatcaB2cLabel,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: isB2b ? const Color(0xFF1D4ED8) : const Color(0xFF475569),
        ),
      ),
    );
  }

  Future<void> _openRefundModal(Invoice cn) async {
    final l = context.l10n;
    List<SalesBankAccountOption> bankAccounts = [];
    try {
      bankAccounts = await _salesService.getBankAccounts(activeOnly: true);
    } catch (_) {}
    if (!mounted) return;

    int? bankAccountId = bankAccounts.isNotEmpty ? bankAccounts.first.id : null;
    var refundDate = DateTime.now().toIso8601String().substring(0, 10);
    final amountCtrl = TextEditingController(
      text: cn.balanceDue.toStringAsFixed(2),
    );
    var paymentMethod = 'BANK_TRANSFER';
    final refCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    var submitting = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (c, setSt) => Padding(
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
                Text(
                  '${l.refundCreditNoteTitle} — ${cn.invoiceNo}',
                  style: const TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int?>(
                  initialValue: bankAccounts.any((b) => b.id == bankAccountId)
                      ? bankAccountId
                      : null,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: '${l.bankAccount} *',
                    border: const OutlineInputBorder(),
                  ),
                  items: bankAccounts
                      .map(
                        (b) => DropdownMenuItem<int?>(
                          value: b.id,
                          child: Text(
                            '${b.name} (${b.currencyCode})',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setSt(() => bankAccountId = v),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: () async {
                          final initial =
                              DateTime.tryParse(refundDate) ?? DateTime.now();
                          final picked = await showDatePicker(
                            context: c,
                            initialDate: initial,
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2100),
                          );
                          if (picked != null) {
                            setSt(
                              () => refundDate =
                                  DateFormat('yyyy-MM-dd').format(picked),
                            );
                          }
                        },
                        child: InputDecorator(
                          decoration: InputDecoration(
                            labelText: '${l.refundDateLabel} *',
                            border: const OutlineInputBorder(),
                          ),
                          child: Text(refundDate),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: amountCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: '${l.refundAmountLabel} *',
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: paymentMethod,
                  decoration: InputDecoration(
                    labelText: '${l.paymentMethod} *',
                    border: const OutlineInputBorder(),
                  ),
                  items: const ['BANK_TRANSFER', 'CASH', 'CARD', 'CHEQUE']
                      .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setSt(() => paymentMethod = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: refCtrl,
                  decoration: InputDecoration(
                    labelText: l.reference,
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: notesCtrl,
                  decoration: InputDecoration(
                    labelText: l.notes,
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: submitting || bankAccountId == null
                      ? null
                      : () async {
                          final amt = double.tryParse(amountCtrl.text.trim()) ?? 0;
                          if (amt <= 0) return;
                          setSt(() => submitting = true);
                          try {
                            final updated =
                                await _salesService.refundCreditNote(
                              cn.id,
                              bankAccountId: bankAccountId!,
                              refundDate: refundDate,
                              amount: amt,
                              paymentMethod: paymentMethod,
                              reference: refCtrl.text,
                              notes: notesCtrl.text,
                            );
                            if (ctx.mounted) Navigator.of(ctx).pop();
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  l.refundRecordedMsg(
                                    amt.toStringAsFixed(2),
                                    updated.currencyCode,
                                    updated.invoiceNo,
                                  ),
                                ),
                                backgroundColor: const Color(0xFF16A34A),
                              ),
                            );
                            await _loadInvoices();
                          } catch (e) {
                            setSt(() => submitting = false);
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(extractSalesApiError(e)),
                                backgroundColor: const Color(0xFFDC2626),
                              ),
                            );
                          }
                        },
                  child: Text(submitting ? '...' : l.refundLabel),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _zatcaStatusChip(BuildContext context, Invoice inv) {
    final rawVal = (inv.zatcaStatus ?? '').trim().toUpperCase();
    final raw = rawVal.isEmpty ? 'NOT_SUBMITTED' : rawVal;

    Color bg;
    Color fg;
    Color border;
    switch (raw) {
      case 'CLEARED':
        bg = const Color(0xFFECFDF5);
        fg = const Color(0xFF059669);
        border = const Color(0xFFA7F3D0);
        break;
      case 'REPORTED':
        bg = const Color(0xFFEFF6FF);
        fg = const Color(0xFF2563EB);
        border = const Color(0xFFBFDBFE);
        break;
      case 'WARNING':
        bg = const Color(0xFFFEF3C7);
        fg = const Color(0xFFD97706);
        border = const Color(0xFFFDE68A);
        break;
      case 'REJECTED':
        bg = const Color(0xFFFEF2F2);
        fg = const Color(0xFFDC2626);
        border = const Color(0xFFFECACA);
        break;
      default:
        bg = const Color(0xFFF1F5F9);
        fg = const Color(0xFF475569);
        border = const Color(0xFFE2E8F0);
    }

    final hasError = raw == 'REJECTED' ||
        (inv.zatcaError != null && inv.zatcaError!.trim().isNotEmpty);

    final localizedZatca = _localizedZatcaStatus(context.l10n, raw);

    final chip = Container(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: Text(
        '${context.l10n.zatcaStatusLabel}: $localizedZatca',
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );

    if (!hasError) return chip;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () {
        showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text('${context.l10n.zatcaStatusLabel} — ${inv.invoiceNo}'),
            content: Text(
              inv.zatcaError != null && inv.zatcaError!.trim().isNotEmpty
                  ? inv.zatcaError!
                  : context.l10n.zatcaStatusDetail(localizedZatca),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text(context.l10n.close),
              ),
            ],
          ),
        );
      },
      child: chip,
    );
  }

  Widget _statusChip(BuildContext context, String status) {
    final upper = status.toUpperCase();
    Color bg;
    Color fg;
    Color? border;
    switch (upper) {
      case 'SENT':
        bg = const Color(0xFFEFF6FF);
        fg = const Color(0xFF2563EB);
        border = const Color(0xFFDBEAFE);
        break;
      case 'PARTIAL':
        bg = const Color(0xFFFEF3C7);
        fg = const Color(0xFFD97706);
        border = const Color(0xFFFDE68A);
        break;
      case 'PAID':
        bg = const Color(0xFFECFDF5);
        fg = const Color(0xFF059669);
        border = const Color(0xFFA7F3D0);
        break;
      case 'OVERDUE':
        bg = const Color(0xFFFEF2F2);
        fg = const Color(0xFFDC2626);
        border = const Color(0xFFFECACA);
        break;
      case 'VOID':
        bg = const Color(0xFF334155);
        fg = const Color(0xFFF8FAFC);
        border = null;
        break;
      default:
        bg = const Color(0xFFF1F5F9);
        fg = const Color(0xFF475569);
        border = const Color(0xFFE2E8F0);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: border != null ? Border.all(color: border) : null,
      ),
      child: Text(
        _statusLabel(context, upper).toUpperCase(),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: fg,
          letterSpacing: 0.3,
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, bool isMobile) {
    final l = context.l10n;
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 680;
        final titleBlock = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l.salesInvoicesTitle,
              style: TextStyle(
                fontSize: isMobile ? 22 : 26,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF0F172A),
                height: 1.2,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              l.salesInvoicesSubtitle,
              style: const TextStyle(
                fontSize: 13.5,
                color: Color(0xFF64748B),
              ),
            ),
          ],
        );

        final actionBtn = HasPermission(
          permission: 'INVOICE_CREATE',
          grantedPermissionsOverride: widget.grantedPermissionsOverride,
          child: FilledButton.icon(
            onPressed: () => context.go(AppRoutes.salesInvoicesNew),
            icon: const Icon(Icons.add, size: 17),
            label: Text(l.createTaxInvoice),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF2563EB),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
              ),
            ),
          ),
        );

        if (isWide) {
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(child: titleBlock),
              const SizedBox(width: 16),
              actionBtn,
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            titleBlock,
            const SizedBox(height: 12),
            actionBtn,
          ],
        );
      },
    );
  }

  Widget _buildKpiStrip(BuildContext context) {
    final l = context.l10n;
    final baseCurrency =
        ref.watch(authNotifierProvider).user?.company.currency ?? 'AED';
    final cards = [
      _AngularSummaryCard(
        icon: Icons.edit_note_rounded,
        iconBg: const Color(0xFFF1F5F9),
        iconColor: const Color(0xFF475569),
        label: l.draftInvoices,
        value: '${_kpis.draftCount}',
        valueColor: const Color(0xFF0F172A),
        subtext: l.pendingDispatchPostingHint,
      ),
      _AngularSummaryCard(
        icon: Icons.hourglass_bottom_rounded,
        iconBg: const Color(0xFFEFF6FF),
        iconColor: const Color(0xFF0284C7),
        label: l.unpaidReceivables,
        value: '${_amtFmt.format(_kpis.unpaidAmount)} $baseCurrency',
        valueColor: const Color(0xFF2563EB),
        subtext: l.openCustomerBalancesHint,
      ),
      _AngularSummaryCard(
        icon: Icons.warning_amber_rounded,
        iconBg: const Color(0xFFFEF2F2),
        iconColor: const Color(0xFFD97706),
        label: l.overdueBalanceTitle,
        value: '${_amtFmt.format(_kpis.overdueAmount)} $baseCurrency',
        valueColor: const Color(0xFFDC2626),
        subtext: l.pastDuePaymentTermsHint,
      ),
      _AngularSummaryCard(
        icon: Icons.monetization_on_rounded,
        iconBg: const Color(0xFFECFDF5),
        iconColor: const Color(0xFFD97706),
        label: l.paidThisMonthTitle,
        value: '${_amtFmt.format(_kpis.paidThisMonthAmount)} $baseCurrency',
        valueColor: const Color(0xFF059669),
        subtext: l.currentMonthCollectionsHint,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final cols = w >= 960
            ? 4
            : w >= 540
                ? 2
                : 1;
        const spacing = 14.0;
        final tileWidth = (w - spacing * (cols - 1)) / cols;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: cards
              .map((c) => SizedBox(width: tileWidth, child: c))
              .toList(),
        );
      },
    );
  }

  Widget _buildFilterCard(BuildContext context) {
    final l = context.l10n;
    const labelStyle = TextStyle(
      fontSize: 11.5,
      fontWeight: FontWeight.w600,
      color: Color(0xFF64748B),
      letterSpacing: 0.4,
    );

    InputDecoration dec({Widget? suffixIcon, String? hintText}) {
      return InputDecoration(
        hintText: hintText,
        hintStyle: const TextStyle(fontSize: 13.5, color: Color(0xFF94A3B8)),
        suffixIcon: suffixIcon,
        isDense: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
        ),
      );
    }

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
          final isWide = constraints.maxWidth >= 820;

          final searchBox = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.search.toUpperCase(), style: labelStyle),
              const SizedBox(height: 6),
              TextField(
                controller: _searchController,
                onSubmitted: (_) {
                  setState(() => _currentPage = 0);
                  _loadInvoices();
                },
                decoration: dec(hintText: l.search),
              ),
            ],
          );

          final statusBox = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.status.toUpperCase(), style: labelStyle),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                initialValue: _selectedStatus,
                isDense: true,
                isExpanded: true,
                decoration: dec(),
                items: _statuses
                    .map(
                      (st) => DropdownMenuItem(
                        value: st,
                        child: Text(_statusLabel(context, st)),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => _selectedStatus = v ?? ''),
              ),
            ],
          );

          final fromBox = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.fromDateLabel.toUpperCase(), style: labelStyle),
              const SizedBox(height: 6),
              InkWell(
                onTap: () => _pickDate(isFrom: true),
                child: InputDecorator(
                  decoration: dec(
                    suffixIcon:
                        const Icon(Icons.calendar_today_outlined, size: 15),
                  ),
                  child: Text(
                    _formatDdMmYyyy(context, _fromDate),
                    style: TextStyle(
                      fontSize: 13.5,
                      color: _fromDate.isEmpty
                          ? const Color(0xFF94A3B8)
                          : const Color(0xFF1E293B),
                    ),
                  ),
                ),
              ),
            ],
          );

          final toBox = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.toDateLabel.toUpperCase(), style: labelStyle),
              const SizedBox(height: 6),
              InkWell(
                onTap: () => _pickDate(isFrom: false),
                child: InputDecorator(
                  decoration: dec(
                    suffixIcon:
                        const Icon(Icons.calendar_today_outlined, size: 15),
                  ),
                  child: Text(
                    _formatDdMmYyyy(context, _toDate),
                    style: TextStyle(
                      fontSize: 13.5,
                      color: _toDate.isEmpty
                          ? const Color(0xFF94A3B8)
                          : const Color(0xFF1E293B),
                    ),
                  ),
                ),
              ),
            ],
          );

          final buttons = Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              FilledButton(
                onPressed: () {
                  setState(() => _currentPage = 0);
                  _loadInvoices();
                },
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF0F172A),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                child: Text(l.filterActionLabel),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: _resetFilters,
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF334155),
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: Color(0xFFCBD5E1)),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                child: Text(l.reset),
              ),
            ],
          );

          if (isWide) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(flex: 3, child: searchBox),
                const SizedBox(width: 12),
                Expanded(flex: 1, child: statusBox),
                const SizedBox(width: 12),
                Expanded(flex: 1, child: fromBox),
                const SizedBox(width: 12),
                Expanded(flex: 1, child: toBox),
                const SizedBox(width: 12),
                buttons,
              ],
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              searchBox,
              const SizedBox(height: 10),
              statusBox,
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: fromBox),
                  const SizedBox(width: 10),
                  Expanded(child: toBox),
                ],
              ),
              const SizedBox(height: 12),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: buttons,
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildPaginationFooter(BuildContext context) {
    final l = context.l10n;
    final start = _pageData.totalElements == 0
        ? 0
        : _currentPage * _pageSize + 1;
    final end = (_currentPage + 1) * _pageSize > _pageData.totalElements
        ? _pageData.totalElements
        : (_currentPage + 1) * _pageSize;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 8,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            'Showing $start to $end of ${_pageData.totalElements} entries',
            style: const TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              OutlinedButton(
                onPressed: _currentPage > 0
                    ? () {
                        setState(() => _currentPage--);
                        _loadInvoices();
                      }
                    : null,
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF334155),
                  side: const BorderSide(color: Color(0xFFCBD5E1)),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                child: Text(l.back),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Text(
                  'Page ${_currentPage + 1} of ${_pageData.totalPages == 0 ? 1 : _pageData.totalPages}',
                  style:
                      const TextStyle(fontSize: 12.5, color: Color(0xFF334155)),
                ),
              ),
              OutlinedButton(
                onPressed: _currentPage + 1 < _pageData.totalPages
                    ? () {
                        setState(() => _currentPage++);
                        _loadInvoices();
                      }
                    : null,
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF334155),
                  side: const BorderSide(color: Color(0xFFCBD5E1)),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                child: Text(l.next),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopTable(BuildContext context) {
    final l = context.l10n;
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
                minWidth: MediaQuery.of(context).size.width -
                    (widget.embedded ? 0 : 48),
              ),
              child: DataTable(
                headingRowColor:
                    WidgetStateProperty.all(const Color(0xFFF8FAFC)),
                dataRowMinHeight: 54,
                dataRowMaxHeight: 62,
                columns: [
                  DataColumn(label: Text(l.invoiceNumberCol.toUpperCase())),
                  DataColumn(label: Text(l.typeCol.toUpperCase())),
                  DataColumn(label: Text(l.customer.toUpperCase())),
                  DataColumn(label: Text(l.date.toUpperCase())),
                  DataColumn(label: Text(l.dueDate.toUpperCase())),
                  DataColumn(
                    numeric: true,
                    label: Text(l.total.toUpperCase()),
                  ),
                  DataColumn(
                    numeric: true,
                    label: Text(l.amountPaidCol.toUpperCase()),
                  ),
                  DataColumn(
                    numeric: true,
                    label: Text(l.balanceDue.toUpperCase()),
                  ),
                  DataColumn(label: Text(l.status.toUpperCase())),
                  DataColumn(
                    numeric: true,
                    label: Text(l.actionsCol.toUpperCase()),
                  ),
                ],
                rows: _pageData.content.map((inv) {
                  final isDraft = inv.status.toUpperCase() == 'DRAFT';
                  final canVoid = inv.status.toUpperCase() != 'VOID';
                  final isCreditNote =
                      inv.docType.toUpperCase() == 'CREDIT_NOTE';

                  return DataRow(
                    onSelectChanged: (_) => _openDetailSheet(inv),
                    cells: [
                      DataCell(
                        Text(
                          inv.invoiceNo.isEmpty ? 'DRAFT' : inv.invoiceNo,
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1D4ED8),
                          ),
                        ),
                      ),
                      DataCell(
                        Wrap(
                          spacing: 4,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: isCreditNote
                                    ? const Color(0xFFFEF3C7)
                                    : const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                _localizedDocType(l, inv.docType),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: isCreditNote
                                      ? const Color(0xFFB45309)
                                      : const Color(0xFF475569),
                                ),
                              ),
                            ),
                            _zatcaTypeChip(inv),
                          ],
                        ),
                      ),
                      DataCell(
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              inv.customerName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            if (inv.customerCode.isNotEmpty)
                              Text(
                                inv.customerCode,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                          ],
                        ),
                      ),
                      DataCell(Text(_formatDdMmmYyyy(context, inv.invoiceDate))),
                      DataCell(
                        Text(
                          _formatDdMmmYyyy(context, inv.dueDate),
                          style: TextStyle(
                            color: inv.isOverdue()
                                ? const Color(0xFFDC2626)
                                : const Color(0xFF1E293B),
                            fontWeight: inv.isOverdue()
                                ? FontWeight.w600
                                : FontWeight.w400,
                          ),
                        ),
                      ),
                      DataCell(
                        Text(
                          '${_amtFmt.format(inv.total)} ${inv.currencyCode}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      DataCell(
                        Text(
                          _amtFmt.format(inv.amountPaid),
                          style: const TextStyle(color: Color(0xFF059669)),
                        ),
                      ),
                      DataCell(
                        Text(
                          _amtFmt.format(inv.balanceDue),
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: inv.balanceDue > 0
                                ? const Color(0xFFDC2626)
                                : const Color(0xFF0F172A),
                          ),
                        ),
                      ),
                      DataCell(
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            _statusChip(context, inv.status),
                            _zatcaStatusChip(context, inv),
                          ],
                        ),
                      ),
                      DataCell(
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (isDraft)
                              HasPermission(
                                permission: 'INVOICE_SEND',
                                grantedPermissionsOverride:
                                    widget.grantedPermissionsOverride,
                                child: Padding(
                                  padding: const EdgeInsetsDirectional.only(end: 6),
                                  child: FilledButton(
                                    onPressed: _sendingId == inv.id
                                        ? null
                                        : () => _sendInvoice(inv),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: const Color(0xFF2563EB),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      minimumSize: const Size(0, 28),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                    ),
                                    child: Text(
                                      _sendingId == inv.id
                                          ? '...'
                                          : l.sendShortLabel,
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ),
                                ),
                              )
                            else if (_isOpenCreditNote(inv))
                              HasPermission(
                                permission: 'INVOICE_SEND',
                                grantedPermissionsOverride:
                                    widget.grantedPermissionsOverride,
                                child: Padding(
                                  padding: const EdgeInsetsDirectional.only(end: 6),
                                  child: FilledButton(
                                    onPressed: () => _openRefundModal(inv),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: const Color(0xFF2563EB),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      minimumSize: const Size(0, 28),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                    ),
                                    child: Text(
                                      l.refundLabel,
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ),
                                ),
                              )
                            else if (_needsZatcaSubmit(inv))
                              HasPermission(
                                permission: 'INVOICE_SEND',
                                grantedPermissionsOverride:
                                    widget.grantedPermissionsOverride,
                                child: Padding(
                                  padding: const EdgeInsetsDirectional.only(end: 6),
                                  child: FilledButton(
                                    onPressed: _zatcaSubmittingId == inv.id
                                        ? null
                                        : () => _submitToZatca(inv),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: const Color(0xFF2563EB),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      minimumSize: const Size(0, 28),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                    ),
                                    child: Text(
                                      _zatcaSubmittingId == inv.id
                                          ? '...'
                                          : ((inv.zatcaStatus ?? '').toUpperCase() ==
                                                  'REJECTED'
                                              ? l.retryZatcaLabel
                                              : l.submitToZatcaLabel),
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ),
                                ),
                              ),
                            PopupMenuButton<String>(
                              icon: const Icon(
                                Icons.more_vert_rounded,
                                size: 18,
                                color: Color(0xFF475569),
                              ),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                minWidth: 28,
                                minHeight: 28,
                              ),
                              onSelected: (value) {
                                switch (value) {
                                  case 'submit_zatca':
                                    _submitToZatca(inv);
                                    break;
                                  case 'download_xml':
                                    _downloadZatcaXml(inv);
                                    break;
                                  case 'preview_pdf':
                                    _showPdfPreview(inv);
                                    break;
                                  case 'void':
                                    _openVoidDialog(inv);
                                    break;
                                }
                              },
                              itemBuilder: (ctx) {
                                final granted =
                                    widget.grantedPermissionsOverride ??
                                        ref
                                            .read(authNotifierProvider)
                                            .user
                                            ?.permissions
                                            .toSet() ??
                                        const <String>{};
                                final canSend = granted.isEmpty ||
                                    granted.contains('INVOICE_SEND');
                                final canVoidPerm = granted.isEmpty ||
                                    granted.contains('INVOICE_VOID');
                                final zStatus =
                                    (inv.zatcaStatus ?? '').toUpperCase();
                                final needsZatca =
                                    inv.status.toUpperCase() != 'DRAFT' &&
                                        inv.status.toUpperCase() != 'VOID' &&
                                        zStatus != 'CLEARED' &&
                                        zStatus != 'REPORTED' &&
                                        zStatus != 'WARNING';
                                final hasXml = zStatus.isNotEmpty &&
                                    zStatus != 'NOT_SUBMITTED';

                                return [
                                  if (canSend && needsZatca)
                                    PopupMenuItem<String>(
                                      value: 'submit_zatca',
                                      enabled: _zatcaSubmittingId != inv.id,
                                      child: Text(
                                        zStatus == 'REJECTED'
                                            ? l.retryZatcaLabel
                                            : l.submitToZatcaLabel,
                                      ),
                                    ),
                                  if (hasXml)
                                    PopupMenuItem<String>(
                                      value: 'download_xml',
                                      enabled: _zatcaXmlLoadingId != inv.id,
                                      child: Text(l.downloadZatcaXmlLabel),
                                    ),
                                  PopupMenuItem<String>(
                                    value: 'preview_pdf',
                                    child: Text(l.downloadPrintPdf),
                                  ),
                                  if (canVoid && canVoidPerm)
                                    PopupMenuItem<String>(
                                      value: 'void',
                                      child: Text(
                                        l.voidShortLabel,
                                        style: const TextStyle(
                                          color: Color(0xFFDC2626),
                                        ),
                                      ),
                                    ),
                                ];
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
          _buildPaginationFooter(context),
        ],
      ),
    );
  }

  Widget _buildInvoiceCard(Invoice inv) {
    final l = context.l10n;
    final isDraft = inv.status.toUpperCase() == 'DRAFT';
    final canVoid = inv.status.toUpperCase() != 'VOID';
    final isCreditNote = inv.docType.toUpperCase() == 'CREDIT_NOTE';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => _openDetailSheet(inv),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          inv.invoiceNo.isEmpty ? l.statusDraft : inv.invoiceNo,
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1D4ED8),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsetsDirectional.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: isCreditNote
                                ? const Color(0xFFFEF3C7)
                                : const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            _localizedDocType(l, inv.docType),
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: isCreditNote
                                  ? const Color(0xFFB45309)
                                  : const Color(0xFF475569),
                            ),
                          ),
                        ),
                        _zatcaTypeChip(inv),
                      ],
                    ),
                  ),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _statusChip(context, inv.status),
                      _zatcaStatusChip(context, inv),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                inv.customerName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF0F172A),
                ),
              ),
              if (inv.customerCode.isNotEmpty)
                Text(
                  inv.customerCode,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFF64748B),
                  ),
                ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 12,
                runSpacing: 4,
                children: [
                  Text(
                    '${l.issueDate}: ${_formatDdMmmYyyy(context, inv.invoiceDate)}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF64748B),
                    ),
                  ),
                  Text(
                    '${l.dueDate}: ${_formatDdMmmYyyy(context, inv.dueDate)}',
                    style: TextStyle(
                      fontSize: 12,
                      color: inv.isOverdue()
                          ? const Color(0xFFDC2626)
                          : const Color(0xFF64748B),
                      fontWeight:
                          inv.isOverdue() ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ],
              ),
              const Divider(height: 18),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.total,
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF64748B),
                          ),
                        ),
                        Text(
                          '${_amtFmt.format(inv.total)} ${inv.currencyCode}',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          l.amountPaidCol,
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF64748B),
                          ),
                        ),
                        Text(
                          _amtFmt.format(inv.amountPaid),
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF059669),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          l.balanceDue,
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF64748B),
                          ),
                        ),
                        Text(
                          _amtFmt.format(inv.balanceDue),
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: inv.balanceDue > 0
                                ? const Color(0xFFDC2626)
                                : const Color(0xFF0F172A),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  OutlinedButton(
                    onPressed: () => _showPdfPreview(inv),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF334155),
                      side: const BorderSide(color: Color(0xFFCBD5E1)),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      minimumSize: const Size(0, 30),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    child: Text(l.pdfShortLabel),
                  ),
                  if (isDraft)
                    HasPermission(
                      permission: 'INVOICE_SEND',
                      grantedPermissionsOverride:
                          widget.grantedPermissionsOverride,
                      child: FilledButton(
                        onPressed:
                            _sendingId == inv.id ? null : () => _sendInvoice(inv),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF2563EB),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          minimumSize: const Size(0, 30),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        child: Text(
                          _sendingId == inv.id ? '...' : l.sendShortLabel,
                        ),
                      ),
                    )
                  else if (_isOpenCreditNote(inv))
                    HasPermission(
                      permission: 'INVOICE_SEND',
                      grantedPermissionsOverride:
                          widget.grantedPermissionsOverride,
                      child: FilledButton(
                        onPressed: () => _openRefundModal(inv),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF2563EB),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          minimumSize: const Size(0, 30),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        child: Text(l.refundLabel),
                      ),
                    )
                  else if (_needsZatcaSubmit(inv))
                    HasPermission(
                      permission: 'INVOICE_SEND',
                      grantedPermissionsOverride:
                          widget.grantedPermissionsOverride,
                      child: FilledButton(
                        onPressed: _zatcaSubmittingId == inv.id
                            ? null
                            : () => _submitToZatca(inv),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF2563EB),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          minimumSize: const Size(0, 30),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        child: Text(
                          _zatcaSubmittingId == inv.id
                              ? '...'
                              : ((inv.zatcaStatus ?? '').toUpperCase() ==
                                      'REJECTED'
                                  ? l.retryZatcaLabel
                                  : l.submitToZatcaLabel),
                        ),
                      ),
                    ),
                  if (canVoid)
                    HasPermission(
                      permission: 'INVOICE_VOID',
                      grantedPermissionsOverride:
                          widget.grantedPermissionsOverride,
                      child: OutlinedButton(
                        onPressed: () => _openVoidDialog(inv),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFDC2626),
                          side: const BorderSide(color: Color(0xFFFCA5A5)),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          minimumSize: const Size(0, 30),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        child: Text(l.voidShortLabel),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final isMobile = MediaQuery.of(context).size.width < 900;

    final list = RefreshIndicator(
      onRefresh: _loadInvoices,
      child: ListView(
        padding: EdgeInsetsDirectional.symmetric(
          horizontal: widget.embedded ? 0 : (isMobile ? 12 : 24),
          vertical: widget.embedded ? 4 : (isMobile ? 12 : 20),
        ),
        children: [
          if (!widget.embedded) ...[
            _buildHeader(context, isMobile),
            const SizedBox(height: 16),
          ],
          _buildKpiStrip(context),
          const SizedBox(height: 16),
          _buildFilterCard(context),
          const SizedBox(height: 16),
          if (_isLoading)
            Container(
              padding: const EdgeInsets.all(40),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: const Center(child: CircularProgressIndicator()),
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
                children: [
                  const Icon(
                    Icons.error_outline,
                    size: 36,
                    color: Color(0xFFDC2626),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _errorMessage!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Color(0xFF64748B)),
                  ),
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    onPressed: _loadInvoices,
                    icon: const Icon(Icons.refresh, size: 17),
                    label: Text(l.retryLabel),
                  ),
                ],
              ),
            )
          else if (_pageData.content.isEmpty)
            Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.receipt_long_outlined,
                    size: 42,
                    color: Color(0xFF94A3B8),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    l.noInvoicesFound,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l.noInvoicesHint,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(height: 14),
                  HasPermission(
                    permission: 'INVOICE_CREATE',
                    grantedPermissionsOverride:
                        widget.grantedPermissionsOverride,
                    child: FilledButton(
                      onPressed: () => context.go(AppRoutes.salesInvoicesNew),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF2563EB),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      child: Text(l.createInvoiceBtn),
                    ),
                  ),
                ],
              ),
            )
          else if (!isMobile)
            _buildDesktopTable(context)
          else ...[
            for (final inv in _pageData.content) _buildInvoiceCard(inv),
            _buildPaginationFooter(context),
          ],
        ],
      ),
    );

    if (widget.embedded) return list;
    return Container(
      color: const Color(0xFFF8FAFC),
      child: SafeArea(child: list),
    );
  }
}

class _AngularSummaryCard extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String label;
  final String value;
  final Color valueColor;
  final String subtext;

  const _AngularSummaryCard({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.valueColor,
    required this.subtext,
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
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(8),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 26, color: iconColor),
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
                    color: Color(0xFF64748B),
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: 3),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    value,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: valueColor,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtext,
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

class _InvoiceDetailSheet extends StatelessWidget {
  final Invoice invoice;
  final NumberFormat amtFmt;
  final Set<String>? grantedPermissionsOverride;
  final VoidCallback onPreviewPdf;
  final VoidCallback onSend;
  final VoidCallback? onSubmitZatca;
  final VoidCallback? onDownloadZatcaXml;
  final VoidCallback onVoid;

  const _InvoiceDetailSheet({
    required this.invoice,
    required this.amtFmt,
    this.grantedPermissionsOverride,
    required this.onPreviewPdf,
    required this.onSend,
    this.onSubmitZatca,
    this.onDownloadZatcaXml,
    required this.onVoid,
  });

  String _formatDetailDate(BuildContext context, String raw) {
    if (raw.trim().isEmpty) return '—';
    final parsed = DateTime.tryParse(raw.trim());
    if (parsed == null) return raw;
    return DateFormat.yMMMd(
      Localizations.localeOf(context).toLanguageTag(),
    ).format(parsed);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final isDraft = invoice.status.toUpperCase() == 'DRAFT';
    final canVoid = invoice.status.toUpperCase() != 'VOID';

    return Column(
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(20, 14, 12, 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      invoice.invoiceNo.isEmpty
                          ? l.statusDraft
                          : invoice.invoiceNo,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${invoice.customerName} (${invoice.customerCode})',
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Wrap(
                spacing: 16,
                runSpacing: 8,
                children: [
                  Text('${l.issueDate}: ${_formatDetailDate(context, invoice.invoiceDate)}'),
                  Text('${l.dueDate}: ${_formatDetailDate(context, invoice.dueDate)}'),
                  Text('${l.currency}: ${invoice.currencyCode}'),
                ],
              ),
              if (invoice.lines.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  l.lineItems,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                for (final line in invoice.lines)
                  Card(
                    color: const Color(0xFFF8FAFC),
                    elevation: 0,
                    margin: const EdgeInsets.only(bottom: 8),
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  line.description,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  '${line.quantity} x ${amtFmt.format(line.unitPrice)}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '${amtFmt.format(line.grossTotal)} ${invoice.currencyCode}',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
              const Divider(height: 24),
              Row(
                children: [
                  Expanded(child: Text(l.subtotal)),
                  const SizedBox(width: 12),
                  Flexible(child: Text('${amtFmt.format(invoice.subtotal)} ${invoice.currencyCode}', textAlign: TextAlign.end)),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(child: Text(l.vat)),
                  const SizedBox(width: 12),
                  Flexible(child: Text('${amtFmt.format(invoice.taxTotal)} ${invoice.currencyCode}', textAlign: TextAlign.end)),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l.totalAmount,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Text(
                      '${amtFmt.format(invoice.total)} ${invoice.currencyCode}',
                      textAlign: TextAlign.end,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF2563EB),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l.amountPaidCol,
                      style: const TextStyle(color: Color(0xFF059669)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Text(
                      '${amtFmt.format(invoice.amountPaid)} ${invoice.currencyCode}',
                      textAlign: TextAlign.end,
                      style: const TextStyle(color: Color(0xFF059669)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l.balanceDue,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFDC2626),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Text(
                      '${amtFmt.format(invoice.balanceDue)} ${invoice.currencyCode}',
                      textAlign: TextAlign.end,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFDC2626),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.all(14),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.end,
            children: [
              OutlinedButton.icon(
                onPressed: onPreviewPdf,
                icon: const Icon(Icons.picture_as_pdf_outlined, size: 16),
                label: Text(l.previewPdf),
              ),
              if (isDraft)
                HasPermission(
                  permission: 'INVOICE_SEND',
                  grantedPermissionsOverride: grantedPermissionsOverride,
                  child: FilledButton.icon(
                    onPressed: onSend,
                    icon: const Icon(Icons.send_outlined, size: 16),
                    label: Text(l.sendToCustomer),
                  ),
                ),
              if (!isDraft && canVoid) ...[
                HasPermission(
                  permission: 'INVOICE_SEND',
                  grantedPermissionsOverride: grantedPermissionsOverride,
                  child: OutlinedButton.icon(
                    onPressed: onSubmitZatca,
                    icon: const Icon(Icons.verified_outlined, size: 16),
                    label: Text(l.submitToZatcaLabel),
                  ),
                ),
                if (invoice.zatcaUuid != null && invoice.zatcaUuid!.isNotEmpty)
                  OutlinedButton.icon(
                    onPressed: onDownloadZatcaXml,
                    icon: const Icon(Icons.code_rounded, size: 16),
                    label: Text(l.downloadZatcaXmlLabel),
                  ),
              ],
              if (canVoid)
                HasPermission(
                  permission: 'INVOICE_VOID',
                  grantedPermissionsOverride: grantedPermissionsOverride,
                  child: OutlinedButton(
                    onPressed: onVoid,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFDC2626),
                      side: const BorderSide(color: Color(0xFFFCA5A5)),
                    ),
                    child: Text(l.voidInvoiceLabel),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
