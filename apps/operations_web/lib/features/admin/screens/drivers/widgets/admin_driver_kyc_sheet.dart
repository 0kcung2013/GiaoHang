import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../../core/widgets/stored_media_image.dart';
import '../../../../support_orders/utils/support_order_ui.dart';
import '../../../../support_reviews/twin/review_hud_theme.dart';
import '../../../constants/admin_strings.dart';
import '../profile_changes/data/admin_driver_media_resolver.dart';
import '../profile_changes/widgets/admin_driver_media_preview.dart';

/// Hộp thoại Admin xem hồ sơ KYC tài xế + duyệt / từ chối kèm lý do.
Future<void> showAdminDriverKycSheet({
  required BuildContext context,
  required DriverModel driver,
  required VoidCallback onChanged,
  AdminDriverMediaResolver? mediaResolver,
}) {
  final hudTheme = reviewHudThemeData(Theme.of(context));
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => Theme(
      data: hudTheme,
      child: _AdminDriverKycDialog(
        driver: driver,
        onChanged: onChanged,
        mediaResolver: mediaResolver ?? SupabaseAdminDriverMediaResolver(),
      ),
    ),
  );
}

class _AdminDriverKycDialog extends StatefulWidget {
  const _AdminDriverKycDialog({
    required this.driver,
    required this.onChanged,
    required this.mediaResolver,
  });

  final DriverModel driver;
  final VoidCallback onChanged;
  final AdminDriverMediaResolver mediaResolver;

  @override
  State<_AdminDriverKycDialog> createState() => _AdminDriverKycDialogState();
}

class _AdminDriverKycDialogState extends State<_AdminDriverKycDialog> {
  final _reasonCtrl = TextEditingController();
  bool _busy = false;
  String? _reasonError;

  @override
  void dispose() {
    _reasonCtrl.dispose();
    super.dispose();
  }

  Future<void> _approve() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _reasonError = null;
    });
    try {
      await Supabase.instance.client.rpc(
        'approve_driver',
        params: {'p_driver_id': widget.driver.id},
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      widget.onChanged();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Lỗi khi duyệt tài xế')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reject() async {
    if (_busy) return;
    final reason = _reasonCtrl.text.trim();
    if (reason.isEmpty) {
      setState(() => _reasonError = 'Vui lòng nhập lý do từ chối hồ sơ.');
      return;
    }
    setState(() {
      _busy = true;
      _reasonError = null;
    });
    try {
      await Supabase.instance.client.rpc(
        'reject_driver',
        params: {'p_driver_id': widget.driver.id, 'p_reason': reason},
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      widget.onChanged();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Lỗi khi từ chối tài xế')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.driver;
    final isPending = d.approvalStatus == 'pending';
    final (statusLabel, statusColor, statusIcon) = switch (d.approvalStatus) {
      'approved' => (
        'Đã duyệt',
        ReviewHudColors.emerald,
        Icons.verified_rounded,
      ),
      'rejected' => ('Đã từ chối', ReviewHudColors.red, Icons.block_rounded),
      _ => ('Chờ duyệt', ReviewHudColors.amber, Icons.hourglass_top_rounded),
    };

    return PopScope(
      canPop: !_busy,
      child: Dialog(
        insetPadding: const EdgeInsets.all(AppSpacing.lg),
        backgroundColor: ReviewHudColors.surfaceStrong,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: ReviewHudColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960, maxHeight: 780),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                height: 2.5,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      statusColor.withValues(alpha: 0.9),
                      ReviewHudColors.cyan.withValues(alpha: 0.35),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.45, 1.0],
                  ),
                ),
              ),
              _KycDialogHeader(
                driver: d,
                statusLabel: statusLabel,
                statusColor: statusColor,
                statusIcon: statusIcon,
                busy: _busy,
                onClose: () => Navigator.of(context).pop(),
              ),
              if (_busy)
                const LinearProgressIndicator(color: ReviewHudColors.cyan)
              else
                const Divider(height: 1, color: ReviewHudColors.borderSubtle),
              Flexible(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final wide =
                        constraints.maxWidth >= 700 &&
                        MediaQuery.textScalerOf(context).scale(1) < 1.3;
                    final infoColumn = _DriverInfoColumn(driver: d);
                    final mediaColumn = _DriverMediaGrid(
                      driver: d,
                      resolver: widget.mediaResolver,
                    );
                    if (!wide) {
                      return SingleChildScrollView(
                        padding: const EdgeInsets.all(AppSpacing.xl),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: AppSpacing.lg,
                          children: [infoColumn, mediaColumn],
                        ),
                      );
                    }
                    return SingleChildScrollView(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 5, child: infoColumn),
                          const SizedBox(width: AppSpacing.xl),
                          Expanded(flex: 7, child: mediaColumn),
                        ],
                      ),
                    );
                  },
                ),
              ),
              if (isPending) ...[
                const Divider(height: 1, color: ReviewHudColors.borderSubtle),
                _DecisionFooter(
                  controller: _reasonCtrl,
                  errorText: _reasonError,
                  busy: _busy,
                  onChanged: () {
                    if (_reasonError != null) {
                      setState(() => _reasonError = null);
                    }
                  },
                  onReject: _reject,
                  onApprove: _approve,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _KycDialogHeader extends StatelessWidget {
  const _KycDialogHeader({
    required this.driver,
    required this.statusLabel,
    required this.statusColor,
    required this.statusIcon,
    required this.busy,
    required this.onClose,
  });

  final DriverModel driver;
  final String statusLabel;
  final Color statusColor;
  final IconData statusIcon;
  final bool busy;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 18, 16, 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 56,
            height: 56,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: statusColor.withValues(alpha: 0.6),
                width: 1.5,
              ),
              color: ReviewHudColors.surfaceSubtle,
            ),
            child: ClipOval(
              child: StoredMediaImage(
                storedValue: driver.avatarUrl,
                fallback: Container(
                  color: ReviewHudColors.surface,
                  child: const Icon(
                    Icons.person_rounded,
                    color: ReviewHudColors.cyan,
                    size: 28,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 10,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      driver.fullName?.trim().isNotEmpty == true
                          ? driver.fullName!.trim()
                          : 'Chưa có tên',
                      style: AppTextStyles.headingMedium.copyWith(
                        color: ReviewHudColors.text,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: statusColor.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(statusIcon, size: 13, color: statusColor),
                          const SizedBox(width: 5),
                          Text(
                            statusLabel,
                            style: AppTextStyles.labelSmall.copyWith(
                              color: statusColor,
                              fontWeight: FontWeight.w700,
                              fontSize: 11.5,
                              letterSpacing: 0,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 16,
                  runSpacing: 4,
                  children: [
                    if (driver.email?.trim().isNotEmpty == true)
                      _MetaItem(
                        icon: Icons.mail_outline_rounded,
                        text: driver.email!.trim(),
                      ),
                    if (driver.phone?.trim().isNotEmpty == true)
                      _MetaItem(
                        icon: Icons.phone_outlined,
                        text: driver.phone!.trim(),
                        mono: true,
                      ),
                    if (driver.submittedAt != null)
                      _MetaItem(
                        icon: Icons.schedule_rounded,
                        text:
                            'Nộp ${SupportOrderUi.formatDateTime(driver.submittedAt!)}',
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            tooltip: AdminStrings.closeProfile,
            onPressed: busy ? null : onClose,
            style: IconButton.styleFrom(
              foregroundColor: ReviewHudColors.textSecondary,
              backgroundColor: ReviewHudColors.surfaceSubtle,
              side: const BorderSide(color: ReviewHudColors.border),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            icon: const Icon(Icons.close_rounded, size: 20),
          ),
        ],
      ),
    );
  }
}

class _MetaItem extends StatelessWidget {
  const _MetaItem({required this.icon, required this.text, this.mono = false});
  final IconData icon;
  final String text;
  final bool mono;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 14, color: ReviewHudColors.textMuted),
      const SizedBox(width: 5),
      Text(
        text,
        style: (mono ? AppTextStyles.mono : AppTextStyles.bodySmall).copyWith(
          fontSize: 12.5,
          color: ReviewHudColors.textSecondary,
        ),
      ),
    ],
  );
}

class _DriverInfoColumn extends StatelessWidget {
  const _DriverInfoColumn({required this.driver});
  final DriverModel driver;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        _SectionCard(
          title: 'Phương tiện',
          icon: Icons.two_wheeler_rounded,
          child: Column(
            spacing: 12,
            children: [
              Row(
                children: [
                  Expanded(
                    child: _FactTile(
                      label: 'Loại xe',
                      value: _vehicleTypeLabel(driver.vehicleType),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _FactTile(
                      label: 'Biển số',
                      value: _displayOrDash(driver.licensePlate),
                      mono: true,
                      highlight: true,
                    ),
                  ),
                ],
              ),
              const Divider(height: 1, color: ReviewHudColors.borderSubtle),
              Row(
                children: [
                  Expanded(
                    child: _FactTile(
                      label: 'Hãng & dòng xe',
                      value: _displayOrDash(driver.vehicleBrandModel),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _FactTile(
                      label: 'Màu sắc',
                      value: _displayOrDash(driver.vehicleColor),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        _SectionCard(
          title: 'Giấy tờ định danh KYC',
          icon: Icons.badge_outlined,
          child: Column(
            spacing: 12,
            children: [
              _KeyValueRow(
                label: 'Số CCCD',
                value: _displayOrDash(driver.idCardNumber),
                mono: true,
              ),
              const Divider(height: 1, color: ReviewHudColors.borderSubtle),
              _KeyValueRow(
                label: 'Số GPLX',
                value: _displayOrDash(driver.driverLicenseNumber),
                mono: true,
              ),
              if (driver.verifiedAt != null) ...[
                const Divider(height: 1, color: ReviewHudColors.borderSubtle),
                _KeyValueRow(
                  label: 'Đã duyệt lúc',
                  value: SupportOrderUi.formatDateTime(driver.verifiedAt!),
                  mono: true,
                ),
              ],
            ],
          ),
        ),
        if (driver.rejectionReason?.trim().isNotEmpty == true)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: ReviewHudColors.red.withValues(alpha: 0.1),
              borderRadius: AppRadius.md,
              border: Border.all(
                color: ReviewHudColors.red.withValues(alpha: 0.45),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  size: 18,
                  color: ReviewHudColors.red,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Lý do từ chối',
                        style: AppTextStyles.labelSmall.copyWith(
                          color: ReviewHudColors.red,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        driver.rejectionReason!.trim(),
                        style: AppTextStyles.bodySmall.copyWith(
                          color: ReviewHudColors.text,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _DriverMediaGrid extends StatelessWidget {
  const _DriverMediaGrid({required this.driver, required this.resolver});
  final DriverModel driver;
  final AdminDriverMediaResolver resolver;

  @override
  Widget build(BuildContext context) {
    final items = [
      ('CCCD mặt trước', driver.idCardFrontUrl),
      ('CCCD mặt sau', driver.idCardBackUrl),
      ('Giấy phép lái xe', driver.driverLicenseUrl),
      ('Ảnh xe & biển số', driver.vehiclePhotoUrl),
    ];
    return _SectionCard(
      title: 'Ảnh giấy tờ & phương tiện',
      icon: Icons.photo_library_outlined,
      trailing: Text(
        'Bấm ảnh để phóng to',
        style: AppTextStyles.bodySmall.copyWith(
          color: ReviewHudColors.textMuted,
          fontSize: 11.5,
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth >= 340 ? 2 : 1;
          const gap = 12.0;
          final tileWidth =
              (constraints.maxWidth - gap * (columns - 1)) / columns;
          return Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              for (final (label, url) in items)
                AdminDriverMediaPreview(
                  label: label,
                  storedValue: url,
                  resolver: resolver,
                  width: tileWidth,
                  height: 158,
                ),
            ],
          );
        },
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.icon,
    required this.child,
    this.trailing,
  });

  final String title;
  final IconData icon;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: ReviewHudColors.surface,
      borderRadius: AppRadius.md,
      border: Border.all(color: ReviewHudColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(icon, size: 17, color: ReviewHudColors.cyan),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: AppTextStyles.labelLarge.copyWith(
                  color: ReviewHudColors.text,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (trailing != null) trailing!,
          ],
        ),
        const SizedBox(height: 14),
        child,
      ],
    ),
  );
}

class _FactTile extends StatelessWidget {
  const _FactTile({
    required this.label,
    required this.value,
    this.mono = false,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool mono;
  final bool highlight;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: AppTextStyles.labelSmall.copyWith(
          color: ReviewHudColors.textMuted,
          fontSize: 11.5,
        ),
      ),
      const SizedBox(height: 4),
      SelectableText(
        value,
        style: (mono ? AppTextStyles.mono : AppTextStyles.bodyMedium).copyWith(
          fontSize: highlight ? 14.5 : 13.5,
          fontWeight: highlight ? FontWeight.w700 : FontWeight.w600,
          color: highlight ? ReviewHudColors.cyan : ReviewHudColors.text,
        ),
      ),
    ],
  );
}

class _KeyValueRow extends StatelessWidget {
  const _KeyValueRow({
    required this.label,
    required this.value,
    this.mono = false,
  });

  final String label;
  final String value;
  final bool mono;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Text(
        label,
        style: AppTextStyles.bodySmall.copyWith(
          color: ReviewHudColors.textSecondary,
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: SelectableText(
          value,
          textAlign: TextAlign.end,
          style: (mono ? AppTextStyles.mono : AppTextStyles.bodyMedium)
              .copyWith(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: ReviewHudColors.text,
              ),
        ),
      ),
    ],
  );
}

class _DecisionFooter extends StatelessWidget {
  const _DecisionFooter({
    required this.controller,
    required this.errorText,
    required this.busy,
    required this.onChanged,
    required this.onReject,
    required this.onApprove,
  });

  final TextEditingController controller;
  final String? errorText;
  final bool busy;
  final VoidCallback onChanged;
  final VoidCallback onReject;
  final VoidCallback onApprove;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Container(
      color: ReviewHudColors.surfaceSubtle,
      padding: EdgeInsets.fromLTRB(24, 14, 24, 16 + bottom),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 680;
          final field = TextField(
            enabled: !busy,
            controller: controller,
            minLines: 1,
            maxLines: 2,
            onChanged: (_) => onChanged(),
            style: AppTextStyles.bodyMedium.copyWith(
              color: ReviewHudColors.text,
            ),
            decoration: InputDecoration(
              labelText: 'Lý do từ chối (bắt buộc nếu từ chối)',
              errorText: errorText,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
            ),
          );
          final rejectButton = OutlinedButton.icon(
            onPressed: busy ? null : onReject,
            style: OutlinedButton.styleFrom(
              foregroundColor: ReviewHudColors.red,
              backgroundColor: ReviewHudColors.red.withValues(alpha: 0.08),
              side: BorderSide(
                color: ReviewHudColors.red.withValues(alpha: 0.55),
              ),
              minimumSize: const Size(124, 44),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            icon: const Icon(Icons.close_rounded, size: 18),
            label: const Text('Từ chối'),
          );
          final approveButton = FilledButton.icon(
            onPressed: busy ? null : onApprove,
            style: FilledButton.styleFrom(
              backgroundColor: ReviewHudColors.emerald,
              foregroundColor: const Color(0xFF03101E),
              minimumSize: const Size(156, 44),
              padding: const EdgeInsets.symmetric(horizontal: 18),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              textStyle: AppTextStyles.labelLarge.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            icon: busy
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Color(0xFF03101E),
                    ),
                  )
                : const Icon(Icons.check_rounded, size: 18),
            label: const Text('Duyệt hồ sơ'),
          );

          if (wide) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: field),
                const SizedBox(width: 14),
                rejectButton,
                const SizedBox(width: 10),
                approveButton,
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              field,
              Row(
                children: [
                  Expanded(child: rejectButton),
                  const SizedBox(width: 10),
                  Expanded(child: approveButton),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

String _displayOrDash(String? value) =>
    value == null || value.trim().isEmpty ? '—' : value.trim();

String _vehicleTypeLabel(String? value) => switch (value?.trim().toLowerCase()) {
  'motorbike' || 'motorcycle' => 'Xe máy',
  'car' => 'Ô tô',
  'van' => 'Xe tải nhỏ',
  'truck' => 'Xe tải',
  null || '' => '—',
  _ => value!.trim(),
};
