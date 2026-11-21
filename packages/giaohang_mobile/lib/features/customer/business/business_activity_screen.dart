import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'business_repository.dart';
import 'business_strings.dart';
import 'dialogs/business_record_sheet.dart';
import 'widgets/business_activity_tile.dart';

class BusinessActivityScreen extends ConsumerStatefulWidget {
  const BusinessActivityScreen({
    super.key,
    required this.workspace,
    required this.kind,
    required this.title,
    this.initialActorId,
    this.todayOnly = false,
  });
  final BusinessWorkspace workspace;
  final String kind;
  final String title;
  final String? initialActorId;
  final bool todayOnly;
  @override
  ConsumerState<BusinessActivityScreen> createState() =>
      _BusinessActivityScreenState();
}

class _BusinessActivityScreenState
    extends ConsumerState<BusinessActivityScreen> {
  late DateTimeRange range;
  String? actor;
  final rows = <Map<String, dynamic>>[];
  bool busy = true, more = false;
  String? error;
  int request = 0;
  @override
  void initState() {
    super.initState();
    final now = VietnamTime.now();
    final today = VietnamTime.dateOnly(now);
    actor = widget.initialActorId;
    range = DateTimeRange(
      start: widget.todayOnly ? today : DateTime(now.year, now.month, 1),
      end: today,
    );
    load();
  }

  Future<void> load({bool append = false}) async {
    final generation = ++request;
    setState(() {
      busy = true;
      error = null;
      if (!append) rows.clear();
    });
    try {
      final page = await ref
          .read(businessRepositoryProvider)
          .activity(
            ownerId: widget.workspace.ownerId!,
            kind: widget.kind,
            start: businessReportBoundary(range.start),
            end: businessReportBoundary(
              DateTime(range.end.year, range.end.month, range.end.day + 1),
            ),
            actorId: actor,
            offset: append ? rows.length : 0,
          );
      if (!mounted || generation != request) return;
      setState(() {
        rows.addAll(page.rows);
        more = page.hasMore;
      });
    } catch (_) {
      if (mounted && generation == request) {
        setState(() => error = BusinessText.loadError);
      }
    } finally {
      if (mounted && generation == request) setState(() => busy = false);
    }
  }

  Future<void> chooseRange() async {
    final now = VietnamTime.now();
    final selected = await showDateRangePicker(
      context: context,
      initialDateRange: range,
      firstDate: DateTime(now.year - 5),
      lastDate: now,
      helpText: BusinessText.dateRange,
    );
    if (selected == null || !mounted) return;
    if (selected.duration.inDays >= 366) {
      setState(() => error = 'Chọn khoảng thời gian tối đa 366 ngày.');
      return;
    }
    range = selected;
    await load();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.bgLight,
    appBar: AppBar(
      title: Text(widget.title),
      backgroundColor: AppColors.bgLight,
    ),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: RefreshIndicator(
          onRefresh: () => load(),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.screenH),
            children: [
              OutlinedButton.icon(
                onPressed: busy ? null : chooseRange,
                icon: const Icon(Icons.date_range_rounded),
                label: Text(
                  '${businessDay(range.start)} – ${businessDay(range.end)}',
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<String>(
                initialValue: actor ?? '',
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: BusinessText.allEmployees,
                ),
                items: [
                  const DropdownMenuItem(
                    value: '',
                    child: Text(BusinessText.allEmployees),
                  ),
                  DropdownMenuItem(
                    value: widget.workspace.ownerId!,
                    child: const Text('Chủ doanh nghiệp'),
                  ),
                  for (final member in {
                    for (final m in widget.workspace.members.where(
                      (m) => m.memberId != null,
                    ))
                      m.memberId!: m,
                  }.values)
                    DropdownMenuItem(
                      value: member.memberId!,
                      child: Text(
                        member.email,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: busy
                    ? null
                    : (value) {
                        actor = value == '' ? null : value;
                        load();
                      },
              ),
              const SizedBox(height: AppSpacing.lg),
              if (busy) const LinearProgressIndicator(color: AppColors.accent),
              if (error != null)
                TextButton(
                  onPressed: () => load(append: rows.isNotEmpty),
                  child: Text(error!),
                ),
              if (!busy && error == null && rows.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(AppSpacing.xl),
                  child: Text(BusinessText.empty),
                ),
              for (final row in rows)
                BusinessActivityTile(
                  row: row,
                  kind: widget.kind,
                  onTap: () => showBusinessRecord(context, widget.kind, row),
                ),
              if (more && error == null)
                TextButton(
                  onPressed: busy ? null : () => load(append: true),
                  child: const Text(BusinessText.more),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
