import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../data/models/delivery_note_model.dart';
import '../data/models/sales_models.dart';
import '../data/services/delivery_note_service.dart';
import '../data/services/sales_api_error.dart';

class DeliveryNoteListScreen extends ConsumerStatefulWidget {
  final DeliveryNoteService? deliveryNoteService;

  const DeliveryNoteListScreen({super.key, this.deliveryNoteService});

  @override
  ConsumerState<DeliveryNoteListScreen> createState() =>
      _DeliveryNoteListScreenState();
}

class _DeliveryNoteListScreenState
    extends ConsumerState<DeliveryNoteListScreen> {
  final _searchController = TextEditingController();
  String _statusFilter = '';
  int _currentPage = 0;
  bool _loading = true;
  String? _error;
  SalesPage<DeliveryNote> _pageData = const SalesPage(
    content: [],
    page: 0,
    size: 20,
    totalElements: 0,
    totalPages: 0,
  );

  DeliveryNoteService get _service =>
      widget.deliveryNoteService ?? ref.read(deliveryNoteServiceProvider);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load(0));
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load(int page) async {
    setState(() {
      _loading = true;
      _error = null;
      _currentPage = page;
    });
    try {
      final res = await _service.list(
        status: _statusFilter.isEmpty ? null : _statusFilter,
        search: _searchController.text.trim(),
        page: page,
        size: 20,
      );
      if (!mounted) return;
      setState(() {
        _pageData = res;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = extractSalesApiError(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final isMobile = MediaQuery.of(context).size.width < 820;

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () => _load(_currentPage),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsetsDirectional.all(isMobile ? 16 : 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Page Header
              Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.local_shipping_outlined,
                            color: Color(0xFF2563EB),
                            size: 22,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            l.deliveryNotesTitle,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l.deliveryNotesSubtitle,
                        style: const TextStyle(
                          fontSize: 13.5,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                  OutlinedButton.icon(
                    onPressed: () => context.go(AppRoutes.crmQuotationsNew),
                    icon: const Icon(Icons.add, size: 16),
                    label: Text(l.fromQuotationBtn),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF334155),
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: Color(0xFFCBD5E1)),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Filter Bar
              Container(
                padding: const EdgeInsetsDirectional.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SizedBox(
                      width: isMobile ? double.infinity : 260,
                      child: TextField(
                        controller: _searchController,
                        onSubmitted: (_) => _load(0),
                        decoration: InputDecoration(
                          hintText: l.searchDeliveryHint,
                          prefixIcon: const Icon(Icons.search, size: 18),
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide:
                                const BorderSide(color: Color(0xFFCBD5E1)),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: isMobile ? double.infinity : 200,
                      child: DropdownButtonFormField<String>(
                        initialValue: _statusFilter,
                        isExpanded: true,
                        decoration: InputDecoration(
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide:
                                const BorderSide(color: Color(0xFFCBD5E1)),
                          ),
                        ),
                        items: [
                          DropdownMenuItem(
                            value: '',
                            child: Text(l.allStatuses),
                          ),
                          DropdownMenuItem(
                            value: 'DRAFT',
                            child: Text(l.statusDraft),
                          ),
                          DropdownMenuItem(
                            value: 'DISPATCHED',
                            child: Text(l.statusDispatched),
                          ),
                          DropdownMenuItem(
                            value: 'INVOICED',
                            child: Text(l.statusInvoiced),
                          ),
                          DropdownMenuItem(
                            value: 'VOID',
                            child: Text(l.statusVoid),
                          ),
                        ],
                        onChanged: (val) {
                          if (val == null) return;
                          setState(() => _statusFilter = val);
                          _load(0);
                        },
                      ),
                    ),
                    FilledButton(
                      onPressed: () => _load(0),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF2563EB),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: Text(l.filter),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Body
              Container(
                padding: const EdgeInsetsDirectional.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: _loading
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: 40),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    : _error != null
                        ? Padding(
                            padding: const EdgeInsets.symmetric(vertical: 28),
                            child: Column(
                              children: [
                                Text(
                                  _error!,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(color: AppColors.error),
                                ),
                                const SizedBox(height: 10),
                                OutlinedButton(
                                  onPressed: () => _load(_currentPage),
                                  child: Text(l.retryLabel),
                                ),
                              ],
                            ),
                          )
                        : _pageData.content.isEmpty
                            ? Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 32),
                                child: Text(
                                  l.noDeliveryNotesMsg,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                              )
                            : isMobile
                                ? _buildMobileList(context)
                                : _buildDesktopTable(context),
              ),
              if (_pageData.totalPages > 1) ...[
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton(
                      onPressed: _currentPage > 0
                          ? () => _load(_currentPage - 1)
                          : null,
                      child: Text(l.previousLabel),
                    ),
                    const SizedBox(width: 12),
                    Text('${_currentPage + 1} / ${_pageData.totalPages}'),
                    const SizedBox(width: 12),
                    OutlinedButton(
                      onPressed: _currentPage + 1 < _pageData.totalPages
                          ? () => _load(_currentPage + 1)
                          : null,
                      child: Text(l.next),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMobileList(BuildContext context) {
    final l = context.l10n;
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _pageData.content.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (ctx, idx) {
        final dn = _pageData.content[idx];
        return InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => context.go('/sales/delivery-notes/${dn.id}'),
          child: Container(
            padding: const EdgeInsetsDirectional.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        dn.deliveryNo,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: Color(0xFF2563EB),
                        ),
                      ),
                    ),
                    _statusBadges(context, dn),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  dn.customerName ?? '#${dn.customerId}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    Text(
                      '${l.date}: ${dn.deliveryDate}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    if ((dn.warehouseName ?? '').isNotEmpty)
                      Text(
                        '${l.warehouse}: ${dn.warehouseName}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    if ((dn.quotationNo ?? '').isNotEmpty)
                      Text(
                        '${l.quotationFormTitle}: ${dn.quotationNo}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF2563EB),
                        ),
                      ),
                    if ((dn.invoiceNo ?? '').isNotEmpty)
                      Text(
                        '${l.typeInvoice}: ${dn.invoiceNo}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF059669),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: OutlinedButton(
                    onPressed: () =>
                        context.go('/sales/delivery-notes/${dn.id}'),
                    child: Text(l.statusOpen),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDesktopTable(BuildContext context) {
    final l = context.l10n;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        headingRowColor: WidgetStateProperty.all(const Color(0xFFF8FAFC)),
        columns: [
          DataColumn(label: Text(l.deliveryNoCol)),
          DataColumn(label: Text(l.date)),
          DataColumn(label: Text(l.customer)),
          DataColumn(label: Text(l.quotationFormTitle)),
          DataColumn(label: Text(l.warehouse)),
          DataColumn(label: Text(l.status)),
          DataColumn(label: Text(l.typeInvoice)),
          DataColumn(label: Text(l.actions)),
        ],
        rows: _pageData.content.map((dn) {
          return DataRow(
            cells: [
              DataCell(
                InkWell(
                  onTap: () => context.go('/sales/delivery-notes/${dn.id}'),
                  child: Text(
                    dn.deliveryNo,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF2563EB),
                    ),
                  ),
                ),
              ),
              DataCell(Text(dn.deliveryDate)),
              DataCell(Text(dn.customerName ?? '#${dn.customerId}')),
              DataCell(
                dn.quotationId != null
                    ? InkWell(
                        onTap: () =>
                            context.go('/crm/quotations/${dn.quotationId}'),
                        child: Text(
                          dn.quotationNo ?? '#${dn.quotationId}',
                          style: const TextStyle(
                            color: Color(0xFF2563EB),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      )
                    : const Text('—'),
              ),
              DataCell(Text(dn.warehouseName ?? '—')),
              DataCell(_statusBadges(context, dn)),
              DataCell(
                (dn.invoiceNo ?? '').isNotEmpty
                    ? InkWell(
                        onTap: () => context.go(AppRoutes.salesInvoices),
                        child: Text(
                          dn.invoiceNo!,
                          style: const TextStyle(
                            color: Color(0xFF2563EB),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      )
                    : const Text('—'),
              ),
              DataCell(
                OutlinedButton(
                  onPressed: () => context.go('/sales/delivery-notes/${dn.id}'),
                  child: Text(l.statusOpen),
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _statusBadges(BuildContext context, DeliveryNote dn) {
    final l = context.l10n;
    final status = dn.status.toUpperCase();
    Color bg;
    Color fg;
    switch (status) {
      case 'DISPATCHED':
        bg = const Color(0xFFDBEAFE);
        fg = const Color(0xFF1D4ED8);
        break;
      case 'INVOICED':
        bg = const Color(0xFFDCFCE7);
        fg = const Color(0xFF166534);
        break;
      case 'VOID':
        bg = const Color(0xFFFEE2E2);
        fg = const Color(0xFF991B1B);
        break;
      default:
        bg = const Color(0xFFF1F5F9);
        fg = const Color(0xFF475569);
    }

    return Wrap(
      spacing: 6,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            status,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ),
        if (status == 'DRAFT' && dn.stockStatus == 'READY')
          _miniTag(
            l.readyBadge,
            const Color(0xFFECFDF5),
            const Color(0xFF047857),
          ),
        if (status == 'DRAFT' && dn.stockStatus == 'SHORTAGE')
          _miniTag(
            l.shortageBadge,
            const Color(0xFFFEF3C7),
            const Color(0xFFB45309),
          ),
        if (dn.parentDeliveryNoteId != null)
          _miniTag(
            l.backorderBadge,
            const Color(0xFFEFF6FF),
            const Color(0xFF1D4ED8),
          ),
      ],
    );
  }

  Widget _miniTag(String label, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}
