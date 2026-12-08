import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'business_repository.dart';
import 'business_strings.dart';
import 'dialogs/business_record_sheet.dart';
import 'widgets/business_activity_tile.dart';
import 'widgets/business_activity_filters.dart';
import 'widgets/business_ui.dart';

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
  BusinessOrderStatusFilter statusFilter = BusinessOrderStatusFilter.all;
  String trackingQuery = '';

  List<Map<String, dynamic>> get visibleRows => widget.kind != 'orders'
      ? rows
      : rows
            .where(
              (row) => businessOrderMatches(
                row,
                status: statusFilter,
                query: trackingQuery,
              ),
            )
            .toList();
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
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(
            primary: AppColors.primary,
            secondary: AppColors.accent,
            surface: AppColors.bgCard,
          ),
        ),
        child: child!,
      ),
    );
    if (selected == null || !mounted) return;
    if (selected.duration.inDays >= 366) {
      setState(() => error = BusinessText.dateRangeLimit);
      return;
    }
    range = selected;
    await load();
  }

  @override
  Widget build(BuildContext context) {
    final shown = visibleRows;
    final filtering =
        widget.kind == 'orders' &&
        (statusFilter != BusinessOrderStatusFilter.all ||
            trackingQuery.isNotEmpty);
    return Scaffold(
      backgroundColor: AppColors.bgLight,
      appBar: businessAppBar(widget.title),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: RefreshIndicator(
            onRefresh: () => load(),
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.all(AppSpacing.screenH),
                  sliver: SliverList.list(
                    children: [
                      BusinessActivityFilters(
                        workspace: widget.workspace,
                        range: range,
                        actor: actor,
                        busy: busy,
                        onChooseRange: chooseRange,
                        onActorChanged: (value) {
                          actor = value;
                          load();
                        },
                        onRangeChanged: (value) {
                          range = value;
                          load();
                        },
                      ),
                      if (widget.kind == 'orders') ...[
                        const SizedBox(height: AppSpacing.md),
                        BusinessOrderQuickFilters(
                          status: statusFilter,
                          onStatusChanged: (value) =>
                              setState(() => statusFilter = value),
                          onQueryChanged: (value) =>
                              setState(() => trackingQuery = value),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.xl2),
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.xs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            widget.kind == 'orders'
                                ? BusinessText.orderList
                                : widget.kind == 'transactions'
                                ? BusinessText.transactionList
                                : BusinessText.audit,
                            style: AppTextStyles.headingSmall,
                          ),
                          if (!busy && error == null)
                            Text(
                              widget.kind == 'orders'
                                  ? BusinessText.ordersLoaded(
                                      shown.length,
                                      more,
                                    )
                                  : BusinessText.recordsLoaded(
                                      rows.length,
                                      more,
                                    ),
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                        ],
                      ),
                      if (busy) const BusinessLoading(),
                      if (error != null)
                        BusinessStatePanel(
                          message: error!,
                          onRetry: () => load(append: rows.isNotEmpty),
                        ),
                      if (!busy && error == null && rows.isEmpty)
                        const BusinessStatePanel(message: BusinessText.empty)
                      else if (!busy &&
                          error == null &&
                          filtering &&
                          shown.isEmpty)
                        const BusinessStatePanel(
                          message: BusinessText.noMatch,
                          icon: Icons.search_off_rounded,
                        ),
                    ],
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.screenH,
                  ),
                  sliver: SliverList.builder(
                    itemCount: shown.length,
                    itemBuilder: (context, index) => BusinessActivityTile(
                      row: shown[index],
                      kind: widget.kind,
                      onTap: () => showBusinessRecord(
                        context,
                        widget.kind,
                        shown[index],
                      ),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: SafeArea(
                    top: false,
                    minimum: const EdgeInsets.all(AppSpacing.screenH),
                    child: more && error == null
                        ? OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.primary,
                              minimumSize: const Size(48, 48),
                              textStyle: AppTextStyles.labelMedium,
                            ),
                            onPressed: busy ? null : () => load(append: true),
                            child: const Text(BusinessText.more),
                          )
                        : const SizedBox.shrink(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
