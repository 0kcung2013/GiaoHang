import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../business_sections.dart';
import 'business_charts.dart';

const _assetWidth = 1774.0;
const _assetHeight = 887.0;
const _art = 'assets/business/business_campus_route.webp';
const _lavender = Color(0xffe6e0fa);
const _places = <BusinessSection, ({Rect area, Rect crop, String name})>{
  BusinessSection.people: (
    area: Rect.fromLTRB(.022, .410, .269, .973),
    crop: Rect.fromLTRB(.030, .414, .272, .903),
    name: 'Nhân sự',
  ),
  BusinessSection.orders: (
    area: Rect.fromLTRB(.269, .209, .490, .682),
    crop: Rect.fromLTRB(.258, .208, .490, .607),
    name: 'Đơn hàng',
  ),
  BusinessSection.finance: (
    area: Rect.fromLTRB(.494, .401, .734, .902),
    crop: Rect.fromLTRB(.486, .397, .738, .836),
    name: 'Tài chính',
  ),
  BusinessSection.reports: (
    area: Rect.fromLTRB(.738, .096, .982, .601),
    crop: Rect.fromLTRB(.722, .093, .974, .528),
    name: 'Báo cáo & Bảng kê',
  ),
};

class BusinessCampusMap extends StatelessWidget {
  const BusinessCampusMap({super.key, required this.open});
  final ValueChanged<BusinessSection> open;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final textSize = MediaQuery.textScalerOf(context).scale(15);
      if (box.maxWidth < 760 || textSize > 21) {
        return _MobileCampus(open: open);
      }
      final viewport = MediaQuery.sizeOf(context);
      final artWidth = math.min(
        box.maxWidth,
        math.min(1120.0, math.max(790.0, (viewport.height - 258) * 2)),
      );
      final artHeight = artWidth / 2;
      return ColoredBox(
        color: _lavender,
        child: Center(
          child: SizedBox(
            width: artWidth,
            height: artHeight,
            child: Stack(
              children: [
                Positioned.fill(child: _artwork()),
                for (final section in BusinessSection.values)
                  Positioned.fromRect(
                    rect: _scale(_places[section]!.area, artWidth, artHeight),
                    child: _MapLink(
                      section: section,
                      open: () => open(section),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _MapLink extends StatelessWidget {
  const _MapLink({required this.section, required this.open});
  final BusinessSection section;
  final VoidCallback open;

  @override
  Widget build(BuildContext context) => Material(
    type: MaterialType.transparency,
    child: InkWell(
      key: ValueKey('campus-${section.segment}'),
      onTap: open,
      mouseCursor: SystemMouseCursors.click,
      borderRadius: BorderRadius.circular(14),
      hoverColor: const Color(0x16ffffff),
      focusColor: const Color(0x337074b5),
      child: Align(
        alignment: Alignment.bottomCenter,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: const Color(0xffd7cdf4)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x22423178),
                offset: Offset(0, 3),
                blurRadius: 9,
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            child: _PlaceLabel(section),
          ),
        ),
      ),
    ),
  );
}

class _MobileCampus extends StatelessWidget {
  const _MobileCampus({required this.open});
  final ValueChanged<BusinessSection> open;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      const spacing = 10.0;
      final columns =
          box.maxWidth >= 300 &&
              MediaQuery.textScalerOf(context).scale(15) <= 21
          ? 2
          : 1;
      final width = (box.maxWidth - (columns - 1) * spacing) / columns;
      return Wrap(
        spacing: spacing,
        runSpacing: spacing,
        children: [
          for (final section in BusinessSection.values)
            SizedBox(
              width: width,
              child: Material(
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                  side: const BorderSide(color: BusinessVisual.line),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  key: ValueKey('campus-${section.segment}'),
                  onTap: () => open(section),
                  mouseCursor: SystemMouseCursors.click,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        height: 112,
                        child: _CampusCrop(_places[section]!.crop),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 12,
                        ),
                        child: _PlaceLabel(section),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );
}

class _CampusCrop extends StatelessWidget {
  const _CampusCrop(this.crop);
  final Rect crop;

  @override
  Widget build(BuildContext context) {
    final source = _scale(crop, _assetWidth, _assetHeight);
    return ColoredBox(
      color: _lavender,
      child: FittedBox(
        fit: BoxFit.contain,
        child: SizedBox.fromSize(
          size: source.size,
          child: Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              Positioned(
                left: -source.left,
                top: -source.top,
                width: _assetWidth,
                height: _assetHeight,
                child: _artwork(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlaceLabel extends StatelessWidget {
  const _PlaceLabel(this.section);
  final BusinessSection section;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Flexible(
        child: Text(
          _places[section]!.name,
          style: const TextStyle(
            color: BusinessVisual.ink,
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      const SizedBox(width: 7),
      const Icon(
        Icons.arrow_forward_rounded,
        color: BusinessVisual.accent,
        size: 17,
      ),
    ],
  );
}

Widget _artwork() => Image.asset(
  _art,
  package: 'giaohang_business',
  fit: BoxFit.fill,
  excludeFromSemantics: true,
  errorBuilder: (_, _, _) => const ColoredBox(color: _lavender),
);

Rect _scale(Rect rect, double width, double height) => Rect.fromLTRB(
  rect.left * width,
  rect.top * height,
  rect.right * width,
  rect.bottom * height,
);
