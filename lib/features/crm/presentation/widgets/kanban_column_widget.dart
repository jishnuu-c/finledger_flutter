import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/localization/locale_provider.dart';
import '../../data/models/crm_models.dart';
import 'opportunity_card_widget.dart';

class KanbanColumnWidget extends StatelessWidget {
  final String stageName;
  final String stageType;
  final int? probabilityPct;
  final List<Opportunity> opportunities;
  final double totalValue;
  final Function(Opportunity opp, String targetStage) onDropOpportunity;
  final Function(Opportunity opp) onOpportunityClick;
  final Function(Opportunity opp)? onMoveStage;

  const KanbanColumnWidget({
    super.key,
    required this.stageName,
    this.stageType = 'OPEN',
    this.probabilityPct,
    required this.opportunities,
    required this.totalValue,
    required this.onDropOpportunity,
    required this.onOpportunityClick,
    this.onMoveStage,
  });

  Color get _headerBottomBorderColor {
    switch (stageType.toUpperCase()) {
      case 'WON':
        return const Color(0xFF16A34A);
      case 'LOST':
        return const Color(0xFFDC2626);
      default:
        return const Color(0xFFCBD5E1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final currencyFormatter = NumberFormat('#,##0', 'en_US');
    final formattedTotal = 'AED${currencyFormatter.format(totalValue)}';
    final count = opportunities.length;
    final countText =
        '$count ${count == 1 ? l10n.dealSingularLabel : l10n.dealsPluralLabel}';

    return Container(
      width: 300,
      margin: const EdgeInsetsDirectional.only(end: 16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 2,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(7),
                topRight: Radius.circular(7),
              ),
              border: Border(
                bottom: BorderSide(
                  color: _headerBottomBorderColor,
                  width: 2,
                ),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        stageName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                    ),
                    if (probabilityPct != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFF6FF),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          '$probabilityPct%',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF2563EB),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      countText,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    Text(
                      formattedTotal,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF334155),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: DragTarget<Opportunity>(
              onWillAcceptWithDetails: (details) =>
                  details.data.stage != stageName,
              onAcceptWithDetails: (details) =>
                  onDropOpportunity(details.data, stageName),
              builder: (context, candidateData, rejectedData) {
                final isCandidate = candidateData.isNotEmpty;

                return AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isCandidate
                        ? const Color(0xFF2563EB).withValues(alpha: 0.05)
                        : Colors.transparent,
                    borderRadius: const BorderRadius.only(
                      bottomLeft: Radius.circular(8),
                      bottomRight: Radius.circular(8),
                    ),
                    border: isCandidate
                        ? Border.all(
                            color: const Color(0xFF2563EB),
                            width: 1.5,
                          )
                        : null,
                  ),
                  child: opportunities.isEmpty
                      ? Align(
                          alignment: Alignment.topCenter,
                          child: _DashedEmptyHint(
                            label: l10n.dragDealsHereLabel,
                            highlighted: isCandidate,
                          ),
                        )
                      : ListView.builder(
                          itemCount: opportunities.length,
                          itemBuilder: (context, index) {
                            final opp = opportunities[index];
                            return OpportunityCardWidget(
                              opportunity: opp,
                              stageType: stageType,
                              onTap: () => onOpportunityClick(opp),
                              onMoveStage: onMoveStage == null
                                  ? null
                                  : () => onMoveStage!(opp),
                            );
                          },
                        ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _DashedEmptyHint extends StatelessWidget {
  final String label;
  final bool highlighted;

  const _DashedEmptyHint({
    required this.label,
    required this.highlighted,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashedRectPainter(
        color: highlighted ? const Color(0xFF2563EB) : const Color(0xFFE2E8F0),
        strokeWidth: 1.5,
        radius: 6,
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 16),
        alignment: Alignment.center,
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            color:
                highlighted ? const Color(0xFF2563EB) : const Color(0xFF94A3B8),
          ),
        ),
      ),
    );
  }
}

class _DashedRectPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final double radius;

  const _DashedRectPainter({
    required this.color,
    required this.strokeWidth,
    required this.radius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);

    const dashWidth = 6.0;
    const dashSpace = 4.0;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = distance + dashWidth;
        canvas.drawPath(
          metric.extractPath(
            distance,
            next > metric.length ? metric.length : next,
          ),
          paint,
        );
        distance = next + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRectPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.radius != radius;
  }
}
