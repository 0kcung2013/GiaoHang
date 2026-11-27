import 'package:flutter/material.dart';
import '../../widgets/driver_ui_tokens.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../utils/driver_account_style.dart';

class DriverProfileChangeAction extends StatelessWidget {
  const DriverProfileChangeAction({
    super.key,
    required this.request,
    required this.onCreate,
    required this.onView,
  });
  final DriverProfileChangeRequest? request;
  final VoidCallback onCreate;
  final ValueChanged<DriverProfileChangeRequest> onView;

  @override
  Widget build(BuildContext context) {
    final active = request?.isActive == true ? request : null;
    final label = switch (active?.status) {
      DriverProfileChangeStatus.draft => 'Tiếp tục yêu cầu chỉnh sửa',
      DriverProfileChangeStatus.pending => 'Xem yêu cầu đang chờ',
      DriverProfileChangeStatus.applying => 'Xem thay đổi đang áp dụng',
      _ => 'Yêu cầu chỉnh sửa hồ sơ',
    };
    final icon = active == null
        ? Icons.edit_note_rounded
        : active.status == DriverProfileChangeStatus.draft
        ? Icons.edit_document
        : Icons.schedule_rounded;
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: active == null ? onCreate : () => onView(active),
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 52),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          backgroundColor: DriverAccountStyle.accent,
          foregroundColor: DriverAccountStyle.foreground,
          shape: const RoundedRectangleBorder(borderRadius: DriverRadius.full),
          textStyle: AppTextStyles.labelLarge.copyWith(
            fontWeight: FontWeight.w700,
            height: 20 / 15,
          ),
        ),
        icon: Icon(icon, size: 20),
        label: Text(label, textAlign: TextAlign.center),
      ),
    );
  }
}
