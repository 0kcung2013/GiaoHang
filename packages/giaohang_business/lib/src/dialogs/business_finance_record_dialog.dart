import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../business_format.dart';
import '../business_sections.dart';
import '../data/business_repository.dart';
import '../widgets/business_record_list.dart';

String businessFinanceEvent(BusinessRow row) => switch (row['event_type'] ??
    row['transaction_type']) {
  'delivery_credit' => 'COD ghi có vào ví',
  'delivery_fee_refund'
      when businessFinanceMetadata(row)['reason'] == 'returned_platform_fee' =>
    'Hoàn phí nền tảng do hoàn hàng',
  'delivery_fee_refund' => 'Hoàn phí giao hàng',
  'delivery_fee_payment' => 'Thanh toán phí giao hàng',
  'payos_topup' => 'Nạp ví qua payOS',
  'order_created' => 'Tạo đơn doanh nghiệp',
  'payment_failed' => 'Thanh toán chưa thành công',
  'membership_invite' => 'Mời nhân viên',
  'membership_accept' => 'Tham gia doanh nghiệp',
  'membership_decline' => 'Từ chối lời mời',
  'membership_revoke' => 'Thu hồi thành viên',
  'wallet_entry' => 'Ghi nhận giao dịch',
  'wallet_state_changed' => 'Cập nhật giao dịch',
  _ =>
    row['transaction_type'] == null
        ? 'Sự kiện doanh nghiệp'
        : 'Biến động ví doanh nghiệp',
};

String businessFinanceReference(BusinessRow row) => businessValue(
  row['tracking_code'] ??
      businessFinanceMetadata(row)['provider_txn_ref'] ??
      row['transaction_id'] ??
      row['id'],
);

Map<String, dynamic> businessFinanceMetadata(BusinessRow row) {
  final metadata = <String, dynamic>{
    if (row['details'] case final Map details)
      ...Map<String, dynamic>.from(details),
    if (row['metadata'] case final Map meta) ...Map<String, dynamic>.from(meta),
  };
  if (metadata['metadata'] case final Map nested) {
    metadata.addAll(Map<String, dynamic>.from(nested));
  }
  return metadata;
}

Future<void> showBusinessFinanceRecord(BuildContext context, BusinessRow row) {
  final metadata = businessFinanceMetadata(row);
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(businessFinanceEvent(row)),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: BusinessFields(
            fields: {
              'Mã tham chiếu': businessFinanceReference(row),
              'Thời điểm': businessWhen(row['created_at']),
              if (row['available_delta'] != null ||
                  metadata['available_delta'] != null)
                'Biến động ví': businessCurrency(
                  row['available_delta'] ?? metadata['available_delta'],
                ),
              if (row['transaction_type'] != null ||
                  metadata['balance_before'] != null)
                'Số dư trước': businessCurrency(metadata['balance_before']),
              if (row['transaction_type'] != null ||
                  metadata['balance_after'] != null)
                'Số dư sau': businessCurrency(metadata['balance_after']),
              if (row['creator_name'] != null)
                'Người tạo đơn': businessValue(row['creator_name']),
              if (row['actor_name'] != null || metadata['actor_name'] != null)
                'Người thực hiện': businessValue(
                  row['actor_name'] ?? metadata['actor_name'],
                ),
              if (metadata['email'] != null)
                'Email': businessValue(metadata['email']),
              if (row['order_id'] != null)
                'Mã đơn': businessValue(row['order_id']),
              if (row['transaction_type'] != null)
                'Mã giao dịch': businessValue(row['id']),
            },
          ),
        ),
      ),
      actions: [
        if (row['order_id'] case final String id)
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              context.push('${BusinessSection.orders.path}/$id');
            },
            child: const Text('Xem đơn'),
          ),
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text(BusinessText.close),
        ),
      ],
    ),
  );
}
