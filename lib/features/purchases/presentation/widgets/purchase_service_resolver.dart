import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as legacy_provider;
import '../../../../core/api/dio_client.dart';
import '../../../../core/services/loading_service.dart';
import '../../../../core/services/token_service.dart';
import '../../../../features/auth/presentation/providers/auth_provider.dart';
import '../../data/services/bill_service.dart';
import '../../data/services/payment_service.dart';
import '../../data/services/purchase_lookup_service.dart';
import '../../data/services/vendor_service.dart';

class PurchaseServicesBundle {
  final VendorService vendors;
  final BillService bills;
  final PaymentService payments;
  final PurchaseLookupService lookups;

  const PurchaseServicesBundle({
    required this.vendors,
    required this.bills,
    required this.payments,
    required this.lookups,
  });
}

/// Resolves [DioClient] safely from Riverpod or legacy Provider without crashing
/// in isolated tests, and builds the Purchases API services bundle.
PurchaseServicesBundle resolvePurchaseServices(
  BuildContext context,
  WidgetRef ref, {
  VendorService? vendorOverride,
  BillService? billOverride,
  PaymentService? paymentOverride,
  PurchaseLookupService? lookupOverride,
}) {
  DioClient? resolvedDio;
  try {
    resolvedDio = ref.read(dioClientProvider);
  } catch (_) {
    try {
      resolvedDio =
          legacy_provider.Provider.of<DioClient>(context, listen: false);
    } catch (_) {
      resolvedDio = null;
    }
  }

  final fallbackDio = resolvedDio ??
      DioClient(
        tokenService: TokenService(),
        loadingService: LoadingService(),
      );

  return PurchaseServicesBundle(
    vendors: vendorOverride ?? VendorService(dioClient: fallbackDio),
    bills: billOverride ?? BillService(dioClient: fallbackDio),
    payments: paymentOverride ?? PaymentService(dioClient: fallbackDio),
    lookups: lookupOverride ?? PurchaseLookupService(dioClient: fallbackDio),
  );
}
