import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import '../../../../core/mobile_app_role.dart';
import '../../../../core/utils/money_formatter.dart';
import '../../../help_center/screens/general_support_chat_screen.dart';
import '../utils/business_activity_formatters.dart';
import '../widgets/business_ui.dart';
import '../business_strings.dart';

Future<void> showBusinessRecord(
  BuildContext context,
  String kind,
  Map<String, dynamic> row,
) => showModalBottomSheet<void>(
  context: context,
  useSafeArea: true,
  isScrollControlled: true,
  showDragHandle: true,
  backgroundColor: AppColors.bgCard,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
  ),
  builder: (context) {
    final metadata = Map<String, dynamic>.from(
      (row[kind == 'audit' ? 'details' : 'metadata'] as Map?) ?? {},
    );
    if (metadata['metadata'] is Map) {
      metadata.addAll(Map<String, dynamic>.from(metadata['metadata'] as Map));
    }
    final fields = <String, String>{
      'Mã tham chiếu': '${row['tracking_code'] ?? row['id']}',
      'Thời điểm': businessDate(row['created_at']),
      if (row['creator_name'] != null)
        'Người tạo đơn': '${row['creator_name']}',
      if (row['actor_name'] != null || metadata['actor_name'] != null)
        'Người thực hiện': '${row['actor_name'] ?? metadata['actor_name']}',
      if (kind == 'orders') ...{
        'Trạng thái': businessOrderStatus(row['status']),
        'Điểm lấy': '${row['pickup_address']}',
        'Điểm giao': '${row['delivery_address']}',
        'Người nhận':
            '${row['recipient_name'] ?? ''} · ${row['recipient_phone'] ?? ''}',
        'Tiền thu hộ': formatVnd(
          (row['cod_collection_amount'] as num?)?.round() ?? 0,
        ),
        'Phí giao': formatVnd((row['delivery_fee'] as num?)?.round() ?? 0),
        'Phí dịch vụ': formatVnd(
          (row['customer_platform_fee_amount'] as num?)?.round() ?? 0,
        ),
        'Thanh toán': row['payment_method'] == 'wallet'
            ? 'Ví chính doanh nghiệp'
            : row['payment_method'] == 'vnpay'
            ? 'VNPAY'
            : 'Thu khi giao',
        'Tiền hàng': (row['cod_collection_amount'] as num? ?? 0) == 0
            ? 'Hàng đã thanh toán · Không thu hộ'
            : 'Thu hộ khi giao',
      },
      if (row['available_delta'] != null)
        'Biến động': formatVnd((row['available_delta'] as num).round()),
      if (row['available_delta'] == null && metadata['available_delta'] is num)
        'Biến động': formatVnd((metadata['available_delta'] as num).round()),
      if (metadata['amount'] is num)
        'Số tiền giao dịch': formatVnd((metadata['amount'] as num).round()),
      if (metadata['payment_state'] != null)
        'Tình trạng phí': switch (metadata['payment_state']) {
          'reserved' => 'Đang giữ',
          'refunded' => 'Đã hoàn',
          'settled' => 'Đã quyết toán',
          _ => 'Chưa xác định',
        },
      if (metadata['balance_before'] is num)
        'Số dư trước': formatVnd((metadata['balance_before'] as num).round()),
      if (metadata['balance_after'] is num)
        'Số dư sau': formatVnd((metadata['balance_after'] as num).round()),
      if (metadata['email'] != null) 'Email': '${metadata['email']}',
      if (row['order_id'] != null) 'Mã đơn': '${row['order_id']}',
      if (row['transaction_id'] != null)
        'Mã giao dịch': '${row['transaction_id']}',
    };
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    kind == 'orders' ? 'Chi tiết đơn' : 'Thông tin đối chứng',
                    style: AppTextStyles.headingMedium,
                  ),
                ),
                IconButton(
                  tooltip: BusinessText.close,
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(
                    Icons.close_rounded,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            BusinessSurface(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (index, field) in fields.entries.indexed) ...[
                      if (index > 0)
                        const Divider(
                          height: AppSpacing.xl,
                          color: AppColors.border,
                        ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            field.key,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          SelectableText(
                            field.value,
                            style: AppTextStyles.labelMedium,
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xl2),
            FilledButton.icon(
              style: businessPrimaryButtonStyle(),
              icon: const Icon(Icons.support_agent_rounded),
              label: const Text('Yêu cầu đối soát'),
              onPressed: () {
                final navigator = Navigator.of(context);
                navigator.pop();
                navigator.push(
                  MaterialPageRoute<void>(
                    builder: (_) => GeneralSupportChatScreen(
                      role: MobileAppRole.customer,
                      subject:
                          'Đối soát doanh nghiệp · ${row['tracking_code'] ?? row['id']}',
                      contextMarker: '[DN:$kind:${row['id']}]',
                      initialBody: fields.entries
                          .map((e) => '${e.key}: ${e.value}')
                          .join('\n'),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  },
);
