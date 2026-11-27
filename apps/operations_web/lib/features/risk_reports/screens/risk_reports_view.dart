import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../constants/risk_report_strings.dart';
import '../data/risk_report_repository.dart';
import '../dialogs/create_risk_report_dialog.dart';
import '../dialogs/risk_report_detail_dialog.dart';
import '../models/risk_report.dart';
import '../models/risk_queue_scope.dart';
import '../widgets/risk_report_card.dart';
import '../widgets/risk_report_detail_content.dart';
import '../widgets/risk_report_header.dart';
import '../widgets/risk_report_states.dart';
import '../utils/risk_report_ui.dart';
import '../../support/constants/support_ticket_strings.dart';
import '../../support/widgets/support_queue_controls.dart';
import '../../support/widgets/support_case_inbox_parts.dart';
import '../../support/widgets/support_lookup_rows.dart';
import '../../support/widgets/support_work_queue.dart';

class RiskReportsView extends StatefulWidget {
  const RiskReportsView({
    required this.isAdmin,
    this.repository,
    this.currentUserId,
    this.initialScope,
    super.key,
  });

  final bool isAdmin;
  final RiskReportRepository? repository;
  final String? currentUserId;
  final RiskQueueScope? initialScope;

  @override
  State<RiskReportsView> createState() => _RiskReportsViewState();
}

class _RiskReportsViewState extends State<RiskReportsView> {
  final _searchController = TextEditingController();
  late final RiskReportRepository _repository;
  late final String _currentUserId;
  StreamSubscription<void>? _reportChangesSubscription;
  List<RiskReport> _reports = const [];
  RiskQueueScope _scope = RiskQueueScope.newReports;
  String _query = '';
  bool _loading = true;
  String? _error;
  RiskReport? _selected;
  Future<RiskReport>? _selectedDetails;

  List<RiskReport> get _filteredReports {
    final normalizedQuery = _query.trim().toLowerCase();
    final filtered = _reports.where((report) {
      if (!_matchesScope(report, _scope)) return false;
      if (normalizedQuery.isEmpty) return true;
      return report.title.toLowerCase().contains(normalizedQuery) ||
          report.description.toLowerCase().contains(normalizedQuery) ||
          report.order.trackingCode.toLowerCase().contains(normalizedQuery) ||
          (report.component ?? '').toLowerCase().contains(normalizedQuery) ||
          (report.reporterName ?? '').toLowerCase().contains(normalizedQuery) ||
          (report.assignedToName ?? '').toLowerCase().contains(normalizedQuery);
    }).toList();
    filtered.sort((left, right) {
      return right.updatedAt.compareTo(left.updatedAt);
    });
    return filtered;
  }

  bool _matchesScope(RiskReport report, RiskQueueScope scope) =>
      switch (scope) {
        RiskQueueScope.active => !report.status.isClosed,
        RiskQueueScope.newReports =>
          report.status == RiskStatus.open && report.assignedTo == null,
        RiskQueueScope.mine =>
          !report.status.isClosed && report.assignedTo == _currentUserId,
        RiskQueueScope.waitingAdmin => !report.status.isClosed,
        RiskQueueScope.closed => report.status.isClosed,
        RiskQueueScope.all => true,
      };

  int _countForScope(RiskQueueScope scope) {
    return _reports.where((report) => _matchesScope(report, scope)).length;
  }

  @override
  void initState() {
    super.initState();
    _scope = widget.initialScope ?? RiskQueueScope.active;
    if (widget.repository != null && widget.currentUserId != null) {
      _repository = widget.repository!;
      _currentUserId = widget.currentUserId!;
    } else {
      final client = Supabase.instance.client;
      _repository = widget.repository ?? SupabaseRiskReportRepository(client);
      _currentUserId =
          widget.currentUserId ?? client.auth.currentUser?.id ?? '';
    }
    _subscribeToReportChanges();
    _loadReports();
  }

  @override
  void dispose() {
    unawaited(_reportChangesSubscription?.cancel());
    _searchController.dispose();
    super.dispose();
  }

  void _subscribeToReportChanges() {
    final repository = _repository;
    if (repository is! RiskReportChangesRepository) return;
    final realtimeRepository = repository as RiskReportChangesRepository;
    _reportChangesSubscription = realtimeRepository.watchReportChanges().listen(
      (_) => _loadReports(showLoading: false),
    );
  }

  Future<void> _loadReports({bool showLoading = true}) async {
    if (showLoading) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final reports = await _repository.fetchReports();
      if (mounted) {
        setState(() {
          _reports = reports;
          _error = null;
        });
      }
    } catch (_) {
      if (showLoading && mounted) {
        setState(() => _error = RiskReportStrings.loadError);
      }
    } finally {
      if (showLoading && mounted) setState(() => _loading = false);
    }
  }

  Future<void> _createReport() async {
    final draft = await showDialog<RiskReportDraft>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const CreateRiskReportDialog(),
    );
    if (draft == null || !mounted) return;

    try {
      await _repository.createReport(draft);
      await _loadReports();
    } on RiskReportRepositoryException catch (error) {
      if (mounted) _showMessage(error.message, error: true);
    } catch (_) {
      if (mounted) _showMessage('Không thể tạo báo cáo.', error: true);
    }
  }

  Future<void> _openReport(RiskReport report) async {
    if (widget.repository == null) {
      await context.push('/support-case/${report.id}');
      if (mounted) await _loadReports(showLoading: false);
      return;
    }
    await showDialog<bool>(
      context: context,
      builder: (_) => RiskReportDetailDialog(
        report: report,
        currentUserId: _currentUserId,
        isAdmin: widget.isAdmin,
        repository: _repository,
      ),
    );
    if (mounted) await _loadReports(showLoading: false);
  }

  void _showMessage(String message, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? AppColors.error : AppColors.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isAdmin) return _supportInbox();
    return LayoutBuilder(
      builder: (context, constraints) {
        final horizontalPadding = math.max(
          20.0,
          (constraints.maxWidth - 1180) / 2,
        );
        final filtered = _filteredReports;
        return RefreshIndicator(
          onRefresh: _loadReports,
          child: CustomScrollView(
            key: const Key('risk-reports-scroll-view'),
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  24,
                  horizontalPadding,
                  0,
                ),
                sliver: SliverToBoxAdapter(
                  child: RiskReportHeader(
                    reports: _reports,
                    onCreate: _createReport,
                    showMetrics: false,
                  ),
                ),
              ),
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  20,
                  horizontalPadding,
                  12,
                ),
                sliver: SliverToBoxAdapter(
                  child: SupportQueueControls<RiskQueueScope>(
                    searchController: _searchController,
                    searchKey: const Key('risk-search-field'),
                    searchHint: SupportTicketStrings.searchHint,
                    onSearchChanged: (value) => setState(() => _query = value),
                    value: _scope,
                    onChanged: (value) => setState(() => _scope = value),
                    choices: [
                      for (final scope in RiskQueueScope.supportScopes)
                        SupportQueueChoice(
                          value: scope,
                          label: switch (scope) {
                            RiskQueueScope.mine => SupportTicketStrings.mine,
                            RiskQueueScope.closed =>
                              SupportTicketStrings.finished,
                            _ => SupportTicketStrings.pending,
                          },
                          count: _countForScope(scope),
                          key: ValueKey('risk-queue-${scope.name}'),
                        ),
                    ],
                  ),
                ),
              ),
              if (_loading)
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    0,
                    horizontalPadding,
                    24,
                  ),
                  sliver: const SliverToBoxAdapter(child: RiskReportLoading()),
                )
              else if (_error != null)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: RiskReportEmpty(
                    title: _error!,
                    subtitle: 'Kiểm tra kết nối và quyền truy cập.',
                    onRetry: _loadReports,
                  ),
                )
              else if (filtered.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: RiskReportEmpty(
                    title: !widget.isAdmin && _query.trim().isEmpty
                        ? SupportTicketStrings.queueEmpty
                        : _reports.isEmpty
                        ? RiskReportStrings.noReports
                        : RiskReportStrings.noResults,
                    subtitle: !widget.isAdmin && _query.trim().isEmpty
                        ? SupportTicketStrings.queueEmptyHint
                        : _reports.isEmpty
                        ? 'Tạo báo cáo đầu tiên khi phát hiện dấu hiệu bất thường.'
                        : 'Thử thay đổi từ khóa hoặc bộ lọc.',
                  ),
                )
              else
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    0,
                    horizontalPadding,
                    28,
                  ),
                  sliver: SliverList.separated(
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) => RiskReportCard(
                      report: filtered[index],
                      currentUserId: _currentUserId,
                      onTap: () => _openReport(filtered[index]),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _supportInbox() {
    final items = _filteredReports;
    final selected = _selected;
    void close() => setState(() {
      _selected = null;
      _selectedDetails = null;
    });
    return SupportWorkQueue(
      onBack: close,
      backLabel: 'Về danh sách sự cố',
      toolbar: SupportCaseInboxToolbar(
        title: SupportTicketStrings.riskQueue,
        search: TextField(
          key: const Key('risk-search-field'),
          controller: _searchController,
          onChanged: (value) => setState(() => _query = value),
          decoration: const InputDecoration(
            hintText: RiskReportStrings.searchHint,
            prefixIcon: Icon(Icons.search_rounded, size: 20),
          ),
        ),
        controls: [
          SupportCompactFilter<RiskQueueScope>(
            key: const Key('risk-queue-filter'),
            optionKeyPrefix: 'risk-queue',
            tooltip: 'Lọc sự cố',
            value: _scope,
            choices: const {
              RiskQueueScope.active: SupportTicketStrings.pending,
              RiskQueueScope.mine: SupportTicketStrings.mine,
              RiskQueueScope.closed: SupportTicketStrings.workFinished,
            },
            onSelected: (scope) => setState(() => _scope = scope),
          ),
        ],
        onRefresh: _loading ? null : _loadReports,
      ),
      syncStatus: _loading
          ? const LinearProgressIndicator(minHeight: 2)
          : const SizedBox.shrink(),
      queue: _error != null
          ? SupportLookupState(_error!, onRetry: _loadReports)
          : items.isEmpty && !_loading
          ? SupportLookupState(
              _query.trim().isNotEmpty
                  ? RiskReportStrings.noResults
                  : SupportTicketStrings.queueEmpty,
            )
          : ListView.builder(
              key: const PageStorageKey('support-risk-inbox'),
              itemCount: items.length,
              itemBuilder: (_, index) {
                final report = items[index];
                return SupportCaseInboxRow(
                  title: report.title,
                  reference: report.order.trackingCode.isNotEmpty
                      ? report.order.trackingCode
                      : report.reporterName ?? '',
                  status: RiskReportUi.statusLabel(report.status),
                  selected: selected?.id == report.id,
                  onOpen: () {
                    if (_selected?.id != report.id) _selectReport(report);
                  },
                );
              },
            ),
      detail: selected == null ? null : _inboxDetail(selected, close),
    );
  }

  void _selectReport(RiskReport report) {
    final repository = _repository;
    setState(() {
      _selected = report;
      _selectedDetails = repository is RiskReportDetailRepository
          ? (repository as RiskReportDetailRepository).fetchReport(report.id)
          : Future.value(report);
    });
  }

  Widget _inboxDetail(RiskReport selected, VoidCallback close) =>
      FutureBuilder<RiskReport>(
        key: GlobalObjectKey(selected),
        future: _selectedDetails,
        builder: (context, snapshot) {
          if (snapshot.hasData) {
            return RiskReportDetailDialog(
              report: snapshot.requireData,
              currentUserId: _currentUserId,
              isAdmin: false,
              repository: _repository,
              embedded: true,
              compactWorkspace: true,
              onClose: close,
              onChanged: () => _loadReports(showLoading: false),
            );
          }
          return Column(
            children: [
              RiskReportDetailHeader(report: selected, onClose: close),
              if (snapshot.hasError)
                Expanded(
                  child: SupportLookupState(
                    'Không tải được hồ sơ sự cố',
                    onRetry: () => _selectReport(selected),
                  ),
                )
              else
                const LinearProgressIndicator(minHeight: 2),
            ],
          );
        },
      );
}
