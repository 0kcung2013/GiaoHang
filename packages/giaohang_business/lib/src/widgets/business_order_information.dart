import 'package:flutter/material.dart';

import '../business_format.dart';
import '../business_sections.dart';
import '../data/business_repository.dart';
import 'business_charts.dart';
import 'business_section_charts.dart';

class BusinessOrderInformation extends StatelessWidget {
  const BusinessOrderInformation({super.key, required this.order});

  final BusinessRow order;

  @override
  Widget build(BuildContext context) => BusinessChartPair(
    main: _DeliveryRoute(order: order),
    aside: _OrderPayment(order: order),
  );
}

class _DeliveryRoute extends StatelessWidget {
  const _DeliveryRoute({required this.order});

  final BusinessRow order;

  @override
  Widget build(BuildContext context) => BusinessChartCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const BusinessChartTitle('Tuyến giao hàng'),
        const SizedBox(height: 16),
        _RouteStop(
          label: 'Điểm lấy',
          address: businessValue(order['pickup_address']),
          icon: Icons.inventory_2_outlined,
          accent: BusinessVisual.accent,
          tint: BusinessVisual.tint,
          connectsToNext: true,
        ),
        _RouteStop(
          label: 'Điểm giao',
          address: businessValue(order['delivery_address']),
          icon: Icons.location_on_outlined,
          accent: const Color(0xff247764),
          tint: const Color(0xffe4f5ee),
        ),
        const SizedBox(height: 14),
        DecoratedBox(
          decoration: BoxDecoration(
            color: BusinessVisual.background,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.person_outline_rounded,
                  size: 20,
                  color: BusinessVisual.accent,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Người nhận',
                        style: TextStyle(color: BusinessVisual.muted),
                      ),
                      const SizedBox(height: 3),
                      Wrap(
                        spacing: 16,
                        runSpacing: 4,
                        children: [
                          Text(
                            businessValue(order['recipient_name']),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Semantics(
                            label: 'Điện thoại người nhận',
                            child: SelectableText(
                              businessValue(order['recipient_phone']),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class _RouteStop extends StatelessWidget {
  const _RouteStop({
    required this.label,
    required this.address,
    required this.icon,
    required this.accent,
    required this.tint,
    this.connectsToNext = false,
  });

  final String label, address;
  final IconData icon;
  final Color accent, tint;
  final bool connectsToNext;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Column(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: tint,
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: Icon(icon, size: 19, color: accent),
            ),
            if (connectsToNext)
              const Expanded(
                child: VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: BusinessVisual.line,
                ),
              ),
          ],
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(bottom: connectsToNext ? 18 : 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: TextStyle(color: accent, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                SelectableText(address, style: const TextStyle(height: 1.35)),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class _OrderPayment extends StatelessWidget {
  const _OrderPayment({required this.order});

  final BusinessRow order;

  @override
  Widget build(BuildContext context) => BusinessChartCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const BusinessChartTitle('Thanh toán'),
        const SizedBox(height: 13),
        DecoratedBox(
          decoration: BoxDecoration(
            color: BusinessVisual.tint,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: const EdgeInsets.all(13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  BusinessText.cod,
                  style: TextStyle(color: BusinessVisual.accent),
                ),
                const SizedBox(height: 3),
                Text(
                  businessCurrency(order['cod_collection_amount']),
                  style: const TextStyle(
                    color: BusinessVisual.ink,
                    fontWeight: FontWeight.w800,
                    fontSize: 26,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        for (final (label, value) in [
          ('Phí giao', businessCurrency(order['delivery_fee'])),
          (
            'Phí dịch vụ',
            businessCurrency(order['customer_platform_fee_amount']),
          ),
          (
            'Phương thức',
            businessOrderIsPersonal(order) &&
                    order['payment_method'] == 'wallet'
                ? 'Ví GiaoHang'
                : businessPayment(order['payment_method']),
          ),
        ])
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 10,
              runSpacing: 4,
              children: [
                Text(
                  label,
                  style: const TextStyle(color: BusinessVisual.muted),
                ),
                Text(
                  value,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}
