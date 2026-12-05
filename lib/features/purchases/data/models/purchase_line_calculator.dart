class LineCalculationResult {
  final double grossAmount;
  final double discountAmount;
  final double netAmount;
  final double taxAmount;
  final double lineTotal;

  const LineCalculationResult({
    required this.grossAmount,
    required this.discountAmount,
    required this.netAmount,
    required this.taxAmount,
    required this.lineTotal,
  });
}

class BillTotalsSummary {
  final double subtotal;
  final double discountTotal;
  final double taxTotal;
  final double total;

  const BillTotalsSummary({
    required this.subtotal,
    required this.discountTotal,
    required this.taxTotal,
    required this.total,
  });
}

/// Exact port of Angular `LineTotalsCalculator` (`line-totals.calculator.ts`).
class PurchaseLineCalculator {
  const PurchaseLineCalculator._();

  static double _round2(double value) => (value * 100).roundToDouble() / 100;

  static LineCalculationResult calculateLine({
    required double quantity,
    required double unitPrice,
    double discountPct = 0.0,
    double taxRatePct = 0.0,
  }) {
    final qty = quantity < 0 ? 0.0 : quantity;
    final price = unitPrice < 0 ? 0.0 : unitPrice;
    final discPct = discountPct.clamp(0.0, 100.0);
    final taxPct = taxRatePct < 0 ? 0.0 : taxRatePct;

    final gross = _round2(qty * price);
    final discount = _round2(gross * (discPct / 100));
    final net = _round2(gross - discount);
    final tax = _round2(net * (taxPct / 100));
    final total = _round2(net + tax);

    return LineCalculationResult(
      grossAmount: gross,
      discountAmount: discount,
      netAmount: net,
      taxAmount: tax,
      lineTotal: total,
    );
  }

  static BillTotalsSummary calculateBillTotals(
    Iterable<({double quantity, double unitPrice, double taxRatePct})> lines,
  ) {
    double subtotal = 0.0;
    double discountTotal = 0.0;
    double taxTotal = 0.0;
    double total = 0.0;

    for (final l in lines) {
      final res = calculateLine(
        quantity: l.quantity,
        unitPrice: l.unitPrice,
        taxRatePct: l.taxRatePct,
      );
      subtotal += res.netAmount;
      discountTotal += res.discountAmount;
      taxTotal += res.taxAmount;
      total += res.lineTotal;
    }

    return BillTotalsSummary(
      subtotal: _round2(subtotal),
      discountTotal: _round2(discountTotal),
      taxTotal: _round2(taxTotal),
      total: _round2(total),
    );
  }
}
