import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../risk_reports/dialogs/risk_report_detail_dialog.dart';
import '../dialogs/support_ticket_detail_dialog.dart';
import '../widgets/support_work_theme.dart';
import 'support_sample_repositories.dart';

enum SupportSampleKind {
  work(supportSampleWorkTitle, supportSampleWorkOrder),
  incident(supportSampleIncidentTitle, supportSampleIncidentOrder);

  const SupportSampleKind(this.title, this.trackingCode);

  final String title;
  final String trackingCode;

  Future<void> open(BuildContext context) => showDialog<void>(
    context: context,
    barrierColor: SupportWorkColors.modalOverlay,
    builder: (_) => _SupportSampleDialog(kind: this),
  );
}

bool get showSamplesInLocalQueue =>
    kIsWeb && const {'localhost', '127.0.0.1', '::1'}.contains(Uri.base.host);

class SupportSampleButton extends StatelessWidget {
  const SupportSampleButton({required this.kind, super.key});

  final SupportSampleKind kind;

  static const _label = 'Hồ sơ mẫu';

  @override
  Widget build(BuildContext context) => TextButton(
    style: TextButton.styleFrom(
      foregroundColor: SupportWorkColors.textSecondary,
      visualDensity: VisualDensity.compact,
    ),
    onPressed: () => kind.open(context),
    child: const Text(_label),
  );
}

class SupportSampleRow extends StatelessWidget {
  const SupportSampleRow({required this.kind, super.key});

  final SupportSampleKind kind;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(8, 3, 8, 3),
    child: Material(
      color: SupportWorkColors.bgPage.withValues(alpha: 0.45),
      borderRadius: SupportWorkRadius.controlBorder,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        borderRadius: SupportWorkRadius.controlBorder,
        hoverColor: SupportWorkColors.panelElevated,
        focusColor: SupportWorkColors.cyanSoft,
        onTap: () => kind.open(context),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: SupportWorkRadius.controlBorder,
            border: Border.all(color: SupportWorkColors.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      kind.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: SupportWorkText.sans(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: SupportWorkColors.text,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        const Icon(
                          CupertinoIcons.doc_text,
                          size: 12,
                          color: SupportWorkColors.cyan,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            kind.trackingCode,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: SupportWorkText.mono(
                              fontSize: 11.5,
                              color: SupportWorkColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const SupportWorkTag(
                label: 'Mẫu',
                foreground: SupportWorkColors.textSecondary,
                background: SupportWorkColors.neutralSoft,
                border: SupportWorkColors.neutralBorder,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _SupportSampleDialog extends StatefulWidget {
  const _SupportSampleDialog({required this.kind});

  final SupportSampleKind kind;

  @override
  State<_SupportSampleDialog> createState() => _SupportSampleDialogState();
}

class _SupportSampleDialogState extends State<_SupportSampleDialog> {
  late final _work = SupportSampleTicketRepository();
  late final _risk = SupportSampleRiskRepository();

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final isWork = widget.kind == SupportSampleKind.work;
    void close() => Navigator.of(context).pop();

    final content = SizedBox(
      width: 1020,
      height: size.height - AppSpacing.xl2,
      child: ScaffoldMessenger(
        child: Scaffold(
          backgroundColor: SupportWorkColors.bgPage,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
                decoration: const BoxDecoration(
                  color: SupportWorkColors.panel,
                  border: Border(
                    bottom: BorderSide(color: SupportWorkColors.border),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      CupertinoIcons.doc_text,
                      size: 15,
                      color: SupportWorkColors.cyan,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Hồ sơ mẫu · Thao tác được đặt lại khi đóng',
                        style: SupportWorkText.sans(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: SupportWorkColors.cyan,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: close,
                      tooltip: 'Đóng mẫu',
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(
                        CupertinoIcons.xmark,
                        size: 16,
                        color: SupportWorkColors.cyan,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: isWork ? const EdgeInsets.all(10) : EdgeInsets.zero,
                  child: switch (widget.kind) {
                    SupportSampleKind.work => SupportTicketDetailDialog(
                      ticket: _work.ticket,
                      currentUserId: supportSampleStaffId,
                      isAdmin: false,
                      repository: _work,
                      orderLookup: _work.lookupOrder,
                      embedded: true,
                      workQueue: true,
                      defaultShowContext: true,
                      onClose: close,
                    ),
                    SupportSampleKind.incident => RiskReportDetailDialog(
                      report: _risk.report,
                      currentUserId: supportSampleStaffId,
                      isAdmin: false,
                      repository: _risk,
                      embedded: true,
                      sample: true,
                    ),
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return Dialog(
      insetPadding: const EdgeInsets.all(AppSpacing.sm),
      backgroundColor: SupportWorkColors.bgPage,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: SupportWorkRadius.modalBorder,
        side: BorderSide(color: SupportWorkColors.borderStrong),
      ),
      child: isWork
          ? Theme(data: supportWorkThemeData(Theme.of(context)), child: content)
          : content,
    );
  }
}
