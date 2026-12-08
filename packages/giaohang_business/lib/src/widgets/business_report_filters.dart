import 'package:flutter/material.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../business_format.dart';
import '../data/business_repository.dart';
import '../screens/business_orders_screen.dart';
import 'business_frame.dart';
import 'business_form_controls.dart';
import 'business_search_field.dart';

class BusinessReportFilters extends StatefulWidget {
  const BusinessReportFilters({
    super.key,
    required this.report,
    required this.repository,
    required this.change,
  });

  final BusinessReport report;
  final BusinessRepository repository;
  final ValueChanged<BusinessReport?> change;

  @override
  State<BusinessReportFilters> createState() => _BusinessReportFiltersState();
}

class _BusinessReportFiltersState extends State<BusinessReportFilters> {
  final _search = TextEditingController();
  String? _creator, _status, _method;
  bool _filtered = false;
  late Future<(Map<String, BusinessReportAttributes>, BusinessWorkspace)>
  _lookup = _load();

  Future<(Map<String, BusinessReportAttributes>, BusinessWorkspace)> _load() =>
      (
        widget.repository.reportAttributes({
          ...widget.report.orders.map((row) => row.id),
          ...widget.report.movements.map((row) => row.orderId).nonNulls,
        }),
        widget.repository.workspace(),
      ).wait;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _apply(Map<String, BusinessReportAttributes> attributes) {
    final query = foldBusinessSearch(_search.text).replaceAll(' ', '');
    _filtered =
        query.isNotEmpty ||
        _creator != null ||
        _status != null ||
        _method != null;
    if (!_filtered) {
      widget.change(null);
      return;
    }
    bool matches(String? id, String? status) {
      final data = attributes[id];
      return (_creator == null || data?.creatorId == _creator) &&
          (_status == null || (status ?? data?.status) == _status) &&
          (_method == null || data?.paymentMethod == _method);
    }

    bool includes(String? code) =>
        foldBusinessSearch(code ?? '').contains(query);
    final original = widget.report;
    final reportStatuses = {
      for (final row in original.orders) row.id: row.status,
    };
    widget.change(
      BusinessReport(
        customerId: original.customerId,
        name: original.name,
        address: original.address,
        taxCode: original.taxCode,
        start: original.start,
        end: original.end,
        generatedAt: original.generatedAt,
        orders: [
          for (final row in original.orders)
            if (matches(row.id, row.status) &&
                (includes(row.code) || includes(row.id)))
              row,
        ],
        movements: [
          for (final row in original.movements)
            if (matches(row.orderId, reportStatuses[row.orderId]) &&
                (includes(row.code) || includes(row.id)))
              row,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _lookup,
    builder: (context, snapshot) {
      final (attributes, workspace) =
          snapshot.data ?? (<String, BusinessReportAttributes>{}, null);
      final people = businessCreators(workspace);
      final statuses = {
        ...widget.report.orders.map((row) => row.status),
        ...attributes.values.map((row) => row.status),
      }.toList()..sort();
      final methods =
          attributes.values
              .map((row) => row.paymentMethod)
              .nonNulls
              .toSet()
              .toList()
            ..sort();
      return BusinessSurface(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            BusinessFilterGrid(
              weights: const [3, 2, 2, 2],
              children: [
                BusinessSearchField(
                  key: const ValueKey('business-report-search'),
                  controller: _search,
                  label: 'Mã đơn hoặc giao dịch',
                  caption: 'Tìm trong bảng kê',
                  onChanged: (_) => _apply(attributes),
                ),
                _filter(
                  label: 'Người tạo',
                  value: _creator,
                  options: people,
                  change: (value) {
                    _creator = value;
                    _apply(attributes);
                  },
                ),
                _filter(
                  label: 'Trạng thái',
                  value: _status,
                  options: {
                    for (final status in statuses)
                      status: businessOrderStatus(status),
                  },
                  change: (value) {
                    _status = value;
                    _apply(attributes);
                  },
                ),
                _filter(
                  label: 'Thanh toán',
                  value: _method,
                  options: {
                    for (final method in methods)
                      method: businessPayment(method),
                  },
                  change: (value) {
                    _method = value;
                    _apply(attributes);
                  },
                ),
              ],
            ),
            if (_filtered)
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton.icon(
                  onPressed: () {
                    _search.clear();
                    _creator = _status = _method = null;
                    _apply(attributes);
                  },
                  icon: const Icon(Icons.filter_alt_off_outlined, size: 18),
                  label: const Text('Xóa bộ lọc bảng kê'),
                ),
              ),
            if (snapshot.connectionState != ConnectionState.done)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: LinearProgressIndicator(),
              )
            else if (snapshot.hasError)
              BusinessLoadNote(
                message: 'Chưa tải được thông tin người tạo và thanh toán.',
                retry: () => setState(() {
                  _lookup = _load();
                }),
              ),
          ],
        ),
      );
    },
  );

  Widget _filter({
    required String label,
    required String? value,
    required Map<String, String> options,
    required ValueChanged<String?> change,
  }) => BusinessSelect<String?>(
    label: label,
    value: value,
    options: {null: 'Tất cả', ...options},
    onChanged: options.isEmpty ? null : change,
  );
}
