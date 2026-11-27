import 'package:flutter/material.dart';
import '../../../core/theme/mobile_ui_style.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:go_router/go_router.dart';

import '../../../core/services/auth_service.dart';

class OperationsRequiredScreen extends StatelessWidget {
  const OperationsRequiredScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.desktop_windows_outlined,
                size: 52,
                color: MobileUiStyle.of(context).primary,
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Sử dụng Operations Web',
                style: AppTextStyles.headingMedium,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Tài khoản Support và Admin được quản lý trên ứng dụng web vận hành riêng.',
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: MobileUiStyle.of(context).textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              FilledButton.tonal(
                onPressed: () async {
                  await AuthService().signOut();
                  if (context.mounted) context.go('/login');
                },
                child: const Text('Đăng xuất'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
