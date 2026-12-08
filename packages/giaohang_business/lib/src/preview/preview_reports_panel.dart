part of 'preview_dashboard.dart';

extension _ReportsPanel on _PreviewDashboardState {
  _Dashboard _reports(List<PreviewOrder> orders, List<PreviewBucket> buckets) {
    final cost = PreviewData.cost(orders), cod = PreviewData.cod(orders);
    return (
      metrics: [
        (
          label: 'Chi phí bạn chịu',
          value: businessCurrency(cost),
          note: 'Dịch vụ đã hoàn tất',
          icon: BusinessGlyph.receipt,
          colors: BusinessTilePalette.blue,
          selected: false,
          open: null,
        ),
        (
          label: 'COD của đơn đã giao',
          value: businessCurrency(cod),
          note: 'Từ đơn đã giao',
          icon: BusinessGlyph.wallet,
          colors: BusinessTilePalette.cyan,
          selected: false,
          open: null,
        ),
        (
          label: 'Đơn trong bảng kê',
          value: '${orders.length}',
          note: 'Theo thời điểm tạo',
          icon: BusinessGlyph.report,
          colors: BusinessTilePalette.violet,
          selected: false,
          open: () => _showDetails(),
        ),
      ],
      main: _barCard(
        title: 'Chi phí theo thời gian',
        note: 'Phí người gửi chịu · Đơn vị đồng',
        primary: 'Chi phí',
        points: [
          for (final bucket in buckets)
            (
              label: bucket.label,
              primary: PreviewData.cost(bucket.rows),
              secondary: 0,
            ),
        ],
      ),
      aside: _barCard(
        title: 'COD theo thời gian',
        note: 'Tiền thu hộ từ đơn đã giao · Đơn vị đồng',
        primary: 'COD',
        points: [
          for (final bucket in buckets)
            (
              label: bucket.label,
              primary: PreviewData.cod(bucket.rows),
              secondary: 0,
            ),
        ],
      ),
      table: PreviewDetailsTable(
        title: 'Bảng kê theo thời gian',
        headers: ['Mốc thời gian', 'Số đơn', 'Chi phí', 'COD'],
        rows: [
          for (final bucket in buckets)
            (
              cells: [
                bucket.label,
                '${bucket.rows.length}',
                businessCurrency(PreviewData.cost(bucket.rows)),
                businessCurrency(PreviewData.cod(bucket.rows)),
              ],
              open: () =>
                  showPreviewDetail(context, 'Bảng kê · ${bucket.label}', {
                    'Đơn đã tạo': '${bucket.rows.length}',
                    'Chi phí': businessCurrency(PreviewData.cost(bucket.rows)),
                    'COD': businessCurrency(PreviewData.cod(bucket.rows)),
                  }),
            ),
        ],
      ),
    );
  }
}
