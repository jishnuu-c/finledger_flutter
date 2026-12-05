import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../data/models/crm_models.dart';

class OpportunityCardWidget extends StatefulWidget {
  final Opportunity opportunity;
  final String stageType;
  final VoidCallback onTap;
  final VoidCallback? onMoveStage;

  const OpportunityCardWidget({
    super.key,
    required this.opportunity,
    this.stageType = 'OPEN',
    required this.onTap,
    this.onMoveStage,
  });

  @override
  State<OpportunityCardWidget> createState() => _OpportunityCardWidgetState();
}

class _OpportunityCardWidgetState extends State<OpportunityCardWidget> {
  bool _isHovered = false;

  String _formatShortDate(String raw) {
    if (raw.trim().isEmpty) return '';
    final parsed = DateTime.tryParse(raw.trim());
    if (parsed == null) return raw;
    return DateFormat('dd-MMM', 'en_US').format(parsed);
  }

  @override
  Widget build(BuildContext context) {
    final opp = widget.opportunity;
    final moneyFmt = NumberFormat('#,##0.00', 'en_US');
    final currency = opp.currencyCode.isNotEmpty ? opp.currencyCode : 'AED';
    final formattedValue = '$currency${moneyFmt.format(opp.expectedValue)}';
    final upperType = widget.stageType.toUpperCase();
    final isWon = upperType == 'WON';
    final isLost = upperType == 'LOST';
    final shortDate = _formatShortDate(opp.expectedCloseDate);

    final borderColor = _isHovered
        ? const Color(0xFFCBD5E1)
        : const Color(0xFFE2E8F0);

    final cardContent = MouseRegion(
      cursor: SystemMouseCursors.grab,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: Opacity(
        opacity: isLost ? 0.85 : 1.0,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: borderColor),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: _isHovered ? 0.08 : 0.04),
                blurRadius: _isHovered ? 6 : 2,
                offset: Offset(0, _isHovered ? 2 : 1),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              border: (isWon || isLost)
                  ? Border(
                      left: BorderSide(
                        color: isWon
                            ? const Color(0xFF16A34A)
                            : const Color(0xFFDC2626),
                        width: 4,
                      ),
                    )
                  : null,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        opp.opportunityNo.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ),
                    if (opp.probabilityPct > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(3),
                        ),
                        child: Text(
                          '${opp.probabilityPct}%',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF475569),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  opp.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: _isHovered
                        ? const Color(0xFF2563EB)
                        : const Color(0xFF0F172A),
                    height: 1.3,
                  ),
                ),
                if (opp.customerName.trim().isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(
                        Icons.apartment_rounded,
                        size: 13,
                        color: Color(0xFF64748B),
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          opp.customerName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: Color(0xFF475569),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  formattedValue,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.only(top: 8),
                  decoration: const BoxDecoration(
                    border: Border(
                      top: BorderSide(color: Color(0xFFF1F5F9)),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      if (opp.ownerName.trim().isNotEmpty)
                        Expanded(
                          child: Row(
                            children: [
                              Container(
                                width: 20,
                                height: 20,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF2563EB),
                                  shape: BoxShape.circle,
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  opp.ownerInitial,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  opp.ownerName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        const Spacer(),
                      if (shortDate.isNotEmpty)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.calendar_today_outlined,
                              size: 12,
                              color: Color(0xFF64748B),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              shortDate,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      if (widget.onMoveStage != null) ...[
                        const SizedBox(width: 6),
                        InkWell(
                          onTap: widget.onMoveStage,
                          borderRadius: BorderRadius.circular(4),
                          child: const Padding(
                            padding: EdgeInsets.all(2),
                            child: Icon(
                              Icons.swap_horiz_rounded,
                              size: 16,
                              color: Color(0xFF2563EB),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (opp.lostReason != null &&
                    opp.lostReason!.trim().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.warning_amber_rounded,
                          size: 13,
                          color: Color(0xFFDC2626),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            opp.lostReason!,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: Color(0xFFDC2626),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );

    final isTouch = Theme.of(context).platform == TargetPlatform.android ||
        Theme.of(context).platform == TargetPlatform.iOS ||
        MediaQuery.of(context).size.width < 768;

    final feedbackCard = Material(
      elevation: 6,
      borderRadius: BorderRadius.circular(6),
      child: SizedBox(
        width: 276,
        child: cardContent,
      ),
    );

    final interactiveCard = Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(6),
        child: cardContent,
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: isTouch
          ? LongPressDraggable<Opportunity>(
              data: opp,
              delay: const Duration(milliseconds: 250),
              dragAnchorStrategy: pointerDragAnchorStrategy,
              feedback: feedbackCard,
              childWhenDragging: Opacity(
                opacity: 0.35,
                child: cardContent,
              ),
              child: interactiveCard,
            )
          : Draggable<Opportunity>(
              data: opp,
              dragAnchorStrategy: pointerDragAnchorStrategy,
              feedback: feedbackCard,
              childWhenDragging: Opacity(
                opacity: 0.35,
                child: cardContent,
              ),
              child: interactiveCard,
            ),
    );
  }
}
