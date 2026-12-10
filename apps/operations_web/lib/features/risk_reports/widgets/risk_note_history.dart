import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support/widgets/support_work_theme.dart';
import '../models/risk_report.dart';
import '../utils/risk_report_ui.dart';

class RiskNoteHistory extends StatelessWidget {
  const RiskNoteHistory({required this.notes, super.key});

  final List<RiskReportNote> notes;

  @override
  Widget build(BuildContext context) {
    final isDark = isSupportWorkSurface(context);
    if (notes.isEmpty) {
      return Text(
        'Chưa có ghi chú nội bộ.',
        style: AppTextStyles.bodySmall.copyWith(
          color: isDark ? SupportWorkColors.textMuted : AppColors.textMuted,
        ),
      );
    }
    return Column(
      children: notes
          .map(
            (note) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: isDark ? SupportWorkColors.bgPage : AppColors.bgCard,
                  borderRadius: AppRadius.md,
                  border: Border.all(
                    color: isDark ? SupportWorkColors.border : AppColors.border,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      note.body,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: isDark
                            ? SupportWorkColors.text
                            : AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      '${note.authorName ?? 'Nhân viên CSKH'} • '
                      '${RiskReportUi.formatDateTime(note.createdAt)}',
                      style: AppTextStyles.labelSmall.copyWith(
                        color: isDark
                            ? SupportWorkColors.textMuted
                            : AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
          .toList(),
    );
  }
}
