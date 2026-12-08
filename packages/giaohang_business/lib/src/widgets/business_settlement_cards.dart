import 'package:flutter/material.dart';

import '../business_format.dart';
import '../business_sections.dart';
import '../data/business_repository.dart';
import 'business_charts.dart';

class BusinessSettlementCards extends StatelessWidget {
  const BusinessSettlementCards({
    super.key,
    required this.totals,
    required this.pendingExpanded,
    required this.togglePending,
  });

  final BusinessSettlement totals;
  final bool pendingExpanded;
  final VoidCallback togglePending;

  @override
  Widget build(BuildContext context) => BusinessChartCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const BusinessChartTitle(
          'Đối soát COD',
          note: 'Theo các đơn đã giao trong kỳ',
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: _amount('Đã ghi có', totals.credited, const Color(0xff175442)),
        ),
        const SizedBox(height: 5),
        Semantics(
          expanded: pendingExpanded,
          child: TextButton(
            onPressed: togglePending,
            style: TextButton.styleFrom(
              foregroundColor: BusinessVisual.accent,
              backgroundColor: BusinessVisual.tint,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _amount(
                    BusinessText.pendingCod,
                    totals.pending,
                    BusinessVisual.accent,
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  pendingExpanded ? Icons.expand_less : Icons.expand_more,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  Widget _amount(String label, int amount, Color color) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    spacing: 8,
    children: [
      Text(label),
      Text(
        businessCurrency(amount),
        style: TextStyle(fontWeight: FontWeight.w800, color: color),
      ),
    ],
  );
}
