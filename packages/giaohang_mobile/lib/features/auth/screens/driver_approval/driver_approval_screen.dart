import 'package:flutter/material.dart';
import '../../../driver/screens/widgets/driver_ui_tokens.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:giaohang_design/giaohang_design.dart';

class DriverApprovalScreen extends StatefulWidget {
  const DriverApprovalScreen({super.key});

  @override
  State<DriverApprovalScreen> createState() => _DriverApprovalScreenState();
}

class _DriverApprovalScreenState extends State<DriverApprovalScreen> {
  final _supabase = Supabase.instance.client;
  bool _loading = true;
  String _approvalStatus = 'pending';
  String? _rejectionReason;

  @override
  void initState() {
    super.initState();
    _fetchStatus();
  }

  Future<void> _fetchStatus() async {
    final user = _supabase.auth.currentUser;
    if (user == null) {
      if (mounted) context.go('/login');
      return;
    }

    try {
      final response = await _supabase.rpc('get_my_driver_account_profile');
      if (response is! Map) {
        throw StateError('Không tìm thấy hồ sơ tài xế.');
      }
      final result = Map<String, dynamic>.from(response);

      final status = result['approval_status'] as String? ?? 'pending';
      final reason = result['rejection_reason']?.toString();

      if (mounted) {
        if (status == 'approved') {
          context.go('/driver-home');
        } else {
          setState(() {
            _approvalStatus = status;
            _rejectionReason = reason;
            _loading = false;
          });
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _logout() async {
    await _supabase.auth.signOut();
    if (mounted) context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: DriverColors.bgLight,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final isPending = _approvalStatus == 'pending';

    return Scaffold(
      backgroundColor: DriverColors.bgLight,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.screenH),
            child: Container(
              width: double.infinity,
              constraints: const BoxConstraints(maxWidth: 440),
              padding: const EdgeInsets.all(AppSpacing.xl3),
              decoration: BoxDecoration(
                color: DriverColors.bgCard,
                borderRadius: DriverRadius.xl,
                boxShadow: AppShadow.card,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color:
                          (isPending
                                  ? DriverColors.warning
                                  : DriverColors.error)
                              .withValues(alpha: 0.1),
                      borderRadius: DriverRadius.lg,
                    ),
                    child: Icon(
                      isPending
                          ? Icons.hourglass_empty_rounded
                          : Icons.block_rounded,
                      size: 40,
                      color: isPending
                          ? DriverColors.warning
                          : DriverColors.error,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl2),
                  Text(
                    isPending ? 'Hồ sơ đang chờ duyệt' : 'Hồ sơ bị từ chối',
                    style: AppTextStyles.headingMedium.copyWith(
                      color: DriverColors.textPrimary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    isPending
                        ? 'Admin sẽ xem xét giấy tờ KYC và duyệt hồ sơ trong thời gian sớm nhất (thường 24–48h).'
                        : 'Hồ sơ tài xế của bạn bị từ chối. Bạn có thể đăng ký lại sau khi chỉnh sửa thông tin.',
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: DriverColors.textSecondary,
                      height: 1.6,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  if (!isPending &&
                      (_rejectionReason?.trim().isNotEmpty ?? false)) ...[
                    const SizedBox(height: AppSpacing.md),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: DriverColors.error.withValues(alpha: 0.08),
                        borderRadius: DriverRadius.md,
                      ),
                      child: Text(
                        'Lý do: ${_rejectionReason!.trim()}',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: DriverColors.error,
                          height: 1.4,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.xl3),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: _fetchStatus,
                      icon: const Icon(Icons.refresh, size: 20),
                      label: const Text('Kiểm tra lại'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: DriverColors.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: DriverRadius.md,
                        ),
                        elevation: 0,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextButton(
                    onPressed: _logout,
                    child: Text(
                      'Đăng xuất',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: DriverColors.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
