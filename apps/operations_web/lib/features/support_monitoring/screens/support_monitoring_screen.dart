import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:giaohang_storage/giaohang_storage.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../support/constants/support_ticket_strings.dart';
import '../../support/data/support_ticket_repository.dart';
import '../../support/models/support_queue_scope.dart';
import '../../support/models/support_ticket.dart';
import '../../support/widgets/support_work_theme.dart';
import '../../support/widgets/support_workspace_scaffold.dart';
import '../constants/journey_strings.dart';
import '../data/cached_journey_archive_repository.dart';
import '../data/journey_archive_repository.dart';
import '../models/archived_journey_order.dart';
import '../widgets/admin_journey_telemetry_view.dart';
import '../widgets/journey_detail_panel.dart';
import '../widgets/monitoring_hud_header.dart';
import '../widgets/monitoring_incidents_panel.dart';
import '../widgets/monitoring_journeys_panel.dart';

export '../widgets/monitoring_hud_header.dart' show MonitoringWorkspaceMode;

class SupportMonitoringScreen extends StatefulWidget {
  const SupportMonitoringScreen({
    this.admin = false,
    this.repository,
    this.ticketRepository,
    this.currentUserId,
    this.isAdmin,
    this.tileProvider,
    this.onCases,
    this.initialOrderId,
    this.initialTicketId,
    this.initialMode,
    super.key,
  });

  final bool admin;
  final JourneyArchiveRepository? repository;
  final SupportTicketRepository? ticketRepository;
  final String? currentUserId;
  final bool? isAdmin;
  final TileProvider? tileProvider;
  final VoidCallback? onCases;
  final String? initialOrderId;
  final String? initialTicketId;
  final MonitoringWorkspaceMode? initialMode;

  @override
  State<SupportMonitoringScreen> createState() =>
      _SupportMonitoringScreenState();
}

class _SupportMonitoringScreenState extends State<SupportMonitoringScreen> {
  // ---- Kho hành trình GPS 14 ngày ----
  late final _repository = CachedJourneyArchiveRepository(
    widget.repository ??
        R2JourneyArchiveRepository(
          client: Supabase.instance.client,
          storage: R2MediaClient.supabase(),
        ),
  );
  final _detailKeys = <String, GlobalKey>{};
  final _search = TextEditingController();
  List<ArchivedJourneyOrder> _archives = [];
  String? _selectedId;
  bool _loading = true;
  bool _failed = false;
  int _version = 0;
  int? _days = 14;
  DateTimeRange? _range;

  // ---- Chế độ & Hồ sơ sự cố giám sát ----
  late MonitoringWorkspaceMode _mode;
  SupportTicketRepository? _ticketRepo;
  String _currentUserId = '';
  bool _isAdmin = false;
  StreamSubscription<void>? _ticketChangesSubscription;
  Timer? _ticketRefreshTimer;
  final _ticketSearchController = TextEditingController();
  List<SupportTicket> _tickets = const [];
  SupportQueueScope _ticketScope = SupportQueueScope.active;
  String _ticketQuery = '';
  SupportTicket? _selectedTicket;
  String? _appliedInitialTicketId;
  bool _ticketsLoading = false;
  bool _ticketsRefreshing = false;
  bool _ticketsLoaded = false;
  int _ticketsVersion = 0;
  String? _ticketsError;

  bool get _ticketsEnabled =>
      !widget.admin &&
      (widget.ticketRepository != null || widget.repository == null);

  @override
  void initState() {
    super.initState();
    _mode = _resolveInitialMode();
    _openInitialOrder();
    _load();
    if (_ticketsEnabled) {
      _initTickets();
    }
  }

  MonitoringWorkspaceMode _resolveInitialMode() {
    if (widget.initialMode != null) return widget.initialMode!;
    if (widget.initialTicketId != null && widget.initialTicketId!.isNotEmpty) {
      return MonitoringWorkspaceMode.incidents;
    }
    if (widget.initialOrderId != null && widget.initialOrderId!.isNotEmpty) {
      return MonitoringWorkspaceMode.journeys;
    }
    if (!_ticketsEnabled) return MonitoringWorkspaceMode.journeys;
    return MonitoringWorkspaceMode.incidents;
  }

  void _initTickets() {
    if (widget.ticketRepository != null) {
      _ticketRepo = widget.ticketRepository;
      _currentUserId = widget.currentUserId ?? '';
      _isAdmin = widget.isAdmin ?? false;
    } else {
      final client = Supabase.instance.client;
      _ticketRepo = SupabaseSupportTicketRepository(client);
      _currentUserId = widget.currentUserId ?? client.auth.currentUser?.id ?? '';
      _isAdmin = widget.isAdmin ?? false;
      if (widget.isAdmin == null) unawaited(_loadRole(client));
    }
    _subscribeTicketChanges();
    unawaited(_loadTickets());
  }

  Future<void> _loadRole(SupabaseClient client) async {
    if (_currentUserId.isEmpty) return;
    try {
      final row = await client
          .from('users')
          .select('role')
          .eq('id', _currentUserId)
          .maybeSingle();
      if (mounted) setState(() => _isAdmin = row?['role'] == 'admin');
    } catch (_) {
      // Giữ mặc định false nếu không đọc được role.
    }
  }

  void _subscribeTicketChanges() {
    final repo = _ticketRepo;
    if (repo is! SupportTicketChangesRepository) return;
    final changes = repo as SupportTicketChangesRepository;
    _ticketChangesSubscription = changes.watchTicketChanges().listen((_) {
      if (!mounted) return;
      _ticketRefreshTimer ??= Timer(const Duration(milliseconds: 250), () {
        _ticketRefreshTimer = null;
        if (mounted) unawaited(_loadTickets());
      });
    }, onError: (_) {});
  }

  Future<void> _loadTickets() async {
    final repo = _ticketRepo;
    if (repo == null) return;
    final version = ++_ticketsVersion;
    setState(() {
      _ticketsLoading = !_ticketsLoaded;
      _ticketsRefreshing = _ticketsLoaded;
      _ticketsError = null;
    });
    try {
      final fetched = await repo.fetchTickets();
      if (!mounted || version != _ticketsVersion) return;
      final monitoringOnly = fetched.where((t) => t.isMonitoring).toList();
      final selectedId = _selectedTicket?.id;
      var updatedSelected = selectedId == null
          ? null
          : monitoringOnly.where((t) => t.id == selectedId).firstOrNull;
      var nextScope = _ticketScope;
      final requestedId = widget.initialTicketId;
      if (requestedId != null &&
          requestedId.isNotEmpty &&
          _appliedInitialTicketId != requestedId) {
        final match = monitoringOnly
            .where((t) => t.id == requestedId)
            .firstOrNull;
        if (match != null) {
          _appliedInitialTicketId = requestedId;
          updatedSelected = match;
          nextScope = _scopeForTicket(match);
        }
      }
      setState(() {
        _tickets = monitoringOnly;
        _selectedTicket = updatedSelected;
        _ticketScope = nextScope;
        _ticketsLoaded = true;
        _ticketsError = null;
      });
    } catch (_) {
      if (mounted && version == _ticketsVersion) {
        setState(() => _ticketsError = SupportTicketStrings.loadingError);
      }
    } finally {
      if (mounted && version == _ticketsVersion) {
        setState(() {
          _ticketsLoading = false;
          _ticketsRefreshing = false;
        });
      }
    }
  }

  @override
  void didUpdateWidget(covariant SupportMonitoringScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialOrderId != widget.initialOrderId) {
      _openInitialOrder();
      if (widget.initialOrderId != null && widget.initialOrderId!.isNotEmpty) {
        _mode = MonitoringWorkspaceMode.journeys;
      }
    }
    if (oldWidget.initialTicketId != widget.initialTicketId &&
        widget.initialTicketId != null &&
        widget.initialTicketId!.isNotEmpty) {
      _appliedInitialTicketId = null;
      _mode = MonitoringWorkspaceMode.incidents;
      final match = _tickets
          .where((t) => t.id == widget.initialTicketId)
          .firstOrNull;
      if (match != null) {
        _appliedInitialTicketId = widget.initialTicketId;
        _selectedTicket = match;
        _ticketScope = _scopeForTicket(match);
      }
    }
    if (oldWidget.initialMode != widget.initialMode &&
        widget.initialMode != null) {
      _mode = widget.initialMode!;
    }
  }

  SupportQueueScope _scopeForTicket(SupportTicket ticket) {
    if (ticket.status.isClosed) return SupportQueueScope.finished;
    if (ticket.isAutomaticMonitoringNotice) return SupportQueueScope.automatic;
    return SupportQueueScope.active;
  }

  void _openJourneyReplay(String orderId) {
    final hasArchive = _archives.any((item) => item.order.id == orderId);
    setState(() {
      _mode = MonitoringWorkspaceMode.journeys;
      _days = 14;
      _range = null;
      _search.text = hasArchive ? '' : orderId;
      _selectedId = orderId;
    });
    if (!hasArchive) {
      unawaited(_load());
    }
  }

  void _selectLinkedTicket(String ticketId) {
    final match = _tickets.where((t) => t.id == ticketId).firstOrNull;
    if (match != null) {
      setState(() {
        _mode = MonitoringWorkspaceMode.incidents;
        _selectedTicket = match;
        _ticketScope = _scopeForTicket(match);
      });
      return;
    }
    context.push('/support-ticket/$ticketId');
  }

  void _openInitialOrder() {
    final id = widget.initialOrderId;
    if (id == null || id.isEmpty) return;
    _search.text = id;
    _selectedId = id;
    _days = 14;
    _range = null;
  }

  @override
  void dispose() {
    _ticketRefreshTimer?.cancel();
    unawaited(_ticketChangesSubscription?.cancel());
    _ticketSearchController.dispose();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final version = ++_version;
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final items = await _repository.fetchArchives();
      if (!mounted || version != _version) return;
      setState(() {
        _archives = items;
        if (!items.any((item) => item.order.id == _selectedId)) {
          _selectedId = null;
        }
      });
    } catch (_) {
      if (mounted && version == _version) setState(() => _failed = true);
    } finally {
      if (mounted && version == _version) setState(() => _loading = false);
    }
  }

  List<ArchivedJourneyOrder> get _filtered {
    final now = DateTime.now().toUtc();
    final today = DateTime.utc(now.year, now.month, now.day);
    final from = _range?.start ?? today.subtract(Duration(days: _days ?? 14));
    final through = _range?.end ?? today;
    return _archives
        .where(
          (item) =>
              item.matches(_search.text) &&
              !item.archive.lastDay.isBefore(from) &&
              !item.archive.firstDay.isAfter(through),
        )
        .toList();
  }

  Future<void> _chooseDates() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final range = await showDateRangePicker(
      context: context,
      firstDate: today.subtract(const Duration(days: 14)),
      lastDate: today,
      initialDateRange: _range,
      helpText: JourneyStrings.dates,
    );
    if (range != null && mounted) {
      setState(() {
        _days = null;
        _range = DateTimeRange(
          start: DateTime.utc(
            range.start.year,
            range.start.month,
            range.start.day,
          ),
          end: DateTime.utc(range.end.year, range.end.month, range.end.day),
        );
        _selectedId = null;
      });
    }
  }

  Widget _detail(ArchivedJourneyOrder item) => JourneyDetailPanel(
    key: _detailKeys.putIfAbsent(item.order.id, () => GlobalKey()),
    item: item,
    repository: _repository,
    onInvalidate: () => _repository.invalidate(item.order.id),
    tileProvider: widget.tileProvider,
  );

  int get _interventionCount => _tickets
      .where((t) => SupportQueueScope.active.includes(t, _currentUserId))
      .length;

  int get _trackingCount => _tickets
      .where(
        (t) =>
            !t.status.isClosed &&
            !t.isAutomaticMonitoringNotice &&
            t.assignedTo != null,
      )
      .length;

  int get _automaticCount => _tickets
      .where((t) => SupportQueueScope.automatic.includes(t, _currentUserId))
      .length;

  String? get _activeKpi {
    if (_mode == MonitoringWorkspaceMode.journeys) return 'archives';
    return switch (_ticketScope) {
      SupportQueueScope.active => 'intervention',
      SupportQueueScope.mine => 'tracking',
      SupportQueueScope.automatic => 'automatic',
      _ => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    if (widget.admin) {
      return SupportWorkspaceScaffold(
        activeSection: SupportWorkspaceSection.monitoring,
        body: AdminJourneyTelemetryView(
          allArchives: _archives,
          filtered: _filtered,
          selectedId: _selectedId,
          loading: _loading,
          failed: _failed,
          days: _days,
          range: _range,
          searchController: _search,
          repository: _repository,
          tileProvider: widget.tileProvider,
          onQueryChanged: (_) => setState(() => _selectedId = null),
          onDaysChanged: (days) => setState(() {
            _days = days;
            _range = null;
            _selectedId = null;
          }),
          onPickDateRange: _chooseDates,
          onRefresh: _load,
          onOpenCases:
              widget.onCases ?? () => context.push('/support-monitoring/cases'),
          onSelectOrder: (id) {
            FocusScope.of(context).unfocus();
            setState(() => _selectedId = id);
          },
          detailBuilder: _detail,
        ),
      );
    }

    return SupportWorkspaceScaffold(
      activeSection: SupportWorkspaceSection.monitoring,
      body: Theme(
        data: supportWorkThemeData(Theme.of(context)),
        child: SupportWorkBackdrop(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              MonitoringHudHeader(
                mode: _mode,
                onModeChanged: (next) => setState(() => _mode = next),
                interventionCount: _interventionCount,
                trackingCount: _trackingCount,
                automaticCount: _automaticCount,
                archiveCount: _archives.length,
                loadingIncidents: _ticketsLoading && !_ticketsLoaded,
                loadingArchives: _loading && _archives.isEmpty,
                activeKpi: _activeKpi,
                onTapIntervention: () => setState(() {
                  _mode = MonitoringWorkspaceMode.incidents;
                  _ticketScope = SupportQueueScope.active;
                }),
                onTapTracking: () => setState(() {
                  _mode = MonitoringWorkspaceMode.incidents;
                  _ticketScope = SupportQueueScope.mine;
                }),
                onTapAutomatic: () => setState(() {
                  _mode = MonitoringWorkspaceMode.incidents;
                  _ticketScope = SupportQueueScope.automatic;
                }),
                onTapArchives: () => setState(() {
                  _mode = MonitoringWorkspaceMode.journeys;
                }),
              ),
              Expanded(
                child: IndexedStack(
                  index: _mode == MonitoringWorkspaceMode.incidents ? 0 : 1,
                  children: [
                    MonitoringIncidentsPanel(
                      tickets: _tickets,
                      scope: _ticketScope,
                      query: _ticketQuery,
                      searchController: _ticketSearchController,
                      selectedTicket: _selectedTicket,
                      currentUserId: _currentUserId,
                      isAdmin: _isAdmin,
                      loading: _ticketsLoading,
                      refreshing: _ticketsRefreshing,
                      error: _ticketsError,
                      repository: _ticketRepo,
                      onScopeChanged: (scope) =>
                          setState(() => _ticketScope = scope),
                      onQueryChanged: (q) => setState(() => _ticketQuery = q),
                      onSelectTicket: (ticket) =>
                          setState(() => _selectedTicket = ticket),
                      onRefresh: _loadTickets,
                      onTicketChanged: _loadTickets,
                      onOpenJourneyReplay: _openJourneyReplay,
                      onSelectLinkedTicket: _selectLinkedTicket,
                    ),
                    MonitoringJourneysPanel(
                      items: _filtered,
                      allEmpty: _archives.isEmpty,
                      selectedId: _selectedId,
                      loading: _loading,
                      failed: _failed,
                      days: _days,
                      range: _range,
                      searchController: _search,
                      tileProvider: widget.tileProvider,
                      onQueryChanged: (_) => setState(() => _selectedId = null),
                      onDaysChanged: (days) => setState(() {
                        _days = days;
                        _range = null;
                        _selectedId = null;
                      }),
                      onDateRange: _chooseDates,
                      onRefresh: _load,
                      onSelect: (id) => setState(() => _selectedId = id),
                      detailBuilder: _detail,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
