import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../business_format.dart';
import '../business_sections.dart';
import 'business_charts.dart';
import 'business_frame.dart';
import 'business_home_charts.dart';
import 'business_search_field.dart';

typedef BusinessSearchResult = ({
  String title,
  String note,
  String terms,
  BusinessSection section,
  Map<String, String> filters,
});

class BusinessHomeSearch extends StatefulWidget {
  const BusinessHomeSearch({
    super.key,
    required this.period,
    required this.pickPeriod,
    required this.open,
    this.candidates = const [],
    this.findOrders,
    this.inHeader = false,
  });

  final BusinessPeriod period;
  final ValueChanged<BusinessPeriod> pickPeriod;
  final BusinessSectionLink open;
  final bool inHeader;
  final List<BusinessSearchResult> candidates;
  final Future<List<BusinessSearchResult>> Function(String tracking)?
  findOrders;

  @override
  State<BusinessHomeSearch> createState() => _BusinessHomeSearchState();
}

class _BusinessHomeSearchState extends State<BusinessHomeSearch> {
  final _controller = TextEditingController();
  final _overlay = OverlayPortalController();
  final _anchor = LayerLink();
  final _searchGroup = Object();
  Timer? _debounce;
  String _query = '';
  List<BusinessSearchResult> _orders = [];
  int _request = 0;
  bool _searching = false, _failed = false;

  static const _topics = <BusinessSearchResult>[
    (
      title: 'Phòng nhân sự',
      note: 'Khu chức năng',
      terms: 'thành viên nhân viên',
      section: BusinessSection.people,
      filters: {},
    ),
    (
      title: 'Trung tâm đơn hàng',
      note: 'Khu chức năng',
      terms: 'vận đơn giao hàng',
      section: BusinessSection.orders,
      filters: {},
    ),
    (
      title: 'Phòng tài chính',
      note: 'Khu chức năng',
      terms: 'dòng tiền ví giao dịch thanh toán',
      section: BusinessSection.finance,
      filters: {},
    ),
    (
      title: 'Báo cáo & Bảng kê',
      note: 'Khu chức năng',
      terms: 'đối soát so sánh các kỳ',
      section: BusinessSection.reports,
      filters: {},
    ),
    (
      title: BusinessText.pendingInvites,
      note: 'Nhân sự',
      terms: 'lời mời',
      section: BusinessSection.people,
      filters: {'tab': 'pending'},
    ),
    (
      title: BusinessText.serviceCost,
      note: 'Tài chính',
      terms: 'cước phí dịch vụ',
      section: BusinessSection.finance,
      filters: {'view': 'cost'},
    ),
    (
      title: BusinessText.cod,
      note: 'Tài chính',
      terms: 'tiền thu hộ',
      section: BusinessSection.finance,
      filters: {'view': 'cod'},
    ),
  ];

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _changed(String query, {bool openFirst = false}) {
    _debounce?.cancel();
    final request = ++_request;
    final lookup = widget.findOrders;
    final tracking = businessTrackingQuery(query);
    final searchOrders = lookup != null && tracking != null;
    setState(() {
      _query = query.trim();
      _orders = [];
      _searching = searchOrders;
      _failed = false;
    });
    if (widget.inHeader) {
      if (query.trim().isEmpty) {
        _overlay.hide();
      } else if (!_overlay.isShowing) {
        _overlay.show();
      }
    }
    if (searchOrders) {
      Future<void> run() async {
        try {
          final items = await lookup(tracking);
          if (mounted && request == _request) {
            setState(() => _orders = items);
            if (_find().firstOrNull case final result? when openFirst) {
              _open(result);
            }
          }
        } catch (_) {
          if (mounted && request == _request) setState(() => _failed = true);
        } finally {
          if (mounted && request == _request) {
            setState(() => _searching = false);
          }
        }
      }

      if (openFirst) {
        unawaited(run());
      } else {
        _debounce = Timer(const Duration(milliseconds: 280), run);
      }
    }
  }

  List<BusinessSearchResult> _find() {
    final tokens = foldBusinessSearch(
      businessTrackingQuery(_query) ?? _query,
    ).split(' ').where((token) => token.isNotEmpty).toList();
    if (tokens.isEmpty) return [];
    final candidates = [
      ..._orders,
      ...widget.candidates,
      ..._topics,
      for (final phase in BusinessOrderPhase.values.where(
        (phase) => phase != BusinessOrderPhase.other,
      ))
        (
          title: phase.label,
          note: 'Trạng thái đơn hàng',
          terms: phase.codes.join(' '),
          section: BusinessSection.orders,
          filters: {'status': phase.name},
        ),
    ];
    final exact = <BusinessSearchResult>[], other = <BusinessSearchResult>[];
    final seen = <String>{};
    for (final item in candidates) {
      final title = foldBusinessSearch(item.title);
      final full = '$title ${foldBusinessSearch(item.terms)}';
      if (!tokens.every(full.contains) ||
          !seen.add(item.section.location(item.filters))) {
        continue;
      }
      (tokens.every(title.contains) ? exact : other).add(item);
    }
    return [...exact, ...other].take(8).toList();
  }

  void _open(BusinessSearchResult item) {
    _overlay.hide();
    _controller.clear();
    _changed('');
    FocusManager.instance.primaryFocus?.unfocus();
    widget.open(item.section, item.filters);
  }

  Widget _results(List<BusinessSearchResult> results) => BusinessChartCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_searching) const LinearProgressIndicator(),
        if (_failed)
          BusinessLoadNote(
            message: 'Không tìm được mã đơn.',
            retry: () => _changed(_query),
          ),
        if (results.isEmpty && !_failed && !_searching)
          const Text(
            'Không tìm thấy kết quả phù hợp.',
            style: TextStyle(color: BusinessVisual.muted),
          ),
        for (final item in results)
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 3),
            leading: Icon(item.section.icon, color: BusinessVisual.accent),
            title: Text(item.title),
            subtitle: Text(item.note),
            trailing: const Icon(Icons.arrow_forward_rounded, size: 18),
            onTap: () => _open(item),
          ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final results = _find();
    final search = BusinessSearchField(
      key: const ValueKey('business-search'),
      controller: _controller,
      maxLength: 80,
      showSubmitButton: false,
      label: widget.inHeader ? 'Tìm kiếm' : 'Tìm thông tin doanh nghiệp',
      hint: 'Mã đơn, email, chức năng…',
      onChanged: _changed,
      onSubmitted: (query) {
        if (results.isNotEmpty) {
          _open(results.first);
        } else {
          _changed(query, openFirst: true);
        }
      },
    );
    if (widget.inHeader) {
      return LayoutBuilder(
        builder: (context, box) => TapRegion(
          groupId: _searchGroup,
          onTapOutside: (_) => _overlay.hide(),
          child: CallbackShortcuts(
            bindings: {
              const SingleActivator(LogicalKeyboardKey.escape): _overlay.hide,
            },
            child: CompositedTransformTarget(
              link: _anchor,
              child: OverlayPortal(
                controller: _overlay,
                overlayChildBuilder: (context) => Positioned(
                  width: box.maxWidth,
                  child: CompositedTransformFollower(
                    link: _anchor,
                    targetAnchor: Alignment.bottomLeft,
                    offset: const Offset(0, 7),
                    showWhenUnlinked: false,
                    child: TapRegion(
                      groupId: _searchGroup,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxHeight: (MediaQuery.sizeOf(context).height - 82)
                              .clamp(80.0, 416.0),
                        ),
                        child: SingleChildScrollView(child: _results(results)),
                      ),
                    ),
                  ),
                ),
                child: search,
              ),
            ),
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        search,
        const SizedBox(height: 8),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: BusinessPeriodMenu(
            period: widget.period,
            onSelect: widget.pickPeriod,
          ),
        ),
        if (_query.isNotEmpty) ...[
          const SizedBox(height: 8),
          _results(results),
        ],
      ],
    );
  }
}
