import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../support/widgets/support_work_theme.dart';
import '../../support/widgets/support_workspace_scaffold.dart';
import '../../support_orders/data/support_order_repository.dart';
import '../../support_orders/dialogs/support_order_detail_dialog.dart';
import '../constants/support_returns_strings.dart';
import '../data/support_returns_repository.dart';
import '../dialogs/support_return_dispute_dialog.dart';
import '../models/support_return_record.dart';
import '../widgets/support_return_case_panel.dart';
import '../widgets/support_returns_queue.dart';
import '../widgets/support_returns_toolbar.dart';

class SupportReturnsScreen extends StatefulWidget {
  const SupportReturnsScreen({
    this.repository,
    this.proofRepository,
    super.key,
  });
  final SupportReturnsRepository? repository;
  final SupportOrderRepository? proofRepository;

  @override
  State<SupportReturnsScreen> createState() => _SupportReturnsScreenState();
}

class _SupportReturnsScreenState extends State<SupportReturnsScreen> {
  final _search = TextEditingController();
  late final _repository =
      widget.repository ??
      SupabaseSupportReturnsRepository(Supabase.instance.client);
  late final _proofRepository =
      widget.proofRepository ??
      SupabaseSupportOrderRepository(Supabase.instance.client);
  List<SupportReturnRecord> _records = [];
  SupportReturnScope _scope = SupportReturnScope.all;
  String? _selectedId;
  bool _loading = true;
  String? _error;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final request = ++_request;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final rows = await _repository.fetchReturns();
      if (!mounted || request != _request) return;
      setState(() {
        _records = rows;
        if (!rows.any((row) => row.mission.id == _selectedId)) {
          _selectedId = null;
        }
      });
    } catch (_) {
      if (mounted && request == _request) {
        setState(() => _error = SupportReturnsStrings.loadError);
      }
    } finally {
      if (mounted && request == _request) setState(() => _loading = false);
    }
  }

  Future<void> _createDispute(SupportReturnRecord record) async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      barrierColor: SupportWorkColors.modalOverlay,
      builder: (_) => Theme(
        data: supportWorkThemeData(Theme.of(context)),
        child: SupportReturnDisputeDialog(
          record: record,
          onSave: _repository.createDispute,
        ),
      ),
    );
    if (saved != true || !mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text(SupportReturnsStrings.saved)));
    await _load();
  }

  Future<void> _open(String path) async {
    await context.push(path);
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _records
        .where((row) => _scope.includes(row) && row.matches(_search.text))
        .toList();
    final selected = _records
        .where((row) => row.mission.id == _selectedId)
        .firstOrNull;
    return SupportWorkspaceScaffold(
      activeSection: SupportWorkspaceSection.returns,
      body: Theme(
        data: supportWorkThemeData(Theme.of(context)),
        child: SupportWorkBackdrop(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final split = constraints.maxWidth >= 980;
              final list = Column(
                children: [
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: constraints.maxHeight * .6,
                    ),
                    child: SingleChildScrollView(
                      child: SupportReturnsToolbar(
                        records: _records,
                        search: _search,
                        scope: _scope,
                        loading: _loading,
                        onSearch: (_) => setState(() => _selectedId = null),
                        onScope: (value) => setState(() {
                          _scope = value;
                          _selectedId = null;
                        }),
                        onRefresh: _load,
                      ),
                    ),
                  ),
                  if (_loading)
                    const LinearProgressIndicator(
                      minHeight: 2,
                      color: SupportWorkColors.cyan,
                      backgroundColor: SupportWorkColors.cyanSoft,
                    ),
                  if (_error != null)
                    MaterialBanner(
                      backgroundColor: SupportWorkColors.errorSoft,
                      contentTextStyle: SupportWorkText.sans(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: SupportWorkColors.error,
                      ),
                      content: Text(_error!),
                      actions: [
                        TextButton(
                          onPressed: _loading ? null : _load,
                          child: const Text(SupportReturnsStrings.retry),
                        ),
                      ],
                    ),
                  Expanded(
                    child: !_loading && filtered.isEmpty
                        ? Center(
                            child: Text(
                              SupportReturnsStrings.empty,
                              style: SupportWorkText.sans(
                                fontSize: 13.5,
                                color: SupportWorkColors.textSecondary,
                              ),
                            ),
                          )
                        : SupportReturnsQueue(
                            records: filtered,
                            selectedId: _selectedId,
                            onSelect: (row) =>
                                setState(() => _selectedId = row.mission.id),
                          ),
                  ),
                ],
              );
              final detail = selected == null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SupportWorkIconBadge(
                              icon: Icons.assignment_return_outlined,
                              size: 48,
                              iconSize: 22,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              SupportReturnsStrings.select,
                              textAlign: TextAlign.center,
                              style: SupportWorkText.sans(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: SupportWorkColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : SupportReturnCasePanel(
                      record: selected,
                      proofRepository: _proofRepository,
                      onClose: () => setState(() => _selectedId = null),
                      onCreateDispute: () => _createDispute(selected),
                      onOpenTicket: (ticket) =>
                          _open('/support-ticket/${ticket.id}'),
                      onOpenRisk: () => _open(
                        '/support-case/${selected.mission.riskReportId}',
                      ),
                      onOpenJourney: () => _open(
                        Uri(
                          path: '/support-monitoring',
                          queryParameters: {'order': selected.order.id},
                        ).toString(),
                      ),
                      onOpenOrder: () => showSupportOrderDetailDialog(
                        context,
                        order: selected.order,
                        repository: _proofRepository,
                      ),
                    );
              return split
                  ? Row(
                      children: [
                        SizedBox(width: 400, child: list),
                        const VerticalDivider(
                          width: 1,
                          color: SupportWorkColors.border,
                        ),
                        Expanded(child: detail),
                      ],
                    )
                  : PopScope(
                      canPop: selected == null,
                      onPopInvokedWithResult: (didPop, _) {
                        if (!didPop) setState(() => _selectedId = null);
                      },
                      child: selected == null ? list : detail,
                    );
            },
          ),
        ),
      ),
    );
  }
}
