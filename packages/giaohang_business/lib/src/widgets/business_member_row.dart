import 'package:flutter/material.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import 'business_frame.dart';

class BusinessMemberRow extends StatelessWidget {
  const BusinessMemberRow({
    required this.member,
    required this.busy,
    required this.openProfile,
    this.openOrders,
    this.revoke,
  });
  final BusinessMembership member;
  final bool busy;
  final VoidCallback openProfile;
  final VoidCallback? openOrders, revoke;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const CircleAvatar(
              backgroundColor: BusinessPalette.mint,
              foregroundColor: BusinessPalette.green,
              child: Icon(Icons.person_outline),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (member.memberName case final name?)
                    Text(
                      name,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  SelectableText(member.email),
                ],
              ),
            ),
            if (busy)
              const SizedBox.square(
                dimension: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
          ],
        ),
        Wrap(
          alignment: WrapAlignment.end,
          spacing: 8,
          children: [
            TextButton(onPressed: openProfile, child: const Text('Hồ sơ')),
            if (openOrders != null)
              TextButton(onPressed: openOrders, child: const Text('Xem đơn')),
            if (revoke != null)
              OutlinedButton(
                onPressed: busy ? null : revoke,
                child: Text(
                  member.status == 'pending' ? 'Hủy lời mời' : 'Thu hồi',
                ),
              ),
          ],
        ),
        const Divider(color: BusinessPalette.line),
      ],
    ),
  );
}
