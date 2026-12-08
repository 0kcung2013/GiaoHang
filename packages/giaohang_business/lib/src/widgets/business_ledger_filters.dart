import 'package:flutter/material.dart';

import '../business_sections.dart';
import '../data/business_repository.dart';
import 'business_form_controls.dart';
import 'business_frame.dart';
import 'business_search_field.dart';

class BusinessLedgerFilters extends StatelessWidget {
  const BusinessLedgerFilters({
    super.key,
    required this.activity,
    required this.type,
    required this.search,
    required this.onActivity,
    required this.onType,
    required this.onQuery,
    required this.onSubmit,
    this.orderCode,
    this.clearOrder,
    this.backToPeriod,
  });

  final BusinessActivity activity;
  final String? type, orderCode;
  final TextEditingController search;
  final ValueChanged<BusinessActivity> onActivity;
  final ValueChanged<String?> onType;
  final ValueChanged<String> onQuery, onSubmit;
  final VoidCallback? clearOrder, backToPeriod;

  @override
  Widget build(BuildContext context) {
    final transactions = activity == BusinessActivity.transactions;
    final field = BusinessSearchField(
      key: const ValueKey('business-finance-search'),
      controller: search,
      caption: backToPeriod == null
          ? 'Tìm trong kỳ'
          : 'Tìm trong 365 ngày gần nhất',
      label: 'Mã đơn, mã tham chiếu, nội dung…',
      onChanged: onQuery,
      onSubmitted: onSubmit,
      submitTooltip: 'Tìm giao dịch',
    );
    return BusinessSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              BusinessChoice(
                label: BusinessText.transactions,
                icon: Icons.account_balance_wallet_outlined,
                selected: transactions,
                onPressed: () => onActivity(BusinessActivity.transactions),
              ),
              BusinessChoice(
                label: BusinessText.audit,
                icon: Icons.history_rounded,
                selected: !transactions,
                onPressed: () => onActivity(BusinessActivity.audit),
              ),
              if (orderCode case final code?)
                InputChip(
                  label: Text('Đối soát đơn $code'),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  backgroundColor: BusinessPalette.mint,
                  side: const BorderSide(color: BusinessPalette.line),
                  deleteButtonTooltipMessage: 'Bỏ lọc theo đơn',
                  onDeleted: clearOrder,
                ),
              if (backToPeriod case final reset?)
                TextButton(
                  onPressed: reset,
                  child: const Text('Về kỳ đang xem'),
                ),
            ],
          ),
          const Divider(height: 26, color: BusinessPalette.line),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: transactions ? 720 : 500),
              child: transactions
                  ? BusinessFilterGrid(
                      weights: const [2, 3],
                      children: [
                        BusinessSelect<String?>(
                          label: 'Loại giao dịch',
                          value: type,
                          options: const {
                            null: 'Tất cả giao dịch',
                            'delivery_fee_payment': 'Thu phí',
                            'delivery_fee_refund': 'Hoàn phí',
                            'delivery_credit': 'COD',
                            'payos_topup': 'Nạp ví',
                          },
                          onChanged: onType,
                        ),
                        field,
                      ],
                    )
                  : field,
            ),
          ),
        ],
      ),
    );
  }
}
