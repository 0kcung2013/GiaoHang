import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../support/widgets/support_lookup_rows.dart';
import '../support/widgets/support_work_queue.dart';
import '../support/widgets/support_work_theme.dart';
import '../support/widgets/support_workspace_scaffold.dart';
import 'support_review_case_screen.dart';
import 'support_review_labels.dart';
import 'support_review_repository.dart';
import 'twin/review_hud_theme.dart';
import 'twin/review_twin_view.dart';
import 'twin/review_view_switch.dart';
import 'widgets/admin_reviews_analytics_view.dart';
import 'widgets/review_empty_states.dart';
import 'widgets/review_ops_style.dart';
import 'widgets/review_queue_card.dart';
import 'widgets/review_queue_header.dart';

class SupportReviewsScreen extends StatefulWidget {
  const SupportReviewsScreen({
    this.admin = false,
    this.repository,
    this.initialTwin = true,
    super.key,
  });

  final bool admin;
  final SupportReviewRepository? repository;

  /// CSKH mở trang ở chế độ mô hình 3D; đặt `false` để mở thẳng danh sách.
  final bool initialTwin;

  @override
  State<SupportReviewsScreen> createState() => _SupportReviewsScreenState();
}

class _SupportReviewsScreenState extends State<SupportReviewsScreen> {
  final _search = TextEditingController();
  late final _repository =
      widget.repository ?? SupportReviewRepository(Supabase.instance.client);
  late Future<ReviewPage> _page;
  Timer? _debounce;
  String _scope = 'active';
  String? _direction;
  String? _state;
  String? _category;
  String? _outcome;
  int? _rating;
  DateTimeRange? _dates;
  int _offset = 0;
  bool _newest = false;
  String? _selectedId;
  GlobalKey? _selectedKey;
  late bool _twin = widget.initialTwin;
  int _twinRefresh = 0;
  final _twinKey = GlobalKey();
  Map<String, int> _latestScopes = const {};

  bool get _hasActiveFilters =>
      _search.text.trim().isNotEmpty ||
      _direction != null ||
      _rating != null ||
      _dates != null ||
      _state != null ||
      _category != null ||
      _outcome != null;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _load() {
    final dates = _dates;
    final filters = <String, dynamic>{
      'p_scope': _scope,
      'p_query': _search.text,
      'p_direction': _direction,
      'p_state': _state,
      'p_category': _category,
      'p_outcome': _outcome,
      'p_rating': _rating,
      'p_offset': _offset,
      'p_newest': _newest,
      if (dates != null)
        'p_from': dates.start.toIso8601String().split('T').first,
      if (dates != null) 'p_to': dates.end.toIso8601String().split('T').first,
    };

    _page = _repository.list(filters).then((result) {
      if (mounted) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) setState(() => _latestScopes = result.scopes);
        });
      }
      return result;
    });
  }

  void _filter(VoidCallback change) => setState(() {
    change();
    _offset = 0;
    _load();
  });

  Future<void> _pickDates() async {
    final today = DateTime.now();
    final selected = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2026),
      lastDate: today,
      initialDateRange: _dates,
      helpText: 'Chọn khoảng ngày gửi',
      cancelText: 'Hủy',
      saveText: 'Áp dụng',
    );
    if (selected != null && mounted) _filter(() => _dates = selected);
  }

  void _clear() => _filter(() {
    _search.clear();
    _direction = null;
    _rating = null;
    _dates = null;
    _state = null;
    _category = null;
    _outcome = null;
  });

  Future<void> _open(String id) async {
    await context.push(
      '${widget.admin ? '/admin-review' : '/support-review'}/$id',
    );
    if (mounted) setState(_load);
  }

  @override
  Widget build(BuildContext context) => SupportWorkspaceScaffold(
    activeSection: SupportWorkspaceSection.reviews,
    body: widget.admin ? _adminView() : _supportInbox(),
  );

  Widget _adminView() => AdminReviewsAnalyticsView(
    pageFuture: _page,
    scope: _scope,
    rating: _rating,
    category: _category,
    dates: _dates,
    newest: _newest,
    offset: _offset,
    hasActiveFilters: _hasActiveFilters,
    searchField: _searchField(),
    extraFilters: _additionalFilters(),
    onRefresh: () => setState(_load),
    onSelectScope: (nextScope) => _filter(() {
      _scope = nextScope;
      _state = null;
      if (_scope != 'closed') _outcome = null;
    }),
    onSelectRating: (star) => _filter(() => _rating = star),
    onSelectCategory: (cat) => _filter(() => _category = cat),
    onPickDates: _pickDates,
    onToggleSort: () => _filter(() => _newest = !_newest),
    onClear: _clear,
    onOpenReview: _open,
    onPrevPage: () => setState(() {
      _offset = (_offset - 25).clamp(0, _offset);
      _load();
    }),
    onNextPage: () => setState(() {
      _offset += 25;
      _load();
    }),
  );

  Widget _searchField() {
    final darkAdmin = widget.admin;
    return TextField(
      controller: _search,
      maxLength: 120,
      style: darkAdmin
          ? AppTextStyles.bodySmall.copyWith(color: ReviewHudColors.text)
          : SupportWorkText.sans(fontSize: 13, color: SupportWorkColors.text),
      decoration: InputDecoration(
        isDense: !darkAdmin,
        labelText: darkAdmin ? _searchHint : null,
        hintText: darkAdmin ? null : _searchHint,
        hintStyle: darkAdmin
            ? AppTextStyles.bodySmall.copyWith(color: ReviewHudColors.textMuted)
            : SupportWorkText.sans(
                fontSize: 13,
                color: SupportWorkColors.textMuted,
              ),
        prefixIcon: Icon(
          Icons.search_rounded,
          size: 18,
          color: darkAdmin ? ReviewHudColors.cyan : SupportWorkColors.textMuted,
        ),
        suffixIcon: _search.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Xóa tìm kiếm',
                onPressed: () => _filter(_search.clear),
                icon: const Icon(Icons.close_rounded, size: 16),
              ),
        counterText: '',
        filled: true,
        fillColor: darkAdmin
            ? ReviewHudColors.surfaceSubtle
            : SupportWorkColors.bgPage,
        contentPadding: darkAdmin
            ? null
            : const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        border: OutlineInputBorder(
          borderRadius: darkAdmin
              ? AppRadius.sm
              : SupportWorkRadius.controlBorder,
          borderSide: BorderSide(
            color: darkAdmin
                ? ReviewHudColors.border
                : SupportWorkColors.borderStrong,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: darkAdmin
              ? AppRadius.sm
              : SupportWorkRadius.controlBorder,
          borderSide: BorderSide(
            color: darkAdmin
                ? ReviewHudColors.border
                : SupportWorkColors.borderStrong,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: darkAdmin
              ? AppRadius.sm
              : SupportWorkRadius.controlBorder,
          borderSide: BorderSide(
            color: darkAdmin ? ReviewHudColors.cyan : SupportWorkColors.cyan,
            width: 1.5,
          ),
        ),
      ),
      onChanged: (_) {
        _debounce?.cancel();
        _debounce = Timer(
          const Duration(milliseconds: 280),
          () => _filter(() {}),
        );
      },
    );
  }

  static const _searchHint = 'Tìm mã đơn, tên hoặc SĐT';

  List<Widget> _additionalFilters() => [
    _Filter(
      value: _direction,
      label: 'Hai chiều',
      options: reviewDirections,
      onChanged: (value) => _filter(() => _direction = value),
    ),
    if (widget.admin)
      _Filter(
        value: _rating?.toString(),
        label: '1–3 sao',
        options: const {'1': '1 sao', '2': '2 sao', '3': '3 sao'},
        onChanged: (value) =>
            _filter(() => _rating = int.tryParse(value ?? '')),
      ),
    _Filter(
      value: _state,
      label: 'Trạng thái',
      options: reviewStates,
      onChanged: (value) => _filter(() => _state = value),
    ),
    _Filter(
      value: _category,
      label: 'Lý do',
      options: reviewCategories,
      onChanged: (value) => _filter(() => _category = value),
    ),
    if (_scope == 'closed')
      _Filter(
        value: _outcome,
        label: 'Kết quả',
        options: reviewOutcomes,
        onChanged: (value) => _filter(() => _outcome = value),
      ),
  ];

  Widget _supportInbox() {
    if (_twin) {
      return Theme(
        data: reviewHudThemeData(Theme.of(context)),
        child: ReviewOpsTheme(
          palette: ReviewOpsPalette.commandHud,
          child: ReviewHudBackdrop(
            child: Column(
              children: [
                ReviewViewSwitch(
                  twin: true,
                  onRefresh: () => setState(() => _twinRefresh++),
                  onChanged: (value) => setState(() {
                    _twin = value;
                    if (!value) _load();
                  }),
                ),
                Expanded(child: _supportTwin()),
              ],
            ),
          ),
        ),
      );
    }
    return Theme(
      data: supportWorkThemeData(Theme.of(context)),
      child: ReviewOpsTheme(
        palette: ReviewOpsPalette.light,
        child: SupportWorkBackdrop(
          child: Column(
            children: [
              ReviewViewSwitch(
                twin: false,
                onChanged: (value) => setState(() {
                  _twin = value;
                  if (!value) _load();
                }),
              ),
              Expanded(child: _supportListView()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _supportTwin() {
    final selectedId = _selectedId;
    void close() => setState(() => _selectedId = null);

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () {
          if (_selectedId != null) close();
        },
      },
      child: LayoutBuilder(
        builder: (context, box) {
          final twin = ReviewTwinView(
            key: _twinKey,
            repository: _repository,
            selectedId: selectedId,
            refreshToken: _twinRefresh,
            onOpenCase: (id) {
              if (selectedId != id) {
                setState(() {
                  _selectedId = id;
                  _selectedKey = GlobalKey();
                });
              }
            },
          );
          final detail = selectedId == null
              ? const ReviewHudEmptyPanel()
              : ReviewHudPanel(
                  child: SupportReviewCaseScreen(
                    key: _selectedKey,
                    id: selectedId,
                    embedded: true,
                    repository: _repository,
                    onClose: close,
                    onChanged: () => setState(() {
                      _load();
                      _twinRefresh++;
                    }),
                  ),
                );
          if (box.maxWidth < 1000) {
            return Stack(
              children: [
                Offstage(
                  offstage: selectedId != null,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                    child: twin,
                  ),
                ),
                if (selectedId != null)
                  Positioned.fill(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                      child: detail,
                    ),
                  ),
              ],
            );
          }
          return Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
            child: Row(
              children: [
                Expanded(flex: 5, child: twin),
                const SizedBox(width: 10),
                Expanded(flex: 6, child: detail),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _supportListView() {
    final selectedId = _selectedId;
    void close() => setState(() => _selectedId = null);

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () {
          if (_selectedId != null) close();
        },
      },
      child: SupportWorkQueue(
        onBack: close,
        backLabel: 'Về danh sách đánh giá',
        queueMinWidth: 330,
        queueMaxWidth: 390,
        toolbar: ReviewQueueHeader(
          scope: _scope,
          scopes: _latestScopes,
          rating: _rating,
          category: _category,
          searchField: _searchField(),
          hasActiveFilters: _hasActiveFilters,
          onScopeSelected: (scope) => _filter(() {
            _scope = scope;
            _state = null;
            if (_scope != 'closed') _outcome = null;
          }),
          onRatingToggled: (star) => _filter(() => _rating = star),
          onCategoryToggled: (cat) => _filter(() => _category = cat),
          onRefresh: () => setState(_load),
          onClearFilters: _clear,
          advancedFilters: [
            ..._additionalFilters(),
            TextButton(
              onPressed: _pickDates,
              style: TextButton.styleFrom(
                minimumSize: const Size(0, 36),
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              child: Text(
                _dates == null
                    ? 'Ngày gửi'
                    : '${reviewDay(_dates!.start)} – ${reviewDay(_dates!.end)}',
              ),
            ),
            TextButton(
              onPressed: () => _filter(() => _newest = !_newest),
              style: TextButton.styleFrom(
                minimumSize: const Size(0, 36),
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              child: Text(_newest ? 'Mới nhất trước' : 'Cũ nhất trước'),
            ),
          ],
        ),
        syncStatus: const SizedBox.shrink(),
        queue: ColoredBox(
          color: SupportWorkColors.panel,
          child: FutureBuilder<ReviewPage>(
            future: _page,
            builder: (_, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Align(
                  alignment: Alignment.topCenter,
                  child: LinearProgressIndicator(
                    minHeight: 2,
                    color: SupportWorkColors.cyan,
                  ),
                );
              }
              if (snapshot.hasError || !snapshot.hasData) {
                return SupportLookupState(
                  'Không tải được hồ sơ',
                  onRetry: () => setState(_load),
                );
              }
              final result = snapshot.data!;
              if (result.items.isEmpty && _offset == 0) {
                return ReviewQueueEmptyState(
                  onClearFilters: _clear,
                  hasFilters: _hasActiveFilters,
                );
              }
              return ListView.builder(
                key: const PageStorageKey('support-review-inbox'),
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                itemCount:
                    result.items.length +
                    (_offset > 0 || result.total > 25 ? 1 : 0),
                itemBuilder: (_, index) {
                  if (index == result.items.length) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          IconButton(
                            tooltip: 'Trang trước',
                            onPressed: _offset == 0
                                ? null
                                : () => setState(() {
                                    _offset -= 25;
                                    _load();
                                  }),
                            icon: const Icon(Icons.chevron_left_rounded),
                          ),
                          if (result.items.isNotEmpty)
                            Text(
                              '${_offset + 1}–${_offset + result.items.length} / ${result.total}',
                              style: AppTextStyles.labelSmall.copyWith(
                                color: ReviewOpsColors.inkSecondary,
                              ),
                            ),
                          IconButton(
                            tooltip: 'Trang sau',
                            onPressed: _offset + 25 >= result.total
                                ? null
                                : () => setState(() {
                                    _offset += 25;
                                    _load();
                                  }),
                            icon: const Icon(Icons.chevron_right_rounded),
                          ),
                        ],
                      ),
                    );
                  }
                  final row = result.items[index];
                  final id = row['review_id'] as String;
                  return ReviewQueueCard(
                    row: row,
                    selected: selectedId == id,
                    onOpen: () {
                      if (selectedId != id) {
                        setState(() {
                          _selectedId = id;
                          _selectedKey = GlobalKey();
                        });
                      }
                    },
                  );
                },
              );
            },
          ),
        ),
        emptyDetail: const ReviewDetailEmptyState(),
        detail: selectedId == null
            ? null
            : SupportReviewCaseScreen(
                key: _selectedKey,
                id: selectedId,
                embedded: true,
                repository: _repository,
                onClose: close,
                onChanged: () => setState(_load),
              ),
      ),
    );
  }
}

class _Filter extends StatelessWidget {
  const _Filter({
    required this.value,
    required this.label,
    required this.options,
    required this.onChanged,
  });
  final String? value;
  final String label;
  final Map<String, String> options;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return PopupMenuButton<String>(
      tooltip: label,
      color: isDark ? ReviewHudColors.surfaceStrong : null,
      onSelected: (selected) => onChanged(selected.isEmpty ? null : selected),
      itemBuilder: (_) => [
        PopupMenuItem(value: '', child: Text(label)),
        for (final option in options.entries)
          PopupMenuItem(value: option.key, child: Text(option.value)),
      ],
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 36),
        child: Chip(
          visualDensity: VisualDensity.compact,
          backgroundColor: isDark
              ? (value != null
                    ? ReviewHudColors.cyan.withValues(alpha: 0.16)
                    : ReviewHudColors.surfaceSubtle)
              : (value != null
                    ? SupportWorkColors.cyanSoft
                    : SupportWorkColors.panel),
          side: BorderSide(
            color: isDark
                ? (value != null
                      ? ReviewHudColors.cyan
                      : ReviewHudColors.border)
                : (value != null
                      ? SupportWorkColors.cyanBorder
                      : SupportWorkColors.borderStrong),
          ),
          labelStyle: isDark
              ? AppTextStyles.labelSmall.copyWith(
                  color: value != null
                      ? ReviewHudColors.cyan
                      : ReviewHudColors.textSecondary,
                )
              : SupportWorkText.sans(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: value != null
                      ? SupportWorkColors.cyan
                      : SupportWorkColors.textSecondary,
                ),
          label: Text(options[value] ?? label),
          avatar: Icon(
            Icons.expand_more_rounded,
            size: 16,
            color: isDark
                ? ReviewHudColors.cyan
                : (value != null
                      ? SupportWorkColors.cyan
                      : SupportWorkColors.textMuted),
          ),
        ),
      ),
    );
  }
}
