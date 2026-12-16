import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/services/file_download_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/presentation/providers/auth_provider.dart';
import '../data/services/report_service.dart';

class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  IconData _iconFor(String code) {
    switch (code) {
      case 'pnl':
        return Icons.trending_up;
      case 'balance-sheet':
        return Icons.balance_outlined;
      case 'trial-balance':
        return Icons.account_tree_outlined;
      case 'general-ledger':
        return Icons.menu_book_outlined;
      case 'vat-return':
        return Icons.receipt_long_outlined;
      case 'ar-ageing':
        return Icons.calendar_month_outlined;
      case 'ap-ageing':
        return Icons.payments_outlined;
      case 'stock-valuation':
        return Icons.inventory_2_outlined;
      case 'stock-movement':
        return Icons.swap_vert_circle_outlined;
      case 'pipeline-forecast':
        return Icons.auto_graph_outlined;
      case 'expense-analysis':
        return Icons.pie_chart_outline;
      default:
        return Icons.analytics_outlined;
    }
  }

  Future<void> _exportBoardPack(BuildContext context, WidgetRef ref) async {
    try {
      final dioClient = ref.read(dioClientProvider);
      final exported = await ReportService(dioClient: dioClient).exportReportBytes(
        reportCode: 'pnl',
        format: 'pdf',
      );
      if (!context.mounted) return;
      await FileDownloadService.saveAndShowSnackBar(
        context,
        bytes: exported.bytes,
        fileName: exported.fileName,
        mimeType: 'application/pdf',
        messagePrefix: context.l10n.boardPackSuccess,
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: AppColors.overdue,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reports = ReportService.availableReports;
    final isMobile = MediaQuery.of(context).size.width < 768;

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 16 : 28,
        vertical: isMobile ? 16 : 24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              InkWell(
                onTap: () => GoRouter.maybeOf(context)?.go('/dashboard'),
                child: Text(
                  context.l10n.home,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
              const Text(
                '  /  ',
                style: TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
              Text(
                context.l10n.reports,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          LayoutBuilder(
            builder: (context, constraints) {
              final isNarrow = constraints.maxWidth < 560;
              final titleBlock = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.l10n.reportsTitle,
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    context.l10n.reportsSubtitle,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              );
              final exportBtn = OutlinedButton.icon(
                onPressed: () => _exportBoardPack(context, ref),
                icon: const Icon(
                  Icons.picture_as_pdf_outlined,
                  size: 16,
                  color: Color(0xFF2563EB),
                ),
                label: Text(context.l10n.exportBoardPackPdf),
              );
              if (isNarrow) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    titleBlock,
                    const SizedBox(height: 12),
                    exportBtn,
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: titleBlock),
                  const SizedBox(width: 12),
                  exportBtn,
                ],
              );
            },
          ),
          const SizedBox(height: 18),
          LayoutBuilder(
            builder: (_, constraints) {
              final cols = constraints.maxWidth >= 950
                  ? 3
                  : (constraints.maxWidth >= 600 ? 2 : 1);
              if (cols == 1) {
                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: reports.length,
                  itemBuilder: (_, idx) {
                    final r = reports[idx];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: AppColors.primarySurface,
                          child: Icon(_iconFor(r.code), color: AppColors.primary),
                        ),
                        title: Text(
                          r.title,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(r.description, maxLines: 2),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () =>
                            GoRouter.maybeOf(context)?.push('/reports/${r.code}'),
                      ),
                    );
                  },
                );
              }
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: cols,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: 1.55,
                ),
                itemCount: reports.length,
                itemBuilder: (_, idx) {
                  final r = reports[idx];
                  return Card(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () =>
                          GoRouter.maybeOf(context)?.push('/reports/${r.code}'),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  _iconFor(r.code),
                                  color: AppColors.primary,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    r.category,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textMuted,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              r.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Expanded(
                              child: Text(
                                r.description,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}
