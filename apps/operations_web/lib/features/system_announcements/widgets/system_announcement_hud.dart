import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support_reviews/twin/review_hud_theme.dart';
import '../models/system_announcement.dart';

/// Mẫu thông báo hệ thống phổ biến giúp CSKH/Admin soạn nhanh.
const systemAnnouncementTemplates =
    <({String label, AnnouncementTarget target, String title, String body})>[
      (
        label: 'Bảo trì hệ thống',
        target: AnnouncementTarget.all,
        title: 'Thông báo bảo trì hệ thống định kỳ',
        body:
            'Hệ thống sẽ tiến hành bảo trì nâng cấp dịch vụ trong 30 phút. Trong thời gian này một số tính năng có thể tạm gián đoạn, mong quý khách và đối tác thông cảm.',
      ),
      (
        label: 'Cao điểm / Thời tiết',
        target: AnnouncementTarget.customer,
        title: 'Cảnh báo thời gian giao hàng giờ cao điểm',
        body:
            'Do lưu lượng đơn tăng cao và điều kiện thời tiết bất lợi, thời gian giao nhận có thể chậm hơn dự kiến 10–20 phút. Cảm ơn quý khách đã thông cảm.',
      ),
      (
        label: 'Cập nhật ứng dụng',
        target: AnnouncementTarget.driver,
        title: 'Cập nhật phiên bản ứng dụng mới nhất',
        body:
            'Vui lòng cập nhật ứng dụng lên phiên bản mới nhất để cải thiện độ ổn định định vị GPS và tốc độ nhận đơn hàng.',
      ),
      (
        label: 'Chính sách dịch vụ',
        target: AnnouncementTarget.customer,
        title: 'Cập nhật hướng dẫn đóng gói và giao nhận',
        body:
            'Quý khách vui lòng kiểm tra kỹ thông tin người nhận, số điện thoại và đóng gói hàng hóa chắc chắn trước khi bàn giao cho tài xế.',
      ),
    ];

Color announcementTargetColor(AnnouncementTarget target, {bool isDark = true}) {
  if (!isDark) {
    return switch (target) {
      AnnouncementTarget.customer => AppColors.info,
      AnnouncementTarget.driver => AppColors.warning,
      AnnouncementTarget.all => AppColors.success,
    };
  }
  return switch (target) {
    AnnouncementTarget.customer => ReviewHudColors.cyan,
    AnnouncementTarget.driver => ReviewHudColors.amber,
    AnnouncementTarget.all => ReviewHudColors.emerald,
  };
}

IconData announcementTargetIcon(AnnouncementTarget target) => switch (target) {
  AnnouncementTarget.customer => Icons.person_outline_rounded,
  AnnouncementTarget.driver => Icons.two_wheeler_rounded,
  AnnouncementTarget.all => Icons.groups_rounded,
};

/// Thanh tiêu đề Command Center HUD cho trang Thông báo hệ thống.
class SystemAnnouncementTopHeader extends StatelessWidget {
  const SystemAnnouncementTopHeader({
    required this.totalCount,
    required this.customerCount,
    required this.driverCount,
    required this.totalRecipients,
    required this.onRefresh,
    super.key,
  });

  final int totalCount;
  final int customerCount;
  final int driverCount;
  final int totalRecipients;
  final VoidCallback? onRefresh;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final compact = constraints.maxWidth < 1080;
      final refreshBtn = Material(
        color: ReviewHudColors.surface,
        borderRadius: BorderRadius.circular(4),
        child: InkWell(
          onTap: onRefresh,
          borderRadius: BorderRadius.circular(4),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: ReviewHudColors.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.refresh_rounded,
                  size: 15,
                  color: ReviewHudColors.cyan,
                ),
                const SizedBox(width: 5),
                Text(
                  'Làm mới',
                  style: AppTextStyles.labelSmall.copyWith(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0,
                    color: ReviewHudColors.text,
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      final banner = ClipPath(
        clipper: const _BroadcastBannerClipper(),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 6),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x3800AEFF), Color(0xEB07162E)],
            ),
            border: Border.all(color: ReviewHudColors.borderStrong),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                header: true,
                child: Text(
                  'TRUNG TÂM THÔNG BÁO HỆ THỐNG',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.labelLarge.copyWith(
                    fontSize: compact ? 12.5 : 14,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    color: Colors.white,
                    shadows: const [
                      Shadow(color: Color(0x8C00E5FF), blurRadius: 14),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 1),
              Text(
                'BROADCAST COMMAND · PHÁT THÔNG BÁO THEO VAI TRÒ',
                textAlign: TextAlign.center,
                style: AppTextStyles.mono.copyWith(
                  fontSize: 9.5,
                  letterSpacing: 0.9,
                  fontWeight: FontWeight.w600,
                  color: ReviewHudColors.cyan,
                ),
              ),
            ],
          ),
        ),
      );

      final kpis = Wrap(
        spacing: 6,
        runSpacing: 4,
        children: [
          _BroadcastKpi(
            label: 'Đã phát',
            value: totalCount,
            tone: ReviewHudColors.cyan,
          ),
          _BroadcastKpi(
            label: 'Khách',
            value: customerCount,
            tone: ReviewHudColors.emerald,
          ),
          _BroadcastKpi(
            label: 'Tài xế nhận',
            value: driverCount,
            tone: ReviewHudColors.amber,
          ),
          _BroadcastKpi(
            label: 'Lượt nhận',
            value: totalRecipients,
            tone: ReviewHudColors.violet,
          ),
        ],
      );

      if (compact) {
        return Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 6,
          children: [refreshBtn, banner, kpis],
        );
      }

      return Row(
        children: [
          Expanded(
            child: Align(alignment: Alignment.centerLeft, child: refreshBtn),
          ),
          const SizedBox(width: 8),
          Flexible(flex: 0, child: banner),
          const SizedBox(width: 8),
          Expanded(
            child: Align(alignment: Alignment.centerRight, child: kpis),
          ),
        ],
      );
    },
  );
}

/// Khung xem trước trực tiếp thông báo sẽ hiện trên ứng dụng người nhận.
class SystemAnnouncementPreviewCard extends StatelessWidget {
  const SystemAnnouncementPreviewCard({
    required this.target,
    required this.title,
    required this.body,
    super.key,
  });

  final AnnouncementTarget? target;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final trimmedTitle = title.trim();
    final trimmedBody = body.trim();
    final tone = target == null
        ? (isDark ? ReviewHudColors.textMuted : AppColors.textMuted)
        : announcementTargetColor(target!, isDark: isDark);

    return Container(
      key: const Key('announcement-live-preview'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? ReviewHudColors.surfaceSubtle : AppColors.bgLight,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: target != null
              ? tone.withValues(alpha: isDark ? 0.45 : 0.35)
              : (isDark ? ReviewHudColors.borderSubtle : AppColors.border),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.notifications_active_outlined, size: 15, color: tone),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'XEM TRƯỚC TRÊN ỨNG DỤNG',
                  style: AppTextStyles.labelSmall.copyWith(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                    color: tone,
                  ),
                ),
              ),
              if (target != null)
                Text(
                  'Hộp thư ${target!.label.toLowerCase()}',
                  style: AppTextStyles.labelSmall.copyWith(
                    fontSize: 10.5,
                    color: isDark
                        ? ReviewHudColors.textMuted
                        : AppColors.textMuted,
                    letterSpacing: 0,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: isDark ? ReviewHudColors.surface : AppColors.bgCard,
              borderRadius: BorderRadius.circular(5),
              border: Border.all(
                color: isDark ? ReviewHudColors.border : AppColors.border,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  trimmedTitle.isEmpty
                      ? 'Tiêu đề thông báo sẽ hiển thị tại đây...'
                      : trimmedTitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelMedium.copyWith(
                    fontWeight: FontWeight.w700,
                    color: trimmedTitle.isEmpty
                        ? (isDark
                              ? ReviewHudColors.textMuted
                              : AppColors.textMuted)
                        : (isDark
                              ? ReviewHudColors.text
                              : AppColors.textPrimary),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  trimmedBody.isEmpty
                      ? 'Nội dung chi tiết gửi đến người dùng sẽ xuất hiện ngay khi bạn nhập.'
                      : trimmedBody,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: trimmedBody.isEmpty
                        ? (isDark
                              ? ReviewHudColors.textMuted
                              : AppColors.textMuted)
                        : (isDark
                              ? ReviewHudColors.textSecondary
                              : AppColors.textSecondary),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BroadcastKpi extends StatelessWidget {
  const _BroadcastKpi({
    required this.label,
    required this.value,
    required this.tone,
  });

  final String label;
  final int value;
  final Color tone;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
    decoration: BoxDecoration(
      color: tone.withValues(alpha: value > 0 ? 0.14 : 0.06),
      borderRadius: BorderRadius.circular(4),
      border: Border.all(color: tone.withValues(alpha: value > 0 ? 0.5 : 0.22)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$value',
          style: AppTextStyles.mono.copyWith(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: tone,
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: AppTextStyles.labelSmall.copyWith(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 0,
            color: ReviewHudColors.textSecondary,
          ),
        ),
      ],
    ),
  );
}

class _BroadcastBannerClipper extends CustomClipper<Path> {
  const _BroadcastBannerClipper();

  @override
  Path getClip(Size size) {
    const cut = 16.0;
    return Path()
      ..moveTo(cut, 0)
      ..lineTo(size.width - cut, 0)
      ..lineTo(size.width, size.height / 2)
      ..lineTo(size.width - cut, size.height)
      ..lineTo(cut, size.height)
      ..lineTo(0, size.height / 2)
      ..close();
  }

  @override
  bool shouldReclip(covariant _BroadcastBannerClipper oldClipper) => false;
}
