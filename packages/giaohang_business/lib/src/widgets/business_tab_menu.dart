import 'package:flutter/material.dart';

import '../business_sections.dart';
import 'business_color_tile.dart';
import 'business_room_icon.dart';

class BusinessTabMenu extends StatelessWidget {
  const BusinessTabMenu({super.key, required this.active, required this.open});

  final BusinessSection active;
  final ValueChanged<BusinessSection> open;

  static const _labels = {
    BusinessSection.people: 'Nhân sự',
    BusinessSection.orders: 'Đơn hàng',
    BusinessSection.finance: 'Tài chính',
    BusinessSection.reports: 'Báo cáo & Bảng kê',
  };

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      const gap = 8.0;
      final width = box.maxWidth.clamp(0.0, 790.0).toDouble();
      final largeText = MediaQuery.textScalerOf(context).scale(14) >= 21;
      final columns = width >= 600 && !largeText
          ? 4
          : width >= 260
          ? 2
          : 1;
      final itemWidth = (width - (columns - 1) * gap) / columns;
      return SizedBox(
        width: width,
        child: Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final section in BusinessSection.values)
              SizedBox(width: itemWidth, child: _tab(section, itemWidth)),
          ],
        ),
      );
    },
  );

  Widget _tab(BusinessSection section, double width) {
    final colors = switch (section) {
      BusinessSection.people => BusinessTilePalette.blue,
      BusinessSection.orders => BusinessTilePalette.green,
      BusinessSection.finance => BusinessTilePalette.amber,
      BusinessSection.reports => BusinessTilePalette.violet,
    };
    return BusinessColorTile(
      key: ValueKey('business-tab-${section.segment}'),
      colors: colors,
      selected: active == section,
      open: () => open(section),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 62),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  _labels[section]!,
                  style: TextStyle(
                    color: colors.ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              BusinessRoomIcon(section: section, size: width < 175 ? 42 : 49),
            ],
          ),
        ),
      ),
    );
  }
}
