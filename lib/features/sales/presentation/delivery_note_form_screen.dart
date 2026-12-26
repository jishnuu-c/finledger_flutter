import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/api/endpoints.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/services/file_download_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/presentation/providers/auth_provider.dart';
import '../../inventory/data/models/inventory_models.dart';
import '../../inventory/data/services/inventory_service.dart';
import '../data/models/delivery_note_model.dart';
import '../data/services/delivery_note_service.dart';
import '../data/services/sales_api_error.dart';

class _EditableDnLine {
  final int lineNo;
  final int? quotationLineId;
  final int? itemId;
  final double? quotedQuantity;
  final int? warehouseId;
  final TextEditingController descriptionCtrl;
  final TextEditingController qtyCtrl;

  _EditableDnLine({
    required this.lineNo,
    this.quotationLineId,
    this.itemId,
    this.quotedQuantity,
    this.warehouseId,
    required String description,
    required double quantity,
  })  : descriptionCtrl = TextEditingController(text: description),
        qtyCtrl = TextEditingController(
          text: quantity == quantity.roundToDouble()
              ? quantity.toInt().toString()
              : quantity.toStringAsFixed(2),
        );

  void dispose() {
    descriptionCtrl.dispose();
    qtyCtrl.dispose();
  }
}

class DeliveryNoteFormScreen extends ConsumerStatefulWidget {
  final int deliveryNoteId;
  final DeliveryNoteService? deliveryNoteService;
  final InventoryService? inventoryService;

  const DeliveryNoteFormScreen({
    super.key,
    required this.deliveryNoteId,
    this.deliveryNoteService,
    this.inventoryService,
  });

  @override
  ConsumerState<DeliveryNoteFormScreen> createState() =>
      _DeliveryNoteFormScreenState();
}

class _DeliveryNoteFormScreenState
    extends ConsumerState<DeliveryNoteFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _deliveryDateCtrl = TextEditingController();
  final _driverNameCtrl = TextEditingController();
  final _vehicleNoCtrl = TextEditingController();
  final _shippingAddressCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  DeliveryNote? _dn;
  List<Warehouse> _warehouses = const [];
  int? _warehouseId;
  Map<int, double> _stockByItem = const {};
  final List<_EditableDnLine> _lines = [];
  bool _loading = true;
  bool _busy = false;
  String? _error;

  DeliveryNoteService get _dnService =>
      widget.deliveryNoteService ?? ref.read(deliveryNoteServiceProvider);

  InventoryService get _inventoryService =>
      widget.inventoryService ??
      InventoryService(dioClient: ref.read(dioClientProvider));

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initLoad());
  }

  @override
  void dispose() {
    _deliveryDateCtrl.dispose();
    _driverNameCtrl.dispose();
    _vehicleNoCtrl.dispose();
    _shippingAddressCtrl.dispose();
    _notesCtrl.dispose();
    for (final l in _lines) {
      l.dispose();
    }
    super.dispose();
  }

  Future<void> _initLoad() async {
    try {
      final whs = await _inventoryService.getWarehouses();
      if (mounted) setState(() => _warehouses = whs);
    } catch (_) {}
    await _load(widget.deliveryNoteId);
  }

  Future<void> _load(int id) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final d = await _dnService.getById(id);
      if (!mounted) return;
      for (final old in _lines) {
        old.dispose();
      }
      _lines.clear();
      for (final l in d.lines) {
        _lines.add(
          _EditableDnLine(
            lineNo: l.lineNo,
            quotationLineId: l.quotationLineId,
            itemId: l.itemId,
            quotedQuantity: l.quotedQuantity,
            warehouseId: l.warehouseId,
            description: l.description,
            quantity: l.quantity,
          ),
        );
      }
      _deliveryDateCtrl.text = d.deliveryDate;
      _warehouseId = d.warehouseId;
      _driverNameCtrl.text = d.driverName ?? '';
      _vehicleNoCtrl.text = d.vehicleNo ?? '';
      _shippingAddressCtrl.text = d.shippingAddress ?? '';
      _notesCtrl.text = d.notes ?? '';
      setState(() {
        _dn = d;
        _loading = false;
      });
      await _loadWarehouseStock(d.warehouseId);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = extractSalesApiError(e);
      });
    }
  }

  Future<void> _loadWarehouseStock(int? warehouseId) async {
    if (warehouseId == null) {
      if (mounted) setState(() => _stockByItem = const {});
      return;
    }
    try {
      final dio = ref.read(dioClientProvider).dio;
      final resp = await dio.get<dynamic>(
        Endpoints.stockBalances,
        queryParameters: {'warehouseId': warehouseId},
      );
      final raw = resp.data;
      final list = raw is List
          ? raw
          : (raw is Map && raw['data'] is List
              ? raw['data'] as List
              : const []);
      final map = <int, double>{};
      for (final item in list.whereType<Map>()) {
        final itemId = (item['itemId'] as num?)?.toInt();
        final onHand = (item['qtyOnHand'] as num?)?.toDouble() ?? 0.0;
        if (itemId != null) map[itemId] = onHand;
      }
      if (mounted) setState(() => _stockByItem = map);
    } catch (_) {
      if (mounted) setState(() => _stockByItem = const {});
    }
  }

  double _lineOnHand(_EditableDnLine line) {
    if (line.itemId == null) return 0.0;
    return _stockByItem[line.itemId!] ?? 0.0;
  }

  double _lineQty(_EditableDnLine line) =>
      double.tryParse(line.qtyCtrl.text.trim()) ?? 0.0;

  bool _isLineOverStock(_EditableDnLine line) {
    if (line.itemId == null) return false;
    return _lineQty(line) > _lineOnHand(line);
  }

  double _lineShortage(_EditableDnLine line) =>
      (_lineQty(line) - _lineOnHand(line)).clamp(0.0, double.infinity);

  bool _hasAnyShortage() => _lines.any(_isLineOverStock);

  bool _canSplitAndDispatchAvailable() {
    var anyDispatchable = false;
    for (final line in _lines) {
      final qty = _lineQty(line);
      if (line.itemId == null) {
        if (qty > 0) anyDispatchable = true;
        continue;
      }
      final available = qty.clamp(0.0, _lineOnHand(line));
      if (available > 0) anyDispatchable = true;
    }
    return anyDispatchable && _hasAnyShortage();
  }

  DeliveryNoteRequest _buildRequest({List<DeliveryNoteLineRequest>? linesOverride}) {
    return DeliveryNoteRequest(
      deliveryDate: _deliveryDateCtrl.text.trim(),
      warehouseId: _warehouseId,
      driverName: _driverNameCtrl.text.trim(),
      vehicleNo: _vehicleNoCtrl.text.trim(),
      shippingAddress: _shippingAddressCtrl.text.trim(),
      notes: _notesCtrl.text.trim(),
      lines: linesOverride ??
          _lines
              .map(
                (l) => DeliveryNoteLineRequest(
                  lineNo: l.lineNo,
                  quotationLineId: l.quotationLineId,
                  itemId: l.itemId,
                  description: l.descriptionCtrl.text.trim(),
                  quantity: _lineQty(l),
                  warehouseId: _warehouseId ?? l.warehouseId,
                ),
              )
              .toList(),
    );
  }

  Future<void> _save() async {
    final current = _dn;
    if (current == null ||
        !(_formKey.currentState?.validate() ?? false) ||
        _busy) {
      return;
    }
    setState(() => _busy = true);
    try {
      final updated = await _dnService.update(current.id, _buildRequest());
      if (!mounted) return;
      setState(() {
        _busy = false;
        _dn = updated;
      });
      _showSnack(context.l10n.dnSavedMsg);
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      _showSnack(extractSalesApiError(e), isError: true);
    }
  }

  Future<void> _dispatch() async {
    final current = _dn;
    final l = context.l10n;
    if (current == null ||
        !(_formKey.currentState?.validate() ?? false) ||
        _busy) {
      return;
    }
    final ok = await _confirm(l.dispatchStockLabel, l.dispatchConfirmBody);
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    try {
      await _dnService.update(current.id, _buildRequest());
      final updated = await _dnService.dispatch(current.id);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _dn = updated;
      });
      _showSnack(l.dnDispatchedMsg(updated.deliveryNo));
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      _showSnack(extractSalesApiError(e), isError: true);
    }
  }

  Future<void> _dispatchWithBackorder() async {
    final current = _dn;
    final l = context.l10n;
    if (current == null || _busy || !_canSplitAndDispatchAvailable()) return;
    final ok = await _confirm(
      l.dispatchAvailableBackorderLabel,
      l.dispatchBackorderConfirmBody,
    );
    if (!ok || !mounted) return;

    final dispatchLines = _lines
        .map((line) {
          final requested = _lineQty(line);
          final qty = line.itemId != null
              ? requested.clamp(0.0, _lineOnHand(line))
              : requested;
          return DeliveryNoteLineRequest(
            lineNo: line.lineNo,
            quotationLineId: line.quotationLineId,
            itemId: line.itemId,
            description: line.descriptionCtrl.text.trim(),
            quantity: qty,
            warehouseId: _warehouseId ?? line.warehouseId,
          );
        })
        .where((l) => l.quantity > 0)
        .toList();

    if (dispatchLines.isEmpty) return;

    setState(() => _busy = true);
    try {
      await _dnService.update(
        current.id,
        _buildRequest(linesOverride: dispatchLines),
      );
      final updated =
          await _dnService.dispatch(current.id, createBackorder: true);
      if (!mounted) return;
      setState(() => _busy = false);
      _showSnack(l.dnDispatchedMsg(updated.deliveryNo));
      await _load(current.id);
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      _showSnack(extractSalesApiError(e), isError: true);
    }
  }

  Future<void> _openConvertModal() async {
    final current = _dn;
    final l = context.l10n;
    if (current == null || _busy) return;

    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    var invoiceDate = today;
    var dueDate = '';
    final notesCtrl = TextEditingController(
      text: (current.notes ?? '').trim().isNotEmpty
          ? current.notes!.trim()
          : '${l.deliveryNoteTitle} ${current.deliveryNo}',
    );

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(l.convertToInvoiceLabel),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l.invoiceDate,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate:
                          DateTime.tryParse(invoiceDate) ?? DateTime.now(),
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2035),
                    );
                    if (picked != null) {
                      setDialogState(() {
                        invoiceDate = DateFormat('yyyy-MM-dd').format(picked);
                      });
                    }
                  },
                  child: InputDecorator(
                    decoration: _dec(),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(invoiceDate),
                        const Icon(Icons.calendar_today_outlined, size: 16),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 12,
                  children: [
                    TextButton(
                      onPressed: () => setDialogState(
                        () => invoiceDate = current.deliveryDate,
                      ),
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(l.useDispatchDateLabel),
                    ),
                    TextButton(
                      onPressed: () => setDialogState(() => invoiceDate = today),
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(l.useTodayLabel),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  l.dueDateOptionalLabel,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: DateTime.tryParse(dueDate) ?? DateTime.now(),
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2035),
                    );
                    if (picked != null) {
                      setDialogState(() {
                        dueDate = DateFormat('yyyy-MM-dd').format(picked);
                      });
                    }
                  },
                  child: InputDecorator(
                    decoration: _dec(),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(dueDate.isEmpty ? '—' : dueDate),
                        if (dueDate.isNotEmpty)
                          GestureDetector(
                            onTap: () => setDialogState(() => dueDate = ''),
                            child: const Icon(Icons.close, size: 16),
                          )
                        else
                          const Icon(Icons.calendar_today_outlined, size: 16),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l.leaveBlankTermsHint,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  l.notesPaymentTermsLabel,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: notesCtrl,
                  maxLines: 3,
                  decoration: _dec(hintText: l.addInvoiceNotesHint),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(l.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF16A34A),
              ),
              child: Text(l.createDraftInvoiceLabel),
            ),
          ],
        ),
      ),
    );

    final notesText = notesCtrl.text.trim();
    notesCtrl.dispose();
    if (ok != true || !mounted) return;

    setState(() => _busy = true);
    try {
      final res = await _dnService.convertToInvoice(
        current.id,
        invoiceDate: invoiceDate,
        dueDate: dueDate.isNotEmpty ? dueDate : null,
        notes: notesText.isNotEmpty ? notesText : null,
      );
      if (!mounted) return;
      setState(() => _busy = false);
      _showSnack('${l.quotationConvertedSuccess}: ${res.invoiceNo}');
      await _load(current.id);
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      _showSnack(extractSalesApiError(e), isError: true);
    }
  }

  Future<void> _voidDn() async {
    final current = _dn;
    final l = context.l10n;
    if (current == null || _busy) return;
    final ok = await _confirm(l.voidShortLabel, l.voidDnConfirmBody);
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    try {
      final updated = await _dnService.voidDeliveryNote(current.id);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _dn = updated;
      });
      _showSnack(l.dnVoidedMsg);
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      _showSnack(extractSalesApiError(e), isError: true);
    }
  }

  Future<void> _downloadPdf() async {
    final current = _dn;
    if (current == null) return;
    setState(() => _busy = true);
    try {
      final bytes = await _dnService.getPdfBytes(current.id);
      if (!mounted) return;
      setState(() => _busy = false);
      await FileDownloadService.saveAndShowSnackBar(
        context,
        bytes: bytes,
        fileName: 'delivery-note-${current.deliveryNo}.pdf',
        mimeType: 'application/pdf',
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      _showSnack(extractSalesApiError(e), isError: true);
    }
  }

  Future<bool> _confirm(String title, String body) async {
    final l = context.l10n;
    final res = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l.confirm),
          ),
        ],
      ),
    );
    return res == true;
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? AppColors.error : const Color(0xFF16A34A),
      ),
    );
  }

  InputDecoration _dec({String? hintText}) {
    return InputDecoration(
      hintText: hintText,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final isMobile = MediaQuery.of(context).size.width < 820;
    final d = _dn;
    final isDraft = d?.status == 'DRAFT';
    final isDispatched = d?.status == 'DISPATCHED';

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsetsDirectional.all(isMobile ? 16 : 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 10,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          d != null
                              ? '${l.deliveryNoteTitle} ${d.deliveryNo}'
                              : l.deliveryNoteTitle,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        if (d != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              d.status,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (d != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        '${l.customer}: ${d.customerName ?? '#${d.customerId}'}'
                        '${(d.quotationNo ?? '').isNotEmpty ? ' · ${l.quotationFormTitle}: ${d.quotationNo}' : ''}',
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ],
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => context.go(AppRoutes.salesDeliveryNotes),
                      icon: const Icon(Icons.arrow_back, size: 16),
                      label: Text(l.allDeliveryNotesLabel),
                    ),
                    if (d != null)
                      OutlinedButton.icon(
                        onPressed: _busy ? null : _downloadPdf,
                        icon: const Icon(Icons.picture_as_pdf_outlined, size: 16),
                        label: Text(l.pdfShortLabel),
                      ),
                    if (isDraft)
                      OutlinedButton.icon(
                        onPressed: _busy ? null : _save,
                        icon: const Icon(Icons.save_outlined, size: 16),
                        label: Text(l.save),
                      ),
                    if (isDraft)
                      FilledButton.icon(
                        onPressed: _busy ? null : _dispatch,
                        icon: const Icon(Icons.local_shipping_outlined, size: 16),
                        label: Text(l.dispatchStockLabel),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF2563EB),
                        ),
                      ),
                    if (isDispatched)
                      FilledButton.icon(
                        onPressed: _busy ? null : _openConvertModal,
                        icon: const Icon(Icons.bolt, size: 16),
                        label: Text(l.convertToInvoiceLabel),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF16A34A),
                        ),
                      ),
                    if (isDraft || isDispatched)
                      OutlinedButton(
                        onPressed: _busy ? null : _voidDn,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFDC2626),
                          side: const BorderSide(color: Color(0xFFFCA5A5)),
                        ),
                        child: Text(l.voidShortLabel),
                      ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (d?.parentDeliveryNoteId != null)
              _banner(
                color: const Color(0xFFEFF6FF),
                border: const Color(0xFFBFDBFE),
                fg: const Color(0xFF1E40AF),
                text: l.backorderBannerMsg(d!.parentDeliveryNoteId!),
                actionLabel: l.viewOriginalDnLabel,
                onAction: () => context.go(
                  '/sales/delivery-notes/${d.parentDeliveryNoteId}',
                ),
              ),
            if (isDraft && _hasAnyShortage())
              _banner(
                color: const Color(0xFFFFFBEB),
                border: const Color(0xFFFCD34D),
                fg: const Color(0xFF92400E),
                text:
                    '${l.insufficientStockTitle}\n${_canSplitAndDispatchAvailable() ? l.insufficientStockSplitHint : l.insufficientStockDraftHint}',
                actionLabel: _canSplitAndDispatchAvailable()
                    ? l.dispatchAvailableBackorderLabel
                    : null,
                onAction: _busy ? null : _dispatchWithBackorder,
              ),
            if (d?.invoiceId != null)
              _banner(
                color: const Color(0xFFECFDF5),
                border: const Color(0xFFA7F3D0),
                fg: const Color(0xFF065F46),
                text: l.convertedToInvoiceBanner(
                  d!.invoiceNo ?? '#${d.invoiceId}',
                ),
                actionLabel: l.viewInSalesLabel,
                onAction: () => context.go(AppRoutes.salesInvoices),
              ),
            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 28),
                child: Text(
                  _error!,
                  style: const TextStyle(color: AppColors.error),
                ),
              )
            else if (d != null)
              Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsetsDirectional.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          _fieldWrap(
                            isMobile,
                            l.deliveryDateLabel,
                            InkWell(
                              onTap: !isDraft
                                  ? null
                                  : () async {
                                      final picked = await showDatePicker(
                                        context: context,
                                        initialDate: DateTime.tryParse(
                                              _deliveryDateCtrl.text,
                                            ) ??
                                            DateTime.now(),
                                        firstDate: DateTime(2020),
                                        lastDate: DateTime(2035),
                                      );
                                      if (picked != null) {
                                        setState(() {
                                          _deliveryDateCtrl.text =
                                              DateFormat('yyyy-MM-dd')
                                                  .format(picked);
                                        });
                                      }
                                    },
                              child: IgnorePointer(
                                child: TextFormField(
                                  controller: _deliveryDateCtrl,
                                  readOnly: true,
                                  decoration: _dec(),
                                  validator: (v) =>
                                      (v == null || v.trim().isEmpty)
                                          ? l.validationRequired
                                          : null,
                                ),
                              ),
                            ),
                          ),
                          _fieldWrap(
                            isMobile,
                            l.warehouse,
                            DropdownButtonFormField<int?>(
                              initialValue: _warehouses
                                      .any((w) => w.id == _warehouseId)
                                  ? _warehouseId
                                  : null,
                              isExpanded: true,
                              decoration: _dec(),
                              items: [
                                DropdownMenuItem<int?>(
                                  value: null,
                                  child: Text(l.defaultWarehouseLabel),
                                ),
                                ..._warehouses.map(
                                  (w) => DropdownMenuItem<int?>(
                                    value: w.id,
                                    child: Text('${w.code} - ${w.name}'),
                                  ),
                                ),
                              ],
                              onChanged: !isDraft
                                  ? null
                                  : (val) {
                                      setState(() => _warehouseId = val);
                                      _loadWarehouseStock(val);
                                    },
                            ),
                          ),
                          _fieldWrap(
                            isMobile,
                            l.driverNameLabel,
                            TextFormField(
                              controller: _driverNameCtrl,
                              readOnly: !isDraft,
                              decoration: _dec(hintText: l.driverNameHint),
                            ),
                          ),
                          _fieldWrap(
                            isMobile,
                            l.vehicleNoLabel,
                            TextFormField(
                              controller: _vehicleNoCtrl,
                              readOnly: !isDraft,
                              decoration: _dec(hintText: l.vehicleNoHint),
                            ),
                          ),
                          _fieldWrap(
                            isMobile,
                            l.shippingAddressLabel,
                            TextFormField(
                              controller: _shippingAddressCtrl,
                              readOnly: !isDraft,
                              decoration: _dec(hintText: l.shippingAddressHint),
                            ),
                          ),
                          _fieldWrap(
                            isMobile,
                            l.notes,
                            TextFormField(
                              controller: _notesCtrl,
                              readOnly: !isDraft,
                              decoration: _dec(hintText: l.deliveryNotesHint),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsetsDirectional.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l.dispatchedItemsTitle,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 12),
                          ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: _lines.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 10),
                            itemBuilder: (ctx, i) {
                              final line = _lines[i];
                              final overStock = _isLineOverStock(i >= 0 ? line : line);
                              final onHand = _lineOnHand(line);
                              return Container(
                                padding: const EdgeInsetsDirectional.all(12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF8FAFC),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: const Color(0xFFE2E8F0),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '#${i + 1}',
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF64748B),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    TextFormField(
                                      controller: line.descriptionCtrl,
                                      readOnly: !isDraft,
                                      decoration:
                                          _dec(hintText: l.description),
                                      validator: (v) =>
                                          (v == null || v.trim().isEmpty)
                                              ? l.validationRequired
                                              : null,
                                    ),
                                    const SizedBox(height: 10),
                                    Row(
                                      children: [
                                        if (line.itemId != null)
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  '${l.onHandLabel}: ${onHand.toStringAsFixed(onHand == onHand.roundToDouble() ? 0 : 2)}',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w600,
                                                    color: overStock
                                                        ? const Color(0xFF991B1B)
                                                        : const Color(0xFF065F46),
                                                  ),
                                                ),
                                                if (isDraft && overStock)
                                                  Text(
                                                    l.shortByLabel(
                                                      _lineShortage(line)
                                                          .toStringAsFixed(2),
                                                    ),
                                                    style: const TextStyle(
                                                      fontSize: 11.5,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: Color(0xFFB91C1C),
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),
                                        if (line.quotedQuantity != null) ...[
                                          Text(
                                            '${l.quotedCol}: ${line.quotedQuantity!.toStringAsFixed(0)}',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: Color(0xFF475569),
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                        ],
                                        SizedBox(
                                          width: 110,
                                          child: TextFormField(
                                            controller: line.qtyCtrl,
                                            readOnly: !isDraft,
                                            textAlign: TextAlign.end,
                                            keyboardType: const TextInputType
                                                .numberWithOptions(
                                              decimal: true,
                                            ),
                                            decoration:
                                                _dec(hintText: l.quantity),
                                            onChanged: (_) => setState(() {}),
                                            validator: (v) {
                                              final parsed = double.tryParse(
                                                v?.trim() ?? '',
                                              );
                                              if (parsed == null ||
                                                  parsed <= 0) {
                                                return l.validationRequired;
                                              }
                                              if (line.quotedQuantity != null &&
                                                  parsed >
                                                      line.quotedQuantity!) {
                                                return '${l.maxLabel} ${line.quotedQuantity!.toStringAsFixed(0)}';
                                              }
                                              return null;
                                            },
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _fieldWrap(bool isMobile, String label, Widget child) {
    return SizedBox(
      width: isMobile ? double.infinity : 260,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFF334155),
            ),
          ),
          const SizedBox(height: 5),
          child,
        ],
      ),
    );
  }

  Widget _banner({
    required Color color,
    required Color border,
    required Color fg,
    required String text,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    return Container(
      margin: const EdgeInsetsDirectional.only(bottom: 12),
      padding: const EdgeInsetsDirectional.all(12),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: border),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 8,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            text,
            style: TextStyle(
              color: fg,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (actionLabel != null && onAction != null)
            OutlinedButton(
              onPressed: onAction,
              child: Text(actionLabel),
            ),
        ],
      ),
    );
  }
}
