import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/localization/locale_provider.dart';
import '../../../../core/services/file_download_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/models/sales_models.dart';
import '../../data/services/sales_service.dart';

class InvoicePdfPreviewDialog extends ConsumerStatefulWidget {
  final Invoice invoice;

  const InvoicePdfPreviewDialog({
    super.key,
    required this.invoice,
  });

  @override
  ConsumerState<InvoicePdfPreviewDialog> createState() =>
      _InvoicePdfPreviewDialogState();
}

class _InvoicePdfPreviewDialogState
    extends ConsumerState<InvoicePdfPreviewDialog> {
  bool _downloading = false;
  SavedFileResult? _savedResult;
  String? _downloadError;

  Future<void> _handleDownload() async {
    final invoice = widget.invoice;
    if (invoice.id <= 0) {
      setState(() {
        _savedResult = null;
        _downloadError = '${invoice.invoiceNo} (${context.l10n.statusDraft})';
      });
      return;
    }
    if (_downloading) return;
    setState(() {
      _downloading = true;
      _savedResult = null;
      _downloadError = null;
    });
    try {
      final bytes = await SalesService(
        dioClient: ref.read(dioClientProvider),
      ).getInvoicePdfBytes(invoice.id);
      if (!mounted) return;
      final saved = await FileDownloadService.saveBytes(
        bytes: bytes,
        fileName: '${invoice.invoiceNo}.pdf',
        mimeType: 'application/pdf',
      );
      if (!mounted) return;
      setState(() => _savedResult = saved);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _downloadError = context.l10n.pdfDownloadFailedMsg(
          e.toString().replaceFirst('Exception: ', ''),
        );
      });
    } finally {
      if (mounted) {
        setState(() => _downloading = false);
      }
    }
  }

  Future<void> _handleOpenSavedFile() async {
    final saved = _savedResult;
    if (saved == null) return;
    try {
      await FileDownloadService.openFile(saved.openPath);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _downloadError = context.l10n.pdfDownloadFailedMsg(
          e.toString().replaceFirst('Exception: ', ''),
        );
      });
    }
  }

  Widget _buildDownloadStatusBanner(BuildContext context) {
    if (!_downloading && _savedResult == null && _downloadError == null) {
      return const SizedBox.shrink();
    }

    if (_downloading) {
      return Container(
        margin: const EdgeInsetsDirectional.only(bottom: 12),
        padding: const EdgeInsetsDirectional.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.primarySurface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFBFDBFE)),
        ),
        child: Row(
          children: [
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                context.l10n.downloadingPdfStatus,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1D4ED8),
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (_downloadError != null) {
      return Container(
        margin: const EdgeInsetsDirectional.only(bottom: 12),
        padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 8, 8),
        decoration: BoxDecoration(
          color: const Color(0xFFFEF2F2),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFFECACA)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline_rounded, size: 18, color: AppColors.error),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _downloadError!,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.error,
                ),
              ),
            ),
            if (widget.invoice.id > 0)
              TextButton(
                onPressed: _handleDownload,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.error,
                  padding: const EdgeInsetsDirectional.symmetric(horizontal: 8, vertical: 4),
                  minimumSize: const Size(0, 32),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  context.l10n.retryLabel,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            IconButton(
              onPressed: () => setState(() => _downloadError = null),
              icon: const Icon(Icons.close_rounded, size: 16, color: AppColors.error),
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
            ),
          ],
        ),
      );
    }

    final saved = _savedResult!;
    return Container(
      margin: const EdgeInsetsDirectional.only(bottom: 12),
      padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 8, 8),
      decoration: BoxDecoration(
        color: const Color(0xFFECFDF5),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFA7F3D0)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Icon(Icons.check_circle_outline_rounded, size: 18, color: Color(0xFF047857)),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  context.l10n.pdfSavedBanner(saved.fileName),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF065F46),
                  ),
                ),
                if (saved.displayPath.isNotEmpty)
                  Text(
                    saved.displayPath,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF047857),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          TextButton.icon(
            onPressed: _handleOpenSavedFile,
            icon: const Icon(Icons.open_in_new_rounded, size: 15),
            label: Text(
              context.l10n.openFileBtn,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFF047857),
              padding: const EdgeInsetsDirectional.symmetric(horizontal: 8, vertical: 4),
              minimumSize: const Size(0, 32),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ),
          IconButton(
            onPressed: () => setState(() => _savedResult = null),
            icon: const Icon(Icons.close_rounded, size: 16, color: Color(0xFF047857)),
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final invoice = widget.invoice;
    final currencyFormatter = NumberFormat('#,##0.00', 'en_US');
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final isMobile = screenWidth < 680;
    final company = ref.watch(authNotifierProvider).user?.company;
    final companyName = (company?.name ?? '').trim();
    final companyTrn = (company?.trn ?? '').trim();
    final companyCountry = (company?.country ?? '').trim();
    final docHeading = invoice.docType.toUpperCase() == 'CREDIT_NOTE'
        ? context.l10n.creditNoteHeading
        : context.l10n.taxInvoiceHeading;

    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: EdgeInsets.symmetric(
        horizontal: isMobile ? 12 : 32,
        vertical: isMobile ? 16 : 24,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        width: isMobile ? screenWidth - 24 : 720,
        constraints: BoxConstraints(maxHeight: screenHeight * 0.9),
        padding: EdgeInsets.all(isMobile ? 16 : 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header actions: Title & Print / Close
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: AppColors.primarySurface,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.picture_as_pdf_outlined, color: Color(0xFF2563EB), size: 18),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    context.l10n.invoicePdfPreview,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  ),
                ),
                IconButton(
                  tooltip: _downloading
                      ? context.l10n.downloadingPdfStatus
                      : context.l10n.downloadPrintPdf,
                  onPressed: _downloading ? null : _handleDownload,
                  icon: _downloading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.download_rounded, size: 20, color: AppColors.textSecondary),
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
                const SizedBox(width: 10),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded, size: 20, color: AppColors.textSecondary),
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
            const Divider(height: 20, color: AppColors.borderSubtle),
            _buildDownloadStatusBanner(context),

            // Simulated A4 Tax Invoice Paper Container
            Expanded(
              child: SingleChildScrollView(
                child: Container(
                  padding: EdgeInsets.all(isMobile ? 14 : 24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: AppColors.border),
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Company & Document Header
                      if (isMobile) ...[
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (companyName.isNotEmpty)
                              Text(
                                companyName,
                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF0F1B33)),
                              ),
                            if (companyTrn.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text('${context.l10n.trnLabel}: $companyTrn', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
                            ],
                            if (companyCountry.isNotEmpty)
                              Text(companyCountry, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                            const SizedBox(height: 12),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEFF6FF),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: const Color(0xFFBFDBFE)),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    docHeading,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w900,
                                      color: Color(0xFF2563EB),
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text('${context.l10n.invoiceNo}: ${invoice.invoiceNo}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                  Text('${context.l10n.date}: ${invoice.invoiceDate}', style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                                  Text('${context.l10n.dueDate}: ${invoice.dueDate}', style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ] else ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (companyName.isNotEmpty)
                                    Text(
                                      companyName,
                                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Color(0xFF0F1B33)),
                                    ),
                                  if (companyTrn.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text('${context.l10n.trnLabel}: $companyTrn', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                                  ],
                                  if (companyCountry.isNotEmpty)
                                    Text(companyCountry, style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                                ],
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    docHeading,
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w900,
                                      color: Color(0xFF2563EB),
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text('${context.l10n.invoiceNo}: ${invoice.invoiceNo}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                  Text('${context.l10n.date}: ${invoice.invoiceDate}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                                  Text('${context.l10n.dueDate}: ${invoice.dueDate}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 20),
                      const Divider(color: AppColors.borderSubtle),
                      const SizedBox(height: 12),

                      // Bill To Customer Section
                      if (isMobile) ...[
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(context.l10n.invoiceTo, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: AppColors.textMuted)),
                            const SizedBox(height: 4),
                            Text(invoice.customerName, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                            if (invoice.customerTrn != null)
                              Text('${context.l10n.trnLabel}: ${invoice.customerTrn}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                            if (invoice.customerAddress != null)
                              Text(invoice.customerAddress!, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                            const SizedBox(height: 12),
                            Text(context.l10n.paymentTermsHeader, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: AppColors.textMuted)),
                            const SizedBox(height: 4),
                            Text(invoice.paymentTerms, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                            Text('${context.l10n.currency}: ${invoice.currencyCode}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                          ],
                        ),
                      ] else ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(context.l10n.invoiceTo, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: AppColors.textMuted)),
                                  const SizedBox(height: 4),
                                  Text(invoice.customerName, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                                  if (invoice.customerTrn != null)
                                    Text('${context.l10n.trnLabel}: ${invoice.customerTrn}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                                  if (invoice.customerAddress != null)
                                    Text(invoice.customerAddress!, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                                ],
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(context.l10n.paymentTermsHeader, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: AppColors.textMuted)),
                                  const SizedBox(height: 4),
                                  Text(invoice.paymentTerms, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                  Text('${context.l10n.currency}: ${invoice.currencyCode}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 20),

                      // Lines Table
                      LayoutBuilder(
                        builder: (context, constraints) {
                          const minTableWidth = 560.0;
                          final effectiveWidth = constraints.maxWidth < minTableWidth
                              ? minTableWidth
                              : constraints.maxWidth;

                          return SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: SizedBox(
                              width: effectiveWidth,
                              child: Container(
                                decoration: BoxDecoration(
                                  border: Border.all(color: AppColors.border),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: Column(
                                  children: [
                                    // Table Header
                                    Container(
                                      color: const Color(0xFFF8FAFC),
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                      child: Row(
                                        children: [
                                          Expanded(flex: 3, child: Text(context.l10n.itemDescription, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5, color: AppColors.textSecondary))),
                                          Expanded(flex: 1, child: Text(context.l10n.quantity, textAlign: TextAlign.end, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5, color: AppColors.textSecondary))),
                                          Expanded(flex: 2, child: Text(context.l10n.unitPrice, textAlign: TextAlign.end, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5, color: AppColors.textSecondary))),
                                          Expanded(flex: 1, child: Text(context.l10n.discPct, textAlign: TextAlign.end, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5, color: AppColors.textSecondary))),
                                          Expanded(flex: 1, child: Text(context.l10n.tax, textAlign: TextAlign.end, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5, color: AppColors.textSecondary))),
                                          Expanded(flex: 2, child: Text('${context.l10n.amount} (${invoice.currencyCode})', textAlign: TextAlign.end, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5, color: AppColors.textSecondary))),
                                        ],
                                      ),
                                    ),
                                    const Divider(height: 1, color: AppColors.border),

                                    // Table Rows
                                    for (final line in invoice.lines)
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              flex: 3,
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(line.description, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: AppColors.textPrimary)),
                                                  Text(line.itemCode, style: const TextStyle(fontSize: 10.5, color: AppColors.textMuted)),
                                                ],
                                              ),
                                            ),
                                            Expanded(flex: 1, child: Text(line.quantity.toStringAsFixed(0), textAlign: TextAlign.end, style: const TextStyle(fontSize: 12, color: AppColors.textPrimary))),
                                            Expanded(flex: 2, child: Text(currencyFormatter.format(line.unitPrice), textAlign: TextAlign.end, style: const TextStyle(fontSize: 12, color: AppColors.textPrimary))),
                                            Expanded(flex: 1, child: Text('${line.discountPct.toStringAsFixed(0)}%', textAlign: TextAlign.end, style: const TextStyle(fontSize: 12, color: AppColors.textPrimary))),
                                            Expanded(flex: 1, child: Text('${line.taxRatePct.toStringAsFixed(0)}%', textAlign: TextAlign.end, style: const TextStyle(fontSize: 12, color: AppColors.textPrimary))),
                                            Expanded(flex: 2, child: Text(currencyFormatter.format(line.lineTotal), textAlign: TextAlign.end, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.textPrimary))),
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 20),

                      // Totals Summary & Notes
                      if (isMobile) ...[
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: AppColors.borderSubtle),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(context.l10n.notesAndBankDetails, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5, color: AppColors.textPrimary)),
                                  const SizedBox(height: 4),
                                  Text(
                                    invoice.notes ?? context.l10n.invoiceDefaultNotes,
                                    style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                            Column(
                              children: [
                                _buildPdfTotalRow(context.l10n.subtotal, currencyFormatter.format(invoice.subtotal)),
                                _buildPdfTotalRow(context.l10n.discount, currencyFormatter.format(invoice.discountTotal)),
                                _buildPdfTotalRow(context.l10n.vat, currencyFormatter.format(invoice.taxTotal)),
                                const Divider(height: 12, color: AppColors.border),
                                _buildPdfTotalRow('${context.l10n.total} (${invoice.currencyCode})', currencyFormatter.format(invoice.total), isBold: true),
                              ],
                            ),
                          ],
                        ),
                      ] else ...[
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 5,
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF8FAFC),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: AppColors.borderSubtle),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(context.l10n.notesAndBankDetails, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5, color: AppColors.textPrimary)),
                                    const SizedBox(height: 4),
                                    Text(
                                      invoice.notes ?? context.l10n.invoiceDefaultNotes,
                                      style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 24),
                            Expanded(
                              flex: 4,
                              child: Column(
                                children: [
                                  _buildPdfTotalRow(context.l10n.subtotal, currencyFormatter.format(invoice.subtotal)),
                                  _buildPdfTotalRow(context.l10n.discount, currencyFormatter.format(invoice.discountTotal)),
                                  _buildPdfTotalRow(context.l10n.vat, currencyFormatter.format(invoice.taxTotal)),
                                  const Divider(height: 12, color: AppColors.border),
                                  _buildPdfTotalRow('${context.l10n.total} (${invoice.currencyCode})', currencyFormatter.format(invoice.total), isBold: true),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Close Action
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.border),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    minimumSize: const Size(0, 40),
                  ),
                  child: Text(context.l10n.closePreview, style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPdfTotalRow(String label, String value, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: isBold ? 13 : 12,
                fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
                color: isBold ? AppColors.textPrimary : AppColors.textMuted,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: isBold ? 14 : 12.5,
              fontWeight: isBold ? FontWeight.w900 : FontWeight.w600,
              color: isBold ? const Color(0xFF2563EB) : AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
