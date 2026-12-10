import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support/widgets/support_work_theme.dart';
import 'review_ops_style.dart';

class ReviewQueueEmptyState extends StatelessWidget {
  const ReviewQueueEmptyState({
    required this.onClearFilters,
    this.hasFilters = false,
    super.key,
  });

  final VoidCallback onClearFilters;
  final bool hasFilters;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xl2),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: SupportWorkColors.cyanSoft,
              shape: BoxShape.circle,
              border: Border.all(color: SupportWorkColors.cyanBorder),
            ),
            child: const Stack(
              alignment: Alignment.center,
              children: [
                Icon(
                  Icons.local_shipping_outlined,
                  size: 28,
                  color: SupportWorkColors.cyan,
                ),
                Positioned(
                  right: 12,
                  bottom: 12,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: SupportWorkColors.panel,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.check_circle_rounded,
                      size: 16,
                      color: SupportWorkColors.success,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Không có đánh giá phù hợp',
            textAlign: TextAlign.center,
            style: SupportWorkText.sans(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: SupportWorkColors.text,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            hasFilters
                ? 'Không tìm thấy khiếu nại nào khớp với bộ lọc hiện tại.'
                : 'Tất cả đánh giá xấu trong nhóm này đã được xử lý gọn gàng.',
            textAlign: TextAlign.center,
            style: SupportWorkText.sans(
              fontSize: 13,
              color: SupportWorkColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          OutlinedButton.icon(
            onPressed: onClearFilters,
            style: OutlinedButton.styleFrom(
              foregroundColor: SupportWorkColors.cyan,
              side: const BorderSide(color: SupportWorkColors.cyanBorder),
              backgroundColor: SupportWorkColors.cyanSoft,
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            ),
            icon: const Icon(Icons.filter_alt_off_rounded, size: 16),
            label: const Text('Xóa bộ lọc'),
          ),
        ],
      ),
    ),
  );
}

class ReviewDetailEmptyState extends StatelessWidget {
  const ReviewDetailEmptyState({super.key});

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: SupportWorkColors.bgPage,
    child: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl2),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.xl2),
            decoration: BoxDecoration(
              color: SupportWorkColors.panel,
              borderRadius: SupportWorkRadius.modalBorder,
              border: Border.all(color: SupportWorkColors.border),
              boxShadow: SupportWorkColors.cardShadow,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: SupportWorkColors.cyanSoft,
                      borderRadius: SupportWorkRadius.modalBorder,
                      border: Border.all(color: SupportWorkColors.cyanBorder),
                    ),
                    child: const Icon(
                      Icons.headset_mic_outlined,
                      size: 28,
                      color: SupportWorkColors.cyan,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Chọn một hồ sơ đánh giá xấu để xử lý',
                  textAlign: TextAlign.center,
                  style: SupportWorkText.sans(
                    fontSize: 16.5,
                    color: SupportWorkColors.text,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Ưu tiên kiểm tra các đơn 1★ và cảnh báo SLA quá 20 phút ở cột danh sách bên trái.',
                  textAlign: TextAlign.center,
                  style: SupportWorkText.sans(
                    fontSize: 13,
                    color: SupportWorkColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: SupportWorkColors.bgPage,
                    borderRadius: SupportWorkRadius.controlBorder,
                    border: Border.all(color: SupportWorkColors.border),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _SopStep(
                        step: '1',
                        title: 'Đối chiếu chuyến giao & bằng chứng',
                        subtitle:
                            'Kiểm tra tuyến đường, thời gian giao thực tế vs dự kiến và ảnh xác nhận.',
                      ),
                      SizedBox(height: AppSpacing.md),
                      _SopStep(
                        step: '2',
                        title: 'Liên hệ khách hàng & tài xế',
                        subtitle:
                            'Gọi xác minh nhanh hoặc mở trao đổi riêng để lấy giải trình hai chiều.',
                      ),
                      SizedBox(height: AppSpacing.md),
                      _SopStep(
                        step: '3',
                        title: 'Kết luận & đóng khiếu nại',
                        subtitle:
                            'Ghi nhận điểm vi phạm (chờ xác minh), bồi hoàn/voucher nếu có và lưu kết luận.',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: const [
                    _ShortcutHint(keys: 'Esc', label: 'Đóng hồ sơ'),
                    _ShortcutHint(keys: 'R', label: 'Làm mới danh sách'),
                    _ShortcutHint(keys: 'Copy', label: 'Nhấn mã vận đơn'),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _SopStep extends StatelessWidget {
  const _SopStep({
    required this.step,
    required this.title,
    required this.subtitle,
  });

  final String step;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        width: 22,
        height: 22,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: SupportWorkColors.cyan,
          borderRadius: SupportWorkRadius.pillBorder,
        ),
        child: Text(
          step,
          style: SupportWorkText.sans(
            fontSize: 11.5,
            color: SupportWorkColors.textOnCyan,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      const SizedBox(width: AppSpacing.sm),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: SupportWorkText.sans(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: SupportWorkColors.text,
              ),
            ),
            Text(
              subtitle,
              style: SupportWorkText.sans(
                color: SupportWorkColors.textSecondary,
                fontSize: 12.5,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class _ShortcutHint extends StatelessWidget {
  const _ShortcutHint({required this.keys, required this.label});

  final String keys;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: SupportWorkColors.panelElevated,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: SupportWorkColors.border),
        ),
        child: Text(keys, style: reviewMonoStyle(fontSize: 11)),
      ),
      const SizedBox(width: 4),
      Text(
        label,
        style: SupportWorkText.sans(
          fontSize: 11.5,
          color: SupportWorkColors.textMuted,
        ),
      ),
    ],
  );
}
