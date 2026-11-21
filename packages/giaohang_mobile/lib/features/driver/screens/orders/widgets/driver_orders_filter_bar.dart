import 'package:flutter/material.dart';

import '../../widgets/driver_tab_selector.dart';
import '../utils/driver_order_filter.dart';

class DriverOrdersFilterBar extends StatelessWidget {
  const DriverOrdersFilterBar({
    super.key,
    required this.selectedFilter,
    required this.onChanged,
    required this.counts,
    this.filters = DriverOrderFilter.values,
  });

  final DriverOrderFilter selectedFilter;
  final ValueChanged<DriverOrderFilter> onChanged;
  final Map<DriverOrderFilter, int> counts;
  final List<DriverOrderFilter> filters;

  @override
  Widget build(BuildContext context) {
    return DriverTabSelector(
      labels: {for (final filter in filters) filter: filter.label},
      selected: selectedFilter,
      counts: counts,
      onChanged: onChanged,
    );
  }
}
