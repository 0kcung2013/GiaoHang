import 'package:flutter/material.dart';

import '../business_format.dart';
import '../business_sections.dart';
import '../data/business_repository.dart';
import 'business_charts.dart';
import 'business_metric_icon.dart';

class BusinessOrderHeader extends StatelessWidget {
  const BusinessOrderHeader({
    super.key,
    required this.order,
    required this.creator,
    required this.actions,
  });

  final BusinessRow order;
  final String? creator;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      border: Border.all(color: BusinessVisual.line),
      borderRadius: BorderRadius.circular(20),
      gradient: const LinearGradient(
        begin: AlignmentDirectional.topStart,
        end: AlignmentDirectional.bottomEnd,
        colors: [Colors.white, Color(0xffeee7fb)],
      ),
    ),
    child: LayoutBuilder(
      builder: (context, box) {
        final wide =
            box.maxWidth >= MediaQuery.textScalerOf(context).scale(690);
        return Padding(
          padding: EdgeInsets.all(wide ? 24 : 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 16,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        SelectableText(
                          businessOrderTitle(order),
                          style: TextStyle(
                            fontSize: wide ? 40 : 32,
                            height: 1.12,
                            letterSpacing: -.9,
                            fontWeight: FontWeight.w800,
                            color: BusinessVisual.ink,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        _OrderStatus(order['status']),
                        if (businessOrderIsPersonal(order))
                          const Text(
                            BusinessText.personalOrder,
                            style: TextStyle(color: BusinessVisual.muted),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 16,
                      runSpacing: 7,
                      children: [
                        _OrderMeta(
                          icon: Icons.schedule_rounded,
                          label: 'Tạo lúc ${businessWhen(order['created_at'])}',
                        ),
                        if (creator case final name?)
                          _OrderMeta(
                            icon: Icons.person_outline_rounded,
                            label: name,
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Wrap(spacing: 8, runSpacing: 8, children: actions),
                  ],
                ),
              ),
              if (wide) ...[
                const SizedBox(width: 24),
                const ExcludeSemantics(child: _ParcelArtwork()),
              ],
            ],
          ),
        );
      },
    ),
  );
}

class _OrderStatus extends StatelessWidget {
  const _OrderStatus(this.status);

  final Object? status;

  @override
  Widget build(BuildContext context) {
    final (ink, background, icon) = switch (status) {
      'cancelled' => (
        const Color(0xff922d49),
        const Color(0xffffe9ef),
        Icons.cancel_outlined,
      ),
      'delivered' => (
        const Color(0xff17644e),
        const Color(0xffe3f5ec),
        Icons.check_circle_outline_rounded,
      ),
      'return_approved' || 'returning' || 'returned' || 'risk_hold' => (
        const Color(0xff85510c),
        const Color(0xffffefd9),
        Icons.assignment_return_outlined,
      ),
      'delivering' || 'picking_up' => (
        const Color(0xff285b89),
        const Color(0xffe4f2ff),
        Icons.local_shipping_outlined,
      ),
      _ => (
        BusinessVisual.accent,
        BusinessVisual.tintActive,
        Icons.schedule_rounded,
      ),
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 17, color: ink),
            const SizedBox(width: 7),
            Flexible(
              child: Text(
                businessOrderStatus(status),
                style: TextStyle(color: ink, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrderMeta extends StatelessWidget {
  const _OrderMeta({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 17, color: BusinessVisual.accent),
      const SizedBox(width: 6),
      Flexible(
        child: Text(label, style: const TextStyle(color: BusinessVisual.muted)),
      ),
    ],
  );
}

class _ParcelArtwork extends StatelessWidget {
  const _ParcelArtwork();

  @override
  Widget build(BuildContext context) => Container(
    width: 148,
    height: 128,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: .45),
      border: Border.all(color: Colors.white.withValues(alpha: .75)),
      borderRadius: BorderRadius.circular(28),
    ),
    child: const BusinessMetricIcon(icon: BusinessGlyph.parcel, size: 92),
  );
}
