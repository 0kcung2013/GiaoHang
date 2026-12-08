import 'package:flutter/material.dart';

import '../business_format.dart';
import '../business_sections.dart';
import '../data/business_repository.dart';
import 'business_charts.dart';
import 'business_color_tile.dart';
import 'business_frame.dart';

class BusinessRecentOrders extends StatelessWidget {
  const BusinessRecentOrders({
    super.key,
    required this.rows,
    required this.openOrder,
    required this.openOrders,
  });

  final List<BusinessRow>? rows;
  final ValueChanged<String> openOrder;
  final VoidCallback openOrders;

  @override
  Widget build(BuildContext context) => BusinessChartCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          children: [
            const BusinessChartTitle('Hoạt động gần đây'),
            TextButton.icon(
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: openOrders,
              icon: const Icon(Icons.arrow_forward_rounded, size: 17),
              iconAlignment: IconAlignment.end,
              label: const Text('Xem tất cả đơn'),
            ),
          ],
        ),
        if (rows case final items? when items.isNotEmpty) ...[
          const SizedBox(height: 6),
          for (final (index, row) in items.take(3).indexed) ...[
            if (index > 0) const Divider(height: 1, color: BusinessVisual.line),
            _RecentOrderRow(
              row: row,
              open: () => openOrder(row['id'] as String),
            ),
          ],
        ] else
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: BusinessLoadNote(
              message: rows == null
                  ? 'Chưa tải được hoạt động gần đây.'
                  : BusinessText.empty,
            ),
          ),
      ],
    ),
  );
}

class _RecentOrderRow extends StatelessWidget {
  const _RecentOrderRow({required this.row, required this.open});

  final BusinessRow row;
  final VoidCallback open;

  @override
  Widget build(BuildContext context) {
    final colors = switch (row['status']) {
      'delivered' => BusinessTilePalette.green,
      'return_approved' ||
      'returning' ||
      'returned' => BusinessTilePalette.amber,
      'cancelled' => null,
      _ => BusinessTilePalette.violet,
    };
    final status = DecoratedBox(
      decoration: BoxDecoration(
        color: colors?.surface ?? const Color(0xfffff1f4),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        child: Text(
          businessOrderStatus(row['status']),
          style: TextStyle(
            color: colors?.ink ?? const Color(0xff9b364d),
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
    final name = businessValue(row['creator_name']);
    final identity = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          businessOrderTitle(row),
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        if (name != '—')
          Text(name, style: const TextStyle(color: BusinessVisual.muted)),
      ],
    );
    final time = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.schedule_rounded,
          size: 15,
          color: BusinessVisual.muted,
        ),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            businessWhen(row['created_at']),
            style: const TextStyle(color: BusinessVisual.muted, fontSize: 13),
          ),
        ),
      ],
    );
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: open,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
        child: LayoutBuilder(
          builder: (context, box) {
            final wide =
                box.maxWidth >= MediaQuery.textScalerOf(context).scale(565);
            return Row(
              children: [
                if (wide) ...[
                  const CircleAvatar(
                    radius: 19,
                    backgroundColor: BusinessVisual.tint,
                    foregroundColor: BusinessVisual.accent,
                    child: Icon(Icons.inventory_2_outlined, size: 19),
                  ),
                  const SizedBox(width: 12),
                  Expanded(flex: 3, child: identity),
                  Expanded(
                    flex: 2,
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: status,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(flex: 2, child: time),
                ] else
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        identity,
                        const SizedBox(height: 7),
                        Wrap(
                          spacing: 8,
                          runSpacing: 5,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [status, time],
                        ),
                      ],
                    ),
                  ),
                const SizedBox(width: 6),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: BusinessVisual.accent,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
