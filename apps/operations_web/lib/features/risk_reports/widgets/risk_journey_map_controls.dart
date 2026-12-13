import 'package:flutter/material.dart';

import '../../support/widgets/support_work_theme.dart';
import '../constants/risk_journey_strings.dart';
import '../models/risk_journey.dart';
import 'journey_endpoint_pin.dart';

class RiskJourneyMapHeading extends StatelessWidget {
  const RiskJourneyMapHeading({
    required this.samples,
    required this.segments,
    super.key,
  });

  final int samples;
  final int segments;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 14,
      runSpacing: 4,
      children: [
        Semantics(
          header: true,
          child: Text(
            RiskJourneyStrings.gps,
            style: SupportWorkText.sans(fontWeight: FontWeight.w700),
          ),
        ),
        Text(
          RiskJourneyStrings.summary(samples, segments),
          style: SupportWorkText.mono(),
        ),
      ],
    ),
  );
}

class RiskJourneyMapControls extends StatelessWidget {
  const RiskJourneyMapControls({
    required this.points,
    required this.selected,
    required this.onSelect,
    required this.showPickup,
    required this.showDelivery,
    required this.routeColor,
    required this.segments,
    required this.unavailableChunks,
    super.key,
  });

  final List<RiskJourneyPoint> points;
  final int selected;
  final ValueChanged<int> onSelect;
  final bool showPickup;
  final bool showDelivery;
  final Color routeColor;
  final int segments;
  final int unavailableChunks;

  String _time(int index) => RiskJourneyStrings.formatTime(points[index].time);

  @override
  Widget build(BuildContext context) {
    final last = points.length - 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showPickup || showDelivery || points.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            child: Wrap(
              spacing: 16,
              runSpacing: 6,
              children: [
                if (showPickup)
                  _LegendItem(
                    swatch: const JourneyEndpointPin(
                      JourneyEndpoint.pickup,
                      size: 18,
                    ),
                    label: JourneyEndpoint.pickup.label,
                  ),
                if (showDelivery)
                  _LegendItem(
                    swatch: const JourneyEndpointPin(
                      JourneyEndpoint.delivery,
                      size: 18,
                    ),
                    label: JourneyEndpoint.delivery.label,
                  ),
                if (points.isNotEmpty)
                  const _LegendItem(
                    swatch: SizedBox.square(
                      dimension: 14,
                      child: JourneySampleDot(),
                    ),
                    label: RiskJourneyStrings.selected,
                  ),
              ],
            ),
          ),
        if (points.isNotEmpty || unavailableChunks > 0)
          Container(
            decoration: const BoxDecoration(
              color: SupportWorkColors.bgPage,
              border: Border(top: BorderSide(color: SupportWorkColors.border)),
            ),
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (points.isNotEmpty)
                  Wrap(
                    spacing: 20,
                    runSpacing: 8,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _TimeFact(
                        label: RiskJourneyStrings.currentSample,
                        time: _time(selected),
                        highlighted: true,
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: _TimeFact(
                              label: RiskJourneyStrings.lastSample,
                              time: _time(last),
                            ),
                          ),
                          if (last > 0)
                            IconButton(
                              tooltip: RiskJourneyStrings.selectLastSample,
                              onPressed: () => onSelect(last),
                              icon: const Icon(Icons.skip_next_rounded),
                              color: SupportWorkColors.text,
                            ),
                        ],
                      ),
                    ],
                  ),
                if (last > 0)
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      tickMarkShape: SliderTickMarkShape.noTickMark,
                      trackHeight: 4,
                    ),
                    child: Slider(
                      activeColor: routeColor,
                      inactiveColor: SupportWorkColors.borderStrong,
                      value: selected.toDouble(),
                      max: last.toDouble(),
                      divisions: last,
                      label: _time(selected),
                      semanticFormatterCallback: (value) =>
                          _time(value.round()),
                      onChanged: (value) => onSelect(value.round()),
                    ),
                  ),
                if (segments > 1)
                  Text(
                    RiskJourneyStrings.legend,
                    style: SupportWorkText.sans(
                      fontSize: 11.5,
                      color: SupportWorkColors.textSecondary,
                    ),
                  ),
                if (unavailableChunks > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      RiskJourneyStrings.partial(unavailableChunks),
                      style: SupportWorkText.sans(
                        fontSize: 12,
                        color: SupportWorkColors.warning,
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class JourneySampleDot extends StatelessWidget {
  const JourneySampleDot({super.key});

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: const Color(0xFFC2410C),
      border: Border.all(color: Colors.white, width: 2),
      boxShadow: SupportWorkColors.cardShadow,
    ),
  );
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.swatch, required this.label});

  final Widget swatch;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      swatch,
      const SizedBox(width: 5),
      Flexible(
        child: Text(
          label,
          style: SupportWorkText.sans(
            fontSize: 11.5,
            color: SupportWorkColors.textSecondary,
          ),
        ),
      ),
    ],
  );
}

class _TimeFact extends StatelessWidget {
  const _TimeFact({
    required this.label,
    required this.time,
    this.highlighted = false,
  });

  final String label;
  final String time;
  final bool highlighted;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    spacing: 2,
    children: [
      Text(
        label,
        style: SupportWorkText.sans(
          fontSize: 11.5,
          color: SupportWorkColors.textSecondary,
        ),
      ),
      Text(
        time,
        style: SupportWorkText.mono(
          fontSize: 13,
          color: highlighted ? const Color(0xFF075985) : SupportWorkColors.text,
          fontWeight: highlighted ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
    ],
  );
}
