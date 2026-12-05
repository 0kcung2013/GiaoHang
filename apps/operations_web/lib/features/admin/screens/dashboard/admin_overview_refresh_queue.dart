import 'dart:async';

/// Batches incoming change signals and keeps expensive global counts behind
/// the more frequent operational snapshot.
class AdminOverviewRefreshQueue {
  AdminOverviewRefreshQueue(this.refresh);

  final Future<void> Function({required bool includeSummary}) refresh;
  static const _batchWindow = Duration(milliseconds: 2500);
  static const _summaryInterval = Duration(seconds: 20);

  Timer? _batch, _summaryCooldown;
  bool _enabled = true, _running = false;
  bool _operationsPending = false, _summaryPending = false;

  void setEnabled(bool enabled) {
    _enabled = enabled;
    if (!enabled) {
      _batch?.cancel();
      _batch = null;
    }
    _schedule();
  }

  void request({bool includeSummary = false}) {
    _operationsPending = true;
    _summaryPending |= includeSummary;
    _schedule();
  }

  void _schedule() {
    final canLoadSummary = _summaryPending && _summaryCooldown == null;
    if (!_enabled || _running || (!_operationsPending && !canLoadSummary)) {
      return;
    }
    _batch ??= Timer(_batchWindow, () => unawaited(_flush()));
  }

  Future<void> _flush() async {
    _batch = null;
    final includeSummary = _summaryPending && _summaryCooldown == null;
    _operationsPending = false;
    if (includeSummary) {
      _summaryPending = false;
      _summaryCooldown = Timer(_summaryInterval, () {
        _summaryCooldown = null;
        _schedule();
      });
    }
    _running = true;
    try {
      await refresh(includeSummary: includeSummary);
    } finally {
      _running = false;
      _schedule();
    }
  }

  void dispose() {
    _enabled = false;
    _batch?.cancel();
    _summaryCooldown?.cancel();
  }
}
