import 'package:flutter/material.dart';

import '../business_format.dart';

class BusinessWalletCard extends StatelessWidget {
  const BusinessWalletCard({
    super.key,
    required this.balance,
    required this.topup,
    required this.retry,
    required this.resumeTopup,
  });

  final Future<int> balance;
  final VoidCallback topup, retry;
  final bool resumeTopup;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xff30204e), Color(0xff5b3e96)],
      ),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: FutureBuilder(
        future: balance,
        builder: (context, snapshot) {
          final loading = snapshot.connectionState != ConnectionState.done;
          return Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 20,
            runSpacing: 14,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.account_balance_wallet_outlined,
                        color: Color(0xffded3ff),
                        size: 21,
                      ),
                      SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'Ví doanh nghiệp',
                          style: TextStyle(
                            color: Color(0xffeee8ff),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 9),
                  const Text(
                    'Số dư khả dụng',
                    style: TextStyle(color: Color(0xffeee8ff)),
                  ),
                  Text(
                    snapshot.hasData
                        ? businessCurrency(snapshot.requireData)
                        : '—',
                    style: const TextStyle(
                      fontSize: 38,
                      height: 1.15,
                      fontWeight: FontWeight.w800,
                      fontFeatures: [FontFeature.tabularFigures()],
                      color: Colors.white,
                    ),
                  ),
                  if (loading)
                    const Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: Text(
                        'Đang tải số dư…',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  if (snapshot.hasError && !loading)
                    TextButton(
                      onPressed: retry,
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Tải lại số dư'),
                    ),
                ],
              ),
              FilledButton.icon(
                onPressed: topup,
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xff492f78),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
                icon: const Icon(Icons.add_circle_outline_rounded, size: 20),
                label: Text(
                  resumeTopup ? 'Tiếp tục nạp tiền' : 'Nạp tiền qua payOS',
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}
