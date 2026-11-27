import 'package:flutter/material.dart';

import 'package:giaohang_design/giaohang_design.dart';

class OrderConfirmationAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  const OrderConfirmationAppBar({
    super.key,
    required this.canEdit,
    required this.onEdit,
  });

  final bool canEdit;
  final VoidCallback onEdit;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      centerTitle: false,
      titleSpacing: 0,
      title: Text(
        'Kiểm tra đơn hàng',
        style: AppTextStyles.headingMedium.copyWith(
          color: SoftMinimalismColors.ink,
        ),
      ),
      backgroundColor: SoftMinimalismColors.background,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      iconTheme: const IconThemeData(color: SoftMinimalismColors.ink),
      actions: [
        TextButton.icon(
          onPressed: canEdit ? onEdit : null,
          icon: const Icon(Icons.edit_outlined, size: 18),
          label: const Text('Sửa'),
          style: TextButton.styleFrom(
            foregroundColor: SoftMinimalismColors.accentInk,
            minimumSize: const Size(48, 48),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
      ],
    );
  }
}
