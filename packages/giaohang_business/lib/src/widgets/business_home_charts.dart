import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../business_format.dart';
import '../business_sections.dart';
import '../data/business_repository.dart';
import 'business_charts.dart';
import 'business_color_tile.dart';

typedef BusinessSectionLink =
    void Function(BusinessSection, Map<String, String>);

class BusinessHomeCharts extends StatelessWidget {
  const BusinessHomeCharts({
    super.key,
    required this.counts,
    required this.money,
    required this.previous,
    required this.workspace,
    required this.open,
  });

  final BusinessOrderCounts? counts;
  final BusinessMoney? money, previous;
  final BusinessWorkspace? workspace;
  final BusinessSectionLink open;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        const gap = 12.0;
        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        final width = box.maxWidth / scale;
        final columns = width >= 1100
            ? 4
            : width >= 620
            ? 2
            : 1;
        final panelWidth = (box.maxWidth - (columns - 1) * gap) / columns;
        final panels = [
          _people(),
          _orders(twoAcross: panelWidth / scale >= 242),
          _finance(),
          _reports(),
        ];
        return Column(
          children: [
            for (var start = 0; start < panels.length; start += columns) ...[
              if (start > 0) const SizedBox(height: gap),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var col = 0; col < columns; col++) ...[
                      if (col > 0) const SizedBox(width: gap),
                      Expanded(child: panels[start + col]),
                    ],
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _people() {
    final members = workspace?.members;
    return _SectionCard(
      section: BusinessSection.people,
      title: 'Nhân sự',
      colors: BusinessTilePalette.blue,
      open: () => open(BusinessSection.people, {}),
      children: [
        _SummaryLine(
          label: 'Đang hoạt động',
          value: businessValue(
            members?.where((m) => m.status == 'active').length,
          ),
          color: BusinessTilePalette.blue.accent,
          open: () => open(BusinessSection.people, {}),
        ),
        _SummaryLine(
          label: BusinessText.pendingInvites,
          value: businessValue(
            members?.where((m) => m.status == 'pending').length,
          ),
          color: BusinessTilePalette.amber.accent,
          open: () => open(BusinessSection.people, {'tab': 'pending'}),
        ),
      ],
    );
  }

  Widget _orders({required bool twoAcross}) {
    final data = counts;
    final statuses = [
      for (final phase in BusinessOrderPhase.values)
        if (phase != BusinessOrderPhase.other ||
            (data?.byPhase[phase] ?? 0) > 0)
          _SummaryLine(
            label: phase.label,
            value: data == null ? '—' : '${data.byPhase[phase] ?? 0}',
            color: _phaseColor(phase),
            compact: twoAcross,
            open: () => open(BusinessSection.orders, {'status': phase.name}),
          ),
    ];
    return _SectionCard(
      section: BusinessSection.orders,
      title: 'Đơn hàng',
      colors: BusinessTilePalette.green,
      open: () => open(BusinessSection.orders, {}),
      children: [
        if (data != null && data.total > 0)
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 6),
            child: ExcludeSemantics(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(5),
                child: SizedBox(
                  height: 6,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final phase in BusinessOrderPhase.values)
                        if ((data.byPhase[phase] ?? 0) > 0)
                          Expanded(
                            flex: data.byPhase[phase]!,
                            child: ColoredBox(color: _phaseColor(phase)),
                          ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        if (twoAcross)
          for (var index = 0; index < statuses.length; index += 2)
            Row(
              children: [
                Expanded(child: statuses[index]),
                const SizedBox(width: 4),
                Expanded(
                  child: index + 1 < statuses.length
                      ? statuses[index + 1]
                      : const SizedBox(),
                ),
              ],
            )
        else
          ...statuses,
      ],
    );
  }

  Widget _finance() => _SectionCard(
    section: BusinessSection.finance,
    title: 'Tài chính',
    colors: BusinessTilePalette.amber,
    open: () => open(BusinessSection.finance, {}),
    children: [
      _SummaryLine(
        label: BusinessText.serviceCost,
        value: businessCurrency(money?.cost),
        color: BusinessTilePalette.amber.accent,
        open: () => open(BusinessSection.finance, {'view': 'cost'}),
      ),
      _SummaryLine(
        label: BusinessText.cod,
        value: businessCurrency(money?.cod),
        color: BusinessTilePalette.green.accent,
        open: () => open(BusinessSection.finance, {'view': 'cod'}),
      ),
    ],
  );

  Widget _reports() {
    final current = money?.cost, prior = previous?.cost;
    final peak = math.max(1, math.max(current ?? 0, prior ?? 0));
    return _SectionCard(
      section: BusinessSection.reports,
      title: BusinessSection.reports.label,
      colors: BusinessTilePalette.violet,
      open: () => open(BusinessSection.reports, {}),
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(8, 6, 8, 5),
          child: Text(
            BusinessText.serviceCost,
            style: TextStyle(color: BusinessVisual.muted, fontSize: 13),
          ),
        ),
        _ComparisonLine('Kỳ này', current, peak, BusinessVisual.accent),
        _ComparisonLine('Kỳ trước', prior, peak, const Color(0xffa48bcf)),
      ],
    );
  }
}

Color _phaseColor(BusinessOrderPhase phase) => switch (phase) {
  BusinessOrderPhase.open => BusinessTilePalette.violet.accent,
  BusinessOrderPhase.delivered => BusinessTilePalette.green.accent,
  BusinessOrderPhase.returns => BusinessTilePalette.amber.accent,
  BusinessOrderPhase.cancelled => const Color(0xffaf5364),
  BusinessOrderPhase.other => BusinessVisual.muted,
};

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.section,
    required this.title,
    required this.colors,
    required this.open,
    required this.children,
  });

  final BusinessSection section;
  final String title;
  final BusinessTilePalette colors;
  final VoidCallback open;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(17),
      side: const BorderSide(color: BusinessVisual.line),
    ),
    clipBehavior: Clip.antiAlias,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Ink(
          color: colors.surface,
          child: InkWell(
            onTap: open,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              child: Row(
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: colors.tint,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Icon(section.icon, size: 20, color: colors.ink),
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(
                        color: colors.ink,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(
                    Icons.arrow_outward_rounded,
                    size: 16,
                    color: colors.ink,
                  ),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ],
    ),
  );
}

class _SummaryLine extends StatelessWidget {
  const _SummaryLine({
    required this.label,
    required this.value,
    required this.color,
    this.open,
    this.compact = false,
  });

  final String label, value;
  final Color color;
  final VoidCallback? open;
  final bool compact;

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(8),
    onTap: open,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: compact
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    children: [
                      Icon(Icons.circle, size: 7, color: color),
                      const SizedBox(width: 6),
                      Flexible(child: _value(TextAlign.start)),
                    ],
                  ),
                  Text(label, style: const TextStyle(fontSize: 12)),
                ],
              )
            : Row(
                children: [
                  Icon(Icons.circle, size: 7, color: color),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(label, style: const TextStyle(fontSize: 13)),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: _value(TextAlign.end),
                    ),
                  ),
                ],
              ),
      ),
    ),
  );

  Widget _value(TextAlign alignment) => Text(
    value,
    textAlign: alignment,
    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
  );
}

class _ComparisonLine extends StatelessWidget {
  const _ComparisonLine(this.label, this.amount, this.peak, this.color);

  final String label;
  final int? amount;
  final int peak;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 8,
          runSpacing: 4,
          children: [
            Text(label, style: const TextStyle(color: BusinessVisual.muted)),
            Text(
              businessCurrency(amount),
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ],
        ),
        if (amount != null) ...[
          const SizedBox(height: 6),
          ExcludeSemantics(
            child: LinearProgressIndicator(
              value: (amount! / peak).clamp(0.0, 1.0),
              minHeight: 5,
              borderRadius: BorderRadius.circular(4),
              color: color,
              backgroundColor: BusinessVisual.tint,
            ),
          ),
        ],
      ],
    ),
  );
}
