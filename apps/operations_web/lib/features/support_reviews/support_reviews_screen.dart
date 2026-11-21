import 'dart:async';

import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../support/widgets/support_workspace_scaffold.dart';
import 'support_review_labels.dart';
import 'support_review_repository.dart';

class SupportReviewsScreen extends StatefulWidget {
  const SupportReviewsScreen({this.admin = false, this.repository, super.key});

  final bool admin;
  final SupportReviewRepository? repository;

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
    _page = _repository.list({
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
    body: ListView(
      padding: const EdgeInsets.all(AppSpacing.xl2),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1280),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        reviewTitle,
                        style: AppTextStyles.headingLarge,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Làm mới',
                      onPressed: () => setState(_load),
                      icon: const Icon(Icons.refresh_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                FutureBuilder(
                  future: _page,
                  builder: (context, snapshot) => Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      for (final scope in reviewScopes.entries)
                        ChoiceChip(
                          label: Text(
                            snapshot.data == null
                                ? scope.value
                                : '${scope.value} · ${snapshot.data!.scopes[scope.key] ?? 0}',
                          ),
                          selected: scope.key == _scope,
                          onSelected: (_) => _filter(() {
                            _scope = scope.key;
                            _state = null;
                            if (_scope != 'closed') _outcome = null;
                          }),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Wrap(
                  spacing: AppSpacing.md,
                  runSpacing: AppSpacing.md,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SizedBox(
                      width: 290,
                      child: TextField(
                        controller: _search,
                        maxLength: 120,
                        decoration: const InputDecoration(
                          labelText: 'Tìm mã đơn, tên hoặc SĐT',
                          prefixIcon: Icon(Icons.search_rounded),
                          counterText: '',
                        ),
                        onChanged: (_) {
                          _debounce?.cancel();
                          _debounce = Timer(
                            const Duration(milliseconds: 280),
                            () => _filter(() {}),
                          );
                        },
                      ),
                    ),
                    _Filter(
                      value: _direction,
                      label: 'Hai chiều',
                      options: reviewDirections,
                      onChanged: (value) => _filter(() => _direction = value),
                    ),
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
                    OutlinedButton.icon(
                      onPressed: _pickDates,
                      icon: const Icon(Icons.calendar_today_rounded),
                      label: Text(
                        _dates == null
                            ? 'Ngày gửi'
                            : '${reviewDay(_dates!.start)} – ${reviewDay(_dates!.end)}',
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => _filter(() => _newest = !_newest),
                      icon: const Icon(Icons.sort_rounded),
                      label: Text(_newest ? 'Mới nhất trước' : 'Cũ nhất trước'),
                    ),
                    TextButton(
                      onPressed: _clear,
                      child: const Text('Bỏ bộ lọc'),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),
                FutureBuilder(
                  future: _page,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const LinearProgressIndicator();
                    }
                    if (snapshot.hasError) {
                      return Center(
                        child: OutlinedButton(
                          onPressed: () => setState(_load),
                          child: const Text('Không tải được. Thử lại'),
                        ),
                      );
                    }
                    final result = snapshot.data!;
                    if (result.items.isEmpty && _offset > 0) {
                      return Align(
                        alignment: Alignment.centerLeft,
                        child: OutlinedButton(
                          onPressed: () => setState(() {
                            _offset -= 25;
                            _load();
                          }),
                          child: const Text('Về trang trước'),
                        ),
                      );
                    }
                    if (result.items.isEmpty) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.xl3),
                          child: Text(
                            'Không có đánh giá phù hợp',
                            style: AppTextStyles.bodyLarge,
                          ),
                        ),
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          '${result.total} hồ sơ',
                          style: AppTextStyles.labelMedium,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        for (final row in result.items)
                          Padding(
                            padding: const EdgeInsets.only(
                              bottom: AppSpacing.sm,
                            ),
                            child: _ReviewTile(
                              row: row,
                              onOpen: () => _open(row['review_id'] as String),
                            ),
                          ),
                        Wrap(
                          alignment: WrapAlignment.end,
                          crossAxisAlignment: WrapCrossAlignment.center,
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
                            Text(
                              '${_offset + 1}–${_offset + result.items.length} / ${result.total}',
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
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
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
  Widget build(BuildContext context) => PopupMenuButton<String>(
    tooltip: label,
    onSelected: (selected) => onChanged(selected.isEmpty ? null : selected),
    itemBuilder: (_) => [
      PopupMenuItem(value: '', child: Text(label)),
      for (final option in options.entries)
        PopupMenuItem(value: option.key, child: Text(option.value)),
    ],
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Chip(
        label: Text(options[value] ?? label),
        avatar: const Icon(Icons.expand_more_rounded, size: 18),
      ),
    ),
  );
}

class _ReviewTile extends StatelessWidget {
  const _ReviewTile({required this.row, required this.onOpen});
  final ReviewRow row;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.bgCard,
    shape: const RoundedRectangleBorder(
      borderRadius: AppRadius.lg,
      side: BorderSide(color: AppColors.border),
    ),
    child: InkWell(
      borderRadius: AppRadius.lg,
      onTap: onOpen,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: LayoutBuilder(
          builder: (context, box) {
            final review = row['comment'] as String?;
            final parts = [
              _TilePart(
                '${row['rating']}/5 sao · ${row['tracking_code'] ?? '—'}',
                reviewDate(row['created_at']),
                icon: Icons.star_rounded,
              ),
              _TilePart(
                reviewDirections[row['direction']] ?? '—',
                '${row['sender_name'] ?? '—'} → ${row['recipient_name'] ?? '—'}',
              ),
              _TilePart(
                review == null || review.isEmpty ? 'Không có nhận xét' : review,
                row['category'] == 'other'
                    ? null
                    : reviewCategories[row['category']],
              ),
              _TilePart(
                reviewAppeals[row['appeal_state']] ??
                    reviewStates[row['state']] ??
                    '—',
                row['assignee_name'] as String? ?? 'Chưa có người phụ trách',
              ),
            ];
            if (box.maxWidth < 830) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final part in parts)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: part,
                    ),
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < parts.length; i++)
                  Expanded(
                    flex: i == 2 ? 2 : 1,
                    child: Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.lg),
                      child: parts[i],
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    ),
  );
}

class _TilePart extends StatelessWidget {
  const _TilePart(this.title, this.subtitle, {this.icon});
  final String title;
  final String? subtitle;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 18, color: AppColors.warning),
            const SizedBox(width: AppSpacing.xs),
          ],
          Flexible(
            child: Text(
              title,
              style: AppTextStyles.labelMedium,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
      if (subtitle != null)
        Text(
          subtitle!,
          style: AppTextStyles.bodySmall.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
    ],
  );
}
