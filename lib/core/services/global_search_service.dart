import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../api/dio_client.dart';
import '../api/endpoints.dart';
import '../router/app_routes.dart';
import 'token_service.dart';

enum SearchCategory {
  invoices,
  customers,
  items,
  leads,
}

enum SearchBadgeStyle {
  blue,
  green,
  purple,
  orange,
}

class SearchResultItem {
  final int id;
  final String title;
  final String subtitle;
  final String? badge;
  final SearchBadgeStyle badgeStyle;
  final String route;

  const SearchResultItem({
    required this.id,
    required this.title,
    required this.subtitle,
    this.badge,
    required this.badgeStyle,
    required this.route,
  });
}

class SearchGroup {
  final SearchCategory category;
  final List<SearchResultItem> items;

  const SearchGroup({
    required this.category,
    required this.items,
  });
}

/// Global ERP search across Invoices, Customers, Inventory Items, and CRM Leads,
/// matching `finledger-angular-erp/src/app/core/services/global-search.service.ts`.
class GlobalSearchService {
  final DioClient dioClient;
  final TokenService tokenService;

  const GlobalSearchService({
    required this.dioClient,
    required this.tokenService,
  });

  Future<List<SearchGroup>> search(
    String term, {
    String invoiceFallback = 'Customer Invoice',
    String leadFallback = 'Lead',
    String skuPrefix = 'SKU',
    String onHandLabel = 'On Hand',
  }) async {
    final q = term.trim();
    if (q.length < 2) {
      return const [];
    }

    final baseCurrency = tokenService.currentUser?.company.currency ?? 'AED';
    final futures = <SearchCategory, Future<List<SearchResultItem>>>{};

    // 1. Invoices Search
    if (tokenService.hasPermission('INVOICE_VIEW')) {
      futures[SearchCategory.invoices] = _searchInvoices(
        q,
        baseCurrency: baseCurrency,
        invoiceFallback: invoiceFallback,
      );
    }

    // 2. Customers Search
    if (tokenService.hasPermission('CUSTOMER_VIEW')) {
      futures[SearchCategory.customers] = _searchCustomers(q);
    }

    // 3. Inventory Items Search
    if (tokenService.hasPermission('ITEM_VIEW')) {
      futures[SearchCategory.items] = _searchItems(
        q,
        baseCurrency: baseCurrency,
        skuPrefix: skuPrefix,
        onHandLabel: onHandLabel,
      );
    }

    // 4. CRM Leads Search
    if (tokenService.hasAnyPermission(const ['LEAD_VIEW', 'CRM_VIEW_ALL'])) {
      futures[SearchCategory.leads] = _searchLeads(
        q,
        leadFallback: leadFallback,
      );
    }

    if (futures.isEmpty) {
      return const [];
    }

    final entries = futures.entries.toList(growable: false);
    final results = await Future.wait(entries.map((e) => e.value));

    final groups = <SearchGroup>[];
    for (int i = 0; i < entries.length; i++) {
      final items = results[i];
      if (items.isNotEmpty) {
        groups.add(SearchGroup(category: entries[i].key, items: items));
      }
    }
    return groups;
  }

  Future<List<SearchResultItem>> _searchInvoices(
    String q, {
    required String baseCurrency,
    required String invoiceFallback,
  }) async {
    try {
      final response = await dioClient.dio.get<dynamic>(
        Endpoints.invoices,
        queryParameters: {'q': q, 'size': 4},
        options: Options(extra: {'silent': true}),
      );
      final list = _extractContentList(response.data);
      return list.map((raw) {
        final inv = raw as Map<String, dynamic>;
        final customerName = inv['customerName']?.toString();
        final currency = inv['currencyCode']?.toString();
        final total = inv['total'] ?? 0;
        return SearchResultItem(
          id: (inv['id'] as num?)?.toInt() ?? 0,
          title: inv['invoiceNo']?.toString() ?? '',
          subtitle: (customerName != null && customerName.isNotEmpty)
              ? customerName
              : invoiceFallback,
          badge: '$total ${currency != null && currency.isNotEmpty ? currency : baseCurrency}',
          badgeStyle: SearchBadgeStyle.blue,
          route: AppRoutes.salesInvoices,
        );
      }).toList();
    } catch (_) {
      return const [];
    }
  }

  Future<List<SearchResultItem>> _searchCustomers(String q) async {
    try {
      final response = await dioClient.dio.get<dynamic>(
        Endpoints.customers,
        queryParameters: {'search': q, 'size': 4},
        options: Options(extra: {'silent': true}),
      );
      final list = _extractContentList(response.data);
      return list.map((raw) {
        final c = raw as Map<String, dynamic>;
        final code = c['code']?.toString() ?? '';
        final phone = c['phone']?.toString() ?? '';
        final currency = c['currencyCode']?.toString() ?? '';
        final subtitle = phone.isNotEmpty ? '$code • $phone' : code;
        return SearchResultItem(
          id: (c['id'] as num?)?.toInt() ?? 0,
          title: c['name']?.toString() ?? '',
          subtitle: subtitle,
          badge: currency.isNotEmpty ? currency : null,
          badgeStyle: SearchBadgeStyle.green,
          route: AppRoutes.salesCustomers,
        );
      }).toList();
    } catch (_) {
      return const [];
    }
  }

  Future<List<SearchResultItem>> _searchItems(
    String q, {
    required String baseCurrency,
    required String skuPrefix,
    required String onHandLabel,
  }) async {
    try {
      final response = await dioClient.dio.get<dynamic>(
        Endpoints.items,
        queryParameters: {'search': q, 'size': 4},
        options: Options(extra: {'silent': true}),
      );
      final list = _extractContentList(response.data);
      return list.map((raw) {
        final item = raw as Map<String, dynamic>;
        final sku = item['sku']?.toString() ?? '';
        final onHand = item['totalOnHand'] ?? 0;
        final unit = item['unit']?.toString() ?? 'PCS';
        final price = item['salesPrice'] ?? 0;
        return SearchResultItem(
          id: (item['id'] as num?)?.toInt() ?? 0,
          title: item['name']?.toString() ?? '',
          subtitle: '$skuPrefix: $sku • $onHandLabel: $onHand $unit',
          badge: '$price $baseCurrency',
          badgeStyle: SearchBadgeStyle.purple,
          route: AppRoutes.inventoryItems,
        );
      }).toList();
    } catch (_) {
      return const [];
    }
  }

  Future<List<SearchResultItem>> _searchLeads(
    String q, {
    required String leadFallback,
  }) async {
    try {
      final response = await dioClient.dio.get<dynamic>(
        Endpoints.leads,
        queryParameters: {'q': q, 'size': 4},
        options: Options(extra: {'silent': true}),
      );
      final list = _extractContentList(response.data);
      return list.map((raw) {
        final lead = raw as Map<String, dynamic>;
        final companyName = lead['companyName']?.toString() ?? '';
        final email = lead['email']?.toString() ?? '';
        final subtitle = companyName.isNotEmpty
            ? companyName
            : (email.isNotEmpty ? email : leadFallback);
        final status = lead['status']?.toString() ?? 'NEW';
        return SearchResultItem(
          id: (lead['id'] as num?)?.toInt() ?? 0,
          title: lead['contactName']?.toString() ?? '',
          subtitle: subtitle,
          badge: status.isNotEmpty ? status : 'NEW',
          badgeStyle: SearchBadgeStyle.orange,
          route: AppRoutes.crmLeads,
        );
      }).toList();
    } catch (_) {
      return const [];
    }
  }

  List<dynamic> _extractContentList(dynamic data) {
    if (data is Map<String, dynamic>) {
      final content = data['content'];
      if (content is List) return content;
    } else if (data is List) {
      return data;
    }
    return const [];
  }
}

final globalSearchServiceProvider = Provider<GlobalSearchService?>((ref) {
  try {
    final dioClient = ref.watch(dioClientProvider);
    final tokenService = ref.watch(tokenServiceProvider);
    return GlobalSearchService(dioClient: dioClient, tokenService: tokenService);
  } catch (_) {
    return null;
  }
});
