part of 'preview_dashboard.dart';

extension _PeoplePanel on _PreviewDashboardState {
  _Dashboard _people(List<PreviewOrder> orders) {
    final totals = {
      for (final person in PreviewData.people)
        person: orders.where((row) => row.person == person).length,
    };
    final ranked = totals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final peak = ranked.first.value;
    final members = _person == null
        ? ranked
        : ranked.where((row) => row.key == _person);
    return (
      metrics: [
        (
          label: 'Đang hoạt động',
          value: '${PreviewData.people.length}',
          note: 'Nhân viên',
          icon: BusinessGlyph.team,
          colors: BusinessTilePalette.blue,
          selected: !_pending,
          open: () => _showDetails(() {
            _pending = false;
            _person = null;
          }),
        ),
        (
          label: 'Lời mời đang chờ',
          value: '${PreviewData.pendingEmails.length}',
          note: 'Chưa chấp nhận',
          icon: BusinessGlyph.invite,
          colors: BusinessTilePalette.amber,
          selected: _pending,
          open: () => _showDetails(() {
            _pending = true;
            _person = null;
          }),
        ),
        (
          label: 'Đơn do nhân viên tạo',
          value: '${orders.length}',
          note: 'Trong kỳ',
          icon: BusinessGlyph.parcel,
          colors: BusinessTilePalette.green,
          selected: false,
          open: () => context.go(
            BusinessSection.orders.location({'period': widget.period.name}),
          ),
        ),
      ],
      main: BusinessChartCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const BusinessChartTitle(
              'Số đơn theo nhân viên',
              note: 'Chọn một người để xem hoạt động',
            ),
            const SizedBox(height: 8),
            for (final row in ranked)
              InkWell(
                onTap: () => _change(() {
                  _person = _person == row.key ? null : row.key;
                  _pending = false;
                }),
                borderRadius: BorderRadius.circular(6),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      SizedBox(width: 92, child: Text(row.key)),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            minHeight: 9,
                            value: peak == 0 ? 0 : row.value / peak,
                            color: _person == row.key
                                ? BusinessVisual.ink
                                : BusinessVisual.accent,
                            backgroundColor: BusinessVisual.background,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 42,
                        child: Text(
                          '${row.value}',
                          textAlign: TextAlign.end,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
      aside: BusinessChartCard(
        tinted: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const BusinessChartTitle('Thành viên & lời mời'),
            const SizedBox(height: 16),
            BusinessDonut(
              slices: [
                (
                  label: 'Đang hoạt động',
                  value: PreviewData.people.length,
                  color: BusinessVisual.aqua,
                ),
                (
                  label: 'Chờ chấp nhận',
                  value: PreviewData.pendingEmails.length,
                  color: const Color(0xfff1bc60),
                ),
              ],
              centerValue: '${PreviewData.people.length}',
              centerLabel: 'nhân viên',
              selected: _pending ? 1 : 0,
              onSelect: (index) => _change(() {
                _pending = index == 1;
                _person = null;
              }),
            ),
          ],
        ),
      ),
      table: PreviewDetailsTable(
        title: _pending ? 'Lời mời đang chờ' : 'Hoạt động nhân viên',
        action: OutlinedButton(
          onPressed: () => _change(() {
            _pending = !_pending;
            _person = null;
          }),
          child: Text(_pending ? 'Xem nhân viên' : 'Xem lời mời'),
        ),
        headers: _pending
            ? ['Email', 'Trạng thái']
            : ['Nhân viên', 'Đơn đã tạo', 'Đã giao'],
        rows: _pending
            ? [
                for (final email in PreviewData.pendingEmails)
                  (cells: [email, 'Chờ chấp nhận'], open: null),
              ]
            : [
                for (final member in members)
                  (
                    cells: [
                      member.key,
                      '${member.value}',
                      '${orders.where((row) => row.person == member.key && row.phase == BusinessOrderPhase.delivered).length}',
                    ],
                    open: () => showPreviewDetail(context, member.key, {
                      'Trạng thái': 'Đang hoạt động',
                      'Đơn đã tạo trong kỳ': '${member.value}',
                    }),
                  ),
              ],
      ),
    );
  }
}
