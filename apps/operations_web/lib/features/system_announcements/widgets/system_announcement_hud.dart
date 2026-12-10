import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support/widgets/support_work_theme.dart';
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

Color announcementTargetColor(AnnouncementTarget target, {bool isDark = false}) =>
    switch (target) {
      AnnouncementTarget.customer => SupportWorkColors.cyan,
      AnnouncementTarget.driver => SupportWorkColors.warning,
      AnnouncementTarget.all => SupportWorkColors.success,
    };

({Color fg, Color bg, Color border}) announcementTargetPalette(
  AnnouncementTarget target,
) => switch (target) {
  AnnouncementTarget.customer => (
    fg: SupportWorkColors.cyan,
    bg: SupportWorkColors.cyanSoft,
    border: SupportWorkColors.cyanBorder,
  ),
  AnnouncementTarget.driver => (
    fg: SupportWorkColors.warning,
    bg: SupportWorkColors.warningSoft,
    border: SupportWorkColors.warningBorder,
  ),
  AnnouncementTarget.all => (
    fg: SupportWorkColors.success,
    bg: SupportWorkColors.successSoft,
    border: SupportWorkColors.successBorder,
  ),
};

IconData announcementTargetIcon(AnnouncementTarget target) => switch (target) {
  AnnouncementTarget.customer => Icons.person_outline_rounded,
  AnnouncementTarget.driver => Icons.two_wheeler_rounded,
  AnnouncementTarget.all => Icons.groups_rounded,
};

/// Thanh tiêu đề sáng phẳng cho trang Thông báo hệ thống.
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
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    decoration: const BoxDecoration(
      color: SupportWorkColors.panel,
      border: Border(bottom: BorderSide(color: SupportWorkColors.border)),
    ),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 960;
        final heading = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SupportWorkIconBadge(
              icon: Icons.campaign_outlined,
              size: 36,
              iconSize: 18,
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      'TRUNG TÂM THÔNG BÁO HỆ THỐNG',
                      style: SupportWorkText.sans(
                        fontSize: compact ? 13.5 : 15,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.2,
                        color: SupportWorkColors.text,
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Phát thông báo theo vai trò',
                    style: SupportWorkText.sans(
                      fontSize: 12,
                      color: SupportWorkColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );

        final refreshBtn = OutlinedButton.icon(
          onPressed: onRefresh,
          icon: const Icon(
            Icons.refresh_rounded,
            size: 16,
            color: SupportWorkColors.cyan,
          ),
          label: const Text('Làm mới'),
        );

        final kpis = Wrap(
          spacing: 6,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _BroadcastKpi(
              label: 'Đã phát',
              value: totalCount,
              foreground: SupportWorkColors.cyan,
              background: SupportWorkColors.cyanSoft,
              border: SupportWorkColors.cyanBorder,
            ),
            _BroadcastKpi(
              label: 'Khách',
              value: customerCount,
              foreground: SupportWorkColors.success,
              background: SupportWorkColors.successSoft,
              border: SupportWorkColors.successBorder,
            ),
            _BroadcastKpi(
              label: 'Tài xế nhận',
              value: driverCount,
              foreground: SupportWorkColors.warning,
              background: SupportWorkColors.warningSoft,
              border: SupportWorkColors.warningBorder,
            ),
            _BroadcastKpi(
              label: 'Lượt nhận',
              value: totalRecipients,
              foreground: SupportWorkColors.textSecondary,
              background: SupportWorkColors.neutralSoft,
              border: SupportWorkColors.neutralBorder,
            ),
            refreshBtn,
          ],
        );

        return Align(
          alignment: Alignment.center,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1320),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? AppSpacing.md : AppSpacing.lg,
                vertical: 12,
              ),
              child: compact
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        heading,
                        const SizedBox(height: 10),
                        kpis,
                      ],
                    )
                  : Row(
                      children: [
                        Expanded(child: heading),
                        const SizedBox(width: 12),
                        kpis,
                      ],
                    ),
            ),
          ),
        );
      },
    ),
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
    final trimmedTitle = title.trim();
    final trimmedBody = body.trim();
    final palette = target == null ? null : announcementTargetPalette(target!);
    final tone = palette?.fg ?? SupportWorkColors.textMuted;

    return Container(
      key: const Key('announcement-live-preview'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: SupportWorkColors.bgPage,
        borderRadius: SupportWorkRadius.controlBorder,
        border: Border.all(
          color: palette?.border ?? SupportWorkColors.border,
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
                  style: SupportWorkText.sans(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.4,
                    color: tone,
                  ),
                ),
              ),
              if (target != null)
                Text(
                  'Hộp thư ${target!.label.toLowerCase()}',
                  style: SupportWorkText.sans(
                    fontSize: 11.5,
                    color: SupportWorkColors.textMuted,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: SupportWorkColors.panel,
              borderRadius: SupportWorkRadius.controlBorder,
              border: Border.all(color: SupportWorkColors.border),
              boxShadow: SupportWorkColors.cardShadow,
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
                  style: SupportWorkText.sans(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: trimmedTitle.isEmpty
                        ? SupportWorkColors.textMuted
                        : SupportWorkColors.text,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  trimmedBody.isEmpty
                      ? 'Nội dung chi tiết gửi đến người dùng sẽ xuất hiện ngay khi bạn nhập.'
                      : trimmedBody,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: SupportWorkText.sans(
                    fontSize: 12.5,
                    color: trimmedBody.isEmpty
                        ? SupportWorkColors.textMuted
                        : SupportWorkColors.textSecondary,
                    height: 1.45,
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
    required this.foreground,
    required this.background,
    required this.border,
  });

  final String label;
  final int value;
  final Color foreground;
  final Color background;
  final Color border;

  @override
  Widget build(BuildContext context) {
    final active = value > 0;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: active ? background : SupportWorkColors.bgPage,
        borderRadius: SupportWorkRadius.pillBorder,
        border: Border.all(color: active ? border : SupportWorkColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$value',
            style: SupportWorkText.mono(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: active ? foreground : SupportWorkColors.textMuted,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: SupportWorkText.sans(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: active ? foreground : SupportWorkColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
