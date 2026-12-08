import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../business_sections.dart';
import 'business_charts.dart';

enum _AccountDestination {
  overview,
  people,
  orders,
  finance,
  reports,
  account,
  logout,
}

class BusinessAccountMenu extends StatelessWidget {
  const BusinessAccountMenu({
    super.key,
    required this.signOut,
    required this.period,
    required this.showLabel,
    this.active,
    this.accountLocation,
  });

  final Future<void> Function() signOut;
  final BusinessPeriod period;
  final bool showLabel;
  final BusinessSection? active;
  final String? accountLocation;

  static const _sections = {
    BusinessSection.people: _AccountDestination.people,
    BusinessSection.orders: _AccountDestination.orders,
    BusinessSection.finance: _AccountDestination.finance,
    BusinessSection.reports: _AccountDestination.reports,
  };

  Future<void> _select(BuildContext context, _AccountDestination item) async {
    if (item == _AccountDestination.logout) {
      try {
        await signOut();
      } catch (_) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Không đăng xuất được. Hãy thử lại.')),
          );
        }
      }
      return;
    }
    if (item == _AccountDestination.overview) {
      context.go(businessHomePath);
    } else if (item == _AccountDestination.account) {
      context.go(accountLocation!);
    } else {
      final section = _sections.entries
          .firstWhere((entry) => entry.value == item)
          .key;
      context.go(section.location({'period': period.name}));
    }
  }

  @override
  Widget build(BuildContext context) => Material(
    color: BusinessVisual.tint,
    shape: const StadiumBorder(side: BorderSide(color: BusinessVisual.line)),
    clipBehavior: Clip.antiAlias,
    child: PopupMenuButton<_AccountDestination>(
      tooltip: BusinessText.owner,
      position: PopupMenuPosition.under,
      offset: const Offset(0, 6),
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 8,
      constraints: const BoxConstraints(minWidth: 254, maxWidth: 300),
      menuPadding: const EdgeInsets.all(7),
      padding: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: BusinessVisual.line),
      ),
      onSelected: (item) => _select(context, item),
      itemBuilder: (_) => [
        _entry(
          _AccountDestination.overview,
          BusinessText.title,
          Icons.space_dashboard_outlined,
          selected: active == null,
        ),
        for (final section in BusinessSection.values)
          _entry(
            _sections[section]!,
            section.label,
            section.icon,
            selected: active == section,
          ),
        const PopupMenuDivider(),
        if (accountLocation != null)
          _entry(
            _AccountDestination.account,
            'Tài khoản GiaoHang',
            Icons.manage_accounts_outlined,
          ),
        _entry(
          _AccountDestination.logout,
          'Đăng xuất',
          Icons.logout_rounded,
          color: const Color(0xff9b364d),
        ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircleAvatar(
              radius: 16,
              backgroundColor: BusinessVisual.tintActive,
              foregroundColor: BusinessVisual.accent,
              child: Icon(Icons.person_outline_rounded, size: 18),
            ),
            if (showLabel) ...[
              const SizedBox(width: 8),
              const Text(
                BusinessText.owner,
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
            const SizedBox(width: 4),
            const Icon(
              Icons.expand_more,
              size: 18,
              color: BusinessVisual.accent,
            ),
          ],
        ),
      ),
    ),
  );

  PopupMenuItem<_AccountDestination> _entry(
    _AccountDestination value,
    String label,
    IconData icon, {
    bool selected = false,
    Color color = BusinessVisual.ink,
  }) => PopupMenuItem(
    value: value,
    padding: EdgeInsets.zero,
    child: Semantics(
      selected: selected,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? BusinessVisual.tint : null,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 20,
              color: selected ? BusinessVisual.accent : color,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: selected ? BusinessVisual.accent : color,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
            if (selected) ...[
              const SizedBox(width: 6),
              const Icon(
                Icons.check_rounded,
                size: 18,
                color: BusinessVisual.accent,
              ),
            ],
          ],
        ),
      ),
    ),
  );
}
