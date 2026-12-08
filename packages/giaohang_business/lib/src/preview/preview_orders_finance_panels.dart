part of 'preview_dashboard.dart';

enum _FinanceMetric { cost, cod, returns }

extension _OrderFinancePanels on _PreviewDashboardState {
  void _showOrderPhase(BusinessOrderPhase? phase) => _showDetails(() {
    _phase = phase;
    _bucket = null;
    _findCode = '';
    _more = false;
  });

  void _showFinanceMetric(_FinanceMetric metric) => _showDetails(() {
    _financeMetric = metric;
    _bucket = null;
    _more = false;
  });

  _Dashboard _orders(List<PreviewOrder> orders, List<PreviewBucket> buckets) {
    final counts = {
      for (final phase in _PreviewDashboardState.phases.keys)
        phase: orders.where((row) => row.phase == phase).length,
    };
    final visible = _filterBucket(orders, buckets)
        .where(
          (row) =>
              (_phase == null || row.phase == _phase) &&
              row.code.toLowerCase().contains(_findCode.toLowerCase()),
        )
        .toList();
    return (
      metrics: [
        (
          label: 'Đơn đã tạo',
          value: '${orders.length}',
          note: 'Trong kỳ',
          icon: BusinessGlyph.parcel,
          colors: BusinessTilePalette.blue,
          selected: _phase == null,
          open: () => _showOrderPhase(null),
        ),
        (
          label: 'Đã giao',
          value: '${counts[BusinessOrderPhase.delivered]}',
          note: 'Hoàn tất giao',
          icon: BusinessGlyph.delivered,
          colors: BusinessTilePalette.green,
          selected: _phase == BusinessOrderPhase.delivered,
          open: () => _showOrderPhase(BusinessOrderPhase.delivered),
        ),
        (
          label: 'Hoàn hàng',
          value: '${counts[BusinessOrderPhase.returns]}',
          note: 'Trong danh sách đơn',
          icon: BusinessGlyph.returnParcel,
          colors: BusinessTilePalette.amber,
          selected: _phase == BusinessOrderPhase.returns,
          open: () => _showOrderPhase(BusinessOrderPhase.returns),
        ),
        (
          label: 'Đang xử lý',
          value: '${counts[BusinessOrderPhase.open]}',
          note: 'Chưa hoàn tất',
          icon: BusinessGlyph.truck,
          colors: BusinessTilePalette.violet,
          selected: _phase == BusinessOrderPhase.open,
          open: () => _showOrderPhase(BusinessOrderPhase.open),
        ),
      ],
      main: _barCard(
        title: 'Đơn tạo theo thời gian',
        note: 'Chọn cột để lọc danh sách bên dưới',
        primary: 'Số đơn',
        points: [
          for (final bucket in buckets)
            (label: bucket.label, primary: bucket.rows.length, secondary: 0),
        ],
        select: true,
      ),
      aside: BusinessChartCard(
        tinted: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const BusinessChartTitle('Tình trạng đơn'),
            const SizedBox(height: 10),
            BusinessDonut(
              slices: [
                for (final phase in _PreviewDashboardState.phases.entries)
                  (
                    label: phase.key.label,
                    value: counts[phase.key]!,
                    color: phase.value,
                  ),
              ],
              centerValue: '${orders.length}',
              centerLabel: 'đơn trong kỳ',
              selected: _phase == null
                  ? null
                  : _PreviewDashboardState.phases.keys.toList().indexOf(
                      _phase!,
                    ),
              onSelect: (index) => _change(() {
                final phase = _PreviewDashboardState.phases.keys.elementAt(
                  index,
                );
                _phase = _phase == phase ? null : phase;
                _more = false;
              }),
            ),
          ],
        ),
      ),
      table: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_phase != null || _bucket != null || _findCode.isNotEmpty)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => _change(() {
                  _phase = null;
                  _bucket = null;
                  _findCode = '';
                  _more = false;
                }),
                icon: const Icon(Icons.filter_alt_off_outlined),
                label: Text(
                  [
                    'Bỏ lọc',
                    if (_phase != null) _phase!.label,
                    if (_bucket != null) buckets[_bucket!].label,
                    if (_findCode.isNotEmpty) _findCode,
                  ].join(' · '),
                ),
              ),
            ),
          _orderTable('Danh sách đơn', visible),
        ],
      ),
    );
  }

  _Dashboard _finance(List<PreviewOrder> orders, List<PreviewBucket> buckets) {
    final cost = PreviewData.cost(orders), cod = PreviewData.cod(orders);
    final returned = PreviewData.cost(
      orders.where((row) => row.phase == BusinessOrderPhase.returns),
    );
    final visible = _filterBucket(orders, buckets)
        .where(
          (row) => switch (_financeMetric) {
            _FinanceMetric.cost => row.cost > 0,
            _FinanceMetric.cod => row.cod > 0,
            _FinanceMetric.returns => row.phase == BusinessOrderPhase.returns,
            null => row.cost > 0 || row.cod > 0,
          },
        )
        .toList();
    return (
      metrics: [
        (
          label: 'Chi phí giao hàng',
          value: businessCurrency(cost),
          note: 'Dịch vụ hoàn tất trong kỳ',
          icon: BusinessGlyph.receipt,
          colors: BusinessTilePalette.blue,
          selected: _financeMetric == _FinanceMetric.cost,
          open: () => _showFinanceMetric(_FinanceMetric.cost),
        ),
        (
          label: 'COD thu hộ',
          value: businessCurrency(cod),
          note: 'Đơn đã giao',
          icon: BusinessGlyph.wallet,
          colors: BusinessTilePalette.cyan,
          selected: _financeMetric == _FinanceMetric.cod,
          open: () => _showFinanceMetric(_FinanceMetric.cod),
        ),
        (
          label: 'Chi phí đơn hoàn',
          value: businessCurrency(returned),
          note: 'Đã nằm trong tổng chi phí',
          icon: BusinessGlyph.returnParcel,
          colors: BusinessTilePalette.amber,
          selected: _financeMetric == _FinanceMetric.returns,
          open: () => _showFinanceMetric(_FinanceMetric.returns),
        ),
      ],
      main: _barCard(
        title: 'Chi phí và COD theo thời gian',
        note: 'Giá trị bằng đồng · Chọn cột để xem chi tiết',
        primary: 'Chi phí',
        secondary: 'COD',
        points: [
          for (final bucket in buckets)
            (
              label: bucket.label,
              primary: PreviewData.cost(bucket.rows),
              secondary: PreviewData.cod(bucket.rows),
            ),
        ],
        select: true,
      ),
      aside: BusinessChartCard(
        tinted: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const BusinessChartTitle(
              'Cơ cấu chi phí',
              note: 'Chi phí dịch vụ trong kỳ',
            ),
            const SizedBox(height: 16),
            BusinessDonut(
              slices: [
                (
                  label: 'Đơn đã giao',
                  value: cost - returned,
                  color: BusinessVisual.aqua,
                ),
                (
                  label: 'Đơn hoàn hàng',
                  value: returned,
                  color: const Color(0xfff1bc60),
                ),
              ],
              centerValue: chartAmount(cost),
              centerLabel: 'đồng',
              money: true,
            ),
          ],
        ),
      ),
      table: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_financeMetric != null || _bucket != null)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => _change(() {
                  _financeMetric = null;
                  _bucket = null;
                  _more = false;
                }),
                icon: const Icon(Icons.filter_alt_off_outlined),
                label: const Text('Bỏ lọc'),
              ),
            ),
          _orderTable(
            switch (_financeMetric) {
              _FinanceMetric.cost => 'Đơn có chi phí',
              _FinanceMetric.cod => 'Đơn có COD thu hộ',
              _FinanceMetric.returns => 'Chi phí đơn hoàn hàng',
              null => 'Chi phí và COD theo đơn',
            },
            visible,
            finance: true,
            titleFilter: _bucket == null ? null : buckets[_bucket!].label,
          ),
        ],
      ),
    );
  }
}
