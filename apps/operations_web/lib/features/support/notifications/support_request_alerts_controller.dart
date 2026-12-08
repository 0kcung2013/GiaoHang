import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../risk_reports/models/risk_report.dart';
import '../models/support_ticket.dart';
import 'support_alert_item.dart';
import 'support_request_alerts_repository.dart';

/// Read state belongs to the current Operations session, not case assignment.
class SupportRequestAlertsController extends ChangeNotifier {
  SupportRequestAlertsController(
    this.repository, {
    SupportRiskAlertsRepository? riskRepository,
    SupportSectionCountsRepository? sectionCountsRepository,
    this.adminDecisionsOnly = false,
  }) : riskRepository =
           riskRepository ??
           (repository is SupportRiskAlertsRepository
               ? repository as SupportRiskAlertsRepository
               : null),
       sectionCountsRepository =
           sectionCountsRepository ??
           (repository is SupportSectionCountsRepository
               ? repository as SupportSectionCountsRepository
               : null) {
    reconnect();
  }

  final SupportRequestAlertsRepository repository;
  final SupportRiskAlertsRepository? riskRepository;
  final SupportSectionCountsRepository? sectionCountsRepository;
  final bool adminDecisionsOnly;
  StreamSubscription<List<SupportTicket>>? _subscription;
  StreamSubscription<List<RiskReport>>? _riskSubscription;
  StreamSubscription<SupportSectionCounts>? _sectionCountsSubscription;
  final _knownTickets = <String>{};
  final _knownRisks = <String>{};
  final _read = <String>{};
  List<SupportTicket> _requests = const [];
  List<RiskReport> _riskReports = const [];
  List<SupportAlertItem> _alerts = const [];
  int _pendingReturnCount = 0;
  int _pendingReviewCount = 0;
  Timer? _toastTimer;
  bool _ticketsInitialized = false;
  bool _risksInitialized = false;
  bool _disposed = false;
  int _generation = 0;
  bool _ticketsLoading = true;
  bool _risksLoading = false;
  bool _ticketsFailed = false;
  bool _risksFailed = false;
  SupportAlertItem? latestAlert;

  bool get _watchRisks => !adminDecisionsOnly && riskRepository != null;
  bool get loading => _ticketsLoading || (_watchRisks && _risksLoading);
  bool get failed => _ticketsFailed || _risksFailed;

  List<SupportTicket> get requests => List.unmodifiable(_requests);
  List<RiskReport> get riskReports => List.unmodifiable(_riskReports);
  List<SupportAlertItem> get alerts => List.unmodifiable(_alerts);
  SupportTicket? get latest => latestAlert?.ticket;

  int get unreadCount =>
      _alerts.where((item) => !_isAlertRead(item)).length;
  int get unreadRiskCount =>
      _alerts.where((item) => item.isRisk && !_isAlertRead(item)).length;
  int get unreadMonitoringCount => _alerts
      .where((item) => !item.isRisk && item.isMonitoring && !_isAlertRead(item))
      .length;
  int get unreadWorkTicketCount => _alerts
      .where(
        (item) => !item.isRisk && !item.isMonitoring && !_isAlertRead(item),
      )
      .length;
  int get pendingReturnCount => _pendingReturnCount;
  int get pendingReviewCount => _pendingReviewCount;

  bool isUnread(String idOrKey) => !_read.contains(idOrKey) &&
      !_read.contains('ticket:$idOrKey') &&
      !_read.contains('risk:$idOrKey');

  bool isAlertUnread(SupportAlertItem item) => !_isAlertRead(item);

  bool _isAlertRead(SupportAlertItem item) =>
      _read.contains(item.key) || _read.contains(item.id);

  void reconnect() {
    final generation = ++_generation;
    unawaited(_subscription?.cancel());
    unawaited(_riskSubscription?.cancel());
    unawaited(_sectionCountsSubscription?.cancel());
    _ticketsLoading = true;
    _ticketsFailed = false;
    _risksLoading = _watchRisks;
    _risksFailed = false;

    _subscription = repository.watchOpenRequests().listen(
      (items) {
        if (_disposed || generation != _generation) return;
        final pending =
            items
                .where(
                  (item) => adminDecisionsOnly
                      ? item.status == SupportTicketStatus.waitingAdmin
                      : item.status == SupportTicketStatus.open &&
                            item.assignedTo == null &&
                            item.needsSupportAttention,
                )
                .toList()
              ..sort(
                (left, right) => adminDecisionsOnly
                    ? right.updatedAt.compareTo(left.updatedAt)
                    : right.createdAt.compareTo(left.createdAt),
              );
        final added = pending
            .where((item) => !_knownTickets.contains(item.id))
            .toList();
        if (_ticketsInitialized && added.isNotEmpty) {
          _showToast(SupportAlertItem.ticket(added.first));
        }
        final pendingIds = pending.map((item) => item.id).toSet();
        if (adminDecisionsOnly) {
          // Resolved/returned cases may be escalated again as new work.
          _knownTickets.retainAll(pendingIds);
          _read.removeWhere(
            (key) =>
                !pendingIds.contains(key) &&
                !pendingIds.contains(key.replaceFirst('ticket:', '')),
          );
        }
        _knownTickets.addAll(pendingIds);
        _requests = pending;
        _ticketsLoading = false;
        _ticketsFailed = false;
        _ticketsInitialized = true;
        _rebuildAlerts();
        notifyListeners();
      },
      onError: (Object error) {
        if (_disposed || generation != _generation) return;
        _ticketsLoading = false;
        _ticketsFailed = true;
        notifyListeners();
      },
      onDone: () {
        if (_disposed || generation != _generation) return;
        _ticketsLoading = false;
        _ticketsFailed = true;
        notifyListeners();
      },
    );

    if (_watchRisks) {
      _riskSubscription = riskRepository!.watchOpenRiskReports().listen(
        (items) {
          if (_disposed || generation != _generation) return;
          final pending =
              items
                  .where(
                    (item) =>
                        item.status == RiskStatus.open &&
                        item.assignedTo == null,
                  )
                  .toList()
                ..sort((left, right) => right.createdAt.compareTo(left.createdAt));
          final added = pending
              .where((item) => !_knownRisks.contains(item.id))
              .toList();
          if (_risksInitialized && added.isNotEmpty) {
            _showToast(SupportAlertItem.riskReport(added.first));
          }
          _knownRisks.addAll(pending.map((item) => item.id));
          _riskReports = pending;
          _risksLoading = false;
          _risksFailed = false;
          _risksInitialized = true;
          _rebuildAlerts();
          notifyListeners();
        },
        onError: (Object error) {
          if (_disposed || generation != _generation) return;
          _risksLoading = false;
          _risksFailed = true;
          notifyListeners();
        },
        onDone: () {
          if (_disposed || generation != _generation) return;
          _risksLoading = false;
          _risksFailed = true;
          notifyListeners();
        },
      );
    }

    if (!adminDecisionsOnly && sectionCountsRepository != null) {
      _sectionCountsSubscription = sectionCountsRepository!
          .watchSectionCounts()
          .listen((counts) {
            if (_disposed || generation != _generation) return;
            if (_pendingReturnCount != counts.pendingReturns ||
                _pendingReviewCount != counts.pendingReviews) {
              _pendingReturnCount = counts.pendingReturns;
              _pendingReviewCount = counts.pendingReviews;
              notifyListeners();
            }
          }, onError: (_) {});
    }

    if (!_disposed) notifyListeners();
  }

  void _showToast(SupportAlertItem alert) {
    latestAlert = alert;
    _toastTimer?.cancel();
    _toastTimer = Timer(const Duration(seconds: 8), dismissToast);
  }

  void _rebuildAlerts() {
    final combined = <SupportAlertItem>[
      for (final ticket in _requests) SupportAlertItem.ticket(ticket),
      if (!adminDecisionsOnly)
        for (final report in _riskReports) SupportAlertItem.riskReport(report),
    ]..sort(
        (left, right) => adminDecisionsOnly
            ? right.updatedAt.compareTo(left.updatedAt)
            : right.createdAt.compareTo(left.createdAt),
      );
    _alerts = combined;
    if (latestAlert != null &&
        !combined.any((item) => item.key == latestAlert!.key)) {
      latestAlert = null;
      _toastTimer?.cancel();
    }
  }

  void markAlertRead(SupportAlertItem item) {
    _read
      ..add(item.key)
      ..add(item.id);
    if (latestAlert?.key == item.key) {
      latestAlert = null;
      _toastTimer?.cancel();
    }
    notifyListeners();
  }

  void markRead(String idOrKey) {
    _read.add(idOrKey);
    if (latestAlert?.id == idOrKey || latestAlert?.key == idOrKey) {
      latestAlert = null;
      _toastTimer?.cancel();
    }
    notifyListeners();
  }

  void markAllRead() {
    for (final item in _alerts) {
      _read
        ..add(item.key)
        ..add(item.id);
    }
    dismissToast();
  }

  void dismissToast() {
    _toastTimer?.cancel();
    latestAlert = null;
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    _toastTimer?.cancel();
    unawaited(_subscription?.cancel());
    unawaited(_riskSubscription?.cancel());
    unawaited(_sectionCountsSubscription?.cancel());
    super.dispose();
  }
}
