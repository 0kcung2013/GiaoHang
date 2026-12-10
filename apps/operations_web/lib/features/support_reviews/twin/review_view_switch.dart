import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support/widgets/support_work_theme.dart';
import 'review_hud_theme.dart';

/// Thanh chuyển chế độ (Mô hình 3D | Danh sách); ở chế độ 3D hiển thị thanh
/// tiêu đề Command Center HUD đồng bộ với tab Giám sát.
class ReviewViewSwitch extends StatelessWidget {
  const ReviewViewSwitch({
    required this.twin,
    required this.onChanged,
    this.onRefresh,
    super.key,
  });

  final bool twin;
  final ValueChanged<bool> onChanged;
  final VoidCallback? onRefresh;

  @override
  Widget build(BuildContext context) {
    if (!twin) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: const BoxDecoration(
          color: SupportWorkColors.panel,
          border: Border(bottom: BorderSide(color: SupportWorkColors.border)),
        ),
        child: Align(
          alignment: Alignment.centerLeft,
          child: SegmentedButton<bool>(
            key: const Key('review-view-switch'),
            showSelectedIcon: false,
            style: ButtonStyle(
              visualDensity: VisualDensity.compact,
              backgroundColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return SupportWorkColors.cyan;
                }
                if (states.contains(WidgetState.hovered)) {
                  return SupportWorkColors.panelElevated;
                }
                return SupportWorkColors.bgPage;
              }),
              foregroundColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return SupportWorkColors.textOnCyan;
                }
                return SupportWorkColors.textSecondary;
              }),
              side: WidgetStateProperty.all(
                const BorderSide(color: SupportWorkColors.borderStrong),
              ),
              shape: WidgetStateProperty.all(
                const RoundedRectangleBorder(
                  borderRadius: SupportWorkRadius.controlBorder,
                ),
              ),
              textStyle: WidgetStateProperty.all(
                SupportWorkText.sans(fontSize: 12.5, fontWeight: FontWeight.w600),
              ),
            ),
            segments: const [
              ButtonSegment(
                value: false,
                icon: Icon(Icons.view_list_rounded, size: 17),
                label: Text('Danh sách'),
              ),
              ButtonSegment(
                value: true,
                icon: Icon(Icons.view_in_ar_rounded, size: 17),
                label: Text('Mô hình 3D'),
              ),
            ],
            selected: {twin},
            onSelectionChanged: (value) => onChanged(value.first),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 1120;
          final switcher = Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                key: const Key('review-view-switch'),
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: ReviewHudColors.surfaceStrong,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: ReviewHudColors.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ReviewHudPillButton(
                      label: 'Mô hình 3D',
                      icon: Icons.view_in_ar_rounded,
                      selected: true,
                      onTap: () => onChanged(true),
                    ),
                    const SizedBox(width: 2),
                    ReviewHudPillButton(
                      label: 'Danh sách',
                      icon: Icons.view_list_rounded,
                      selected: false,
                      onTap: () => onChanged(false),
                    ),
                  ],
                ),
              ),
              if (onRefresh != null) ...[
                const SizedBox(width: 8),
                _HudBarButton(
                  icon: Icons.refresh_rounded,
                  label: 'Làm mới',
                  onTap: onRefresh!,
                ),
              ],
            ],
          );

          final banner = ClipPath(
            clipper: const _HudBannerClipper(),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 7),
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
                  Text(
                    'TRUNG TÂM KIỂM DUYỆT ĐÁNH GIÁ XẤU',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.labelLarge.copyWith(
                      fontSize: compact ? 13.5 : 15.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                      color: Colors.white,
                      shadows: const [
                        Shadow(color: Color(0x8C00E5FF), blurRadius: 14),
                      ],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'CSKH COMMAND CENTER · MÔ HÌNH 3D ĐÁNH GIÁ 1–3★',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.mono.copyWith(
                      fontSize: 9.5,
                      letterSpacing: 1.4,
                      fontWeight: FontWeight.w600,
                      color: ReviewHudColors.cyan,
                    ),
                  ),
                ],
              ),
            ),
          );

          final liveBadge = Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0x1A10E89B),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: const Color(0x6110E89B)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: const BoxDecoration(
                    color: ReviewHudColors.emerald,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(color: ReviewHudColors.emerald, blurRadius: 8),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  'Dữ liệu thực · 1–3★',
                  style: AppTextStyles.mono.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: ReviewHudColors.emerald,
                  ),
                ),
              ],
            ),
          );

          if (compact) {
            return Wrap(
              alignment: WrapAlignment.spaceBetween,
              runAlignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              runSpacing: 8,
              children: [switcher, banner, liveBadge],
            );
          }

          return Row(
            children: [
              Expanded(
                child: Align(alignment: Alignment.centerLeft, child: switcher),
              ),
              banner,
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: liveBadge,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _HudBarButton extends StatelessWidget {
  const _HudBarButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: ReviewHudColors.surface,
    borderRadius: BorderRadius.circular(4),
    child: InkWell(
      onTap: onTap,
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
            Icon(icon, size: 15, color: ReviewHudColors.cyan),
            const SizedBox(width: 5),
            Text(
              label,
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
}

class _HudBannerClipper extends CustomClipper<Path> {
  const _HudBannerClipper();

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
  bool shouldReclip(covariant _HudBannerClipper oldClipper) => false;
}
