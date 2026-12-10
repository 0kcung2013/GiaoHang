import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support_reviews/twin/review_hud_theme.dart';

class AdminTransactionTable extends StatelessWidget {
  const AdminTransactionTable({
    required this.columns,
    required this.rowCount,
    required this.buildRow,
    required this.pagination,
    super.key,
  });

  final List<(String, int)> columns;
  final int rowCount;
  final Widget Function(int index, bool wide) buildRow;
  final Widget pagination;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: Material(
      color: const Color(0xEB071428),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: const BorderSide(color: ReviewHudColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide =
              constraints.maxWidth >=
              MediaQuery.textScalerOf(context).scale(860);
          const divider = Divider(
            height: 1,
            color: ReviewHudColors.borderSubtle,
          );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (wide)
                Container(
                  color: const Color(0x88040D1E),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  child: Row(
                    children: [
                      for (final (label, flex) in columns)
                        Expanded(
                          flex: flex,
                          child: Text(
                            label.toUpperCase(),
                            style: AppTextStyles.mono.copyWith(
                              fontSize: 10,
                              letterSpacing: 0.6,
                              color: ReviewHudColors.textMuted,
                            ),
                          ),
                        ),
                      const SizedBox(width: 24),
                    ],
                  ),
                ),
              for (var index = 0; index < rowCount; index++) ...[
                divider,
                buildRow(index, wide),
              ],
              divider,
              pagination,
            ],
          );
        },
      ),
    ),
  );
}
