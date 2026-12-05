import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart' as legacy_provider;
import '../../core/api/dio_client.dart';
import '../../core/localization/locale_provider.dart';
import '../../core/services/global_search_service.dart';
import '../../core/services/token_service.dart';
import '../../core/theme/app_colors.dart';

/// Localized labels & styling helper for [SearchGroup] and [SearchResultItem].
class GlobalSearchPresentation {
  const GlobalSearchPresentation._();

  static String categoryLabel(BuildContext context, SearchCategory category) {
    final l = context.l10n;
    switch (category) {
      case SearchCategory.invoices:
        return l.invoices;
      case SearchCategory.customers:
        return l.customers;
      case SearchCategory.items:
        return l.itemsAndStock;
      case SearchCategory.leads:
        return l.leads;
    }
  }

  static IconData categoryIcon(SearchCategory category) {
    switch (category) {
      case SearchCategory.invoices:
        return Icons.receipt_long_rounded;
      case SearchCategory.customers:
        return Icons.people_outline_rounded;
      case SearchCategory.items:
        return Icons.inventory_2_outlined;
      case SearchCategory.leads:
        return Icons.track_changes_rounded;
    }
  }

  static Color badgeBg(SearchBadgeStyle style) {
    switch (style) {
      case SearchBadgeStyle.blue:
        return AppColors.sentBg;
      case SearchBadgeStyle.green:
        return AppColors.paidBg;
      case SearchBadgeStyle.purple:
        return const Color(0xFFF3E8FF);
      case SearchBadgeStyle.orange:
        return AppColors.partialBg;
    }
  }

  static Color badgeFg(SearchBadgeStyle style) {
    switch (style) {
      case SearchBadgeStyle.blue:
        return AppColors.sent;
      case SearchBadgeStyle.green:
        return AppColors.paid;
      case SearchBadgeStyle.purple:
        return const Color(0xFF7E22CE);
      case SearchBadgeStyle.orange:
        return AppColors.partial;
    }
  }

  static GlobalSearchService? resolveSearchService(
    BuildContext context,
    WidgetRef ref,
  ) {
    final fromRiverpod = ref.read(globalSearchServiceProvider);
    if (fromRiverpod != null) return fromRiverpod;

    try {
      final dio = legacy_provider.Provider.of<DioClient>(context, listen: false);
      final token =
          legacy_provider.Provider.of<TokenService>(context, listen: false);
      return GlobalSearchService(dioClient: dio, tokenService: token);
    } catch (_) {
      return null;
    }
  }
}

/// Mobile-first Material 3 Global Search modal bottom sheet.
class GlobalSearchSheet extends ConsumerStatefulWidget {
  final GlobalSearchService? searchServiceOverride;

  const GlobalSearchSheet({super.key, this.searchServiceOverride});

  static Future<void> show(
    BuildContext context, {
    GlobalSearchService? searchServiceOverride,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.cardBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => GlobalSearchSheet(
        searchServiceOverride: searchServiceOverride,
      ),
    );
  }

  @override
  ConsumerState<GlobalSearchSheet> createState() => _GlobalSearchSheetState();
}

class _GlobalSearchSheetState extends ConsumerState<GlobalSearchSheet> {
  final TextEditingController _controller = TextEditingController();
  Timer? _debounce;
  bool _isLoading = false;
  List<SearchGroup> _groups = const [];
  String _lastQuery = '';

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    final trimmed = value.trim();
    setState(() => _lastQuery = value);

    if (trimmed.length < 2) {
      setState(() {
        _isLoading = false;
        _groups = const [];
      });
      return;
    }

    _debounce = Timer(const Duration(milliseconds: 300), () {
      _executeSearch(trimmed);
    });
  }

  Future<void> _executeSearch(String query) async {
    final service = widget.searchServiceOverride ??
        GlobalSearchPresentation.resolveSearchService(context, ref);
    if (service == null) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _groups = const [];
        });
      }
      return;
    }

    setState(() => _isLoading = true);

    final l = context.l10n;
    final results = await service.search(
      query,
      invoiceFallback: l.customerInvoice,
      leadFallback: l.leadLabel,
      skuPrefix: l.skuPrefix,
      onHandLabel: l.onHandLabel,
    );

    if (!mounted || _controller.text.trim() != query) return;
    setState(() {
      _groups = results;
      _isLoading = false;
    });
  }

  void _clearSearch() {
    _debounce?.cancel();
    _controller.clear();
    setState(() {
      _lastQuery = '';
      _groups = const [];
      _isLoading = false;
    });
  }

  void _onSelectResult(SearchResultItem item) {
    Navigator.of(context).pop();
    context.go(item.route);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final viewInsets = MediaQuery.of(context).viewInsets.bottom;
    final screenHeight = MediaQuery.of(context).size.height;

    return Padding(
      padding: EdgeInsets.only(bottom: viewInsets),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: screenHeight * 0.85,
          minHeight: 320,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag Handle
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 12),

            // Search Input Header
            Padding(
              padding: const EdgeInsetsDirectional.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      autofocus: true,
                      textInputAction: TextInputAction.search,
                      onChanged: _onQueryChanged,
                      style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
                      decoration: InputDecoration(
                        hintText: l.globalSearchPlaceholder,
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          color: AppColors.primary,
                          size: 20,
                        ),
                        suffixIcon: _isLoading
                            ? const Padding(
                                padding: EdgeInsets.all(12),
                                child: SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                ),
                              )
                            : (_lastQuery.isNotEmpty
                                ? IconButton(
                                    onPressed: _clearSearch,
                                    tooltip: l.clearSearchTooltip,
                                    icon: const Icon(
                                      Icons.close_rounded,
                                      size: 18,
                                      color: AppColors.textMuted,
                                    ),
                                  )
                                : null),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(l.cancel),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            const Divider(height: 1),

            // Search Results / Empty States
            Flexible(
              child: _buildBody(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    final l = context.l10n;
    final trimmed = _lastQuery.trim();

    if (trimmed.length < 2) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.manage_search_rounded, size: 42, color: AppColors.textMuted),
              const SizedBox(height: 10),
              Text(
                l.searchMinCharsHint,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      );
    }

    if (!_isLoading && _groups.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.search_off_rounded, size: 40, color: AppColors.textMuted),
              const SizedBox(height: 10),
              Text(
                l.searchNoResultsFor(trimmed),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 20),
      itemCount: _groups.length,
      itemBuilder: (context, groupIndex) {
        final group = _groups[groupIndex];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (groupIndex > 0) const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsetsDirectional.only(bottom: 6),
              child: Row(
                children: [
                  Icon(
                    GlobalSearchPresentation.categoryIcon(group.category),
                    size: 16,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    GlobalSearchPresentation.categoryLabel(context, group.category),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary,
                      letterSpacing: 0.3,
                    ),
                  ),
                ],
              ),
            ),
            ...group.items.map(
              (item) => Card(
                margin: const EdgeInsets.only(bottom: 6),
                child: ListTile(
                  dense: true,
                  contentPadding: const EdgeInsetsDirectional.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  onTap: () => _onSelectResult(item),
                  title: Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    item.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  trailing: item.badge != null
                      ? Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: GlobalSearchPresentation.badgeBg(item.badgeStyle),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            item.badge!,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: GlobalSearchPresentation.badgeFg(item.badgeStyle),
                            ),
                          ),
                        )
                      : null,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
