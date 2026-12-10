import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../risk_reports/data/risk_report_repository.dart';
import '../../risk_reports/dialogs/risk_report_detail_dialog.dart';
import '../../support_reviews/twin/review_hud_theme.dart';
import '../data/support_ticket_repository.dart';
import '../dialogs/support_ticket_detail_dialog.dart';
import '../widgets/support_work_theme.dart';
import '../widgets/support_workspace_scaffold.dart';

/// URL-addressable case; the existing editor keeps its draft during refresh.
class SupportCaseScreen extends StatefulWidget {
  const SupportCaseScreen({required this.id, this.risk = false, super.key});
  final String id;
  final bool risk;

  @override
  State<SupportCaseScreen> createState() => _SupportCaseScreenState();
}

class _SupportCaseScreenState extends State<SupportCaseScreen> {
  bool _monitoring = false;
  late Future<Widget> _content = _load();

  @override
  void didUpdateWidget(covariant SupportCaseScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id || oldWidget.risk != widget.risk) {
      _content = _load();
    }
  }

  Future<Widget> _load() async {
    final client = Supabase.instance.client;
    final actor = client.auth.currentUser!.id;
    final user = await client
        .from('users')
        .select('role')
        .eq('id', actor)
        .single();
    if (widget.risk) {
      final repository = SupabaseRiskReportRepository(client);
      final isAdmin = user['role'] == 'admin';
      final detail = RiskReportDetailDialog(
        key: ValueKey('risk-${widget.id}'),
        report: await repository.fetchReport(widget.id),
        currentUserId: actor,
        isAdmin: isAdmin,
        repository: repository,
        embedded: true,
        compactWorkspace: false,
      );
      if (isAdmin) return detail;
      return Builder(
        builder: (context) => Theme(
          data: supportWorkThemeData(Theme.of(context)),
          child: SupportWorkBackdrop(child: detail),
        ),
      );
    }
    final repository = SupabaseSupportTicketRepository(client);
    final ticket = await repository.fetchTicket(widget.id);
    if (mounted) setState(() => _monitoring = ticket.isMonitoring);
    final workQueue = user['role'] == 'support' && !ticket.isMonitoring;
    return SupportTicketDetailDialog(
      key: ValueKey('ticket-${widget.id}'),
      ticket: ticket,
      currentUserId: actor,
      isAdmin: user['role'] == 'admin',
      repository: repository,
      embedded: true,
      workQueue: workQueue,
      defaultShowContext: workQueue,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SupportWorkspaceScaffold(
      activeSection: widget.risk
          ? SupportWorkspaceSection.risks
          : _monitoring
          ? SupportWorkspaceSection.monitoring
          : SupportWorkspaceSection.tickets,
      body: FutureBuilder<Widget>(
        future: _content,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.done &&
              snapshot.hasData) {
            return snapshot.data!;
          }
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Không tải được hồ sơ hoặc bạn không có quyền truy cập.',
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: isDark ? ReviewHudColors.text : null,
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(() => _content = _load()),
                    child: const Text('Thử lại'),
                  ),
                ],
              ),
            );
          }
          return Center(
            child: CircularProgressIndicator(
              color: isDark ? ReviewHudColors.cyan : AppColors.accent,
            ),
          );
        },
      ),
    );
  }
}
