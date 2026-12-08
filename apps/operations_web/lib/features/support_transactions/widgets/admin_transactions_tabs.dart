import 'package:flutter/material.dart';

import '../../support_reviews/twin/review_hud_theme.dart';
import '../constants/platform_fee_strings.dart';

class AdminTransactionsTabs extends StatefulWidget {
  const AdminTransactionsTabs({
    required this.transactions,
    required this.buildFeeReport,
    super.key,
  });

  final Widget transactions;
  final WidgetBuilder buildFeeReport;

  @override
  State<AdminTransactionsTabs> createState() => _AdminTransactionsTabsState();
}

class _AdminTransactionsTabsState extends State<AdminTransactionsTabs> {
  int _index = 0;
  bool _openedReport = false;

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 2,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            dividerColor: ReviewHudColors.border,
            onTap: (index) => setState(() {
              _index = index;
              _openedReport = _openedReport || index == 1;
            }),
            tabs: const [
              Tab(text: PlatformFeeStrings.transactions),
              Tab(text: PlatformFeeStrings.title),
            ],
          ),
        ),
        Expanded(
          child: IndexedStack(
            index: _index,
            sizing: StackFit.expand,
            children: [
              widget.transactions,
              if (_openedReport) Builder(builder: widget.buildFeeReport),
            ],
          ),
        ),
      ],
    ),
  );
}
