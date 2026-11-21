import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import '../../../../core/models/customer_wallet.dart';
import '../business_strings.dart';

String businessDay(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

String businessDate(dynamic value) {
  final date = DateTime.tryParse('$value');
  if (date == null) return '—';
  final local = VietnamTime.toWallClock(date);
  return '${businessDay(local)} ${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
}

String businessEventLabel(dynamic value) => switch (value) {
  'order_created' => 'Tạo đơn doanh nghiệp',
  'payment_failed' => 'Thanh toán chưa thành công',
  'membership_invite' => 'Mời nhân viên',
  'membership_accept' => 'Tham gia doanh nghiệp',
  'membership_decline' => 'Từ chối lời mời',
  'membership_revoke' => 'Thu hồi nhân viên',
  'wallet_entry' => 'Ghi nhận giao dịch',
  'wallet_state_changed' => 'Cập nhật giao dịch',
  _ => 'Biến động ví doanh nghiệp',
};
String businessOrderStatus(dynamic value) => switch (value) {
  'pending' => 'Tìm tài xế',
  'confirmed' => 'Đã xác nhận',
  'assigned' => 'Đã có tài xế',
  'picking_up' => 'Đang lấy hàng',
  'delivering' => 'Đang giao',
  'delivered' => 'Đã giao',
  'cancelled' => 'Đã hủy',
  _ => '$value',
};

class BusinessActivityTile extends StatelessWidget {
  const BusinessActivityTile({
    super.key,
    required this.row,
    required this.kind,
    required this.onTap,
  });
  final Map<String, dynamic> row;
  final String kind;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final tx = kind == 'transactions'
        ? CustomerWalletTransaction.fromJson(row)
        : null;
    final orderFees =
        ((row['delivery_fee'] as num?) ?? 0) +
        ((row['customer_platform_fee_amount'] as num?) ?? 0);
    final title = kind == 'orders'
        ? '${row['tracking_code']} · ${businessOrderStatus(row['status'])}'
        : tx?.label ?? businessEventLabel(row['event_type']);
    return Card(
      color: AppColors.bgCard,
      elevation: 0,
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.lg),
      child: ListTile(
        contentPadding: const EdgeInsets.all(AppSpacing.md),
        title: Text(title, style: AppTextStyles.labelMedium),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${row['creator_name'] ?? row['actor_name'] ?? '—'} · ${businessDate(row['created_at'])}',
              style: AppTextStyles.bodySmall,
            ),
            if (kind == 'orders') ...[
              Text(
                '${row['delivery_address']}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                BusinessText.orderServiceFees(formatVnd(orderFees.round())),
                style: AppTextStyles.bodySmall,
              ),
            ],
            if (tx != null)
              Text(
                '${tx.availableDelta >= 0 ? '+' : ''}${formatVnd(tx.availableDelta)}',
                style: AppTextStyles.labelMedium.copyWith(
                  color: tx.availableDelta >= 0
                      ? AppColors.success
                      : AppColors.textPrimary,
                ),
              ),
          ],
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: onTap,
      ),
    );
  }
}
