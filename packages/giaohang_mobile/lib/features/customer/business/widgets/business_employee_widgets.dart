import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../business_strings.dart';
import 'business_ui.dart';

/// Chữ cái đại diện cho nhân viên, lấy từ email.
String businessInitial(String email) {
  final trimmed = email.trim();
  return trimmed.isEmpty ? '?' : trimmed.characters.first.toUpperCase();
}

class BusinessAvatar extends StatelessWidget {
  const BusinessAvatar({super.key, required this.email, this.muted = false});
  final String email;
  final bool muted;

  @override
  Widget build(BuildContext context) => Container(
    width: 44,
    height: 44,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: muted ? AppColors.bgLight : AppColors.accentLight,
      border: muted ? Border.all(color: AppColors.border) : null,
    ),
    child: Text(
      businessInitial(email),
      style: AppTextStyles.headingSmall.copyWith(
        color: muted ? AppColors.textSecondary : AppColors.primary,
      ),
    ),
  );
}

/// Dòng nhân viên dùng ở trang chủ: tên, số đơn hôm nay/tháng và điều hướng.
class BusinessEmployeeTile extends StatelessWidget {
  const BusinessEmployeeTile({
    super.key,
    required this.email,
    required this.onTap,
    this.today,
    this.month,
  });
  final String email;
  final int? today;
  final int? month;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 64),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            BusinessAvatar(email: email),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.labelMedium,
                  ),
                  if (today != null && month != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      '${BusinessText.ordersToday(today!)} · ${BusinessText.ordersMonth(month!)}',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textSecondary,
              size: 22,
            ),
          ],
        ),
      ),
    ),
  );
}

/// Lối tắt dạng lưới 2 cột đồng chiều cao; một ô lẻ cuối tự hiển thị ngang.
class BusinessShortcutGrid extends StatelessWidget {
  const BusinessShortcutGrid({super.key, required this.shortcuts});
  final List<BusinessShortcut> shortcuts;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      const gap = AppSpacing.md;
      final narrow = constraints.maxWidth < 280;
      if (narrow) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < shortcuts.length; i++) ...[
              if (i > 0) const SizedBox(height: gap),
              _ShortcutRowCard(shortcut: shortcuts[i]),
            ],
          ],
        );
      }
      final rows = <Widget>[];
      for (var i = 0; i < shortcuts.length; i += 2) {
        if (rows.isNotEmpty) rows.add(const SizedBox(height: gap));
        if (i + 1 < shortcuts.length) {
          rows.add(
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: _ShortcutCard(shortcut: shortcuts[i])),
                  const SizedBox(width: gap),
                  Expanded(child: _ShortcutCard(shortcut: shortcuts[i + 1])),
                ],
              ),
            ),
          );
        } else {
          rows.add(_ShortcutRowCard(shortcut: shortcuts[i]));
        }
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: rows,
      );
    },
  );
}

class BusinessShortcut {
  const BusinessShortcut({
    required this.icon,
    required this.label,
    required this.onTap,
    this.art,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final BusinessRoomArt? art;
}

class _ShortcutCard extends StatelessWidget {
  const _ShortcutCard({required this.shortcut});
  final BusinessShortcut shortcut;

  @override
  Widget build(BuildContext context) => BusinessSurface(
    child: InkWell(
      onTap: shortcut.onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 92),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  color: AppColors.accentLight,
                  borderRadius: AppRadius.md,
                ),
                child: shortcut.art != null
                    ? BusinessRoomIllustration(room: shortcut.art!, size: 36)
                    : Icon(shortcut.icon, size: 20, color: AppColors.primary),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                shortcut.label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.labelMedium,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _ShortcutRowCard extends StatelessWidget {
  const _ShortcutRowCard({required this.shortcut});
  final BusinessShortcut shortcut;

  @override
  Widget build(BuildContext context) => BusinessSurface(
    child: InkWell(
      onTap: shortcut.onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  color: AppColors.accentLight,
                  borderRadius: AppRadius.md,
                ),
                child: shortcut.art != null
                    ? BusinessRoomIllustration(room: shortcut.art!, size: 36)
                    : Icon(shortcut.icon, size: 20, color: AppColors.primary),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(shortcut.label, style: AppTextStyles.labelMedium),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textSecondary,
                size: 22,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
