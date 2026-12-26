import 'dart:math' as math;
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/dio_client.dart';
import '../../../../core/api/endpoints.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../models/sales_models.dart';

final salesServiceProvider = Provider<SalesService>((ref) {
  return SalesService(dioClient: ref.read(dioClientProvider));
});

class SalesService {
  final DioClient dioClient;

  SalesService({required this.dioClient});

  /// GET /api/v1/customers
  Future<SalesPage<Customer>> getCustomersPage({
    int page = 0,
    int size = 10,
    String? search,
    bool? isActive,
  }) async {
    final resp = await dioClient.dio.get(
      Endpoints.customers,
      queryParameters: {
        'page': page,
        'size': size,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        'isActive': ?isActive,
      },
    );
    return SalesPage.fromDynamic(
      resp.data,
      Customer.fromJson,
      defaultPageSize: size,
    );
  }

  /// Convenience list wrapper used by dropdown selectors.
  Future<List<Customer>> getCustomers({
    String? query,
    bool? isActive,
    int size = 200,
  }) async {
    final page = await getCustomersPage(
      page: 0,
      size: size,
      search: query,
      isActive: isActive,
    );
    return page.content;
  }

  /// GET /api/v1/customers/{id}
  Future<Customer> getCustomerById(int id) async {
    final resp = await dioClient.dio.get('${Endpoints.customers}/$id');
    return Customer.fromJson(resp.data as Map<String, dynamic>);
  }

  /// POST /api/v1/customers
  Future<Customer> createCustomer(CustomerRequest request) async {
    final resp = await dioClient.dio.post(
      Endpoints.customers,
      data: request.toJson(),
    );
    return Customer.fromJson(resp.data as Map<String, dynamic>);
  }

  /// PUT /api/v1/customers/{id}
  Future<Customer> updateCustomer(int id, CustomerRequest request) async {
    final resp = await dioClient.dio.put(
      '${Endpoints.customers}/$id',
      data: request.toJson(),
    );
    return Customer.fromJson(resp.data as Map<String, dynamic>);
  }

  /// GET /api/v1/customers/{id}/open-invoices
  Future<List<CustomerOpenInvoice>> getOpenInvoices(int customerId) async {
    final resp = await dioClient.dio.get(
      '${Endpoints.customers}/$customerId/open-invoices',
    );
    final raw = resp.data;
    if (raw is List) {
      return raw
          .whereType<Map<String, dynamic>>()
          .map(CustomerOpenInvoice.fromJson)
          .toList();
    }
    return const [];
  }

  /// GET /api/v1/invoices
  Future<SalesPage<Invoice>> getInvoicesPage({
    int page = 0,
    int size = 15,
    String? from,
    String? to,
    String? status,
    String? docType,
    int? customerId,
    String? q,
  }) async {
    final resp = await dioClient.dio.get(
      Endpoints.invoices,
      queryParameters: {
        'page': page,
        'size': size,
        if (from != null && from.isNotEmpty) 'from': from,
        if (to != null && to.isNotEmpty) 'to': to,
        if (status != null &&
            status.isNotEmpty &&
            status != 'All Status' &&
            status != 'All')
          'status': status.toUpperCase(),
        if (docType != null && docType.isNotEmpty) 'docType': docType,
        'customerId': ?customerId,
        if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
      },
    );
    return SalesPage.fromDynamic(
      resp.data,
      Invoice.fromJson,
      defaultPageSize: size,
    );
  }

  /// GET /api/v1/invoices/{id}
  Future<Invoice> getInvoiceById(int id) async {
    final resp = await dioClient.dio.get('${Endpoints.invoices}/$id');
    return Invoice.fromJson(resp.data as Map<String, dynamic>);
  }

  /// POST /api/v1/invoices
  Future<Invoice> createInvoice(InvoiceRequest request) async {
    if (request.lines.isEmpty) {
      throw Exception('Invoice must contain at least one line.');
    }
    final resp = await dioClient.dio.post(
      Endpoints.invoices,
      data: request.toJson(),
    );
    return Invoice.fromJson(resp.data as Map<String, dynamic>);
  }

  /// POST /api/v1/invoices/{id}/send
  Future<Invoice> sendInvoice(int id) async {
    final resp = await dioClient.dio.post(
      '${Endpoints.invoices}/$id/send',
      data: const {},
    );
    return Invoice.fromJson(resp.data as Map<String, dynamic>);
  }

  /// POST /api/v1/invoices/{id}/void
  Future<Invoice> voidInvoice(int id, {String? reason}) async {
    final clean = (reason == null || reason.trim().isEmpty)
        ? 'Voided by user'
        : reason.trim();
    final resp = await dioClient.dio.post(
      '${Endpoints.invoices}/$id/void',
      queryParameters: {'reason': clean},
      data: const {},
    );
    return Invoice.fromJson(resp.data as Map<String, dynamic>);
  }

  /// GET /api/v1/invoices/{id}/pdf
  Future<Uint8List> getInvoicePdfBytes(int id) async {
    final resp = await dioClient.dio.get<List<int>>(
      '${Endpoints.invoices}/$id/pdf',
      options: Options(responseType: ResponseType.bytes),
    );
    return Uint8List.fromList(resp.data ?? const []);
  }

  /// POST /api/v1/invoices/{id}/zatca-submit
  Future<Invoice> submitToZatca(int id) async {
    final resp = await dioClient.dio.post(
      '${Endpoints.invoices}/$id/zatca-submit',
      data: const {},
    );
    return Invoice.fromJson(resp.data as Map<String, dynamic>);
  }

  /// GET /api/v1/invoices/{id}/zatca-xml
  Future<Uint8List> downloadZatcaXmlBytes(int id) async {
    final resp = await dioClient.dio.get<List<int>>(
      '${Endpoints.invoices}/$id/zatca-xml',
      options: Options(responseType: ResponseType.bytes),
    );
    return Uint8List.fromList(resp.data ?? const []);
  }

  /// POST /api/v1/invoices/{id}/refund
  Future<Invoice> refundCreditNote(
    int id, {
    required int bankAccountId,
    required String refundDate,
    required double amount,
    required String paymentMethod,
    String? reference,
    String? notes,
  }) async {
    final resp = await dioClient.dio.post(
      '${Endpoints.invoices}/$id/refund',
      data: {
        'bankAccountId': bankAccountId,
        'refundDate': refundDate,
        'amount': amount,
        'paymentMethod': paymentMethod,
        if (reference != null && reference.trim().isNotEmpty)
          'reference': reference.trim(),
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      },
    );
    return Invoice.fromJson(resp.data as Map<String, dynamic>);
  }

  /// GET /api/v1/expenses/billable
  Future<List<BillableExpenseOption>> getBillableExpenses({
    int? customerId,
  }) async {
    final resp = await dioClient.dio.get(
      Endpoints.billableExpenses,
      queryParameters: {
        'customerId': ?customerId,
      },
    );
    final raw = resp.data;
    if (raw is List) {
      return raw
          .whereType<Map<String, dynamic>>()
          .map(BillableExpenseOption.fromJson)
          .toList();
    }
    return const [];
  }

  /// GET /api/v1/receipts
  Future<SalesPage<CustomerReceipt>> getReceiptsPage({
    int page = 0,
    int size = 15,
    int? customerId,
  }) async {
    final resp = await dioClient.dio.get(
      Endpoints.receipts,
      queryParameters: {
        'page': page,
        'size': size,
        'customerId': ?customerId,
      },
    );
    return SalesPage.fromDynamic(
      resp.data,
      CustomerReceipt.fromJson,
      defaultPageSize: size,
    );
  }

  /// POST /api/v1/receipts
  Future<CustomerReceipt> createReceipt(ReceiptRequest request) async {
    final resp = await dioClient.dio.post(
      Endpoints.receipts,
      data: request.toJson(),
    );
    return CustomerReceipt.fromJson(resp.data as Map<String, dynamic>);
  }

  /// POST /api/v1/receipts/{id}/void
  Future<CustomerReceipt> voidReceipt(int id, {String? reason}) async {
    final clean = (reason == null || reason.trim().isEmpty)
        ? 'Voided by user'
        : reason.trim();
    final resp = await dioClient.dio.post(
      '${Endpoints.receipts}/$id/void',
      data: {'reason': clean},
    );
    return CustomerReceipt.fromJson(resp.data as Map<String, dynamic>);
  }

  /// GET /api/v1/accounts
  Future<List<SalesAccountOption>> getAccounts({
    String? type,
    bool activeOnly = true,
    int size = 200,
  }) async {
    final resp = await dioClient.dio.get(
      Endpoints.accounts,
      queryParameters: {
        'page': 0,
        'size': size,
        if (type != null && type.isNotEmpty) 'type': type,
        if (activeOnly) 'active': true,
      },
    );
    return SalesPage.fromDynamic(
      resp.data,
      SalesAccountOption.fromJson,
      defaultPageSize: size,
    ).content;
  }

  /// GET /api/v1/tax-rates
  Future<List<SalesTaxRateOption>> getTaxRates() async {
    final resp = await dioClient.dio.get(Endpoints.taxRates);
    return SalesPage.fromDynamic(
      resp.data,
      SalesTaxRateOption.fromJson,
      defaultPageSize: 50,
    ).content;
  }

  /// GET /api/v1/warehouses
  Future<List<SalesWarehouseOption>> getWarehouses() async {
    final resp = await dioClient.dio.get(Endpoints.warehouses);
    return SalesPage.fromDynamic(
      resp.data,
      SalesWarehouseOption.fromJson,
      defaultPageSize: 50,
    ).content;
  }

  /// GET /api/v1/items
  Future<List<SalesItem>> getCatalogItems({
    bool activeOnly = true,
    int size = 500,
  }) async {
    final resp = await dioClient.dio.get(
      Endpoints.items,
      queryParameters: {
        'page': 0,
        'size': size,
        if (activeOnly) 'active': true,
      },
    );
    return SalesPage.fromDynamic(
      resp.data,
      SalesItem.fromJson,
      defaultPageSize: size,
    ).content;
  }

  /// GET /api/v1/stock-balances?itemId=...&warehouseId=...
  Future<double> getStockBalance(int itemId, int warehouseId) async {
    try {
      final resp = await dioClient.dio.get(
        Endpoints.stockBalances,
        queryParameters: {'itemId': itemId, 'warehouseId': warehouseId},
      );
      final data = resp.data;
      if (data is Map<String, dynamic>) {
        return (data['qtyOnHand'] as num?)?.toDouble() ??
            (data['quantity'] as num?)?.toDouble() ??
            0.0;
      }
      if (data is List && data.isNotEmpty && data.first is Map) {
        final first = data.first as Map;
        return (first['qtyOnHand'] as num?)?.toDouble() ?? 0.0;
      }
    } catch (_) {}
    return 0.0;
  }

  /// GET /api/v1/bank-accounts
  Future<List<SalesBankAccountOption>> getBankAccounts({
    bool activeOnly = true,
  }) async {
    final resp = await dioClient.dio.get(
      Endpoints.bankAccounts,
      queryParameters: {
        if (activeOnly) 'active': true,
      },
    );
    return SalesPage.fromDynamic(
      resp.data,
      SalesBankAccountOption.fromJson,
      defaultPageSize: 50,
    ).content;
  }

  /// Allocates receipt amount across open invoices sorted oldest due date first.
  List<CustomerOpenInvoice> autoAllocateOldestFirst({
    required List<CustomerOpenInvoice> openInvoices,
    required double amountReceived,
  }) {
    var remaining = amountReceived;
    return openInvoices.map((inv) {
      if (remaining <= 0.001) {
        return inv.copyWith(appliedPayment: 0.0, isSelected: false);
      }
      final raw = math.min(inv.balanceDue, remaining);
      final canPay = (raw * 100).roundToDouble() / 100;
      remaining = ((remaining - canPay) * 100).roundToDouble() / 100;
      return inv.copyWith(
        appliedPayment: canPay,
        isSelected: canPay > 0,
      );
    }).toList();
  }
}
